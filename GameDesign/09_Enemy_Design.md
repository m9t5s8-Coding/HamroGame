# 09 — Enemy and Creature Design

## 1. What enemies are

**Stray** creatures are things the Hush has half-forgotten: animals, tools and people reduced to one habit. Each enemy is built around **one habit**, which is both its lore and its behaviour. Defeated, they dissolve into a short sound, not gore.

## 2. Roles

| Role | Question it asks the player | Count per fight |
|---|---|---|
| Swarmer | Can you handle many? | 3–6 |
| Skirmisher | Can you track me? | 1–2 |
| Shooter | Can you reach me? | 1–2 |
| Shield | Can you break me? | 1 |
| Helper | Do you notice who matters? | 0–1 |
| Disruptor | Can you adapt? | 0–1 |
| Elite | Can you do it all? | 0–1 |

**Encounter recipe:** two roles make a fight, three make a hard fight. New enemies always appear alone first.

## 3. Baseline numbers (on-level)

| Type | Health at Lv 1 / 8 / 16 / 24 | Composure | XP (share of current level) |
|---|---|---|---|
| Normal | 90 / 190 / 285 / 360 | 40 | 2% |
| Elite | 400 / 850 / 1,250 / 1,580 | 150 | 10% |
| Mini-boss | about 40% of the dungeon boss | 250 | 25% |
| Boss | see [05](05_Boss_Design.md) | 400 | in dungeon reward |

Swarmers have 40% of normal health.

## 4. Bestiary

### Dhunvale
| Enemy | Role | Look and habit | Abilities | Counter | Drops |
|---|---|---|---|---|---|
| **Puddlekin** (MVP) | Swarmer | Knee-high water blob wearing a lost household object; it hoards | Hop, splash, merges with neighbours | Volt chains through them | Clay, lost objects |
| **Bellhusk** (MVP) | Shield | Walking bronze bell on thin legs; it guards | Frontal guard, ring stun | Circle behind, heavy, Volt when wet | Copper |
| **Reedback** (MVP) | Shooter | Heron-like, reed crest; it watches | Dart volley, flutters away | Gale deflects; close in | Reeds |
| **Thornling** | Skirmisher | Hedgehog of briars; it borders | Roll charge | Sidestep into walls | Thorns |
| **Verdigris Warden** (MVP) | Elite | Armoured sentry; it patrols | Halberd sweep, armour, call | Wet it, shock it | Upgrade material |

### Mossgrave
| Enemy | Role | Habit and abilities | Counter |
|---|---|---|---|
| Mosswolf | Skirmisher | Listens; flanks towards noise | Lure with sound |
| Sporecap | Helper | Heals and hides allies in spores | Kill first; Gale clears cloud |
| Barkguard | Shield | Becomes a tree when unobserved | Ember, or stare at it |
| Lurevine | Disruptor | Mimics a treasure chest, pulls | Look for the missing shadow |

### Skarn
| Enemy | Role | Habit and abilities | Counter |
|---|---|---|---|
| Cragram | Skirmisher | Charges uphill to claim height | Take high ground |
| Gustwing | Shooter | Pushes you with gusts | Fight away from edges |
| Slateback | Shield | Rolls up, reflects shots | Flip with a heavy |
| Forge-husk | Elite | Hot: fast. Cold: armoured | Change its temperature |

### Ozmir, Whitehush, the Unwritten
| Enemy | Role | Habit and abilities | Counter |
|---|---|---|---|
| Dunefin | Skirmisher | Swims in sand, leaps | Stand on stone |
| Glasswasp | Swarmer | Focuses sunlight into beams | Fight in shade |
| Hollow Vendor | Disruptor | Offers a trade, then attacks | Pay, refuse or steal |
| Sandwright | Helper | Builds cover for others | Tide collapses it |
| Rimehound | Swarmer | Hunts the warmest target | Decoy fire |
| Palewalker | Skirmisher | Moves only when unobserved | Keep it on camera |
| Icebound Pike | Disruptor | Strikes up through ice | Watch the shadow |
| Blank | Disruptor | Copies your last skill | Use a weak skill first |
| Eraser | Shield | Removes fields | Bait, then cast |
| Misprint | Elite | Two known enemies fused | Use both counters |
| Footnote | Swarmer | Dozens, tiny, slow you | Area effects |

## 5. Behaviour by place

The same enemy acts differently by setting: Mosswolves are timid by day and hunt at night; Puddlekins shrink in sun and merge in rain; Bellhusks follow a patrol outdoors and a rhythm in the Cistern. Enemies interact with one another: wolves chase wildlife, Vendors avoid Collectors.

**Leash:** return home after 35 m, recovering health. **Alert:** calls carry 15 m, never through walls.

## 6. Animation needs

| Tier | Clips |
|---|---|
| Swarmer | 8: idle, move, notice, 2 attacks, hit, Opening, defeat |
| Standard | 12: adds directional hits, turn, special |
| Elite | 18 |
| Boss | 30–45 |

Four shared skeletons (small hopper, quadruped, biped, flyer) cover most enemies.

## 7. Peaceful wildlife

| Animal | Region | Behaviour |
|---|---|---|
| Terrace goats | Dhunvale | Climb onto anything, including you when seated |
| Glowflies | Dhunvale | Gather near secrets at night |
| Moolu | Mossgrave | Lead patient followers to food |
| Great cat | Skarn | Rare; appears if you stay still |
| Sail lizards | Ozmir | Race you across dunes |
| Snow owls | Whitehush | Circle warm places |
| Paper cranes | Unwritten | Unfold into Testimonies |

Wildlife gives no combat reward. Watching or sketching it fills the **Field Journal**. Ambient animals use very cheap logic: wander, flee, perch.
