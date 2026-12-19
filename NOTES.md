# An Evening Above Paris: VR prototype

**Play:** double-click `PLAY PROTOTYPE.bat`. **Edit:** open `godot/project.godot` in Godot 4.7.

| Desktop key | Does |
|---|---|
| Click / Esc | capture / free the mouse |
| Mouse, WASD | look, walk |
| Hold E | hands do what the scene is asking (press, take, raise, clink) |
| N | host: skip this beat |
| R | host: restart for the next guest |

## 19 Dec (afternoon): live page = headset app of 19 Dec. Published (0e72ce6)
- `python scripts/export_web.py`, then `web_new/` copied into `publish_classic-lounge/`, pushed. `web/` = same as live again; the 17 Dec copy is in `web.prev/`.
- Fixed on the way: the web export presets left out `data/*.bin`, so `life_paths.bin` and `sparkle.bin` were missing (731 `p_offset` errors, no city life). `include_filter` now has `data/*.bin` in all three web presets (old file: `backup/export_presets_before_19dec_web.cfg`). `headset.pck` went from 71 to 83 MB (limit 99).
- Checked: `browser_visitor.mjs` plays the whole ride with no errors (stills in `renders/web_19dec/visit/`); the live address loads with no errors.

## 19 Dec: sharp far city at the top of the ride (headset)
Asked for: the city in the distance merged into blurry pixels during the ride. Cause: the ride pictures are baked from the dots, which hold the four 4K pictures at half size, so past ~500 m the far city was mush and La Defense a smudge (the 18 Dec afternoon sharpening could not bring back detail that was not there).
- **Fix:** `scripts/top_detail.py` (made for the top view on 18 Dec) now also runs on ride pictures 8 and 9 (94 and 107 m): every pixel of the upscaled 4K far strip is put at its place in the world and laid on the bake (detail from the photo, colours from the bake). Ride-only changes in that script (`SPOT != 'top'`): sky pixels left at the lent tower distance are dropped (pale outlines round La Defense), the bake's sky is not used as the towers' colour, and the sharpening cannot go past its neighbours (no halos). Run: `HAZE=1.3 SPOT=rideK EYE="x y z" SIZE=2048 python scripts/top_detail.py renders/ride_detail_19dec` (EYE from `renders/ride_detail/eyes.txt`), then `bake_views.tscn -- --out=DIR --only=rideK --faces=renders/ride_detail_19dec/pack` (folder `pack/rideK/face_F.png`; the other eight keep the 18 Dec sharpened faces).
- **Only the top two pictures.** From 82 m down the photos (taken from 116 m) see things the lift does not, so La Defense came out as a ghost over the roofs and near trees were smeared. Tried and left out: ride 0-7.
- **Headset (Quest 3S, filmed, headset on the table looking at the river):** 72 pictures a second, lowest 72, graphics 11.0 ms (before 10.9), size 1.00. Films: `tests_quest/out_19dec/before/1.mp4`, `after/1.mp4`; comparison `tests_quest/out_19dec/cmp34.png`.
- **Live projection, tried and off:** `relief.gdshader` can look the far city up in the 4K pictures live (`--band`, debug `--band_debug=1|2`). It doubled edges because the dots do not line up with the 4K pictures to the pixel. Its files are in `source/far_band_live/` (move `far_band/` back to `godot/assets/world/` and `far_band_depth.bin` to `godot/data/` to try it; made by `scripts/far_band.py`).
- Old files: `backup/before_far_detail_19dec/`.

## 18 Dec: menu, one eye height, real arms, solid city in the ride (headset)
PC checks done (pictures, whole evening, menu test); NOT yet measured or seen on a headset. Copies of the old files: `backup/before_menu_arms`, `backup/before_relief`.
- **Menu** (`scripts/xr_menu.gd`): Start and Exit over Paris from the air. After the goodbye: 3 s, black, menu again. Test switch `--auto` skips it. Test: `tools/menu_test.tscn -- --headset` (a seated and a tall guest, menu to menu).
- **Eye height**: always 1.66 m above the ground, whatever the real height (`rig.gd` `EYE`, `_lift_eyes`). Set anew behind every black moment, never during the ride. The log prints `[eyes]`.
- **Arms** (`scripts/arm.gd`, `shaders/sleeve.gdshader`): the guest has a dark jacket with a white cuff back to their own shoulder; the woman a satin sleeve, standing left and half a step behind (`toast.gd` `HER_SHOULDER`). There is no body: turning far to the left shows where her sleeve ends. Pictures: `tools/arm_look.tscn -- --headset --out=DIR`.
- **City in the ride** (`scripts/relief.gd`, `shaders/relief.gdshader`): no dots any more. One net is bent to measured distances and covered with the two nearest of ten 360 pictures. Rebuild after a change of the city: `bake_views -- --out=DIR --only=ride`, `python scripts/ride_depth.py`, `python scripts/views_list.py`. `--plaindots` shows the old dots. Compare with `tools/gap_look.tscn`.

