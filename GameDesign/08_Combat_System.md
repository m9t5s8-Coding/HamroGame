# 08 — Combat System Specification

Values are starting points for tuning. All live in data files.

## 1. Flow

**Read → place → strike → break → punish.** Fights are short and spaced. Normal groups are 3–5 enemies and last 15–30 s.

## 2. Actions

| Action | Spec |
|---|---|
| Basic combo | 4 hits: ×0.8, 0.9, 1.0, 1.4. Each restores 4 Breath. Next input buffered 0.2 s |
| Directional variants | Forward: lunge. Back: hop-back slash. No extra buttons (1.0) |
| Heavy | Hold 0.45 s, ×1.8, triple Composure damage |
| Dash | 4.5 m in 0.28 s, invulnerable for the first 0.18 s, costs 25 stamina |
| Block | −70% damage from the front, costs stamina per hit |
| Parry | Block within 0.15 s before impact |
| Jump attack | Light keeps you airborne briefly; heavy plunges |
| Lock-on | Middle mouse; flick to change target |

**Cancel rules.** Dash cancels any recovery, and any wind-up before the hit frame. Skills cancel basic recovery. Nothing cancels a heavy once released. Responsiveness beats animation completeness.

### Clear Moment
Dash through a hit in its last 0.12 s, or parry, to gain a **Clear Moment**: enemies slow to 40% for 0.8 s and the next skill costs no Breath. Cooldown 4 s. In future co-op, time doesn't slow; only the free skill applies.

## 3. Resources

| Resource | Base | Recovery | Used for |
|---|---|---|---|
| Health | 200 | Flasks (3), hearths, some skills | — |
| Breath | 100 | Hits, 3/s, Clear Moments | Skills |
| Stamina | 100 | 35/s after 0.6 s | Dash, block, heavy |
| Chorus | 0–100 | Chords, Clear Moments, Openings | Ultimate |

Passive Breath is slow on purpose: you go forward to recover it.

## 4. Damage

```
damage = Power × skill multiplier × attribute bonus × 100/(100 + Defence)
         × 1.6 if critical × 1.3 if target is in an Opening
```
Random variance ±4%. Damage from separate bonuses of the same kind adds; different kinds multiply. Total bonus from gear is capped at +60%.

## 5. Composure (stagger)

- Every enemy has a Composure bar. It regenerates after 4 s without a hit.
- Light hits: small enemies flinch, elites flash, bosses ignore.
- **Empty = Opening:** normal 3 s, elite 4 s, boss 6 s; +30% damage.
- After an Opening, bosses' Composure rises 15% per time (max +45%) so they can't be locked down.
- Best sources: heavy attacks, parries, Chords, boss Reads.

## 6. Telegraph standard

| Severity | Minimum warning | Cue |
|---|---|---|
| Light | 0.45 s | Pose + short sound |
| Heavy | 0.8 s | Pose + rising sound + floor shape |
| Severe (over 50% health) | 1.2 s | All of the above + brief light flare |
| Unblockable | +0.2 s | Jagged edge shape and a *cracked bell* sound |

**On-level damage taken:** light 12%, heavy 35%, severe 55–70% of health. Nothing kills a full-health, on-level player in one hit.

**Fair crowds:** at most 2 melee and 1 ranged enemy attack at once (3 + 1 on high difficulty). Off-screen enemies must give a sound and edge marker before attacking.

## 7. Camera

| State | Distance | Field of view |
|---|---|---|
| Explore | 5.0 m | 65° |
| Sprint | 5.6 m | 70° |
| Combat | 6.0 m | 68° |
| Lock-on | 5.5 m, target and player framed | 65° |
| Boss | 7.5–9 m, set per arena | 70° |

- Spring arm with sphere cast; objects between camera and player dither out rather than snapping the camera inwards.
- Player input always overrides automatic movement. After manual input, auto-framing waits 1.5 s.
- Lock-on softens for targets above 60° so it never flips.
- Shake is capped, scales in settings and can be zero.

**Acceptance test:** ten minutes of fighting in the smallest dungeon room with no view fully blocked and no unrequested 180° turn.

## 8. Hit detection

- Weapon hits: shape casts swept between the previous and current weapon positions, so fast swings don't miss.
- Skills: Area3D volumes; projectiles use swept casts.
- Separate `Hitbox` and `Hurtbox` nodes with team layers. Each attack instance hits a target once unless marked multi-hit.
- Player hurtbox slightly smaller than the model; enemy hurtboxes slightly larger. Ties favour the player.
- Physics at 60 Hz with interpolation.

## 9. Animation

- AnimationTree: locomotion blend space, state machine for actions, upper-body layer for casts while moving.
- Attack timing lives in **data** (start, active, recovery), with animation speed fitted to it.
- Blend 0.08–0.12 s into attacks, 0.15–0.25 s out. Attacks turn towards the target up to 60° during wind-up only.
- Enemies react by direction: front, back, left, right; plus launch, knockdown and Opening.

## 10. Feedback, in order of importance

| Element | Light | Heavy | Parry / Break |
|---|---|---|---|
| Hit-stop | 0.04 s | 0.09 s | 0.14 s |
| Sound | Crisp | Low + crisp | Bell |
| Target flash | 1 frame white | 2 frames | Outline burst |
| Shake | None | Small | Medium |
| Particles | 6–10 shapes | 15 | Ring |

Damage numbers are optional, merged when rapid. Effects never cover telegraphs: enemy warnings draw above player effects, and player effect opacity drops when an enemy warning overlaps.

## 11. Enemy behaviour summary

Notice → pose → take position by role → request an attack turn → telegraph → attack → recover. Details in [09](09_Enemy_Design.md) and [17](17_Technical_Architecture.md).

## 12. Skill over stats

- **Techniques** are taught by Jorun or by beating certain enemies (parry follow-up, plunge cancel, bell-timing). They add options, not numbers.
- **Field Notes:** fighting an enemy repeatedly records its tells and weak spots.
- **Level tolerance:** a skilled player can win about five levels under. Enemies over 8 levels higher gain no hidden bonuses.

## 13. Difficulty and access

| Mode | Damage taken | Telegraphs | Extra |
|---|---|---|---|
| Story | −50% | +30% longer | Auto-parry option |
| Ringer (default) | 100% | Standard | — |
| Seventh Bell | +25% | Standard | Extra boss patterns |

Changeable at any time. Also: hold/toggle options, full remapping, one-hand layouts, slower game speed (70–100%), high-contrast warnings.
