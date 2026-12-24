# 16 — UI / UX Specification

## 1. Principles

1. **Eyes on the world.** The HUD fades when not needed.
2. **One glance, one answer.**
3. **Three presses** at most to anything.
4. Keyboard/mouse and gamepad are equals; prompts switch automatically.

## 2. HUD

```
 +--------------------------------------------------------------+
 | Quest line (fades)                        Compass strip      |
 |                                                              |
 |               [ Boss name  ======health======  ]             |
 |               [            ---composure---     ]             |
 |                                                              |
 |                          (player)                            |
 |                                                              |
 | HEALTH ==========                                            |
 | BREATH ======                    [Q] [E] [R]  [F] (X)        |
 | flasks o o o                      skills    guard  ult       |
 +--------------------------------------------------------------+
   XP: thin line at bottom edge, shown only when gained
   Stamina: small arc beside the character, only while in use
```

| Element | Behaviour |
|---|---|
| Health | Lost part drains after 0.5 s; below 25% soft pulse and quiet heartbeat |
| Breath | Segments; the bar flashes when a skill can't be afforded |
| Skill icon | Radial wipe, seconds number, brief shine when ready |
| Chosen Tones | Two shape icons above skills |
| Ultimate | Bell that fills; rings once when ready |
| Enemy bars | Only after damage or lock-on; Composure beneath |
| Boss bar | Name, title, phase notches |
| Quest tracker | One quest, one sentence; hold a key to show the direction |

## 3. Screens

| Screen | Contents | Tier |
|---|---|---|
| **Main menu** | Live view of Tolli in its current Restoration state; Continue first | MVP |
| **Pause** | Resume, Journal, Settings, Save and quit | MVP |
| **Settings** | Video, audio, controls, camera, accessibility | MVP |
| **Inventory** | Tabs: Gear, Materials, Key items; compare on focus | MVP (basic) |
| **Character** | Model, attributes with a preview of each point's result | MVP |
| **Skill tree** | A tapestry; bought nodes weave threads. Video preview, free respec | MVP (9 nodes) |
| **Gate panel** | Tolls, level, Tones, goals, rewards | MVP |
| **Rewards** | Restored memory first, then goals, then items | MVP |
| **World map** | Hand-drawn by Pell, fills in as you go; own pins | 1.0 |
| **Journal** | Quests, Testimonies, Field Notes, creatures | 1.0 |
| **Wardrobe** | Looks and dyes | 1.0 |
| **Shop / Craft** | List, owned count, result preview | 1.0 (MVP: Tolli only) |

## 4. Key flows

- **First five minutes:** no menus. Movement, camera and Gale are taught by freeing the kite.
- **Defeat:** 1 s slow fall → "The bell still rings" → last Echo Bell. Under 5 s from defeat to control.
- **Level up:** short chime and a small mark; never interrupts.
- **Dungeon result:** the restored place is shown before any numbers.

## 5. Style

| Item | Spec |
|---|---|
| Panel | `#1B2238` at 90%, paper grain, bronze line `#C8965A` |
| Text | `#F5EFE0`; minimum 24 px at 1080p; contrast 4.5:1 or better |
| Fonts | Rounded humanist for text; light brush serif for titles (open licence). Must cover Latin; Devanagari if localised to Nepali |
| Motion | 0.12–0.2 s, thread-like ease; can be reduced |
| Icons | Solid silhouettes, one accent colour |

## 6. Default controls

| Action | Keyboard / mouse | Gamepad (Xbox) |
|---|---|---|
| Move / camera | WASD / mouse | Sticks |
| Jump | Space | A |
| Dash | Shift | B |
| Basic / heavy | LMB / hold RMB | X / Y |
| Skills 1–3 | Q E R | LB, RB, LT |
| Guard | F | RT |
| Ultimate | X | LB + RB |
| Lock on | MMB | Right stick press |
| Interact | C | D-pad up |
| Flask | V | D-pad down |
| Swap Tone | Tab | D-pad left / right |
| Map / pause | M / Esc | View / Menu |

## 7. Accessibility checklist

Full remapping · hold or toggle · text size 100–150% · captions with speaker and direction · colour-blind-safe shapes · high-contrast warnings · shake, flash and motion sliders · game speed 70–100% · auto-parry (Story) · no timed button-mashing.
