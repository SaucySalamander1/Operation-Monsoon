# Operation Monsoon — Godot 4 migration

This is a first playable Godot 4 project based on the uploaded `Operation_Monsoon_Updated(1).py` source. It rebuilds the original OpenGL scene using Godot 3D nodes and primitive meshes.

## Open and run

1. Install **Godot 4.x Standard** (not the .NET build) on the development computer.
2. Extract this folder.
3. In Godot Project Manager, choose **Import**, select this folder's `project.godot`, and open it.
4. Press **F6/F5** (or the Play button) to run.

## Windows 11 export for your instructor

1. In Godot, open **Editor → Manage Export Templates** and install the matching export templates.
2. Open **Project → Export**, add **Windows Desktop**, and choose an output path such as `build/OperationMonsoon.exe`.
3. Export the project. Share the complete exported folder (the `.exe` and its `.pck` if Godot creates one), preferably as a ZIP. The instructor does not need to install Godot to play the exported build.
4. Keep this source project ZIP as the editable project for assessment.

## Controls

- **W / S** — fly forward / backward
- **A / D** — turn
- **E / Q** — lift up / down
- **Space** or **left mouse** — deploy rescue ladder / unload all passengers at the H pad
- **Left / Right arrows** — change wind direction
- **V** or **right mouse** — cycle third-person, cockpit and overhead views
- **N** — toggle night palette
- **P** — pause / resume
- **R** — retry current level
- **Enter** — continue to the next level after a win
- **Esc** — pause and return to menu

## Mechanics carried over

- Three seeded levels: Village, Bazaar and Town, with the source-defined survivor counts, obstacle counts, flood rise, time limits, fuel burn, wind and altitude ceilings.
- Helicopter movement with momentum/glide and wind drift.
- Fuel consumption and refuelling at the safe landing pad.
- Rescue range/height checks, timed ladder boarding and group drop-off.
- Rising flood, survivor-flood failure, collision failure, fuel failure and time failure.
- Three camera modes and day/night palette toggle.

## Important status

This is an initial migration scaffold, not a verified final release. The Python source's gameplay rules and level parameters are represented, but some visual details and menu/settings behaviour have been simplified. The project must be opened and play-tested in Godot 4 before treating it as submission-ready. The current environment did not have the Godot editor/export templates available, so no Windows executable is included in this ZIP.
