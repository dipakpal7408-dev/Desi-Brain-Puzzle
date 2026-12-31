# Android Keystore & Play Store AAB Build Guide (`Target API 36 / Android 16`)

This project is pre-configured to export a **Google Play–compliant signed Android App Bundle (`.aab`)** with:
- **Package Name:** `com.desibrainpuzzle.game`
- **Version:** `1.0.0` (`versionCode: 1`)
- **Min SDK:** `24` (Android 7.0)
- **Target SDK:** **`36` (Android 16)** — meets and exceeds Google Play's latest API level mandate
- **Architectures:** `arm64-v8a` (64-bit) + `armeabi-v7a` (32-bit)
- **Custom Feature Flag:** `playstore` (automatically switches the in-app update button strictly to `https://play.google.com/store/apps/details?id=com.desibrainpuzzle.game` with zero off-store APK prompts)

---

## Automated GitHub Actions Signed `.aab` Build (Already Configured)
`.github/workflows/build-playstore-aab.yml` builds the exact Play Store `.aab` cleanly using:
1. **Godot 4.8 Stable** + official Android Export Templates (`android_source.zip` + `android_release.apk`)
2. Android SDK **`platforms;android-36`** & **`build-tools;36.0.0`** via `sdkmanager`
3. Repository encrypted secrets (`ANDROID_KEYSTORE_P12_B64`, `ANDROID_KEYSTORE_PASS`, `ANDROID_KEYSTORE_ALIAS`) decoded in memory during CI and **never stored in Git**
4. `jarsigner` + manifest/protobuf verification ensuring `targetSdkVersion = 36`, `arm64-v8a` presence, `android:debuggable = false`, and valid upload signature

> **Never lose your upload keystore!** If you ever lose your upload `.jks`/`.keystore`/`.p12` file or password, you can only reset it via Play App Signing support. Keep an offline backup outside your Git folder (`C:\Users\ASUS\keystores\` + USB/Drive backup).

---

## Local Manual Export Steps (Optional — If You Have Android Studio Installed)
1. Copy `docs/playstore/export_presets.cfg.template` to `export_presets.cfg` *(gitignored)*.
2. Install Android Studio SDK Platforms **Android 16 (API 36)** + Android SDK Build-Tools **36.0.0** + OpenJDK 17.
3. In Godot: **Project -> Install Android Build Template...**
4. Open **Project -> Export -> Android**, set **Export With Debug = OFF**, and point Release Keystore User/Path/Password to your `C:\Users\ASUS\keystores\` upload keystore.
5. Export **Android App Bundle (`.aab`)** -> verify `arm64-v8a`, `targetSdkVersion="36"`, and `RELEASE` signature.
