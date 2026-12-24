# 15 — Audio Design

## 1. Principle

**The game is about forgotten songs, so music is a mechanic.** One 14-note melody, *the Anhad tune*, runs through everything. Each region knows a fragment. The last two notes are never heard until the finale, where the player rings them.

## 2. Music by region

| Region | Instruments | Mode and pace | Missing until restored |
|---|---|---|---|
| Dhunvale | Bamboo flute, plucked strings, hand drum | Bright pentatonic, 96 bpm | The last phrase |
| Mossgrave | Low strings, wooden percussion, voices | Dorian, 72 | The top voice |
| Skarn | Long horns, fiddle | Mixolydian, 84 | The drums |
| Ozmir | Reed pipe, frame drum, glass | Phrygian dominant, 104 | The bass |
| Whitehush | Celesta, bowed metal, solo voice | Lydian, 60 | Warmth (low strings) |
| Unwritten | All of these, with gaps | Free | Almost everything |

**Villages** use the region theme in a smaller arrangement, one layer per Restoration stage.

## 3. Adaptive layers

`Explore → Tension → Combat → Victory tag`. Layers share tempo and key and change on the bar. Combat music starts only for real fights, not every Puddlekin. Silence is allowed: 1–3 minutes between overworld pieces.

## 4. Dungeons

Start almost silent. Each Echo Bell adds one instrument, so by the boss door the dungeon's theme is complete. Hush reverb is long but dull, as if underwater.

## 5. Bosses

| Boss | Musical idea |
|---|---|
| Ondru | His tolls *are* the downbeat |
| Sylvane | Three voices; stopping a singer removes hers |
| Itzal | Melody and its mirror |
| Kharos | Hammer percussion follows the hot/cold state |
| Sabr | Accelerating auctioneer rhythm |
| Hiemra | A waltz that loses instruments as lamps go out |
| The Editor | Cuts, loops and gaps |
| Aumen | A lullaby becoming all region themes |

Important attacks land on the beat, so listening helps. Every audio cue also has a visual equivalent.

## 6. Combat sound

- Three layers per hit: **attack** (transient), **body** (material), **tail** (Tone).
- At least 4 variations with ±5% pitch.
- Priority: enemy warnings > player damage > player hits > ambience. Music drops 3 dB for severe warnings.

| Tone | Sound source |
|---|---|
| Ember | Cloth snap, coal |
| Tide | Water in a jar |
| Frost | Creaking ice, wine glass |
| Gale | Breath, whistle |
| Root | Bending wood |
| Stone | Mill grind |
| Volt | Plucked wire |

**Chords** sound as two notes that make an actual musical interval.

## 7. World, voice and UI

- **Ambience:** bed + 8–12 random one-shots by time and weather. Gates subtract ambience: silence is the clue.
- **Footsteps:** 6 surfaces in MVP, 12 later.
- **NPCs:** short vocal syllables per voice type.
- **UI:** paper, wood and small bells; confirm rises, cancel falls.
- **Dungeon completion:** the full region phrase, once, then natural sound returning.

## 8. Technical

Buses: `Master → Music, SFX (Combat, World, UI), Voice, Ambience`, each with a volume slider. Music as Ogg Vorbis, short effects as WAV. Limit 32 simultaneous voices, 3 per identical sound. Godot's interactive music streams cover layering, so no middleware is planned.

**MVP:** Dhunvale theme (2 layers), Cistern ambience, Ondru theme, about 60 effects.

**Accessibility:** captions for important sounds with direction, mono option, separate sliders.
