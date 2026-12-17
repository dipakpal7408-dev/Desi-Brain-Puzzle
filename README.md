# Desi Brain Puzzle

A free-to-build 3D Arrow Escape puzzle prototype made with Godot 4.

## Current prototype
- 3D board and 3D directional arrow pieces
- Tap/click an arrow to attempt an escape
- A ray/grid check prevents arrows from passing through other arrows
- Three handcrafted layouts that cycle as levels increase
- Basic level, move counter and completion UI
- No paid assets or external datasets

## Requirements
- Godot 4.3 or newer
- Android export templates matching your installed Godot version
- Android SDK / JDK configured in Editor Settings for Android export

## Run on desktop
1. Install Godot 4.3+.
2. Open `project.godot` in Godot Project Manager.
3. Press F6/F5 to run the main scene.

## Android build (AAB)
1. In Godot, install matching export templates: Editor > Manage Export Templates.
2. Install Android Studio and its SDK components (platform-tools, build-tools, command-line tools).
3. In Godot Editor Settings > Export > Android, set the Android SDK path and Java SDK path.
4. Project > Export > Add Android preset.
5. Set package name to `com.desibrainpuzzle.game` (change before first Play Store release if desired).
6. Configure app name, version code, version name, icon and orientation.
7. Create a release keystore and keep it private and backed up. Never commit it to GitHub.
8. Enable AAB export in the Android preset and export a signed `.aab`.

## Play Store checklist
- Create a Google Play Console developer account (Google's registration fee applies; this is not part of the ₹0 development budget).
- Prepare app icon, feature graphic, phone screenshots and store listing.
- Complete Data safety, content rating, target audience and ads declarations accurately.
- If ads are added, integrate the official Google Mobile Ads SDK through a compatible Godot Android plugin and use test ads during development.
- Add a privacy policy if required by the data collected / SDKs used.
- Test on real Android devices and use Play Console internal testing before production.
- New personal developer accounts may have additional closed-testing requirements; check the current Play Console dashboard.

## Important prototype notes
This is a playable starter, not a finished commercial release. Before publishing, add more tested levels, sound, settings, pause/restart, accessibility, analytics only if needed, proper Android back-button handling, performance testing and a complete ads/privacy implementation. Do not promise earnings or copy another game's branding/assets.