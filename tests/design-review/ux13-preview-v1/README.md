# Isolated U-X13 model review scene, revision 1

This is the source harness only. Obtain the exact approved model revision 2 from the owner-only [Design Review portal](https://radical-origins-design-review.basicchess8.chatgpt.site). The model itself stays private. Copy the scripts into a separate directory (outside the production Godot project), place the private asset as `ux13-v2.glb`, and verify its SHA-256:

`093d55b1e37ec042f0cb421cc2312b4540b004ca588cf7b01868150120025c79`

Godot 4.8 compatibility renderer. Import using `godot --headless --editor --path . --import`. Run `godot --headless --path . -- --test` to exercise the seven asserted checks. Windows format PCK export: `godot --headless --path . --export-pack "Preview Pack" UX13Preview.pck` (see preset). Run the pack on Linux Godot with `godot --headless --main-pack UX13Preview.pck -- --test`.

WASD moves the capsule, hold right mouse and move to orbit, Z/X zoom, L changes lighting, R resets, Esc quits. This is only an isolated visual inspection of the approved static mesh, not an animated player replacement. No live network connection, saves, credentials or production asset changes. Source, model and exact Windows package are available on the private portal. New in-game review pending.
