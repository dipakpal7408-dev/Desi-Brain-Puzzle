# App Access, Ads & Permissions Declaration (`v1.0.0`)

Use these exact selections in **Google Play Console -> App content**.

---

## 1. App Access
- **Question:** Are parts of your app restricted (login credentials, membership, location locks)?
- **Selection:** **`All functionality in my app is available without any access restrictions`**
- *Note:* All 200 levels unlock naturally through free offline progression; zero accounts, logins, paywalls, or geo-locks exist.

---

## 2. Ads Declaration
- **Question:** Does your app contain ads?
- **Selection:** **`No, my app does not contain ads`**
- *Critical Warning:* `v1.0.0` contains zero ad SDKs (`com.google.android.gms.ads` is absent), so **"No"** is strictly accurate. **Do NOT leave this as "No" if you add AdMob or Unity Ads in a later version** — flip it to `Yes` before uploading any ad-enabled `.aab`.

---

## 3. Android Permissions Manifest Summary (`com.desibrainpuzzle.game`)
Only three standard, low-risk permissions are declared:
- `android.permission.INTERNET` — Optional read-only HTTP GET of static `https://dipakpal7408-dev.github.io/Desi-Brain-Puzzle/latest.json` to alert players when a newer release exists on Google Play, plus opening the hosted Privacy Policy link when tapped.
- `android.permission.ACCESS_NETWORK_STATE` — Checks network availability before attempting the optional manifest fetch so offline players see zero errors.
- `android.permission.VIBRATE` — Optional haptic feedback on arrow taps and clears (toggleable in Settings).

Zero sensitive permissions (`CAMERA`, `RECORD_AUDIO`, `ACCESS_FINE_LOCATION`, `READ_CONTACTS`, `READ_EXTERNAL_STORAGE`, `REQUEST_INSTALL_PACKAGES`) are requested or included.
