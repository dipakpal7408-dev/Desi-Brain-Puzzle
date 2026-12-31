# Google Play Data Safety Form Guide — Desi Brain Puzzle 3D (`v1.0.0`)

Use these exact answers under **Play Console -> Policy and programs -> App content -> Data safety**.

> **Important Consistency Rule:** Google Play's automated scanner inspects every permission and embedded library inside your `.aab`. Notice that v1.0.0 declares `INTERNET` & `ACCESS_NETWORK_STATE` solely for an **anonymous read-only GET request** to static `latest.json` (which sends **zero** user/device fields and stores zero logs). Because zero user data is collected, transmitted off-device as personal/device metrics, or shared with third parties, answer **"No"** to collection and sharing!

---

## Step-by-Step Answers in Play Console (`v1.0.0`)

1. **Overview — Does your app collect or share any of the required user data types?**
   - Answer: **`No`**
   - *(Reason: No login, no analytics SDK, no ad SDK, no crash telemetry SDK, no server upload. All level progress and settings remain locally inside the device's `user://save_data.json`. The optional update check performs a read-only GET of `latest.json` without sending device/user data.)*

2. **Is all of the user data collected by your app encrypted in transit?** *(Only shown if you expand technical details)*
   - All optional version-check requests (`latest.json`) and Privacy Policy / Play Store links use **HTTPS**.

3. **Do you provide a way for users to request that their data is deleted?**
   - N/A when `No data collected` is selected. Users can also reset all local progress anytime inside the game (**Settings → Reset Progress**) or uninstall the app.

4. **Data types checklist:**
   - Location, Personal info, Financial info, Health & fitness, Messages, Photos/videos, Audio files, Files/docs, Calendar, Contacts, App activity, Web browsing, App info & performance, Device or other IDs -> **All unchecked (`No`)**.

---

## Future Warning (When You Release v1.1+ With Ads or Analytics)
If you add **Google AdMob** or **Firebase Analytics** in a future update:
1. Switch **"Does your app collect or share user data?"** to **`Yes`** BEFORE submitting that update.
2. Declare **Device or other IDs**, **Approximate location**, and **App interactions** as collected/shared by the ad SDK.
3. Update `docs/privacy-policy.html` first so the hosted policy matches your bundle.
