# Mod API 1 (not yet run in Godot)
Folder `user://mods/<id>/` with `mod.json`: id (= folder), name, version, author, api:1, type, optional priority, requires[].
- data: settings {walk_speed, run_speed, jump_velocity}
- character: model (.glb) with a skeleton and clips idle, walk, run, fall, unarmed_jump
- clothing: model (.glb) skinned to bones of the active character
- prop: model (.glb), position [x,y,z]
Disable: add the id to `user://mods/disabled.json`, or delete the folder; restart.
Limits: no script mods, UI, audio, animation-only mods, retargeting or zip-less folders. Foot fixes apply to mod characters only if their leg bones match the built-in rig (unrotated rests).
- data also: double_jump (0/1)
In game: MODS button -> ADD SAMPLES, IMPORT ZIP (flat zip: mod.json + .glb), ON/OFF, REMOVE, APPLY.
Rebuild samples: `python3 tools/make_sample_mods.py`.
