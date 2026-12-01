# Production permission explanation

The main release manifest requests no dangerous runtime permission and no Internet permission. Debug/profile builds request Internet only for Flutter development tools; those manifests are not merged into the release AAB.

The release artifact validation must confirm that it does not contain:

- `android.permission.INTERNET`
- advertising ID permission
- storage/media permission
- location, microphone, camera, contacts, phone, SMS, notification, or overlay permission

The package-visibility `PROCESS_TEXT` query is Flutter framework metadata, not a runtime permission and does not read user data.
