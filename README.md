# Chroma-Climb

A Godot 4 vertical-platformer prototype with a stained-glass clock-tower theme.

## Run

1. Open `project.godot` in Godot 4.7 or newer.
2. Let Godot import the project.
3. Press **F6** only to run a selected scene; press **F5** to launch the game from the main menu.
4. Choose **Climb the Tower**, then select an unlocked floor.

To preview the main menu in the 2D editor canvas, open `scenes/levels/Main.tscn`. The editor-only preview does not affect the running game.

## Controls

| Action | Keyboard |
| --- | --- |
| Move | A / D or Left / Right |
| Jump | Space |
| Dash | Left Shift |
| Attune Red | J |
| Attune Yellow | K |
| Attune Blue | L |
| Pause | Escape |

Hold two color keys together to attune to Orange (J+K), Green (K+L), or Purple (J+L).
Matching-color and brass platforms are solid; the other colors are intangible.
Open the pause menu with Escape and choose **QUIT TO DESKTOP** to close the game.
During a climb, use the **QUIT** button in the HUD and confirm to leave the game.

## Windows desktop export

The `Windows Desktop` preset exports **all resources** (`export_filter="all_resources"`) with empty include and exclude filters. Keep `binary_format/embed_pck=false` so the exported `Chroma-Climb.pck` sits beside `Chroma-Climb.exe`. The console wrapper is enabled for Debug and Release (`debug/export_console_wrapper=2`). Use **Project → Export → Windows Desktop → Export Project** for a full build; do not use **Export PCK/ZIP** when creating the runnable build. `tools/` and `tests/` contain development utilities and are not runtime dependencies.

The UI screen-tree diagnostic writes to the console and `user://ui_dump.log` when Settings, Workshop, and the Leave dialog open. On Windows, the log is in `%APPDATA%\Godot\app_userdata\Chroma-Climb\ui_dump.log`.

## Project layout

- `scenes/` contains all `.tscn` files, grouped into `actors/`, `levels/`, `ui/`, `world/`, and `misc/`.
- `scripts/` contains all `.gd` files, grouped by role, including `autoload/`.
- `assets/images/` contains SVG artwork and its Godot import metadata, grouped by role.
- `data/levels/` contains the Training route and five floor definitions as JSON.
- `project.godot` and `README.md` remain at the project root.

Scenes, scripts, artwork, and their `.uid`/`.import` sidecars are organized separately. The artwork uses local SVG textures and has no external runtime asset dependencies. Save data is written to `user://save.json`.

## Visual scene structure

The menu, modal screens, pause/quit dialogs, and HUD are authored as Control scene trees; scripts bind buttons, update labels, and instance scene-based challenge rows. Lumi and the reusable world objects have their own scenes, including their visual nodes and collision shapes. `TrainingLevel.gd` continues to instance those scenes from level JSON.

Static illustrations use local SVG textures on editable `TextureRect`/`Sprite2D` nodes, while repeated world scenery uses a tiled scene texture. Node layout, scale, modulation, scene styleboxes, and the exported backdrop palette are editable in the Inspector. Gameplay behavior, including player movement, hazard timing, phase timing, and challenge tracking, remains script-driven and unchanged.
Short synthesized sound effects play for jumps, dashes, pickups, checkpoints, impacts, and menu actions.

## Current scope

The menu, tower map, briefings, training, all five routes, color matching, phase cycling, dash/jump movement, shards, checkpoints, basic hazards, pause, and local progression are implemented. The routes for Floors 2-5 use compact JSON route patterns expanded into platform sequences at load time.

This is not yet a complete production build: advanced mechanics such as moving/crumbling platforms, wall-jumps, persistent settings, full audio, ghost replays, and the complete Workshop catalog are not implemented. The reference screenshots are visual targets; the procedural artwork is an original approximation rather than a pixel-for-pixel reproduction.
