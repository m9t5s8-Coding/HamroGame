# 05 — Boss Design

## 1. Shared rules

- Bosses are **Keepers**, people who offered to hold a memory. You release them; you do not slay them.
- **Two bars:** Health, and **Composure** (stagger). Emptying Composure gives an **Opening**: 6 s, +30% damage taken.
- **Every boss has a Read**, a mechanic that, once understood, gives a large Composure hit. Players who never find it can still win, more slowly.
- **Telegraphs:** pose first, then sound, then ground marking. Minimum times are in [08](08_Combat_System.md).
- Checkpoint directly outside. Intros play once, and are skippable afterwards.
- After three defeats an NPC offers a **hint**, never an automatic nerf. Assist options are separate.

### Health

Computed from the model in [10](10_Progression_System.md) for an on-level player attacking 55% of the time. Starting values, to be tuned by testing.

| Boss | Lv | Target length | Health |
|---|---|---|---|
| Ondru | 6 | 3 min | 4,100 |
| Sylvane | 14 | 4 min | 8,800 |
| Itzal | 20 | 4.5 min | 12,100 |
| Kharos | 24 | 5 min | 14,900 |
| Sabr | 31 | 5.5 min | 18,900 |
| Hiemra | 39 | 6 min | 23,200 |
| The Editor | 45 | 6 min | 24,900 |
| Aumen | 50 | 8 min | 34,800 |

Successful Reads shorten fights by roughly a quarter. On replays bosses scale to at least your level; higher difficulty adds patterns before health.

---

## B1 — Ondru, the Drowned Bellringer · MVP

- **Look:** a five-metre stone-and-bronze giant, moss-bearded, a cracked bell where his head should be. Lantern light inside it shows his mood.
- **Lore:** the ringer who closed the canal to stop a flood, with himself inside.
- **Personality:** slow, dutiful, apologetic. He bows before fighting.
- **Arena:** a round cistern, 28 m wide, knee-deep water, four small bells on the walls, one great bell above.
- **Read:** strike a wall bell **just as he tolls**: the echo staggers him.

| Attack | Telegraph | Counter |
|---|---|---|
| Toll | Tilts head back, light brightens, 1.1 s | Jump the ring; or ring a wall bell |
| Clapper Sweep | Drags chain along floor | Dash through towards him |
| Sluice Slam | Both arms up, water draws in | Move away, then punish long recovery |
| Undertow (P2) | Whirlpool forms | Move with it, not against |

- **Phase 1 (100–60%)** single rings. **Phase 2 (60–25%)** water rises to the waist: jumps are lower, Volt spreads across the pool (and hurts you if you stand in it). **Phase 3 (<25%)** the great bell falls; he swings it, and tolls come in rhythms of three.
- **Weakness:** wet bronze; Volt deals heavy Composure damage.
- **Intro:** you ring the last bell; what you took for a statue answers.
- **Victory:** he sets down the bell, and light leaves it as a tune.
- **Reward:** Kite-cloak, *Clapper Charm* relic, canal restored.

## B2 — Sylvane, Who Kept the Song · 1.0

- **Look:** a tall conductor grown into her podium, antlered with branches, moth-wing sleeves.
- **Lore:** her song kept a great beast asleep. The beast died long ago; nobody told her.
- **Personality:** exacting, exhausted.
- **Arena:** the apse, with three root-singers on balconies.
- **Read:** the singers cue her attacks. Interrupt them **in the order they sing** and she loses her place.

| Attack | Telegraph | Counter |
|---|---|---|
| Low Voice: roots erupt | Bass hum, ground swells | Keep moving |
| Middle Voice: thorn lattice | Lines glow | Stand in the gaps |
| High Voice: moth volley | Sleeves spread | Gale turns them back |
| Fermata | Total silence, baton raised | **Stop making noise**; she strikes the loudest thing |

- **Phases:** one voice → two overlapping → she leaves the podium, sings alone, faster and unprotected.
- **Counterplay:** throw sound lures during Fermata; Ember scares the moths but burns safe ground.
- **Intro:** she taps the baton for you to take your place. **Victory:** you hum the last bar with her.
- **Reward:** *Unfinished Bar* relic, Root chord upgrade.

## B3 — Itzal, the Second Stag · 1.0

- **Look:** a glass stag lit from inside, with a dark twin in the lake's reflection.
- **Lore:** the climbers' guide spirit. It led them wrong once and split in two over it.
- **Personality:** proud, skittish, ashamed.
- **Arena:** a thin sheet of water over crystal; pillars that can be aimed.
- **Read:** the stag above is untouchable while its reflection attacks. Watch the *reflection* and cast a beam to pull it to the surface.

| Attack | Telegraph | Counter |
|---|---|---|
| Charge | Reflection lowers antlers first | Dodge by the reflection |
| Shatter Rain | Antlers chime | Shelter by pillars |
| Swap | Colours invert | Turn round |
| False Dawn (P3) | Three stags appear | Only one breathes mist |

- **Phases:** mirrored → both hunt at once → merged, fast, fragile.
- **Weakness:** Stone cracks footing; Gale ripples blur its reflection and cancel Swap.
- **Intro:** you see only your reflection, then something behind it. **Victory:** the two halves touch foreheads.
- **Reward:** *Twinned Antler*, cable road restored.

## B4 — Kharos, Who Would Not Finish · 1.0

- **Look:** four-armed smith, soot-black skin with ember seams, spectacles, a carpenter's pencil behind one ear.
- **Lore:** ordered to forge the blade that cuts memories. He stalled for centuries by remaking it.
- **Personality:** gruff, funny, and glad of an interruption.
- **Arena:** the anvil hall with a quench tank, bellows and lever.
- **Read:** he **forges his weapon in front of you**. Interfere: quench it early and it is brittle; overheat it and it bends.

