# Android Signing & `.aab` Export Guide (Godot 4.8 -> Google Play)

This guide walks you through building a release-ready, Google Play-compliant **Android App Bundle (`.aab`)** from `Desi Brain Puzzle 3D` on Windows.

---

## Step 1: Install Required Android Build Tools on Windows

1. **Java JDK 17** *(Required by Android Gradle & Godot 4)*:
   - Install **Eclipse Temurin JDK 17 (x64 Windows)** from `https://adoptium.net/`
   - Verify in PowerShell: `java -version` (should show `17.x`)
2. **Android SDK (Command-line Tools / Android Studio)**:
   - Install Android Studio (or Android CLI) and install via SDK Manager:
     - **Android SDK Platform 35** (or latest Play-required API 35+)
     - **Android SDK Build-Tools 35.0.0**
     - **Android SDK Platform-Tools**
     - **Android NDK** (only needed if compiling C++ GDExtensions; pure GDScript games like this work with standard Gradle export!)
3. **Godot 4.8 Export Templates**:
   - Open `Godot_v4.8-stable_win64.exe`
   - Top Menu -> **Editor -> Manage Export Templates -> Download and Install**
4. **Configure Godot Editor Paths**:
   - Top Menu -> **Editor -> Editor Settings -> Export -> Android**
   - Set **Java SDK Path** -> e.g. `C:\Program Files\Eclipse Adoptium\jdk-17...`
   - Set **Android SDK Path** -> e.g. `C:\Users\<YOU>\AppData\Local\Android\Sdk`

---

## Step 2: Generate Your Private Upload Keystore (Run Once, Keep Safe!)

> **NEVER commit `.keystore` or `.jks` files to GitHub!** (`.gitignore` already excludes them.)
> Back up your keystore and passwords in a secure password manager / offline drive. If lost, Google Play requires a formal key reset request.

Run in PowerShell (outside the repo, e.g., `C:\Users\ASUS\keystores\`):

```powershell
mkdir C:\Users\ASUS\keystores -Force
keytool -genkey -v -keystore C:\Users\ASUS\keystores\desibrainpuzzle-upload.jks `
  -keyalg RSA -keysize 2048 -validity 10000 -alias desibrain
```

Enter a strong keystore password and key password, plus your developer details (`CN=Dipak Pal`, `C=IN`).

---

## Step 3: Create `export_presets.cfg` From Template

1. Copy `docs/playstore/export_presets.cfg.template` to the project root as `export_presets.cfg`.
   *(Note: `export_presets.cfg` is gitignored so your keystore path/password never leaks!)*
2. Or open **Project -> Export -> Add -> Android** inside Godot 4.8 and verify these critical Play Store fields:
   - **Export Format**: `Export AAB` (Android App Bundle — REQUIRED by Google Play!)
   - **Use Gradle Build**: `Enabled` (recommended for AAB & adaptive icons)
   - **Unique Name (Package)**: `com.desibrainpuzzle.game`
   - **Name**: `Desi Brain Puzzle 3D`
   - **Version Code**: `1` *(Increment by +1 on EVERY Play Store upload: 1, 2, 3...)*
   - **Version Name**: `1.0.0`
   - **Min SDK**: `24` (Android 7.0+)
   - **Target SDK**: `35` (Android 15 — meets current Google Play target API mandate!)
   - **Architectures**: Check **`arm64-v8a`** and **`armeabi-v7a`** (64-bit is MANDATORY on Play Store!)
   - **Launcher Icons**:
     - Main Icon: `res://assets/icons/icon_192.png`
     - Adaptive Foreground: `res://assets/icons/adaptive_foreground.png`
     - Adaptive Background: `res://assets/icons/adaptive_background.png`
   - **Keystore -> Release**:
     - Path: `C:\Users\ASUS\keystores\desibrainpuzzle-upload.jks`
     - Release User: `desibrain`
     - Release Password: *(your keystore password)*
   - **Permissions**: Leave `INTERNET` and `ACCESS_NETWORK_STATE` **unchecked** for v1.0.0 (zero permissions needed -> cleaner privacy review!). Keep `VIBRATE` checked if using tactile haptics.

---

## Step 4: Export & Verify the `.aab`

1. In Godot -> **Project -> Export -> Android -> Export Project...**
2. Uncheck **Export With Debug**! (Play Store REJECTS debug builds!)
3. Save as `DesiBrainPuzzle3D-v1.0.0-release.aab`.
4. Also export a local **APK** (`Export Format = APK`) to install and test on your real Android phone (`adb install ...` or copy APK via USB) before uploading the `.aab` to Play Console!

---

## Step 5: Google Play App Signing

When creating the app in Play Console and visiting **Testing -> Internal testing -> Create new release**:
- Accept **Let Google manage and protect your app signing key** (Play App Signing).
- Upload `DesiBrainPuzzle3D-v1.0.0-release.aab` signed with your **upload keystore**.
