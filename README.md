# Bolt Town

A family-friendly retro garage and quarter-mile drag racing browser game built in Godot 4.

## Play Online
- **Play in Browser (GitHub Pages):** https://ivanvttv130-boop.github.io/bolt-town/

## How to Play
1. **Earn Cash:** Head to the **Repair Bay** to diagnose and fix customer misfire/idle complaints, or check the **Morning Paper** to inspect, haggle, and buy extra used cars.
2. **Order Parts:** Open the **Online Store** retro terminal to buy new carburettors, intake manifolds, and tyres. Tap **Sleep Until Morning** in Town to receive next-day deliveries.
3. **Wrench in the Garage:** Remove and fit parts bolt by bolt (carburettor before intake manifold; raise the jack for tyres). Leave **Hints ON** to glow the next bolt or hose, and **Run Dyno** to see your Horsepower, estimated 1/4-mile time, and any loose-bolt symptoms.
4. **Race the Drag Strip:** Practice with a **Solo Test Pass** or challenge the three Stock-class rivals (**Mabel Quick**, **Otto Spanner**, **Pip Dash**) to earn **Stock Cup Trophies** and rare **Twin-Choke Trophy Carbs**!

## Controls
| Action | PC (Keyboard / Mouse) | Gamepad | Phone / Tablet (Touch) |
|---|---|---|---|
| Garage Camera | Left-drag to orbit, Wheel to zoom | — | One-finger drag to orbit, Pinch to zoom |
| Loosen / Tighten Bolt | Click bolt/hose (or side panel) | — | Tap bolt/hose (or side panel) |
| Hold Gas / Rev | `Space`, `W`, or `Up Arrow` | `A` / Right Trigger | Hold **HOLD GAS** button |
| Launch / Shift Gear | `Shift` or `E` | `X` | Tap **LAUNCH** / **SHIFT** button |
| Switch Camera (Chase / Driver) | `C` | `Y` | Tap **Cam** button |

## Tech & Versions
- **Godot:** 4.8-stable (GDScript, GL Compatibility renderer, single-threaded Web export — no COOP/COEP headers required)
- **Testing:** GUT 9.7.1

## Running Tests & Exporting Locally
```bash
./tools/run_tests.sh
./tools/check_names.sh
godot --headless --path . --export-release Web web-export/index.html
./tools/serve_web.sh
```

## Custom Blender Models
Drop exported glTF 2.0 binary cars into `assets/cars/<car_id>/<car_id>.glb` following `docs/asset-naming.md`. Until custom models are added, chunky cartoon 3D placeholders are generated automatically.

## Credits
Designed and built for Ivan and family. Original fictional cars, rivals, and mechanics only.
