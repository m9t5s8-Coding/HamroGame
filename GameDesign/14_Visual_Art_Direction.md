# 14 — Visual Art Direction

## 1. Statement

**"A hand-painted toy theatre with real weather."** Chunky simple shapes, clean painted colour, soft two-step shading, atmospheric light. Approachable like Blox Fruits, with much richer light and landscape.

## 2. Five rules for consistency

1. **One shader family** for characters, props, terrain and enemies: two light bands, soft edge, tinted shadow, optional rim.
2. **Shadows are coloured**, never grey or black. Each region sets its shadow hue.
3. **Large shape → medium shape → one small accent.** No surface noise.
4. **Painted gradients, not photo textures.** No photoscans or realistic asset packs, ever.
5. **Saturation is a budget:** background 30–50%, playable space 50–70%, characters 70–85%, magic and warnings 90–100%.

Anything new is viewed beside the player character in the **style test scene** before it is accepted.

## 3. Characters

| Part | Direction |
|---|---|
| Proportion | 5.5 heads tall; children 4; elders 5 |
| Anatomy | Simplified planes; slightly large hands and feet for readable action |
| Face | Smooth, small nose, soft chin; normals edited for clean shadows |
| Eyes | Large, flat painted iris, one highlight; expressions by texture swap plus blend shapes |
| Hair | 5–9 solid clumps, no strands; painted highlight band |
| Outfits | One signature shape each: oversized cloak collar, bell on the hip |
| Outline | Thin, coloured, on characters only; fades by 15 m |

**Budgets:** player 12–15k triangles, named NPC 8–10k, normal enemy 4–8k, boss 25–40k.

**Silhouette test:** every Calling, enemy and boss recognisable in solid black at 64 px.

## 4. Environment

- **Modelling:** bevelled edges, slightly tapered walls, nothing perfectly straight. Modular kits on a 2 m grid, about 30 pieces per village.
- **Terrain:** 4–5 painted layers; cliffs are sculpted meshes placed over it.
- **Vegetation:** big leaf clusters with rounded normals, so trees shade as volumes; grass takes the ground's colour at its base.
- **Water:** two-tone depth colour, painted foam lines, stylised ripples. Hush water is perfectly still.
- **Sky:** painted gradient with layered, slow-moving cloud cards; stars drawn as small bells in the Hush.
- **Light:** one sun, baked or probe-based ambient, coloured fog for depth.

## 5. Region palettes

| Region | Main | Support | Accent | Shadow |
|---|---|---|---|---|
| Dhunvale | `#7DBB57` | `#F2C14E` | `#E4572E` | `#4A5A8C` |
| Mossgrave | `#2F7F5F` | `#C8D96F` | `#F08A4B` | `#3B2F63` |
| Skarn | `#2A9D9A` | `#B5523B` | `#F4F1E8` | `#2C3E66` |
| Ozmir | `#F0A868` | `#3D3B8E` | `#5FD3C4` | `#5B3A6E` |
| Whitehush | `#CFE6F5` | `#E8A9B8` | `#FFC45C` | `#4C6A9C` |
| Unwritten | `#F5F2EA` | `#22223B` | Any remembered colour | `#8D89A6` |
| The Hush | `#1F3A4D` | `#4FB3A5` | `#FFD98A` | `#151A33` |

**Tone colours and shapes** (colour never carries meaning alone):

| Tone | Colour | Shape |
|---|---|---|
| Ember | `#FF6B35` | Teardrop |
| Tide | `#2EA8E0` | Curl |
| Frost | `#A8E6F0` | Hexagon |
| Gale | `#8FE3B0` | Sweep line |
| Root | `#6BA539` | Leaf |
| Stone | `#C09A6B` | Block |
| Volt | `#B78CFF` | Zigzag |

**Enemy warnings are always hot magenta `#FF2E7E`**, reserved for that use.

## 6. Magic effects

1. **Drawn shapes first:** mesh ribbons and flat cards with painted textures. Particles only as garnish.
2. Shapes update at **12 fps** while motion stays smooth, for a hand-drawn feel.
3. Three beats: sharp start, bold hold (2–3 frames), quick breakup into the Tone's shape.
4. At most three colours plus white per effect.
5. Clear centre: the character and the warnings must stay visible.

## 7. Interface look
Dark ink-blue panels with paper texture, thin bronze edges, bell and thread motifs. Details in [16](16_UI_UX_Design.md).

## 8. Visual references to collect

These are search directions for a mood board of real places and materials; **no concept art has been produced yet.**

| Place | Look at | Take |
|---|---|---|
| Dhunvale | Himalayan and Ifugao rice terraces, carved timber balconies | Stepped rhythm, warm wood |
| Mossgrave | Yakushima forest, living root bridges of Meghalaya | Scale, woven roots |
| Skarn | Zhangjiajie pillars, Himalayan cliff monasteries | Verticality, clinging buildings |
| Ozmir | Wadi Rum, wind towers of Yazd, Persian glass mosaics | Shade, glitter |
| Whitehush | Lake Baikal ice, Icelandic turf houses | Clear ice, heavy roofs |
| Unwritten | White Sands, unfinished watercolours | Emptiness with edges |
| D1 Cistern | Basilica Cistern, Indian stepwells | Columns, descending geometry |
| D2 Choir | Gothic vaults, strangler figs | Grown architecture |
| D3 Glasswind | Naica crystal cave, prisms | Giant facets |
| D4 Anvil | Basalt columns, old steelworks | Scale, heat glow |
| D5 Qadim | Kolmanskop's sand-filled houses, covered bazaars | Buried rooms |
| D6 Court | Ice hotels, rococo ballrooms | Cold and pink |
| D7 Works | Letterpress shops, tiled hospitals | Clean, slightly wrong |
| D8 Archive | Trinity College library, M. C. Escher | Impossible shelves |

Architecture should *borrow structure*, not copy sacred objects or symbols. Where a living culture is the source, have someone from it review the result.

## 9. Asset approach

1. **Greybox** with primitives until the game is fun.
2. **Stand-ins:** CC0 low-poly packs, all re-shaded with our shader and palette.
3. **Final:** custom models, made in Blender, starting with the player, Tolli and Ondru.

Record the licence of every outside asset in `assets/LICENSES.md`.
