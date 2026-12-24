# 19 — Endgame and Core Loop

## 1. Core loop

```
 Notice something  ->  Follow it  ->  Meet people / find Testimony
        ^                                      |
        |                                      v
 New place opens                      Hear a gate toll
        ^                                      |
        |                                      v
 World is restored <- Beat the Keeper <- Learn the dungeon's rule
        |
        +--> New skill, relic or shortcut --> try a new build
```

| Length | Loop | Hook |
|---|---|---|
| 30 seconds | Read, place, strike, break | It feels good |
| 5 minutes | Spot, reach, discover | "What's that?" |
| 45 minutes | A gate from toll to return | "What did they forget?" |
| Several sessions | A region restored | "Look what I did" |
| Whole game | Truth about yourself | "Who am I?" |

**Why repeat it?** Each dungeon has a different rule, each result changes a place you know, and each region changes how you move.

**Against repetition:** kite runs, village events, sketching animals, night fishing, Lost Names, hermit challenges, decorating your loft in Tolli. After each dungeon the story provides a quiet stretch with no required combat.

## 2. Endgame activities (full vision)

| Activity | What is new, beyond health |
|---|---|
| **Variations** | Stack up to three rule changes |
| **Seventh Bell bosses** | New phase and altered Read; Ondru tolls in odd rhythms, Sylvane's singers lie |
| **Driftgates** | Rooms from two dungeons joined, so their mechanics mix |
| **Secret dungeon: The Seventh Shelf** | Opened with all Lost Names; no combat; the story of the seventh Keeper |
| **Wandering Keepers** | Optional world bosses that alter a region while present: rain that falls up, a day-long dusk |
| **Jorun's Trials** | One-room skill tests with fixed loadouts, bronze to true bell |
| **Calling mastery** | One hard lesson per Calling, rewarding a new animation style |
| **Field Journal** | Complete creatures, songs, names |
| **The Long Table** | Bring characters from all villages to one feast; 100% finale |

## 3. New Game Plus — *Second Ringing*

Keep Callings, skills, relics and looks. Changes: NPCs feel a faint déjà vu, some Testimonies show Aumen's side, enemies appear in new mixes, bosses start in phase 2 with a new final phase, and one conversation with Aumen is only possible because *you* remember.

## 4. Rewards at the top

Looks, titles, sidegrade relics, home objects and lore. **No exclusive power** and no gear-score ladder. Endgame relics change playstyle, for example: *"Your Clear Moments last twice as long, but you cannot block."*

## 5. Multiplayer (future)

| Stage | Feature |
|---|---|
| MVP, 1.0, full vision | Single-player only |
| Expansion A | 2–3 player co-op dungeons, hosted by one player; invite friends |
| Expansion B | Shared village visits, group Wandering Keepers |
| Not planned | PvP, MMO servers, trading |

**Co-op design:** each player gets their own loot and XP; story progress is the host's, and guests may skip matching dungeons later; Clear Moment gives the free skill without slowing time.

**What we do now to keep that possible:** route damage and world changes through one place, never assume `get_player()` is the only one inside combat code, and use IDs in saves. We do *not* write network code yet. Adding co-op later will still be a large job.

The main game never needs a connection.
