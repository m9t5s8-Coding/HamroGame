# 20 — Development Roadmap

## About timing

No calendar dates are given: they would be guesses until we know who is working and how often. **Relative size** is shown instead (S < M < L < XL). Measure Phase 1, then estimate the rest from it.

Code can move quickly with AI help. **Art, animation, music, level tuning and playtesting are the real bottlenecks**, and need human eyes and hands.

```
P1 Feel -> P2 Core systems -> P3 Tolli and valley -> P4 Cistern
        -> P5 Complete systems = MVP DONE -> P6 Expand to 1.0 -> P7 Polish
```

## Phase 1 — Core prototype (M)

- **Objective:** prove that moving and fighting feel good in a grey room.
- **Features:** run, jump, dash, camera with lock-on, 4-hit combo, Cast Field (Tide), one Puddlekin, Composure, hit-stop, debug menu.
- **Depends on:** nothing.
- **Deliverables:** playable test arena; tests for damage and stats.
- **Challenges:** camera in tight spaces; responsiveness against animation.
- **Done when:** camera test passes; 3 of 5 testers keep fighting after being told they can stop.

## Phase 2 — Core gameplay (L)

- **Objective:** a small but real combat system.
- **Features:** remaining MVP skills, 3 Tones and 3 Chords, Bellhusk and Reedback, attack turns, parry and Clear Moment, levels, basic inventory, dialogue, interaction.
- **Depends on:** Phase 1 feel being approved.
- **Deliverables:** arena with three encounters and an NPC.
- **Challenges:** readable Chords; AI cooperation.
- **Done when:** testers form a Chord on purpose without prompting; a new skill can be added by data alone.

## Phase 3 — Overworld (L)

- **Objective:** a place people want to walk around.
- **Features:** Dhunvale terrain, Tolli greybox then first art pass, 11 NPCs with schedules, day/night, rain, quests 1–3, gate, gate transition.
- **Depends on:** interaction, dialogue, inventory; shader and style scene; Blender or CC0 assets.
- **Deliverables:** walkable valley from Tolli to the gate.
- **Challenges:** art consistency; terrain workflow; loading.
- **Done when:** nothing-happens gaps stay under 40 s; testers find the gate without a marker; within performance budget.

## Phase 4 — Dungeon (L)

- **Objective:** one complete, excellent dungeon.
- **Features:** Cistern's ten beats, water levels, checkpoints, Verdigris Warden, Sluice Twins, Ondru in three phases, completion, restored canal.
- **Depends on:** Phases 2 and 3.
- **Deliverables:** gate-to-return loop.
- **Challenges:** water puzzle states; boss animation; fairness.
- **Done when:** the boss acceptance test passes and first clear takes 20–30 minutes.

## Phase 5 — Game systems (M) → **MVP complete**

- **Objective:** make it a whole small game.
- **Features:** 9-node tree, save/load, equipment, relics, crafting, full UI, audio pass, settings, accessibility basics, tutorial flow, quests 4–5.
- **Depends on:** Phase 4.
- **Deliverables:** a **60–90 minute public demo**.
- **Challenges:** save migration; UI on gamepad.
- **Done when:** strangers finish it unaided, and most ask for more.

> **Decision gate.** If the demo isn't fun, fix it or change direction here. Do not start Phase 6 out of momentum.

## Phase 6 — Content expansion (XL)

- **Objective:** version 1.0.
- **Order:** Mossgrave + D2 → Bellguard → glide and climbing → Skarn + D3 → Duskbinder → D4 → Act 3 ending → Variations.
- **Depends on:** proven tools from Phases 3–5.
- **Deliverables:** 3 regions, 4 dungeons, 3 Callings.
- **Challenges:** content volume; keeping quality level.
- **Done when:** each region passes the same tests as Dhunvale. Measure the first region; if it takes more than expected, cut scope, not quality.

*Regions 4–6, dungeons 5–8 and the other four Callings follow only if 1.0 succeeds.*

## Phase 7 — Polish (L)

- **Objective:** make it dependable and beautiful.
- **Features:** optimisation, animation and effect polish, lighting, balance, localisation, bug fixing, store page.
- **Depends on:** content lock.
- **Deliverables:** release build.
- **Challenges:** hardware variety; knowing when to stop.
- **Done when:** no known crashes or progress blockers; targets in [18](18_Performance_Optimization.md) met; full playthrough on minimum hardware.

*Light polish and playtests happen in every phase.*

## Main risks

| Risk | Sign | Response |
|---|---|---|
| **Scope** | Building region 2 before region 1 is fun | Decision gate; tier labels |
| Art volume | Greybox for too long | Kits, shared skeleton, CC0 stand-ins |
| Combat feel | "Floaty", "unfair" | Stay in Phase 1 |
| Chords confuse | Used only by accident | Fewer, clearer; teach in dungeon |
| Add-ons break on engine update | Upgrade errors | Stay on 4.7 until MVP; wrappers |
| Losing work | No history | **Use Git from day one** |

## Working rhythm

Playable build at the end of every work session · one outside playtest per phase at least · anything unused after two playtests is cut.
