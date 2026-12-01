# Upload-key handling

The public certificate in this directory can be committed and uploaded to Google Play support when needed. Its SHA-256 fingerprint is:

`5E:3A:40:A9:98:6B:F9:FA:67:4B:B1:4C:A6:A6:85:A2:47:80:FC:CA:11:28:45:8C:AA:D6:14:F2:39:97:6B:C1`

The private keystore, passwords, and private backup instructions are generated in ignored `release-secrets/` by `tool/create_upload_key.sh`.

Before uploading the first AAB:

1. Copy the whole `release-secrets/` directory into two separate encrypted backups.
2. Confirm the backups can be opened and contain the `.jks`, `key.properties`, and private instructions.
3. Never commit, email, or paste those files/passwords into a ticket or chat.
4. Enable Play App Signing when creating the app. This key is the upload key, not the Play app-signing key.
5. If the upload key is lost or exposed, use Play Console's upload-key reset process; never create an unrelated key silently.
