# 06 — Player Character

## 1. Who you are

A **Ringer**: someone who can hear Stillgates. You arrived in Tolli as a child with no memory and a small cracked bell. Players choose the name; NPCs mostly say "Ringer". The character has expressions, gestures and short text replies, but no full voice.

## 2. Creation

| Option | MVP | 1.0 | Full |
|---|---|---|---|
| Body type | 1 | 2 | 3 + height slider |
| Skin tones | 6 | 10 | 14 |
| Hairstyles | 3 | 10 | 24 |
| Hair colour | 8 | 12 + tips | Free, within palette limits |
| Eyes | 2 shapes, 6 colours | 5 / 10 | 9 / free |
| Extras | — | Freckles, scars, glasses | Prosthetics, tattoos |
| Outfits | 2 | 10 | 30+ |

All options are available to every body type. Everything can be changed later at any inn mirror, free.

**Hair** is chunky and sculpted with 2–4 spring bones. **Outfits** split into head, torso, legs, cloak; dyes in three channels.

## 3. Attributes

Five that players raise; the rest come from them or from gear.

| Attribute | Raises | Per point |
|---|---|---|
| **Vigor** | Health | +1% max Health |
| **Might** | Basic attacks, Composure damage | +1% weapon damage, +0.5% Composure damage |
| **Attunement** | Tone skills, Chord size and duration | +1% skill damage, +0.5% Chord duration |
| **Breath** | Skill resource | +1% max Breath and regeneration |
| **Resolve** | Defence, stamina | +1% Defence, +0.5% max stamina |

Derived: movement speed (base 6 m/s, bonus capped at +15%), critical chance (base 10%, cap 40%, ×1.6 damage), cooldown reduction (cap 25%).

### Why no single attribute wins

1. **Soft caps:** points 1–20 count fully, 21–40 half, 41+ a quarter. Sixty points in one stat act like 35.
2. **Different jobs:** Might breaks Composure; Attunement holds the field; without Breath neither can be used often.
3. **Hard caps** on crit, cooldown and speed.
4. **Diminishing defence:** damage taken = 100 / (100 + Defence).
5. **Budget:** two points per level, 98 in total: enough for two strengths and a support.

Example: *Storm Weaver* 40 Attunement, 30 Breath, 28 Vigor. *Bell-breaker* 40 Might, 35 Resolve, 23 Vigor.

## 4. Growth

- **Level (1–50):** two attribute points and one skill point each, from level 2.
- **Calling:** chosen in Tolli; others learned later and swapped at any Ringers' Hall. Your level is shared, so trying a new Calling is cheap.
- **Respec:** always free.
- Equipment: [13](13_Economy_And_Rewards.md).

## 5. Titles and achievements

Titles come from deeds and are quoted by NPCs: *Who Rang Back* (use Ondru's Read three times), *Soft-Footed* (cross the Choir unheard), *Honest Buyer* (finish Qadim without theft). Some give a small village perk, such as a free tea. None give combat power.

## 6. Animation list

| Set | MVP clips |
|---|---|
| Locomotion | Idle, walk, run, sprint, stop, turn |
| Air | Jump, fall, land light, land heavy, mantle |
| Combat | 4-hit combo, heavy, air attack, dash ×4 directions, block, parry |
| Skills | 5 casts (1 per skill, plus shared channel) |
| Reactions | Hit light, hit heavy, knockdown, rise, defeat |
| World | Interact, pick up, ring bell, drink |

About 35 clips. Other Callings reuse locomotion and reactions and add roughly 14 each. One shared humanoid skeleton serves the player and all human NPCs.

## 7. Supporting cast

| Character | Role | Want | Secret |
|---|---|---|---|
| **Mira Tol** | Miller of Tolli, foster parent | To keep you home | Remembers finding you at a gate |
| **Jorun Vask** | Ringer captain, one-handed | To retire honourably | Once left a partner inside |
| **Pell** | Young cartographer | To draw a true map | Their maps are changing by themselves |
| **Ishaan of Qasra** | Caravan judge | A just settlement | Descends from the seller |
| **Sister Eyr** | Lamp-keeper of Isveil | To learn whose lamp she tends | It is for Hiemra |
| **Aumen** | Regent | To spare everyone | Is losing his own memories |
