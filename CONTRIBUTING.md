# Contributing to Desi Brain Puzzle 3D

Thank you for helping improve **Desi Brain Puzzle 3D**!

## Development Workflow
1. Fork the repository and create a feature branch from `main` (e.g. `feat/new-world-theme` or `fix/camera-zoom`).
2. Keep GDScript compatible with Godot 4.3+ (`GL Compatibility` renderer).
3. If modifying level generation in `tools/generate_levels.py`, re-run it so `scripts/levels/level_data.gd` stays mathematically verified.
4. Run the automated headless test suite before opening a Pull Request:
   ```bash
   godot --headless --path . --import --quit
   godot --headless --path . --script res://tests/run_tests.gd
   ```
5. Open a Pull Request describing what changed and test results observed.

## Code Style
- Use tabs for indentation in `.gd` files (Godot convention).
- Add explicit types (`int`, `String`, `Vector2i`, `Dictionary`) where helpful.
- Never commit `.keystore`, `.jks`, or `export_presets.cfg` files containing signing secrets.
