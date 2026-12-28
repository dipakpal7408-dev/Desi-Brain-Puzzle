# APK Update & Direct In-App Update Guide

## How Direct In-App Updates Work
1. On launch (or whenever the player taps **🔄 Update** on the Home screen or **⬇ Check for Updates** in Settings), `UpdateChecker` fetches:
   - Primary: `https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/latest.json`
   - Fallback: `https://raw.githubusercontent.com/dipakpal7408-dev/Desi-Brain-Puzzle/main/latest.json`
2. If `latest.json`'s `"version"` is newer than `application/config/version` in `project.godot`:
   - The Home screen Update pill turns bright green (`⬇ UPDATE vX.X.X!`), AND
   - A frosted-glass **New Update Available** modal opens with release notes and a **⬇ Download & Update** button.
3. Tapping **Download & Update** opens `https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/releases/latest/download/DesiBrainPuzzle.apk`.
4. Android downloads `DesiBrainPuzzle.apk` and prompts to **Update** over the installed app — keeping all saved progress (`user://save_data.json`: unlocked levels, stars, hints, trophies) intact!

## Persistent APK Signing (Important!)
- Starting with **v1.1.0**, GitHub Actions signs every Android APK (`pages-web.yml`) using a single persistent keystore stored in GitHub Repository Secrets (`ANDROID_KEYSTORE_P12_B64`, `ANDROID_KEYSTORE_PASS`, `ANDROID_KEYSTORE_ALIAS`) with `INTERNET` & `ACCESS_NETWORK_STATE` enabled.
- Because the package ID (`com.desibrainpuzzle.game`) and signing certificate remain identical across all versions from v1.1.0 onward, Android lets users update directly over the old version without uninstalling.
- **Note for anyone who installed an older pre-v1.1.0 test APK:** Older test builds lacked `INTERNET` permission and used a one-time ephemeral debug certificate, so they must install `v1.1.0` once manually (removing the pre-v1.1.0 test APK if Android asks). Every future release (`v1.2.0+`) updates directly from inside the app!

## How to Release a New Update (`v1.2.0`, etc.)
1. Update `config/version="1.2.0"` in `project.godot`.
2. Update `latest.json` (`"version": "1.2.0"`, increment `"version_code": 3`, and set `"notes"`).
3. Push/merge to `main`: `.github/workflows/pages-web.yml` automatically:
   - Exports the persistently-signed `DesiBrainPuzzle.apk`
   - Publishes GitHub Release `v1.2.0` (`--latest`) with `DesiBrainPuzzle.apk` attached
   - Deploys `latest.json`, `DesiBrainPuzzle3D.apk`, and the Web build to GitHub Pages!
