# Google Play Closed Testing & Zero-Issue Launch Checklist

Google Play requires **new personal developer accounts** (created after Nov 2023) to complete a **Closed Test with at least 12 testers opted-in continuously for 14 days** before unlocking Production access. Follow this exact launch sequence:

---

## Phase 1: Pre-Submission Checks
- [ ] Enable **GitHub Pages** on `/docs` so `https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/privacy-policy.html` loads cleanly (`200 OK`).
- [ ] Test **200 levels**, hearts retry flow, & UI on a **real Android phone** (check portrait layout, touch raycast accuracy, camera orbit, Undo/Hint, audio toggles, Android back button).
- [ ] Export **Release `.aab`** (`Export With Debug = OFF`, `arm64-v8a` enabled, `targetSdk = 36`, `playstore` feature flag, signed with persistent upload keystore).
- [ ] Upload **6 Phone Screenshots** (`1080x1920`), **4 Tablet Screenshots** (`1920x1200`), **`512x512` Icon**, **`1024x500` Feature Graphic**, and optional YouTube Promo Video URL.

## Phase 2: Play Console App Setup
- [ ] Create app in Play Console: `Desi Brain Puzzle 3D`, Game, Free.
- [ ] Fill **App content**:
  - Privacy Policy URL
  - App Access (No restrictions)
  - Ads (No ads in v1.0.0)
  - Content Rating (IARC -> `3+` / `Everyone`)
  - Target Audience (`13-15`, `16-17`, `18+` recommended)
  - Data Safety (`No` data collected/shared)
  - Financial / Health / Government / News declarations
- [ ] Fill **Main Store Listing** (`PLAY_STORE_LISTING.md`), upload `assets/icons/app_icon_512.png`, `docs/playstore/assets/feature_graphic_1024x500.png`, and screenshots.

## Phase 3: Internal Testing -> Closed Testing (14 Days)
1. Upload your `.aab` to **Internal testing** first to verify Play Console accepts the bundle and **Pre-launch report** finds zero crashes on real Google test devices!
2. Promote that same release to **Closed testing**:
   - Create an email list of **15–20 reliable Android testers** (to stay safely above the 12-tester minimum if a couple opt out!).
   - Share the opt-in link and ensure **12+ testers opt in and actually open/test the app across 14 consecutive days**.
   - Collect feedback, bump `version/code` (`2`, `3`...) if you push polish fixes during testing.
3. After Day 14, click **Apply for Production**, answer the brief closed-testing feedback questions honestly (what feedback testers gave, what you verified/fixed), and submit for Production review!

## Common Rejection Reasons Avoided in This Project
1. **Broken Privacy Policy URL** -> Fixed via `docs/privacy-policy.html` on GitHub Pages.
2. **Data Safety vs SDK mismatch** -> Zero network/ad SDKs in v1.0.0; documented AdMob update rules for v1.1+.
3. **Missing 64-bit (`arm64-v8a`) or Debug-signed AAB** -> Configured in `export_presets.cfg.template` and `ANDROID_SIGNING_AND_BUILD_GUIDE.md`.
4. **Android Back Button freezes or quits abruptly** -> Handled cleanly across every screen & modal via `NOTIFICATION_WM_GO_BACK_REQUEST`.
5. **Broken/unsolvable levels** -> All 200 levels verified by automated solver tests (`tests/run_tests.gd`).
