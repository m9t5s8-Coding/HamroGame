# 17 — Technical Architecture

## 1. Engine choice

| | Godot 4.7 | Unity 6 | Unreal 5 | Custom |
|---|---|---|---|---|
| Stylised 3D | Strong; simple shaders | Strong | Strong, but tuned for realism | Build it all |
| Large worlds | Manual tiling | Good tools | Best built-in | Very costly |
| Iteration for a small team | Fastest | Medium | Slow | Slowest |
| Assets, animation tools | Smallest ecosystem | Largest | Excellent | None |
| Cost | Free, MIT | Licence terms | Royalty terms | Your time |
| Ready here | **Installed; MCP tested** | No | No | No |

**Recommendation: Godot 4.7.** Small authored regions suit it, text-based scenes work well with version control and AI assistance, and it already runs on your machine. The costs are fewer ready-made assets, weaker animation retargeting tools, and building our own region streaming. *(The comparison is design judgement, not benchmarked.)*

A custom engine would need rendering, animation, physics, tools and asset import before the first enemy could exist. Not recommended.

**Language:** statically typed GDScript. Move a hot spot to C++ (GDExtension) only when profiling proves the need.

## 2. Add-ons

| Tool | Use | Godot 4.7 | When |
|---|---|---|---|
| Jolt physics (built in) | Physics | Yes | Start |
| [LimboAI](https://github.com/limbonaut/limboai) 1.8.x | Behaviour trees and state machines | Listed as supported | Phase 2 |
| [Terrain3D](https://github.com/TokisanGames/Terrain3D) 1.1.0 | Terrain with LOD | Listed as 4.5–4.8+ | Phase 3 |
| GUT or GdUnit4 | Automated tests | *Check version first* | Phase 1 |
| Dialogue Manager | Dialogue files | *Check version first* | Phase 2 |
| Blender | Models, animation | Not installed yet | Phase 3 |

Keep add-ons behind thin wrappers so that they can be replaced.

## 3. Principles

1. **Composition:** entities are scenes made of components (`HealthComponent`, `HurtboxComponent`…).
2. **Data in Resources, behaviour in scripts.**
3. **Calls go down, signals go up.** Global signals only for cross-system facts.
4. **Few autoloads.**
5. **State is separate from its presentation**, which keeps saving and testing simple.

## 4. Folders

```
res://
├── autoload/        event_bus, game_state, save_manager, scene_director, audio_manager
├── core/            components/, state_machine/, stats/, pooling/
├── actors/          player/, enemies/, bosses/, npcs/
├── combat/          hitbox, hurtbox, damage, tones/, skills/
├── world/           regions/, interactables/, weather/, day_night/
├── dungeons/        framework/, d01_cistern/
├── systems/         quests/, dialogue/, inventory/, progression/
├── ui/              hud/, screens/, theme/
├── data/            skills/, enemies/, items/, quests/, dungeons/, schedules/
├── art/  audio/  shaders/
└── tests/
```

## 5. System map

```
            Input
              |
        PlayerController --- CameraRig
              |
   +----------+-----------+
   |          |           |
AbilitySystem Movement  Interaction ----> NPC / Gate / Chest
   |                                        |
 ToneField --(chords)--> ChordResolver    Dialogue --> QuestSystem
   |                          |                           |
 Hitbox -> Hurtbox -> DamageCalc -> Health/Composure      |
                                       |                  |
                                    EventBus <------------+
                         +-------------+-------------+
                         |        |        |         |
                    Progression Inventory  UI      Audio
                         \________|
                              GameState <--> SaveManager

SceneDirector --> WorldManager (regions, weather, time)
              \-> DungeonManager (rooms, bells, boss, completion)
```

## 6. Systems

| System | Responsibility | Key parts | Data-driven |
|---|---|---|---|
| Player controller | Movement, action states | `CharacterBody3D` + state machine | Movement tuning |
| Camera | Follow, lock-on, framing | Rig + `SpringArm3D`, profiles | Profiles |
| Character/stats | Attributes and modifiers | `StatBlock`, `StatModifier` | Yes |
| Combat | Hits, damage, Composure | `Hitbox`, `Hurtbox`, `DamageCalc` | Attacks |
| Ability | Cost, cooldown, cast, effects | `SkillRunner`, `SkillEffect` | **Yes** |
| Tones | Fields and Chords | `ToneField`, `ChordResolver` | Chord table |
| Enemy AI | Perceive, decide, act | Behaviour tree + `AttackTicketPool` | Stats, tree |
| Boss AI | Phases, pattern choice, Read | State machine of phases, tree in each | Patterns |
| NPC | Schedule, reactions | `ScheduleRunner`, `SmartSpot` | **Yes** |
| Quest | Objectives from events | `QuestLog`, `Objective` | **Yes** |
| Inventory/equipment | Items, slots | `Inventory`, `EquipmentSet` | Items |
| Progression | XP, points, unlocks | `ProgressionService` | Curves |
| Dungeon manager | Rooms, checkpoints, results | `DungeonRun`, `EncounterZone` | `DungeonData` |
| World manager | Region load, time, weather | `RegionStreamer`, `WorldClock` | Yes |
| Save/load | Versioned saves | `SaveManager` | — |
| UI manager | Screen stack, focus | `ScreenStack` | — |
| Audio manager | Buses, music layers, voice limit | `MusicDirector` | Yes |
| Animation | Trees, timing | `AnimationTree` + attack data | Timing |
| Interaction | Best candidate, prompt | `Interactor`, `Interactable` | — |

## 7. Core data

```gdscript
class_name SkillData extends Resource
@export var id: StringName
@export var slot: Slot
@export var multiplier := 1.0
@export var breath_cost := 10.0
@export var cooldown := 2.0
@export var tone: Tone.Type
@export var timing: AttackTiming          # startup, active, recovery
@export var effects: Array[SkillEffect]   # spawn field, damage, pull, dash...
@export var forms: Array[SkillData]       # the two exclusive forms
```

```gdscript
class_name ChordData extends Resource
@export var a: Tone.Type
@export var b: Tone.Type
@export var result_scene: PackedScene
@export var duration := 6.0
```

`EnemyData` (stats, tree, attacks, drops) · `DungeonData` (tolls, level, goals, variations, rewards) · `QuestData` (steps → objectives → world changes) · `ScheduleData` · `ItemData` · `RegionData`.

Adding a skill made from existing effects needs **no new code**.

## 8. Patterns

- **State machines:** player actions, boss phases, gate transition, screens.
- **Behaviour trees:** enemies within each state. Utility scoring only to pick between attacks.
- **Event bus** (about 20 typed signals): `enemy_defeated`, `chord_formed`, `item_gained`, `dungeon_completed`, `world_flag_changed`.
- **World flags:** one dictionary, e.g. `dhunvale.canal_restored`. Scenes ask for flags as they load and change themselves.
- **Not a full ECS.** Entity counts are small; node composition is simpler.

### Restoration in practice
`dungeon_completed(d01)` → `GameState.set_flag("dhunvale.canal_restored")` → village scene swaps `RestorationStage` groups → schedules, music and shops read the same flag.

## 9. Scene management

`Main` holds `WorldRoot`, `UIRoot` and a persistent `Player`. `SceneDirector` loads with `ResourceLoader.load_threaded_request` while the gate animation plays, swaps scenes, then frees the old one. The animation loops if the load is late.

## 10. Saving

- JSON in `user://saves/`, with `version` and ordered migration functions.
- Contents: character, inventory, quests, flags, dungeon progress, clock, playtime. **IDs only**, never node paths.
- **Do not load saves as `.tres` files:** Godot resources can carry scripts, so a shared save could run code.
- Write to a temporary file, then rename; keep the last two backups.
- Autosave at bells, quest steps and gates. Three slots.

## 11. Testing

| Kind | Examples |
|---|---|
| Unit | Damage formula, XP curve, soft caps, save migration |
| Data checks | Unique IDs, no missing scenes, all Chords valid |
| Scene | Player can cross test course; dungeon run completes headlessly |
| Manual | Camera test, boss reads, style scene |

Debug tools from the start: teleport, set level, set flag, show hitboxes, slow motion.
