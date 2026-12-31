# Bolt Town

A family-friendly retro garage and quarter-mile drag racing browser game.

## Versions
- **Godot:** 4.8-stable (GDScript, GL Compatibility renderer, single-threaded Web export)
- **GUT:** 9.7.1

## Running Tests
```bash
./tools/run_tests.sh
# Or a single test file:
./tools/run_tests.sh res://tests/unit/test_smoke.gd
```

## Exporting & Serving the Web Build
```bash
godot --headless --path . --export-release Web web-export/index.html
./tools/serve_web.sh
# Open http://localhost:8060
```

## Blender Assets
Place exported glTF 2.0 car models in `assets/cars/<car_id>/<car_id>.glb` (for example `assets/cars/pippin_pup/pippin_pup.glb`). See `docs/asset-naming.md` for the mesh and bolt-point naming convention.