### 18 Dec, 03:00: first headset check (Quest 3S, cable in)
- Ride filmed from the headset's screen, looking ahead: picture right, city solid while moving, 72 pictures a second, graphics 10.1 ms of 13.9, size 1.00. One dip to 62 near the end, around when the headset was turned. Film: `tests_quest/out_18dec/film/1.mp4`.
- ~~Looking sideways and behind: the city ends in a straight edge~~ **Not a product fault.** It came from the fake head itself. The city surface hid the slices out of view before the fake head turned the view, so the wrong slices were hidden. Fixed in `relief.gd` (`process_priority = 200`). Worn on a real head this never happened.
- **Fake head** (`scripts/fake_look.gd`, switches `--auto --look`): headset on the table, the view looks around by itself. `bash tests_quest/show_live.sh` with `Headset live view.bat` open. Steer it with "yaw pitch" in degrees in the app's `files/look.txt`. Not for wearing.

### 18 Dec, night: city life, moving water, clouds, glass, placed sounds
Asked for: the city looked too still. All of it is off with `--nolife`. Measured with city life on: 71–72 pictures a second, filmed on the headset.
- **City life** (`scripts/life.gd`, `shaders/life*.gdshader`): 355 cars with head and tail lamps on the real roads (IGN BD TOPO), 151 people walking near the tower, 3769 windows lighting up one by one as the lift climbs, 3 lit tour boats with wakes and flags on the Seine, a flock of birds and two swifts past the window at sundown, the Trocadéro fountain jets, the other lift going down the west leg, and the tower sparkle from the toast on.
  - Places come from `scripts/life_data.py`, which writes `data/life.json` and `data/life_paths.bin`.
  - Sparkle lamps come from `scripts/sparkle_points.py`, which writes `data/sparkle.bin`.
  - The parked west cabin was cut out of `assets/world/ride_tower.scn` (`tools/strip_parked_cabin.gd`; old file in `backup/before_city_life/`). Its moving copy is `assets/world/life/west_cabin.glb`.
