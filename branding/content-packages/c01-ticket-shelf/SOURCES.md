# C01 source and render notes

The v6 delivery was imported from `promotional_materials_c01.zip`.

```text
Original SHA-256           7ccc898d3f8995c329a754b53484aa647f47ea2a577bf673730c0dc7b1f1573b
Intake with preview SHA-256 af40e84a457d96af375672a89071cbb55689c9308efd8d7a0c1d836ce3544491
```

The package ZIP generated from Git contains the original finished files, the
original posting copy and recipes, the supplied preview, and the Git inventory.
The preview gained a Download package link for the GitHub review bundle.
To reproduce either ZIP, use the [content package workflow](../README.md#build-a-review-bundle-or-package-zip).

## Inputs needed to render the media again

The supplied [`template/`](template/) preserves the original production scripts
and [edit plan](template/plan_c01.json). The original gameplay revision, capture
arguments and source media were absent from the handoff. The paths below identify
what to recover before attempting a fresh render.

| Stage | Inputs to recover |
| --- | --- |
| Gameplay | Original Beat the House commit or build and Godot version, take settings, and 1920×1080 AVIs named `claim`, `p_road`, `p_neon`, `p_sun2`, `bundle`, `booster`, `vd3`, `tb1`, `trade`, `market`, `fill`, `fill_neon`, `fill_sun`, `shelf`, and `scratch`. The Bash recipe reads these under its `RAW` path. |
| Design | Transparent cutouts named in `collection.py` and `design_c01.py`, plus the original still PNGs `road`, `neon`, `sun`, `scratch3`, `trade_index_z`, `trade_browse_z`, `trade_haggle_z`, `trade_counter_z`, `binder_empty`, and `binder_full`. The original design also uses the game logo and Young Serif font from the game checkout. |
| Shutter | The `door_%03d.png` frame sequence and `door_sfx.wav`. `capture_door.gd` refers to the capture workstation's `vault_cap.gd`, which must also be recovered or matched to the supplied `door_mod.gd`. |
| Music | Exact `10_jazz_club.wav` and `09_small_underground_casino.wav` mixes used in v6. `notch_music.py` records the frequency cuts. |

Production order was Godot Movie Maker capture, PNG design with Python and
Pillow, music cleanup with Python, NumPy and FFmpeg, then the video and GIF
render with `build_cycle_media_c01.sh` using Bash, FFmpeg and FFprobe. The
vertical YouTube thumbnail has its own `short_thumbnail.py` recipe.

The scripts reference the original Linux workstation's paths. Restore or
configure those paths in a disposable workspace before running them. The
gameplay capture driver clears files in its configured capture profile, so use a
fresh, dedicated profile for each take. Record the inputs, versions and final
commands here when the originals are recovered.
