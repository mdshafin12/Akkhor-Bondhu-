# Akkhor Bondhu release checklist

## Repository and build

- [ ] `com.akkhorbondhu.app` has never been registered in another Play app.
- [ ] Keep `release-secrets/` out of Git and make two encrypted backups.
- [ ] Run `flutter pub get`, formatting check, analyze, tests, and release AAB build.
- [ ] Confirm version is `1.0.0 (1)` and increment build number for every later upload.
- [ ] Verify package ID, target API 36, release certificate, permissions, and SHA-256.
- [ ] Smoke-test install on a physical Android phone with Internet disabled.

## GitHub Pages

- [ ] Push `docs/index.html` to GitHub.
- [ ] GitHub repository Settings > Pages > Deploy from branch > `main` / `docs`.
- [ ] Confirm `https://mdshafin12.github.io/Akkhor-Bondhu-/` opens publicly without login.

## Play Console

- [ ] Create app: Bengali default, Game, Free.
- [ ] Upload AAB to Internal testing.
- [ ] Upload 512 icon, 1024×500 feature graphic, and clean phone screenshots.
- [ ] Add Bengali primary and English localized listing text.
- [ ] Complete Data safety, Ads, App access, Target audience/Families, and Content rating.
- [ ] Confirm developer identity/contact and privacy URL exactly match public information.
- [ ] Review Play automated checks and pre-launch report.
- [ ] Complete closed test with 12 opted-in testers for 14 continuous days.
- [ ] Apply for production access and resolve any Play review feedback.
