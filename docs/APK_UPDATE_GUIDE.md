# APK update publishing guide

## Current safety behavior
- The updater reads only `latest.json`.
- It does not access or modify `user://save_data.json`.
- The app version is read from `application/config/version` in `project.godot`.
- The Update button opens the HTTPS APK release URL. Android requires the user to approve installation; silent APK installation is not allowed for ordinary apps.

## Publish a future update
1. Keep the same Android package/application ID.
2. Keep signing the APK with the exact same release keystore and key used for the previous APK. Back up that keystore securely.
3. Increase `config/version` in `project.godot` (for example, from `1.0.0` to `1.0.1`).
4. Export a signed APK with a higher Android version code.
5. Create a GitHub Release and upload the APK with the exact asset name `DesiBrainPuzzle.apk`.
6. Update `latest.json` with the new version, the release download URL, release notes, and `force_update` set to false unless an update is genuinely mandatory.
7. Test upgrading over the previous APK on a test phone. Confirm that existing levels, stars, hints, and settings remain.

## Important
Do not uninstall the old app before installing the update. Do not change the package ID or signing key. Those changes can prevent an in-place update and may make existing local save data inaccessible to the new app.
