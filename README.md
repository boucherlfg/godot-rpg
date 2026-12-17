# Retespege

A Godot 4.5.1 survival / village sandbox. Deployed to GitHub Pages by `.github/workflows` on every push to `main`.

## Tests

Headless scripts in `tests/` (recipes, player chests, explore mode, and a fast-forwarded world run that catches script errors):

    GODOT=/path/to/godot tests/run.sh

Each `tests/test_*.gd` extends `tests/test_base.gd`: override `run()` and call `check(condition, label)`.
