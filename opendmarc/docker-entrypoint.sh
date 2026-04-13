#!/bin/bash

set -eu

if [[ -z "${DMARC_HOSTNAME+x}" ]]; then
    echo "Must specify 'DMARC_HOSTNAME' environment variable!" >&2
    exit 1
fi

if [[ ! -f /etc/opendmarc/ignore.hosts ]]; then
    cat << EOF > /etc/opendmarc/ignore.hosts
127.0.0.1
::1
EOF
fi

sed -i "s|HOSTNAME|${DMARC_HOSTNAME}|g" /etc/opendmarc/opendmarc.conf
mkdir -p /run/opendmarc

echo "Socket inet:${DMARC_PORT:-8893}" >> /etc/opendmarc/opendmarc.conf

exec /usr/sbin/opendmarc -f -c /etc/opendmarc/opendmarc.conf
