#!/bin/sh
set -eu
umask 077
name="Silt Local Development"
if security find-certificate -c "$name" >/dev/null 2>&1; then
    echo "Silt signing certificate already exists."
    exit 0
fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
cat > cert.cnf <<CONFIG
[req]
prompt = no
distinguished_name = dn
x509_extensions = signing
[dn]
CN = $name
[signing]
basicConstraints = critical,CA:FALSE
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CONFIG
/usr/bin/openssl req -new -newkey rsa:3072 -nodes -x509 -sha256 -days 3650 -config cert.cnf -keyout local.key -out cert.pem
cat cert.pem local.key > identity.pem
security import identity.pem -k "$HOME/Library/Keychains/login.keychain-db" -f pemseq -x -T /usr/bin/codesign
