# 10 — Progression System

## 1. Four tracks

| Track | Grows by | Gives |
|---|---|---|
| **You** — level, skills | Everything you do | Options and moderate power |
| **Gear** | Dungeons, crafting | Moderate power, playstyle |
| **World** — Restoration | Clearing gates, helping people | New places, services, story |
| **Knowledge** | Practice, exploring | Field Notes, techniques, secrets |

Only the first two raise numbers.

## 2. Player journey

| Stage | Region | Tolls | Levels | Goal | Player feeling |
|---|---|---|---|---|---|
| Early | Dhunvale | 1 | 1–8 | Learn to read attacks; first Chord | "I can do this" |
| Early-mid | Mossgrave | 2 | 8–16 | Fill the skill bar, first exclusive skill form | "This is my style" |
| Mid | Skarn Heights | 3–4 | 16–24 | Specialise; third relic | "My build works" |
| Late-mid | Ozmir | 5 | 24–32 | Second loadout, try another Calling | "I can adapt" |
| Late | Whitehush | 5 | 32–40 | Master Reads and Variations | "I understand this" |
| Final | The Unwritten | 6–7 | 40–50 | Finish the story | "I know what this meant" |
| Endgame | Everywhere | 5–7 + Variations | 50 | Hard variants, collections, NG+ | "Let me try it this way" |

## 3. Numbers

Player values at a level, with on-level gear and no attribute points:

```
XP to next level = 100 + 40·L + 6·L²      (rounded to 10)
Health           = 200 + 22·(L − 1)
Power            = 20 + 4·(L − 1)          about 60% from weapon
Defence          = 20 + 3·(L − 1)
Enemy Defence    = 15 + 2·(L − 1)
```

| Level | XP to next | Total XP so far | Health | Power | Steady damage/s* |
|---|---|---|---|---|---|
| 1 | 150 | 0 | 200 | 20 | 12 |
| 8 | 800 | 2,660 | 354 | 48 | 27 |
| 16 | 2,280 | 13,740 | 530 | 80 | 39 |
| 24 | 4,520 | 39,280 | 706 | 112 | 50 |
| 32 | 7,520 | 85,440 | 882 | 144 | 58 |
| 40 | 11,300 | 158,340 | 1,058 | 176 | 65 |
| 50 | — | 296,450 | 1,278 | 216 | 73 |

*Average skill multiplier 1.3, attacking 55% of the time, against on-level Defence.*

From level 1 to 50, damage rises about six times and enemy health is set to match, so the *feel* stays steady while options grow.

### Where XP comes from

Rewards are a share of the current level's requirement, so the curve stays predictable:

| Source | Share | Typical count per region | Levels gained |
|---|---|---|---|
| Normal enemies | 2% | 100 | 2.0 |
| Elites | 10% | 8 | 0.8 |
| Main quests | 40% | 5 | 2.0 |
| Side quests | 15% | 8 | 1.2 |
| Discoveries | 3% | 25 | 0.75 |
| Dungeon first clear | 100% | 1–2 | 1–2 |
| **Total** | | | **about 7.75–8.75** |

This matches the 8 levels per region without grinding. The Unwritten spans 10 levels, so it needs more quests and two dungeons. Enemies 5+ levels below you give 25% XP.

## 4. Points

- 2 attribute points and 1 skill point per level from level 2: **98 and 49** in total.
- Respec free at any Memory Table.

## 5. Unlock rhythm

| Level | Unlock |
|---|---|
| 1 | Basic, dash, block, first skill |
| 2 | Second skill, attributes |
| 4 | Defence skill, skill tree |
| 6 | Third skill |
| 8 | Ultimate |
| 10 | Second passive |
| 15 | First exclusive skill form |
| 20 | Third passive |
| 25 | Second Calling |
| 30, 40 | More skill forms |
| 50 | Seventh Bell trials |

The Weaver's third Tone comes from the first dungeon's antechamber. In the MVP (level cap 8) the ultimate is absent until 1.0.

## 6. Ringer standing

Clearing tolls raises your bell's rank: *Cracked → Copper → Bronze → Silver → True → Silent.* This is recognition, not power: people greet you differently, harder contracts appear, and your bell visibly mends.

## 7. Reputation

Each village has four Restoration stages. Progress comes from its dungeon (large) and local quests (small). No daily tasks, no repeat errands.

## 8. Dungeon difficulty

| Setting | Changes |
|---|---|
| First visit | As designed |
| Variations 1–3 | New rules |
| Seventh Bell | New boss patterns, tighter telegraphs (never below the minimum) |

## 9. Balance checks

1. Normal enemy on-level: 3–5 s to defeat.
2. Boss time within ±25% of target for median testers.
3. No build more than 30% ahead of the median in test arenas.
4. Every level gives a choice.
5. Nobody has to repeat content to reach the next recommended level.
