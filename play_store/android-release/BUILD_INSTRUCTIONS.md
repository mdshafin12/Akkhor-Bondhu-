# Rebuild the signed Android release

The verified release was built on macOS 12 with workspace-local Flutter 3.32.8 and Eclipse Temurin JDK 17.

```bash
export JAVA_HOME="$PWD/.tooling/jdk17/Contents/Home"
.tooling/flutter/bin/flutter pub get
.tooling/flutter/bin/dart format --output=none --set-exit-if-changed lib test tool
.tooling/flutter/bin/flutter analyze
.tooling/flutter/bin/flutter test
.tooling/flutter/bin/flutter build appbundle --release
.tooling/audio-venv/bin/python tool/validate_play_release.py
```

Release signing reads ignored `release-secrets/key.properties`; it never falls back to the debug key. Run `tool/create_upload_key.sh` only when initializing a brand-new signing identity. It intentionally refuses to overwrite an existing key.

For every later Play upload, increment the build number in `pubspec.yaml` (`1.0.0+2`, `1.0.0+3`, and so on) before building.
