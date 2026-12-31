# Desi Brain Puzzle 3D

[![CI](https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/actions/workflows/ci.yml/badge.svg)](https://github.com/dipakpal7408-dev/Desi-Brain-Puzzle/actions/workflows/ci.yml)
[![Godot 4](https://img.shields.io/badge/Godot-4.3%2B-478cbf?logo=godotengine&logoColor=white)](https://godotengine.org/)
[![Levels](https://img.shields.io/badge/Levels-200%20Verified-ffb703)](scripts/levels/level_data.gd)
[![License: MIT](https://img.shields.io/badge/License-MIT-3ce68a.svg)](LICENSE)

**Desi Brain Puzzle 3D** is a Play-Store-ready 3D arrow-escape logic game built with **Godot 4** (`GL Compatibility` for universal Android & desktop performance). Navigate **200 mathematically verified 3D puzzles across 10 cultural worlds** (including 100 Master/Expert `8x8` & `9x9` levels!) with original Desi-fusion music, heart-based survival & retry flow, glassmorphic mobile UI, and complete Google Play publishing documentation.

---

## Highlights

- **200 Verified 3D Levels (`10 Worlds x 20 Arenas`)**:
  1. **Jaipur Courtyard** *(Levels 1–20)* — Warm terracotta & brass, introduces **Stone Pillars** at Level 8
  2. **Varanasi Twilight** *(Levels 21–40)* — Indigo night & diya gold, introduces **Golden Key & Sealed Lock Arrows** at Level 21
  3. **Kerala Backwaters** *(Levels 41–60)* — Emerald jade & monsoon teal, introduces **Frost/Ice Arrows** at Level 41
  4. **Himalayan Zenith** *(Levels 61–80)* — Glacier cyan & aurora, `6x6` & `7x7` deep-chain puzzles
  5. **Cyber Rangoli** *(Levels 81–100)* — Midnight obsidian & neon, culminating in **Level 100: Chanakya Finale**
  6–10. **Master & Grandmaster Worlds (`Levels 101–200`)** — **Konark Sun Vault**, **Ajanta Obsidian**, **Thar Mirage**, **Kailash Storm**, and **Aryabhata Singularity** (`8x8` & `9x9` dense arenas up to 53 arrows!)
  - Every 10th level (`10, 20, ..., 200`) is a **5-Heart Boss Arena**, and **every level has Heart protection** (losing all hearts prompts instant **Retry** on that same level!).
- **Tactile 3D Engine**:
  - Sculpted multi-part 3D arrows with glowing directional inlays, floating key halos, shattering padlock cages, and translucent ice shells
  - Rotating Desi mandala backdrop, ambient fireflies, and `CPUParticles3D` escape bursts
  - Smooth touch/mouse **3D Orbit & Pinch-Zoom Camera** + **3D Hint Laser Beam** + full-state **Undo**
- **Original Desi-Fusion Music & SFX**:
  - 4 seamless looping synth soundtracks (*Raag Bhupali Heritage*, *Raag Yaman Twilight*, *Cyber Rangoli*, *Aryabhata Grandmaster*) + 10 dynamic SFX (`arrow_escape` pitch-scales with combo streaks!)
- **Pro Modern Mobile UI**:
  - Live 3D rotating showcase Home Screen, game-photo loading screen with quick Privacy Policy link, tabbed 200-Level Selector, frosted-glass HUD, live 3-Star precision & Hearts protection, animated Level Complete & Retry modals, 13 Trophies, Settings & Android Back-Button support
- **Play Store Ready (`docs/playstore/`)**:
  - Target API Level 36 (`Android 16`) signed `.aab` CI workflow (`.github/workflows/build-playstore-aab.yml`), Play-Store-safe in-app update prompt (`https://play.google.com/store/apps/details?id=com.desibrainpuzzle.game`), Privacy Policy, Terms of Service, Store Listing copy, Data Safety & Content Rating guides, `512x512` 3D App Icon, and `1024x500` Feature Graphic

---

## Project Structure

```text
├── assets/
│   ├── audio/music/            # 3 seamless Desi-fusion WAV loops
│   ├── audio/sfx/              # 10 tactile WAV sound effects
│   └── icons/                  # Play Store 512x512, 192x192 & adaptive icons
├── docs/
│   ├── index.html              # GitHub Pages landing page
│   ├── privacy-policy.html     # Live-hostable Privacy Policy URL
│   └── playstore/              # All Play Console docs, checklist & feature graphic
├── scenes/main.tscn            # Entry 3D scene
├── scripts/
│   ├── main.gd                 # Top-level coordinator & Android back-button handler
│   ├── core/                   # SaveManager (JSON) & AudioManager (crossfade + SFX pool)
│   ├── game/                   # ArrowPiece, StonePillar, ThemePalette, BoardScene3D
│   ├── levels/level_data.gd    # 200 solver-verified levels
│   └── ui/                     # UIStyles & MainUI (Home, 200 Levels, HUD, Modals)
├── tests/run_tests.gd          # Headless Godot automated test suite
└── tools/                      # Procedural level solver, audio synth & graphic renderers
```

---

## Running & Testing Locally

1. Open `project.godot` in **Godot 4.3+** (tested on **Godot 4.8**).
2. Press **F5** to play in the interactive portrait mobile window (`450x800` preview scaled from `720x1280`).
3. Run the automated headless test suite (verifies all 200 levels, hearts retry, undo, hints, star ratings, save/load, update checker):
   ```bash
   godot --headless --path . --import --quit
   godot --headless --path . --script res://tests/run_tests.gd
   ```

## Publishing to Google Play Store

Follow the complete step-by-step guides in [`docs/playstore/`](docs/playstore/):
1. [`ANDROID_SIGNING_AND_BUILD_GUIDE.md`](docs/playstore/ANDROID_SIGNING_AND_BUILD_GUIDE.md) — Export signed 64-bit Target API 36 `.aab`
2. [`PRIVACY_POLICY.md`](docs/playstore/PRIVACY_POLICY.md) — Host `docs/privacy-policy.html` on GitHub Pages
3. [`PLAY_STORE_LISTING.md`](docs/playstore/PLAY_STORE_LISTING.md) — Title, descriptions, `app_icon_512.png`, `feature_graphic_1024x500.png`
4. [`DATA_SAFETY_GUIDE.md`](docs/playstore/DATA_SAFETY_GUIDE.md) & [`CONTENT_RATING_AND_TARGET_AUDIENCE.md`](docs/playstore/CONTENT_RATING_AND_TARGET_AUDIENCE.md)
5. [`CLOSED_TESTING_AND_LAUNCH_CHECKLIST.md`](docs/playstore/CLOSED_TESTING_AND_LAUNCH_CHECKLIST.md) — 12 testers / 14-day closed test checklist

## License
MIT License — see [LICENSE](LICENSE).
