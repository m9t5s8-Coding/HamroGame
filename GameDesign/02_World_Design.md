# 02 — World Design

## 1. Two dimensions

| | Tarava (overworld) | The Hush (dungeon realm) |
|---|---|---|
| What it is | The living world | Where forgotten things went |
| Space | Open, continuous regions | Authored, instanced interiors |
| Light | Sun, weather, day and night | Lit only by the memory itself |
| Sound | Birds, wind, people | Muffled; sound returns as you progress |
| Time | Moves | Stuck at the moment of forgetting |
| Danger | Mostly optional | The point |

**Transition.** Stand at a Stillgate and strike it with your **waking bell**. It tolls its rank, colour drains outward from the gate, and you step through a film of still water. The gate animation (about 4 s) hides the load. Leaving reverses it: colour floods back.

**The realms affect each other.**
- *Hush → Tarava:* clearing a dungeon restores something physical. Uncleared gates cause local **Fading**: signs go blank, birds stop singing.
- *Tarava → Hush:* people's recollections, gathered as **Testimonies**, open side rooms inside the matching dungeon. Talking to villagers therefore pays off underground.

## 2. Geography

Tarava is one river system. The river **Anhad** rises in the mountains and everything follows from it.

```
                 WHITEHUSH (5)
                 frozen plateau
                       |
   THE UNWRITTEN ---- SKARN HEIGHTS (3)
        (6)            peaks, waterfalls
   blank coast             |   \
        |                  |    \
        |          MOSSGRAVE (2)  OZMIR (4)
        |          forest basin   rain-shadow desert
        |                  |
        +----------- DHUNVALE (1)
                     terraced valley
```

- The Skarn peaks block rain, which is why Ozmir is desert to the east.
- Meltwater feeds Mossgrave, then Dhunvale's terraces.
- The Unwritten was the river's delta. It is visible from the first hilltop as a pale gap on the horizon.

**Landmark rule:** from any high point the player sees one landmark each from two other regions.

**Target size:** about 600–800 m across per region, roughly two minutes at a sprint. Terrain folds, height and ruins make it feel larger.

## 3. Layout rules

1. **Triangles at three scales** (from our Zelda research): peaks to navigate by, hills that hide what is behind, rocks that vary your step.
2. **Three lures.** From any junction, show three things of different pull: a landmark, an oddity, a comfort (smoke, light).
3. **Loops, not dead ends.** Every path returns by a shortcut or a glide.
4. **30–40 second beat.** Walk the route; if nothing happens in that time, add or shorten.

### Connections and soft gating

| Route | Opens when |
|---|---|
| Dhunvale → Mossgrave | Ondru's dungeon restores the canal, floating the river barge |
| Mossgrave → Skarn | The root-bridge regrows after dungeon 2 |
| Skarn → Ozmir | The cable road runs again after dungeon 3 |
| Skarn → Whitehush | Heat from the relit forge (dungeon 4) opens the pass |
| Whitehush + Ozmir → Unwritten | Both regions' memories give the coast enough "ink" to stand on |

Skilled players can slip past some gates early by climbing or gliding. That is allowed; enemies there are simply dangerous.

## 4. Exploration

| Mechanic | Behaviour | Tier |
|---|---|---|
| Walk, run, jump | Coyote time 0.12 s, jump buffer 0.15 s | MVP |
| Sprint, dash | Stamina only drains in combat | MVP |
| Interact, collect | One button, one prompt at a time | MVP |
| Ledge mantle | Up to 2.2 m, automatic | MVP |
| Updraft + glide (**Kite-cloak**) | Granted after dungeon 1 | 1.0 |
| Climbing | Marked surfaces only: roots, nets, carved holds | 1.0 |
| Swimming | Surface; diving in Whitehush only | 1.0 / full |
| Ziplines, cable road | Skarn | 1.0 |
| Sand-skimming | Ozmir | Full |

**Why marked climbing?** Climb-anywhere would erase the dungeon and cliff layouts and multiply level testing.

### Discoveries

- **Humming Stones** (12 per region): play a short tune back; each adds a little maximum stamina, up to a cap.
- **Testimonies** (8–10 per region): memories told by people or found in objects; open dungeon side rooms.
- **Lost Names** (5 per region): unmarked graves, boats, bridges. Work out the name from clues nearby.
- **Hush pockets:** 2–3 minute mini-caves with one puzzle and one chest.
- **Kite runs:** gliding courses, cosmetic rewards.

No map-wide icon spam. The map records what you have *seen*, and players may place their own pins.

### Fast travel
Each village has a **Wakebell**, plus two or three wayside bells per region. Ring one once to link it. Free, from any safe spot. Available in 1.0; the MVP map is small enough without it.

### Day and night
A full day is **24 real minutes** (15 day, 3 dusk/dawn, 6 night). Night changes who is about, what creatures hunt and which flowers glow. Resting at a hearth skips time. No quest needs real-time waiting.

### Weather
Weather is a tool: rain soaks everything (Tide abilities spread, Ember fades quickly), storms charge metal, fog hides you, wind lengthens glides. Each region has 3–4 states. MVP has clear and rain.

## 5. Build order

1. Move, jump, dash, camera → 2. interaction → 3. one terrain with rain → 4. gate transition → 5. glide → 6. climbing → 7. fast travel → 8. swimming and regional movement.

## 6. Villages: shared systems

| Service | Who provides it | Notes |
|---|---|---|
| Ringers' Hall | Guild for gate explorers | Quests, titles, training, Memory Table (respec) |
| **Tollboard** | Outside the Hall | Known gates: rank, theme, cleared goals, reward preview |
| Hearth | Inn or shared fire | Full recovery, time skip, save |
| Mender | Healer | Refills healing flasks, sells remedies |
| Craft station | Local craft | Different specialty in each village |
| Trader | Market | Regional stock; changes with Restoration |
| Wakebell | Centre | Fast travel, respawn |

### How they differ

| Village | Built because | Livelihood | Activity | Craft specialty |
|---|---|---|---|---|
| Tolli | Terraces and canals | Barley, milling | Kite fighting | Cloaks, flasks |
| Kaathu | Safety from flood and beasts | Dye, resin, honey | Canopy races | Wood charms, bows and staves |
| Lhamring | Wind and trade | Rope, metal, tea | Rope-lift haul contests | Metal, weapons |
| Qasra | Following water | Trading, glass | Night market haggling | Glass lenses, Tone gems |
| Isveil | Fish and lake ice | Fishing, lanterns | Under-ice lantern fishing | Lanterns, warm gear |
| Last Margin | Refusing to leave | Record keeping | Rebuilding by describing | Relic repair |

### Restoration
Each village has **four stages**, driven by its dungeon and a few local quests. Each stage changes architecture, music layers, NPC routines and shop stock. Tolli: *dry canal → running water → turning mill → lantern festival.*