- **Hidden behind the city.** During the ride the city surface hides them. At the last stop the far world is a photo, so each thing is tested against that photo's depth map (`life_seen` in `shaders/life.gdshaderinc`). Boats use `life_seen_px`: a pixel is hidden only where the photo shows something above the river (bridge deck, quay) nearer than the boat, because the depth map is too coarse along the quays for a plain nearer/further test.
- **People** stand on the real ground near the square: their height comes from the feet of the square's trees and lamps (within 7 cm). Most of them walk near the tower, where they can be seen.
- **Water**: the Seine in the ride surface (`relief.gdshader`) and in the last-stop photo (`sky.gdshader`) ripples, stretched along the line of sight like real reflections.
- **Clouds**: a soft layer that takes its colours from the sunset behind it (`sky.gdshader` `add_clouds`). It fades in once the lift moves, because the photos of the square and the air have no sky mask.
- **Glass**: the cabin windows now mirror the lit cabin, placed where its walls and lamps really are (`shaders/cabin_glass_window.gdshader`, `probe_box` in `surface.gdshaderinc`). The drinking glasses use the same correction.
- **Trees**: stronger sway with gusts crossing the square, and the leaves flutter (`centre_tree.gdshaderinc`).
- **Sound**: the door, cheers, burst and footsteps now play from where they happen. The beds stay with the head, because music and ambience are mixed together. What the sound team would need: `audio_team/request_spatial_18dec.md`.
- **Tests**: `python tests_quest/views.py OUT [--nolife]` films a whole evening and turns the fake head to the same 10 directions every time, then cuts stills. Comparisons are in `tests_quest/compare/` (`v6_before` / `v6_after` are the final pair, filmed back to back because the headset's compass drifts while it lies still).
- **Client film 18 Dec**: `client_update/an_evening_above_paris_full_18dec.mp4` (+ `_small`), PC render with city life, 1080p60, the app's own sound (`--bot=film`, override.cfg at 1920x1080, as on 16 Dec). The headset can't hand its sound to the PC (scrcpy: playback silent, output fails), so a film from the headset is `tests_quest/walkthrough.py OUT` (full-size picture, calm look-around) then `scripts/walk_mix.py OUT PC.avi PC_LOG OUT.mp4`, which lays the PC run's sound under it scene by scene. Test of that with an older headset film: `renders/walk_18dec/headset_view_test.mp4`.
- **Review page**: `review/city_life_18dec.html` (local, all pictures inside, not published), made by `scripts/make_life_page.py`.

### 18 Dec, morning: after Nefer's look
- **Stripped back** (the modelled people, car bodies, boats and flock looked like toys next to the photo): cars are only their lamps, no people, no moving boats, only the two swifts; the fountain is a faint moving spray over the photo's own jets (`life.gd`, `life_jet.gdshader`). The boat code (`_boats_make`, `_walkers`) is kept but not called.
- **The Seine** is a water surface (`shaders/seine.gdshader`, outline in `data/river.json` from `scripts/life_data.py`): it mirrors the photo's own river through moving waves, with the sunset shimmering on it. Ripples finer than a pixel fade out. Not yet judged on the headset after the softening.
- **Prompts**: one short line in spaced capitals, the rest smaller below it, a soft shadow behind (`director.gd` `_style_prompt`).
- **Moving with the sticks** (headset): left stick walks where you look, right stick turns 30 degrees (and walks forward or back), same walls as on the PC; on the square about 3 m around the spot (`rig.gd` `_stick_move`). Sticks no longer count as "do it"; trigger, A/B and pinch do.
- **Controller hints** under the prompt, only for guests holding controllers (`assets/hints/*.ogv`): stick (Kling 3.0 Turbo from a Nano Banana 3 drawing, `source/controller_hint/`), trigger and A button (the same drawings, glow drawn by `scripts/controller_hint.py`, because Kling lit the wrong buttons). `-- --hints` shows them on the PC.
- **Splash edges** (client): no straight gradient band at the film's edges any more; towards the edges only thicker liquid shows, so it thins out by its own shape (`burst_film.gdshader`; old file `backup/burst_film_before_edge_18dec.gdshader`).
- Open: the guest's hand looks deformed (stump wrist, claw fingers); distant buildings straight ahead look pixelated (far city baked from dots).

## Where things are (in `godot/`)
- `data/timeline.json`: every timing, prompt, voice line and sound cue. Change pacing here, no code.
- `data/lift_path.json`: the route up the north leg to 116 m.
- `scenes/world/city.tscn`: stand-in city. **Replace this scene with the point cloud.** Nothing else depends on it.
- `scenes/world/tower.tscn`, `scenes/lift.tscn`, `scenes/props/glass_*.tscn`: tower, cabin, glasses. All placeholders.
- `assets/audio/*.wav`: audio team music and sounds, client voice (put in by `scripts/client_voice.py` from `audio_team/delivered_16dec/voice`). Replace a file, keep its name.
- `scripts/hand.gd`, `scripts/drink_glass.gd`, `shaders/skin|drink|drink_glass`: hands and glasses. Glass size is `SIZE` in drink_glass.gd; the finger grip in `data/hand.json` is solved for that size (`hands_test/src/grip.py`, then `check_grip.py`). Close-up test stage: `hands_test/shoot.sh`. Do not run build_scenes again: it would bring the old glasses back.
- `assets/brand_signature_PLACEHOLDER.png`: stand-in logo, not the real one.
- `tools/build_scenes.tscn`: made the placeholder scenes. Running it again overwrites hand edits.
- `tools/run_tests.sh`: plays the whole thing four ways and logs to `tests/`.

World axes: -Z = towards the river and Trocadero, Y up, metres, origin = tower centre at ground.

## Browser version
- `PLAY WEB VERSION.bat` plays it from this PC only. Built files are in `web/`.
- Live: https://neferchipss.github.io/classic-lounge/ (public repo Neferchipss/classic-lounge, built page only). To update: export, copy `godot/assets/world/cloud_outer/city_*` into `web/city/`, copy `web/` into `publish_classic-lounge/`, commit, push. City = dots: `scripts/pack_cloud.py` packs `city_cloud.bin`, `godot/scripts/city_cloud.gd` loads it (phones and headset browsers get the light layer only). Muted ride test in Edge: `node scripts/browser_ride.mjs URL OUTDIR`.
- Rebuild: Godot > Project > Export > Web preview. The client logo is left out of this build on purpose.
- Try the browser behaviour without a browser: run with `--rendering-method gl_compatibility -- --web`.

## Square under the tower: real geometry (2026-12-13)
Ground, 996 trees, 100 lanterns and 3 small buildings are meshes (`godot/scenes/world/centre.tscn`, `godot/scripts/centre.gd`); everything further out stays dots (`cloud_outer`). Colours come from the same painting as the dots, so the join matches.
- See the old look: run with `-- --centre=dots`. Files before the change: `backup/before_centre_mesh/`.
- Rebuild: `scripts/grow_trees.py` (trees), `scripts/centre_lamp.py` (Blender, lanterns), `scripts/centre_mesh.py` (ground, positions, dots without the square), copy `place.json` to `godot/data/centre_place.json` and the ground picture to `godot/assets/world/centre/`, run `godot/tools/build_centre.tscn`; if the region changed also `scripts/pack_cloud.py`.
- Stills and timings: `godot/tools/centre_check.tscn -- --out=DIR`. Comparison: `renders/centre_ground_compare.jpg`, `renders/centre_air_compare.jpg`, `renders/centre_web.jpg`.
- `web_new/` = newest browser build (export goes here). `web/` = same as the live page (2026-12-14: turned cabin, shafts, new hands and glasses). `index.pck` is 96.3 MB; GitHub refuses files over 100 MB.
- Tower chain: `scripts/pbr_maps.py` > `scripts/tower_game_mesh.py --blend source/tower/tower_game_v001.blend` > `scripts/tower_textured.py` (Blender) > `scripts/tower_to_godot.py` > `godot/tools/build_tower.tscn`. Light: `scripts/bake_test.py` then `scripts/bake_export.py` (Blender) > `godot/tools/build_bake.tscn`.
- Clear view: `scripts/clear_view.py` (run by `tower_to_godot.py`) takes the cross-braces of the lift's leg away on three sides, first to second floor. `scripts/view_clear.py` measures how much is blocked.
- Reflections: `godot/tools/shoot_probes.tscn` > `scripts/probes.py` > `godot/tools/pack_probes.tscn`. Surface code: `godot/shaders/surface.gdshaderinc`. Before that: `backup/godot_before_shader2/`.
- Fast stills at any height: `godot/tools/quick_stills.tscn` (8 s).
- Lift: places are in cabin measures, see `uw()` in `godot/scripts/lift.gd`; route and toast stop in `godot/data/lift_path.json`. Game as it was before: `backup/godot_before_new_lift/`.
- Browser colours: read the note above `as_light()` in `godot/shaders/look.gdshaderinc`; check with `godot/tools/tone_test.tscn` and `colour_test.tscn`. Play as a visitor: `node scripts/browser_visitor.mjs URL OUTDIR`.
- Known: the browser version shows city and square with more contrast than the PC (the ACES look is applied twice there). The live page has this too.

## Before client delivery
- Ground photo is IGN BD ORTHO (Licence Ouverte 2.0): credit IGN.
- Glasses, credit REQUIRED by the licence: This work is based on "IKEA STORSINT - Martini Glass" (https://sketchfab.com/3d-models/ikea-storsint-martini-glass-c8b4d7a3bc164e129513c8e2b97e3567) by Ceragir (https://sketchfab.com/ceragir) licensed under CC-BY-4.0 (http://creativecommons.org/licenses/by/4.0/). Changed: cherry removed, new drink, 15 % larger.
- Hands: Epic MetaHuman body mesh and skin. Check the MetaHuman licence text before delivery.
- Square textures, leaves and lantern: ambientCG and Poly Haven (CC0, no credit needed).
- Credits: IGN BD TOPO (Licence Ouverte 2.0), tower model by micmeurisse (3D Warehouse terms), Playfair Display (OFL).

## Splats: tried on the front and dropped (2026-12-13)
Decision: the city stays as dots. Front trained as 903k and 108k splats; on the PC (RTX 3060, 1600x900) dots took about 1.2 ms a frame, full splats 6-14 ms, light 3-6.5 ms.
Full looked a bit cleaner from the top; light was blurry; near trees copied the dots' faults. Setup removed. Pictures: `renders/splat_compare.jpg`, `renders/splat_closeups.jpg`.

## Turned cabin and lift shafts (2026-12-13)
- The cabin stands square to the river: 4.2 m front window, 4.5 cm frames. In by the right-hand doors (`DoorA/DoorB`), out by the left-hand ones (`ExitA/ExitB`); `lift.gd` `side` says which pair moves.
- Build chain now starts with `scripts/lift_blockout_turned.py` (tower_clean.blend -> `tower_game_v002.blend`, 6 min; its TOUCH line must say none). The old diagonal cabin: `scripts/lift_blockout.py`, v001, files in `backup/before_cabin_turn/`.
- `scripts/lift_shafts.py` makes the closed shafts through the first and second floor and cuts tower pieces that reach into them. Run it straight after `scripts/tower_to_godot.py`, every time.
- Light bake: `scripts/bake_test.py -- 96` for a preview (1 min), `-- 256` final (6 min); the cabin map is 2048 because of the thin frames.

## 14 Dec 2026: ride ends at 107 m, real iron paint
- **Last stop:** eyes at 107 m, just under the second floor. Toast, logo and goodbye all happen there and the doors stay shut. It is `toast` (distance along the route) in `godot/data/lift_path.json`; the second floor is no longer visited.
- **Stairs:** the paving is left open over the lift pit (`scripts/centre_mesh.py`), so the rails go down into it. Legs near the lift use the full-detail mesh (`near` list in `tower_to_godot.py`). The staircase in the lift's own leg had been sawn in half by the lift slot, so `stairs()` in `scripts/clear_view.py` takes it out whole.
- **Paint:** `tower_pbr.gdshader` (`paint_mul`, `rust`, `facade`) and `flood()` / `sky_fill()` in `surface.gdshaderinc`. Gold only near the floodlights. `facade` draws frames, windows and roof seams on the first-floor restaurant.
- **Gotcha:** if a .glb once fails to load, Godot writes `valid=false` in its `.import` file and never tries again. Delete that line and import again.
- **Stills:** `godot/tools/free_look.tscn` takes pictures from any point outside the cabin.
- State before this: `backup/before_107_stop/`.

## 15 Dec 2026: toast fixed, walkthrough video
- **Toast:** ends after the clink (glasses back on the tray, then the logo) instead of waiting out 15 s. Flat screen: one tap of E runs it, after 7 s it starts by itself (`HELP_AFTER` in `director.gd`), and the guest is walked to the table first. Real hands in a headset: the glasses fly back by themselves. Tray: `shaders/tray.gdshader`.
- **Check only the toast:** `godot/tools/toast_check.tscn -- --out=DIR [--nokeys]`.
- **Video:** `godot --xr-mode off --write-movie out.avi --fixed-fps 60 --path godot -- --bot=film`. For a bigger picture put `window/size/viewport_width` and `_height` in a temporary `godot/override.cfg`. Result: `renders/walkthrough_15dec.mp4`.
- Before: `backup/before_toast_fix/`.

## 15 Dec 2026: the opening (square, look up, walk to the lift)
- The guest now starts outside, beneath the tower, as in the storyboard. New beat `approach` (22 s) in `godot/data/timeline.json`; the route is `WAY` in `godot/scripts/director.gd` and ends at `start_spot()`, where the old start was. The ride from there on is unchanged; the whole evening takes about 2 minutes.
- Flat screen: one smooth walk, and the guest can look around during it. **Headset: no gliding**, the picture fades and the guest stands at the doors (`_set_off()`). Not tried in a headset yet.
- Hall stone: `calm_sky` in `shaders/tower_baked.gdshader` takes the violet out of stone lit only by the sky and lights one black corner of the entrance. Set by `tools/build_bake.gd`. The cabin is untouched.
- Before: `backup/before_opening/`.
- Client update of 15 Dec: `client_update/progress_update_15dec.pdf` and `.html`.

## 15 Dec 2026 (night): opening as in the new client storyboard (aerial, terms, tower, lift)
- **Order:** `aerial` (title over Paris, 11.5 s), `terms` (black, 7.5 s), `welcome` + `look_up` (before the lit tower, 15 s), `approach` (walk to the open lift, 17 s). Timing, title and sound cues: `godot/data/timeline.json`. Reaches the lift after 51 s, the whole evening is about 2 min 13 s.
- **Terms wording:** `godot/data/terms.txt`. Still the placeholder. Long text needs a longer `terms` beat.
- **Code:** `godot/scripts/opening.gd` (camera glide, title, terms), `_enter()` and `LOOKS` in `director.gd` (place and light of every shot).
- **Light:** three global shader values. `tower_gold` = evening lighting of the tower, `sky_light` = below 1 is a later dusk, `sky_turn` = turns the sunset. The ride runs at 0 / 1 / 0, so it looks as before; the change happens inside the stone hall.
- **Cheat:** in the aerial shot only, the sunset is turned 140 degrees so that it sits behind the tower as in the storyboard.
- **Buildings under the dots:** `scenes/world/city.tscn` (the first city) is shown in the aerial shot to fill gaps. The browser export leaves it out, so the aerial shot has holes there.
- **Spire:** rebuilt finer, it had lost its cross-bars: `.venv/Scripts/python scripts/tower_game_mesh.py --blend source/tower/tower_game_v002.blend --out source/tower/game_top --only Spire,Summit --cap 0.045`, then `scripts/tower_to_godot.py --only=Spire,Summit --src=source/tower/game_top/`. Run the second one again after every full `tower_to_godot.py`.
- **Headset:** not tried. The aerial glide is shortened to a third; the walk is a fade to the doors, no gliding.
- **Browser:** not exported. The finer spire adds about 14 MB to a `index.pck` that was 96 of GitHub's 100 MB: split it first.
- Stills with the new light: `free_look.tscn -- --gold=1.7 --light=0.8 --turn=0`.
- Video: `renders/opening_storyboard_15dec.mp4`. Before: `backup/before_aerial_opening/`.

## 15 Dec 2026: audio cue sheet for the audio team
- `audio_team/audio_cue_sheet.pdf` (+ .html) and `audio_team/audio_reference_15dec.mp4` (same run, clock in the corner).
- Any change in `timeline.json` makes both out of date. New log and movie: run Godot with `--write-movie X.avi --fixed-fps 30 ... -- --bot=film --cues` (prints every `[cue]`), update the rows in `scripts/audio_cues.py`, then `python scripts/audio_cues.py X.avi`. Movie clock 0 = frame 13.

## 16 Dec 2026: first real Quest 3 test (browser), new lift button
- **Cause of the jitter:** the Quest browser calls itself `X11; Linux x86_64; Quest 3`, not Android, so `OS.has_feature("web_android")` is false there and it got the full city (7.8M dots instead of 0.9M). Now `Director.small()` decides (city layers, trees). Try it on PC: `-- --headset`; in the browser `?--pc` forces the full version.
- **Always test with the real identity string.** `browser_ride.mjs --android` uses a wrong one.
- Head tracking itself was measured with a fake headset (turns of exact degrees) and is right. Drag on the flat page was mirrored: fixed in `rig.gd`.
- Entering VR: `_warm_up_vr()` in `director.gd` prepares all surfaces for two eyes behind black.
- **Browser build:** `python scripts/export_web.py` (exports to `web_new/`, splits `index.pck` in parts under 90 MB, adds `scripts/web_head.js`). Page switches: `?stats` (speed of the last VR visit), `?sharp=0.8`, `?fov=0..1`.
- **Button:** `scripts/lift_button.py` (Blender) > `godot/assets/props/button/`, `shaders/button.gdshader`, `_build_button()` in `lift.gd`. `BUTTON_ON` = "frame" or "stand" (`-- --button=stand` to try). Stills: `bash scripts/button_stills.sh OUTDIR`. Before: `backup/before_button/`.
- Cost of a frame: `godot/tools/cost.tscn -- --out=DIR --layers=1`.
- Open: aerial shot still has dark gaps in the light city; toast with real hands in the headset untested.
- **Decided 16 Dec:** button on the brass stand (B). Published to the live page (4af8798) with the new opening. `web/` = same as live. Client film: `client_update/an_evening_above_paris_full_16dec.mp4` (+ `_small`), recorded with `--bot=film` at 1080p60.
- Client PDF of 16 Dec: `client_update/progress_update_16dec.pdf`, made by `python scripts/client_update_16dec.py` (stills in `client_update/stills_16dec/`).

## 16 Dec 2026 (afternoon): Quest polish and logo burst. Published (691ac1c)
- **Why the headset was jittery:** every scene was about 5x over what a Quest can draw (estimate), and the browser drew everything twice. Backup of the state before: `backup/before_quest_polish/` (before the burst: `backup/before_burst/`).
- **Where the guest stands still** (aerial, square, walk to the lift, top) headsets show 360 degree pictures of the full PC version: `godot/scripts/backdrop.gd`. Rebake after ANY change to city, tower, square or sky: `godot/tools/bake_views.tscn -- --out=DIR` (PC, Mobile renderer), then `python scripts/views_list.py`.
- **During the ride** headsets get a slim tower with only what can be seen from the lift: `godot/assets/world/ride_tower.scn`. Rebuild after a tower change: `godot/tools/pack_ride_tower.tscn`, `python scripts/ride_visible.py DIR`, pack again.
- **Two downloads:** `scripts/export_web.py` makes `index.pck` (PC, 114 MB in parts) and `headset.pck` (58 MB). `scripts/web_head.js` picks one. `--test` adds `headset_test.pck`, readable on a PC. Never publish that one.
- **Simulated Quest:** serve `web_new` on 8774, then `node tests_quest/playtest.mjs http://127.0.0.1:8774/ OUT 2.5`. `GPUTIME=1` with cpu 1 gives graphics time. Good for hitches, errors and comparing builds; its Quest milliseconds are guesses.
- **Real Quest:** `node tests_quest/device.mjs --wifi` once with the cable in, pull the cable, then `DEV=ip:5555 node tests_quest/device.mjs OUT`. Reads the headset's own log. Tried against a stand-in only, not yet on a headset.
- **Targets** (Nefer's research, 12 Dec): steady 72, 11.1 ms each for CPU and GPU, measured unplugged. Nothing uses physics, so its rate is lowered to 20 on headsets on purpose.
- **Logo burst:** `godot/scripts/burst.gd`, `burst_*.gdshader`, splash from `scripts/splash_sim.py` + `splash_pack.py`, letters from `scripts/logo_3d.py`, sound from `scripts/burst_sound.py`. The public web build shows "An Evening Above Paris" instead of the client logo.
- Film with the burst: `client_update/an_evening_above_paris_full_16dec_v2.mp4` (+ `_v2_small`). The client PDF still shows the old flat logo.

## Splash and logo burst (16 Dec, night)
Filmed with Seedance 2.5 (draft, 480p, on black) after the client's film; chosen take `source/splash/seedance/draft_C_c5a26b11.mp4`, job c5a26b11-16b5-4e64-94d6-1346c4fcd282 (can be finished at 1080p until 23 Dec 2026, 80 credits). `python scripts/splash_film.py CLIP.mp4` packs it into `godot/assets/props/splash/film_dxt.bin` (PC) and `film_etc.bin` (headset). Shown by `scripts/burst.gd` + `shaders/burst_film.gdshader`; frame 73 of the clip = the burst. The simulated splash is in `backup/before_seedance_burst/`.

## 17 Dec 2026: no more holes in the lift, no more blocks in the opening
- **Holes while the lift moves (headset):** the light city was a random 12 percent of the dots. `python scripts/headset_dots.py` now picks the same number (0.94M) evenly as seen from the lift (`city_0_0.bin`, layer 0) and makes `godot/assets/world/city_floor.png`, the city from above, which `shaders/city_floor.gdshader` shows under the dots instead of black. **Run it again after every `pack_cloud.py`.** Compare: `?--olddots` in the browser address. Graphics time in the ride on this PC: 2.9 ms, before 3.5.
- **Blocks in the opening:** when a 360 picture did not arrive, the game silently showed the light city from the air. `_sure()` in `city_cloud.gd` tries 4 times with pauses, checks the size, then shows "Try again" on the start page. "Enter VR" appears only when everything is loaded. That this is what happened on the real headset is likely, not proven.
- Before: `backup/before_hole_fix/`. `godot/tools/lift_view.tscn` stills are broken since the new opening (they show the aerial place).

### 17 Dec 2026, later: sharper ride on the headset (in `web_new`, not live yet)
- The headset's city dots now show pieces of five 360 pictures of the city taken along the lift's path (`Backdrop.RIDE`, `view_ride0..4`). Test switch `--plaindots` gives the old plain dots.
- After any change to the city: `bake_views.tscn -- --out=DIR --only=ride`, then `python scripts/views_list.py`, then export.
- The slim tower has the restaurant windows and roof seams again (`pack_ride_tower.gd` marks them in vertex alpha, `tower_ride.gdshader` draws them).
- Still open: jagged thin iron and dashed cracks at the cabin wall joints; edge smoothing inside the headset is not verified. Old files: `backup/before_sharp_ride/`.

### 17 Dec 2026, evening: ride feel, liquid ending, Quest app (local only, nothing published)
- **Ride feel (client's wish):** rumble, passing iron, wind, creaks, final bump. The cabin and button tremble by millimetres, the guest's view is never moved. Numbers in `godot/data/ride_feel.json`, code in `scripts/ride_feel.gd`. Switches: `--calm` (gentle), `--nofeel` (off). `ride_*.wav` are stand-ins from `scripts/ride_sounds.py`; do not run it again once the sound team's files are in.
- **Liquid ending (client's feedback: no fiery explosion):** film = `source/splash/seedance/draft_D_1807c959.mp4` (Seedance 2.5 draft, job 1807c959-f978-41fc-a080-5abc14464a25), packed with `scripts/splash_film.py`. Clink 0 s, globules 0.9, merge 2.9, burst 3.5, logo white about 5.5, melts 8.8 to 10.4. Both glasses stay in hand. Letters start as drops (`burst.gd`, `burst_logo.gdshader`). Stills: `godot/tools/burst_look.tscn -- --out=DIR --times=...`. Before: `backup/before_liquid_end/`, `backup/before_ride_feel/`.
- **Sound team:** `audio_team/new_17dec/` (sheet + two videos). Remake: `scripts/audio_cues_new.py AVI LOG`.
- **Quest app:** `python scripts/build_quest.py [--install]` -> `build_quest/EveningAboveParis.apk`. Works on a copy in `C:/Users/Taha/tools/quest-build/project`, so the project and the web build stay untouched. Test key, not for the Meta store. Contains the client logo? No: same file list as the public web build.
- **Sound decision (17 Dec):** the sound team's design is final. My extra ride sounds are off (`"sounds": false` in `ride_feel.json`); the deep end of their `bed_ride.wav` is 4 dB softer (original: `backup/before_soft_rumble/`). The new cue sheet in `audio_team/new_17dec/` is not needed.
- **First complete run of the app on the Quest 3 (17 Dec, 15:09):** no errors, 72 pictures a second nearly throughout. Graphics time, middle value: 11 ms of 13.9 in the ride, 8 to 10 in the toast and logo. Cable in and NOT worn: the headset paused itself once, nobody pressed anything. A worn run without the cable is still to do: `python tests_quest/app.py OUT [--keep]`.
- **First worn run (17 Dec, 15:13, cable in):** button and toast done by hand without help, no errors, no pauses. 72 pictures a second, lowest 72 during the ride; graphics about 12 ms of 13.9 there. Only rough spot: about 2 s of stutter while the app loads. Running without the cable is still not measured.
### 17 Dec 2026, 16:00: Quest app, black ride found and fixed; headset went back before the last check
- **Black screen with flashing colours in the ride = foveation.** Filmed on the real Quest 3: with `foveation_dynamic` the picture breaks as soon as the level changes while 4x edge smoothing is on; with foveation off the same ride draws correctly. Now off in `project.godot`. Do not switch it on again without filming the ride. The speed numbers (VrApi) look perfect while the picture is broken.
- **Pixelated tower = the headset shrinks the picture** (down to half size, `SF=0.50` in its log) because the ride is too heavy. `openxr/extensions/meta/dynamic_resolution=false` keeps full size, but then the OLD ride made only about 60 pictures a second (15 ms, 13.9 allowed).
- **Lighter ride, built and filmed on the PC, NOT measured on a headset:** 350 000 city dots instead of 940 000 (`python scripts/headset_dots.py 350000`) and `shaders/city_dots_ride.gdshader`, which skips colours nobody sees. Looks the same as before on the PC. If it is still too slow: 2x edge smoothing and the trees (`Centre`) are the next things to try.
- **Tests on a new headset** (allow the PC with "Always allow", set `DEV` to its serial): `python scripts/build_quest.py --install`, then `python tests_quest/sweep.py OUT all` (cost of each part, headset on the table), `python tests_quest/look.py OUT ""` (films the ride). Both overrule the wear sensor and put it back.
- `web_new/` was exported before the lighter dots. Old files: `backup/before_black_fix/`.
- **Guest's glass came in tipped over** (17 Dec, seen on the headset): it was locked to the angle of the real wrist. `Hand.most_lean` now stands the hand and glass upright as it comes in, then lets it follow the wrist a little (`hand.gd` `_level`, set in `toast.gd`). Check: `res://tools/hold_look.tscn -- --out=FILE.png` (top row before, bottom row after). Not yet seen with a real hand. Old files: `backup/before_upright_glass/`. The splash as it is now: `renders/splash_17dec.mp4`.
