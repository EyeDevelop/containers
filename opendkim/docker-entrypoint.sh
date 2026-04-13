#!/bin/bash

set -eu

generate_keys() {
    local -r domain="$1"
    local -r selector="$2"

    if [[ -f "/data/${domain}/${selector}.private" ]]; then
        return
    fi

    mkdir -p "/data/${domain}"

    /usr/bin/opendkim-genkey -b 2048 -d "${domain}" -D "/data/${domain}" -s "${selector}" -v
    chown opendkim:opendkim -R "/data/${domain}"

    echo
    echo "[+] No existing keys found. Generated a 2048 domain key"
    echo "    for ${domain} with selector ${selector}."
    echo "    Keys can be found in the '/data/${domain}' directory. Your public key is:"
    echo "-----"
    cat "/data/${domain}/${selector}.txt"
    echo "-----"
}

if [[ ! -f /etc/opendkim/trustedhosts ]]; then
    cat << EOF > /etc/opendkim/trustedhosts
127.0.0.1
::1
EOF

    read -r -a TRUSTED_HOSTS <<< "${TRUSTED:-}"
    for host in "${TRUSTED_HOSTS[@]}"; do
        echo "${host}" >> /etc/opendkim/trustedhosts
    done
fi

REPORT_ADDRESS=""
SIGNTABLE=()
KEYTABLE=()
IFS="," read -r -a DKIM_DOMAINS <<< "${DOMAINS}"

if [[ "${#DKIM_DOMAINS[@]}" -eq 0 ]]; then
    echo "Must specify 'DOMAINS' environment variable!" >&2
    echo "This should be a comma-separated list like: <DOMAIN>[:<SELECTOR>][,<DOMAIN>[:<SELECTOR>]]" >&2
    exit 1
fi

for domain_data in "${DKIM_DOMAINS[@]}"; do
    IFS=":" read -r domain selector <<< "${domain_data}"
    if [[ -z "${selector}" ]]; then
        selector="key"
    fi

    if [[ -z "${REPORT_ADDRESS}" ]]; then
        REPORT_ADDRESS="postmaster@${domain}"
        echo "[+] Postmaster set to: ${REPORT_ADDRESS}"
        echo "    Change this with the 'REPORT_ADDRESS' variable if incorrect."
    fi

    generate_keys "${domain}" "${selector}"
    SIGNTABLE+=( "*@${domain} ${selector}._domainkey.${domain}" )
    KEYTABLE+=( "${selector}._domainkey.${domain} ${domain}:${selector}:/data/${domain}/${selector}.private" )
done

if [[ ! -f /etc/opendkim/signtable ]]; then
    ( IFS=$'\n'; echo "${SIGNTABLE[*]}" > /etc/opendkim/signtable )
fi

if [[ ! -f /etc/opendkim/keytable ]]; then
    ( IFS=$'\n'; echo "${KEYTABLE[*]}" > /etc/opendkim/keytable )
fi

sed -i "s|REPORT_ADDRESS|${REPORT_ADDRESS}|" /etc/opendkim/opendkim.conf
echo "Socket inet:${DKIM_PORT:-8891}" >> /etc/opendkim/opendkim.conf

mkdir -p /run/opendkim
exec /usr/sbin/opendkim -f -x /etc/opendkim/opendkim.conf
