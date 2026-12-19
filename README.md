# An Evening Above Paris

A VR experience for Meta Quest, made in Godot 4.7: a lift ride up the Eiffel Tower at sunset, ending with a toast over Paris.

## Try it on a Quest
Download `EveningAboveParis.apk` from [Releases](https://github.com/Neferchipss/classic-lounge/releases/latest) and sideload it (developer mode on): `adb install -r EveningAboveParis.apk`, or drag it into SideQuest. It shows up under Unknown Sources. Test build, signed with a test key: not for the Meta store.

## Open it
1. Install **Godot 4.7 stable** (standard build, not .NET).
2. Clone this repo and open `godot/project.godot` in Godot.
3. The first open imports every asset. It takes a few minutes; let it finish.
4. Press F5 to play on the desktop.

| Desktop key | Does |
|---|---|
| Click / Esc | capture / free the mouse |
| Mouse, WASD | look, walk |
| Hold E | hands do what the scene asks (press, take, raise, clink) |
| N | skip this beat |
| R | restart for the next guest |

## Where things are
- `godot/scenes/` scenes, `godot/scripts/` game code (`director.gd` runs the story, `lift.gd` the lift, `relief.gd` the city seen from the ride).
- `godot/shaders/` shaders, `godot/data/` timing and path data (`timeline.json`, `lift_path.json`, `ride_feel.json`).
- `godot/assets/world/views/` and `cloud_outer/` hold the pre-made city pictures and dots. They are made by tools that are not in this repo.
- `godot/tools/` test scenes for stills and timing.
- `NOTES.md` is the full working log: what was tried, what was decided and why. Some paths in it point to folders that are not in this repo.

## Building for the Quest
The export preset **Quest** needs, in your own Godot setup:
- Android build template for 4.7 (Project > Install Android Build Template),
- the **Godot OpenXR Vendors** add-on in `godot/addons/` (not in this repo),
- Android SDK and JDK 17 set in Editor Settings > Export > Android.

Keep foveation off: it breaks the ride picture on the Quest (see NOTES.md).

## Credits and licences
- Ground photo: IGN BD ORTHO, Licence Ouverte 2.0. Credit IGN.
- Glasses: based on "IKEA STORSINT - Martini Glass" (https://sketchfab.com/3d-models/ikea-storsint-martini-glass-c8b4d7a3bc164e129513c8e2b97e3567) by Ceragir (https://sketchfab.com/ceragir), CC-BY-4.0. Changed: cherry removed, new drink, 15 % larger.
- Hands: Epic MetaHuman body mesh and skin, under Epic's MetaHuman licence.
