# 18 — Performance and Optimisation

Godot guidance here comes from the official [3D optimisation page](https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html). Budgets are our own targets and must be confirmed by profiling.

## 1. Targets

| | Development PC (RTX 3060 Laptop) | Minimum goal (GTX 1060 class) |
|---|---|---|
| Resolution | 1440p, High | 1080p, Low |
| Frame rate | 60 fps, no drops below 50 | 60 average, 45 worst |
| Video memory | Under 4 GB | Under 3 GB |
| System memory | Under 6 GB | Under 5 GB |
| Gate transition | Under 4 s | Under 8 s |
| Cold start | Under 15 s | Under 30 s |

**Frame budget (16.6 ms):** render 9 · scripts 2.5 · physics 1.5 · animation 1.5 · reserve 2.1.

## 2. Scene budgets

| Item | Overworld | Dungeon | Boss |
|---|---|---|---|
| Draw calls | 1,500 | 1,000 | 800 |
| Visible triangles | 1.5 M | 1 M | 1 M |
| Active enemies | 12 | 8 | Boss + 4 |
| Animated NPCs nearby | 15 | 2 | 0 |
| Shadow-casting lights | Sun + 2 | 4 | 4 |
| Tone fields | 6 | 6 | 6 |
| Live particles | 2,000 | 2,000 | 3,000 |

## 3. Techniques

| Technique | How in Godot | When |
|---|---|---|
| Frustum culling | Automatic; keep meshes reasonably sized | Always |
| Occlusion culling | `OccluderInstance3D` on cliffs, village walls, dungeon rooms | Phase 3 |
| Mesh LOD | Generated on import | Automatic |
| Visibility ranges (HLOD) | House cluster becomes one mesh at 80 m | Phase 6 |
| Instancing | Same mesh + material batches automatically in Forward+ | Always |
| MultiMesh | Grass, reeds, rocks, split into 16–32 m cells | Phase 3 |
| Pooling | Projectiles, hit effects, damage numbers, fields | Phase 2, if profiling shows spikes |
| Threaded loading | `ResourceLoader` threaded requests | Phase 3 |
| Texture limits | 1K normal, 2K hero, atlases for kits; compressed in VRAM | Always |

**Transparency is the main risk for this art style.** Transparent surfaces sort back to front and don't batch as well. Leaves use alpha *scissor*; large effects are solid or dithered; keep only 2–3 transparent layers on screen.

**Shader hitches:** compile effect materials during loading by showing each once off-camera.

## 4. World streaming

- One region at a time plus a low-detail horizon mesh of its neighbours.
- Within a region, 128 m cells; load a 3×3 ring around the player. In 1.0, first test whether a whole region simply fits in memory: skip cells if it does.
- Travel between regions hides loading (barge, cable car, pass).
- Regions sit near the origin, so precision problems don't arise and large-world coordinates aren't needed.

## 5. NPCs and enemies

| Distance | Animation | Logic |
|---|---|---|
| 0–20 m | Full rate | Full |
| 20–45 m | 15 fps | 5 Hz |
| 45–80 m | Paused or simple | 1 Hz |
| Beyond | Hidden | Schedule maths only |

Stagger AI across frames; share one skeleton; merge clothing on neighbours into a single mesh.

## 6. Bosses and dungeons

Rooms are separate scenes: keep the current one, its neighbours and the checkpoint. Boss arenas are self-contained, with effects pre-warmed and other enemies unloaded.

## 7. Scalability

Settings: render scale (with FSR), shadows, grass density, effect density, draw distance, volumetric fog. Presets Low, Medium, High. Steam Deck is a sensible later goal at 40 fps.

## 8. Process

1. Profile each phase in the same three benchmark spots: Tolli square, Kite Hill view, Ondru phase 3.
2. Record numbers in `docs/perf_log.md`.
3. Fix the largest measured cost, not the most suspicious code.
4. A phase isn't complete while it is over budget.
