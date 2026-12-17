# Google Play Console — Data Safety Guide

Follow these exact answers in **Play Console -> Policy -> App content -> Data safety** for **Desi Brain Puzzle 3D v1.0.0** (offline, no ads, no analytics).

> **CRITICAL POLICY RULE:** Your Data Safety form MUST match the actual APK/AAB SDKs and code in your release! Because v1.0.0 has zero network/analytics/ad SDKs, answering "No" below is 100% accurate and passes automated Google Play static checks.

---

## 1. Exact Answers for v1.0.0 (Offline, Ad-Free Build)

1. **Overview / Data collection & security**
   - *Does your app collect or share any of the required user data types?*
     - Select: **`No`**
   - *Is all of the user data collected by your app encrypted in transit?*
     - (Skipped automatically when "No" is selected; if prompted for future forms, N/A since zero network transmission occurs.)
   - *Do you provide a way for users to request that their data is deleted?*
     - (Not applicable when zero data is collected; additionally, users can delete local save data via **Settings -> Reset Progress**.)

2. **Privacy Policy Link**
   - **URL**: `https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/privacy-policy.html`
   - Make sure GitHub Pages (`/docs`) is enabled BEFORE submitting for review so Google's crawler receives HTTP `200 OK`!

---

## 2. Appendix: If You Add Google AdMob in a Future Update (v1.1+)

If you later integrate the Google Mobile Ads SDK (`AdMob`), **DO NOT** keep Data Safety set to "No" — Google Play will reject the update! Instead, update Data Safety before submitting v1.1:
- **Does your app collect or share any of the required user data types?** -> **`Yes`**
- Declare the data types collected by the Google Mobile Ads SDK:
  - **Location -> Approximate location**: Collected & Shared (Advertising/Marketing, Analytics, Fraud prevention)
  - **App activity -> App interactions**: Collected & Shared (Analytics, Advertising)
  - **App info and performance -> Crash logs / Diagnostics**: Collected (Analytics, Functionality)
  - **Device or other IDs -> Advertising ID**: Collected & Shared (Advertising/Marketing)
- Declare **Encrypted in transit = Yes** (AdMob uses HTTPS/TLS).
- Declare **Ads = Yes** under *App content -> Ads*.
- Update `docs/privacy-policy.html` to include Google AdMob's privacy disclosures (`https://policies.google.com/technologies/ads`).
