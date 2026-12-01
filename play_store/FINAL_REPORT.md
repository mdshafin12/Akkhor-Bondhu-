# Google Play preparation report

## Completed

- Permanent package ID `com.akkhorbondhu.app`, version `1.0.0 (1)`, target API 36, minimum API 24.
- Release-only upload signing with a new 4096-bit RSA key; no debug-signing fallback.
- Signed and validated 135,115,790-byte AAB plus SHA-256 and public certificate.
- No Internet, ads ID, storage, location, camera, microphone, or other dangerous release permission.
- App backup disabled; Android predictive-back callback enabled.
- Bundled open-source Noto Bengali and Arabic fonts for consistent rendering.
- Offline bilingual privacy screen linked from Settings and Parent Zone.
- GitHub Pages bilingual privacy-policy source.
- Bengali primary and English localized Play listings.
- 512×512 icon, 1024×500 feature graphic, and eight 1080×1920 app screenshots.
- Data Safety, Families/target-audience, content-rating, app-access, ads, and permission guides.
- Closed-test invitation, feedback form, and 12-testers/14-days checklist.
- Source formatting check, clean Flutter analysis, 61 passing tests, signed AAB build, manifest audit, image/listing validation, and ZIP integrity validation.

## Account-owner actions still required

1. Make two encrypted backups of ignored `release-secrets/` before uploading anything.
2. Push the repository and enable GitHub Pages from `main` / `docs`; verify the public privacy URL.
3. Create the Play app using the exact package ID, upload the AAB and included listing assets, and complete declarations with the supplied guides.
4. Review Google's automated/pre-launch reports.
5. Recruit at least 12 real testers and maintain the required 14 continuous days before applying for production access.

No physical Android device or emulator was connected during this release pass, so the automated responsive/widget coverage does not replace the final Play internal-track and physical-phone smoke test.
