# Bolt Town – Blender glTF Asset Naming Convention

Drop exported glTF 2.0 binary files into:
`assets/cars/<car_id>/<car_id>.glb`
(for example `assets/cars/pippin_pup/pippin_pup.glb` and `assets/cars/comet_coupe/comet_coupe.glb`).

## Scene Setup & Scale
- Units: **Metres**, **+Y up** (Blender glTF export default).
- Facing: Car faces **-Z** in Godot (+Y forward in Blender when using default glTF +Y up export).
- Origin: On the ground (`Y = 0`) midway between the wheels.
- Apply transforms (`Ctrl+A -> All Transforms`) before export.
- Export with **Empties** included.

## Object Names
Use lowercase letters, digits, and underscores only (no spaces). Avoid Blender duplicate suffixes (`.001`, `_001`) — they trigger a warning on load.

- **Root object:** `car_<car_id>` (e.g. `car_pippin_pup`, `car_comet_coupe`)
- **Part meshes:** `part_<slot>`
  - Removable slots: `part_carburettor`, `part_intake_manifold`, `part_tyre_fl`, `part_tyre_fr`, `part_tyre_rl`, `part_tyre_rr`
  - Fixed slots: `part_body`, `part_engine_block`, `part_heads`, `part_ignition_wires`, `part_headers`, `part_clutch`, `part_gearbox`, `part_differential`, `part_rear_suspension`, `part_bumpers`
- **Bolt points (Empties):** `bolt_<slot>_<nn>` (two-digit index, starting at `01`)
  - `bolt_carburettor_01` .. `bolt_carburettor_04` (4 bolts)
  - `bolt_intake_manifold_01` .. `bolt_intake_manifold_06` (6 bolts)
  - `bolt_tyre_fl_01` .. `bolt_tyre_fl_04` (4 bolts per wheel, same for `fr`, `rl`, `rr`)
  - Local **+Z** points out of the bolt head so the wrench aligns cleanly.
- **Connections (Empties):** `conn_<slot>_<connection_id>`
  - `conn_carburettor_fuel_hose`
  - `conn_carburettor_throttle_linkage`
- **Camera & jack markers (Empties):**
  - `cam_driver` (driver's eye position, looking along `-Z`)
  - `jack_front`, `jack_rear`

## Materials
- Keep materials simple flat or cartoon colours.
- Name the body paint material `body_paint` so rival cars can be recoloured automatically.

## Blender Export Checklist
1. Check every part, bolt empty, connection empty, and `cam_driver` name matches this doc.
2. Check no object ends with `.001`.
3. `Ctrl+A -> All Transforms`.
4. `File -> Export -> glTF 2.0 (.glb)`:
   - Format: **glTF Binary (.glb)**
   - Include: **Punctual Lights OFF**, **Empties ON**, **Custom Properties ON**
   - Transform: **+Y Up ON**
5. Save to `assets/cars/<car_id>/<car_id>.glb`.
