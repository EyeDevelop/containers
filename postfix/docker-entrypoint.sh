#!/bin/bash

# Create folders
mkdir -p /var/spool/postfix /var/spool/postfix/pid

if [[ -d /config ]]; then
    cp -r /config/* /etc/postfix/
fi

postconf -e "maillog_file=/dev/stdout"

# Make sure maps are converted to postfix dbs
if [[ -f /etc/postfix/aliases ]]; then
    postalias /etc/postfix/aliases
fi

exec /usr/sbin/postfix start-fg
