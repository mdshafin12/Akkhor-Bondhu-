#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SECRETS_DIR="$PROJECT_DIR/release-secrets"
KEYSTORE="$SECRETS_DIR/akkhor-bondhu-upload.jks"
PROPERTIES="$SECRETS_DIR/key.properties"
PRIVATE_README="$SECRETS_DIR/BACKUP_INSTRUCTIONS_PRIVATE.txt"
PUBLIC_CERT="$PROJECT_DIR/play_store/signing/upload_certificate.pem"
JAVA_HOME_LOCAL="$PROJECT_DIR/.tooling/jdk17/Contents/Home"
KEYTOOL="$JAVA_HOME_LOCAL/bin/keytool"

if [[ ! -x "$KEYTOOL" ]]; then
  echo "JDK 17 was not found at $JAVA_HOME_LOCAL" >&2
  exit 1
fi

if [[ -e "$KEYSTORE" || -e "$PROPERTIES" ]]; then
  echo "Release signing files already exist; nothing was overwritten." >&2
  exit 2
fi

mkdir -p "$SECRETS_DIR" "$(dirname "$PUBLIC_CERT")"
STORE_PASSWORD="$(openssl rand -hex 24)"
KEY_PASSWORD="$STORE_PASSWORD"

"$KEYTOOL" -genkeypair \
  -keystore "$KEYSTORE" \
  -storetype JKS \
  -alias upload \
  -keyalg RSA \
  -keysize 4096 \
  -validity 10000 \
  -storepass "$STORE_PASSWORD" \
  -keypass "$KEY_PASSWORD" \
  -dname "CN=Shafin, OU=Akkhor Bondhu, O=Shafin, L=Dhaka, ST=Dhaka, C=BD"

umask 077
printf 'storeFile=akkhor-bondhu-upload.jks\nstorePassword=%s\nkeyAlias=upload\nkeyPassword=%s\n' \
  "$STORE_PASSWORD" "$KEY_PASSWORD" >"$PROPERTIES"

printf '%s\n' \
  'AKKHOR BONDHU UPLOAD KEY — PRIVATE BACKUP' \
  '' \
  "Keystore: $KEYSTORE" \
  'Alias: upload' \
  "Store/key password: $STORE_PASSWORD" \
  '' \
  'Keep two encrypted copies in separate secure locations.' \
  'Never commit this directory or send its contents in chat/email.' \
  >"$PRIVATE_README"

"$KEYTOOL" -exportcert -rfc \
  -keystore "$KEYSTORE" \
  -alias upload \
  -storepass "$STORE_PASSWORD" \
  -file "$PUBLIC_CERT"

chmod 600 "$KEYSTORE" "$PROPERTIES" "$PRIVATE_README"
echo "Upload key created. Back up release-secrets securely before Play upload."
