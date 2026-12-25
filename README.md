# Bellwake

Anime-style 3D action RPG in Godot 4.7. Design documents: [GameDesign/](GameDesign/README.md).

**Current stage: Phase 6, the second region** — the valley of Dhunvale with the dungeon Cistern of the First Bell
and its boss Ondru, then by barge the forest of Mossgrave, where creatures hunt by sound, with the dungeon
The Rootbound Choir and its boss Sylvane. Also climbing, the fourth Tone Ember, equipment, relics, a nine-node talent tree, a shop and workbench, layered
music, a tutorial, and settings for difficulty, sound, picture, camera, accessibility and keys.
The game saves by itself at quest steps, when resting and when passing through gates.

## Controls

| Key | Action | Key | Action |
|---|---|---|---|
| WASD, mouse | Move, look | Q / E / R | Tone Thread / Cast Field / Pull Thread |
| Space | Jump | Tab | Change Tone (Tide, Volt, Gale, later Ember) |
| Shift | Dash, hold to sprint | Ctrl | Loom Step |
| Left click | Attack | V | Healing flask |
| Hold right click | Heavy attack | C | Talk / use |
| F | Guard, tap late to parry | I | Character screen |
| Middle click, T | Lock on | Esc | Pause |
| X | Walk quietly, on or off | Jump at a ledge | Climb it (from Mossgrave on) |

Testing keys: 1 spawn enemy, 2 slow motion, 3 no damage, 4 show hit areas, 5 refill,
6 jump to the boss or back, 7 level up, 8 three hours later, 9 rain, Backspace restart, H help.

| Do | Command |
|---|---|
| Play | `godot --path .` |
| Edit | `godot -e --path .` |
| Test | `./tests/run.sh` |
| Music | `python3 tools/bake_music.py` rebuilds `audio/music` (needs numpy and ffmpeg) |
| Screenshots | `godot --path . res://tests/screenshot_tour.tscn -- /absolute/folder` (add `boss`, `valley`, `dungeon`, `menus`, `moss`, `choir` or `sylvane` for other places) |

## Where to tune the feel

- `data/player_tuning.tres` — speed, jump, dash, combo timing, skill cost
- `data/enemies/*.tres` — enemy health, Composure, rewards
- `actors/enemies/*.gd`, `actors/bosses/*.gd` — attack timing and damage (exported at the top)
- `data/skills/`, `data/chords/`, `data/items/` — magic and items
- `data/quests/quests.json`, `data/dialogue/`, `data/npcs.json` — quests, conversations, villagers and their timetables
- `world/regions/dhunvale/valley_shape.gd` — hills, canal, paths and fields
- `world/regions/dhunvale/tolli.gd` — houses and where people go
- `world/regions/mossgrave/` — the same for the forest: `moss_shape.gd`, `kaathu.gd`
- `combat/hearing.gd` — how far each sound carries
- `actors/player/camera_rig.tscn` — camera distance, sensitivity, shake

Models and sounds are placeholders generated in code; there are no outside assets.
