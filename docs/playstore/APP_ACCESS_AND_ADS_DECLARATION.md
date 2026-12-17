# App Access, Ads & Special Declarations Guide

Complete every remaining card inside **Play Console -> Policy -> App content** so no checklist item stays incomplete:

| Section in Play Console | Exact Answer for v1.0.0 | Notes |
| :--- | :--- | :--- |
| **App access** | **All functionality in my app is available without any access restrictions** | There is no login screen, paywall, or locked demo mode. Reviewers can tap `PLAY LEVEL 1` immediately. |
| **Ads** | **No, my app does not contain ads** | Accurate for v1.0.0. If you integrate AdMob later, flip this to **Yes** before uploading the update. |
| **News apps** | **No** | It is a puzzle game, not a news publisher. |
| **COVID-19 contact tracing / status apps** | **My app is not a publicly available COVID-19 contact tracing or status app** | Standard declaration. |
| **Data safety** | **No user data collected or shared** | See `DATA_SAFETY_GUIDE.md`. |
| **Government apps** | **No** | Independent developer release. |
| **Financial features** | **My app doesn't provide any financial features** | No banking, crypto, loans, or real-money transactions. |
| **Health** | **My app does not have any health features** | Puzzle game only. |
| **Advertising ID** | **No** *(Does your app use advertising ID? -> No)* | Enabled automatically when no Ad SDK is present. Note: In Godot Android export, keep `Access Network State` / `Internet` unchecked in `export_presets.cfg` if you don't need them! |
