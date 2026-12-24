#!/bin/sh
# Serves a page, the EICAR antivirus test file and a 20 MB download.
set -eu

mkdir -p /www
echo "Firewall Docker Lab test site" > /www/index.html
# EICAR in two halves, so this script is not itself taken for the test file
# shellcheck disable=SC2016
printf '%s%s' 'X5O!P%@AP[4\PZX54(P^)7CC)7}$EICAR' '-STANDARD-ANTIVIRUS-TEST-FILE!$H+H*' > /www/eicar.com
dd if=/dev/urandom of=/www/20MB.bin bs=1M count=20 2>/dev/null

exec httpd -f -v -p 80 -h /www
