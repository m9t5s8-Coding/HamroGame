# 12 — NPC and Interaction System

## 1. Three levels of NPC

| Tier | Share | Has |
|---|---|---|
| **Named** | 5–7 per village | Schedule, relationships, quests, portrait, reactions |
| **Neighbours** | 8–12 | Name, schedule, short reactive lines |
| **Passers-by** | A few | Path and ambient barks |

MVP: 5 named, 6 neighbours.

## 2. Schedules

Data-driven: a list of *time → place → activity*, with overrides for weather, Restoration stage and quests.

**Example: Mira Tol**

| Time | Before the canal | After |
|---|---|---|
| 06:00 | Sweeps a silent mill | Opens the sluice |
| 09:00 | Hand-grinds at the porch | Runs the mill |
| 13:00 | Tea with Jorun | The same, arguing about the noise |
| 17:00 | Walks the dry canal | Feeds herons |
| 20:00 | Hearth | Hearth; hums the finished song |
| Rain | Moves indoors, sets out buckets | Dances once, if she thinks she is alone |

Activities happen at **smart spots** (bench, stall, anvil) that own their animation and props. Away from the player, NPCs aren't simulated: on arrival they're placed where the schedule says.

Quest givers can always be found, day or night; at night you may knock.

## 3. Dialogue

- Camera frames both speakers. Portrait-free; faces do the work.
- Choices show **tone** (kind, curious, blunt) and never hide a consequence behind vague words.
- Lines are chosen by conditions, most specific first: `quest state → recent event → restoration → weather → default`.
- NPCs never repeat a line twice in a row; named NPCs have at least 12 non-quest lines per stage.
- Text can be fast-forwarded and re-read in a log.
- Short vocal sounds instead of full voice acting. Full voice is a future option.

## 4. Reactions

| Trigger | Example |
|---|---|
| Dungeon cleared | "Water! I'd forgotten it made a *sound*." |
| Your Calling | Children copy your casting pose |
| Outfit from another region | "Is that Kaathu dye? Don't stand near my laundry." |
| Low health | "Sit down before you fall down." |
| Running through a stall | An offended goat |
| Returning after a boss defeat | Jorun passes you tea, says nothing, then offers a hint |

## 5. Trading

Shops have a fixed core stock, a regional stock and one **odd item** that changes with the in-game day. No haggling except in Qasra, where it is a small bluffing game. Selling prices are the same everywhere to avoid busywork. Prices: [13](13_Economy_And_Rewards.md).

## 6. Relationships

NPCs know each other: family, friends, rivalries. Helping one can change another's lines. The player has no visible affection meter and there are no gift-grinding loops; trust grows through character quests.

## 7. Village events

| Event | Village | When |
|---|---|---|
| Kite festival | Tolli | After stage 3 |
| Canopy race | Kaathu | Rain-free afternoons |
| Haul day | Lhamring | Cable car arrivals |
| Moving day | Qasra | Each relocation; you may ride along |
| Lamp night | Isveil | Clear nights |
| Telling hour | Last Margin | Every dusk |

Each repeats, and changes with Restoration, so there is no fear of missing out.

## 8. Interaction system

One button, one prompt. The best candidate is scored by distance, angle to camera and priority (quest > person > item > scenery). Everything interactive has a component with `prompt`, `can_interact()` and `interact()`. Interactables react slightly when approached, so prompts needn't float everywhere.