| Weapon | Pattern | Sabotage |
|---|---|---|
| Hammer | Slow, shockwaves on the beat | Tide while glowing: shatters on third hit |
| Chain | Wide sweeps, pulls | Volt: magnetises to the anvil |
| Twin saws | Fast pressure | Ember: warps, he drops one |

- **Phases:** one weapon → two at once → the Unfinished Blade, whose cuts disable a random skill for 5 s.
- **Counterplay:** choose which weapon he completes.
- **Intro:** he asks you to hold the tongs. **Victory:** he snaps the blade himself.
- **Reward:** *Kharos's Pencil* (relic upgrades), part of the Blade.

## B5 — Sabr, the Auctioneer · Full

- **Look:** immaculate coat, a face like a theatre mask, many pairs of gloved hands.
- **Lore:** sold the city to save it from drought. Everyone agreed; nobody read the last clause.
- **Personality:** charming; never lies, and always omits.
- **Arena:** an auction hall whose floor is lots.
- **Read:** he auctions **rules**. Bid to win them, or strike the gavel at "going twice" to void the sale.

| Lot | If he wins | If you win |
|---|---|---|
| "The use of jumping" | You can't jump for 15 s | His leaps fail |
| "One of your skills" | He uses it | It returns stronger |
| "The floor" | Sections vanish | He loses cover |

- **Phases:** small lots → he bids his own health → everything on sale at once.
- **Counterplay:** you pay in health or Breath, so greed is punished on both sides. A lot never removes dodge.
- **Intro:** you are Lot One. **Victory:** you read him his own final clause.
- **Reward:** *Void Contract*, second loadout.

## B6 — Hiemra, the Queen Who Waited · Full

- **Look:** rose-and-frost gown fused to the throne; candle eyes; a crown of icicles melting upward.
- **Lore:** promised to keep the lights on until her people returned. They forgot they had left.
- **Personality:** gracious, brittle, unable to stop.
- **Arena:** throne room with eight lamps, in two time periods.
- **Read:** her gaze freezes whatever **moves**. Lead her to look at the *lit* past and she hesitates.

| Attack | Telegraph | Counter |
|---|---|---|
| Regard | Eyes flare; hall holds its breath | Stand still, or break line of sight |
| Procession | Ghost guards march in lanes | Cross between ranks |
| Put Out the Lights | Lamps gutter in order | Relight; darkness builds Chill |
| Waltz (P2) | Music starts | Attacks land on beat one |

- **Phases:** seated → dancing between *then* and *now* → alone in the dark with one lamp, which you must carry.
- **Weakness:** Ember relights lamps; Tide freezes into cover.
- **Intro:** "You are late. No matter." **Victory:** you name one person from Isveil's lamps. She lets the light go out herself.
- **Reward:** *Everlamp*, lamps named.

## B7 — The Editor · Full

- **Look:** a tall figure in proof-paper robes, a cursor for a face, red ink dripping upward.
- **Lore:** automated what Aumen began. Has deleted its own name for efficiency.
- **Personality:** polite, tidy, pitiless.
- **Arena:** a tiled page, twelve squares.
- **Read:** it **strikes out** what you repeat. Bait a deletion onto its own supports.

| Attack | Telegraph | Counter |
|---|---|---|
| Strikethrough | Red line across squares | Leave the line |
| Cut / Paste | Square lifts | Ride it |
| Find and Replace | Your last-used skill is underlined | Use another, or bait it |
| Margin Close | Edges fold in | Restore squares with Tones |

- **Phases:** edits the arena → edits you (skills) → edits itself, losing parts of its own move list.
- **Fairness:** it may *pretend* to alter the HUD, but health stays readable; effect can be turned off.
- **Intro:** the boss title card appears, then is corrected. **Victory:** you write its name back.
- **Reward:** *Red Pencil*.

## B8 — Aumen, the Quiet Regent · Full, finale

- **Look:** an elderly gentle ruler in plain grey; later a bell-shaped colossus of blank pages.
- **Lore:** led the choice to forget the catastrophe, and took the grief on alone.
- **Personality:** kind. Entirely convinced.
- **Arena:** the Archive's core, rebuilt from places you restored.
- **Read:** Aumen fights by making you *lose* things; allies you helped give them back.

| Phase | Play |
|---|---|
| 1. Conversation | He removes one Tone at a time; blocking and bells still work |
| 2. The Forgetting | Echoes of earlier Keepers' signature attacks, each answered by its own Read |
| 3. The Colossus | Arena blanks out; every restored village sends one moment of help |
| 4. The Bell | No health bar. Ring back his seven tolls in order; the tune is the one from Tolli |

- **Counterplay:** the more you restored, the more help arrives; a minimum set is guaranteed.
- **Intro:** he makes tea. **Victory:** the player chooses how the memory returns ([11](11_Quest_And_Story.md)).
- **Reward:** ending, New Game Plus, *Seventh Toll* title.

---

## 2. Mini-bosses

| Name | Idea in one line |
|---|---|
| Sluice Twins | Control the water to decide which is vulnerable |
| Hush-Owl | Fight without making noise |
| The Follower | A chase, not a duel |
| Crucible Hound | Change its temperature |
| The Appraiser | Vary your moves |
| The Last Dance | Fight on the beat |
| The Proofreader | Never repeat yourself |
| Your Outline | Beat your own build |

## 3. Boss acceptance test

A boss ships when 8 of 10 testers can name its Read after winning, and most deaths are followed by the tester correctly saying what killed them.
