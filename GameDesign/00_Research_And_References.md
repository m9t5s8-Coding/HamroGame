# 00 — Research and Reference Analysis

**How to read this file.** Each entry separates two things:

- **Found** — what a source says. Marked **[A]** if the page itself was opened and read, **[B]** if it comes only from a search summary of the page. Treat [B] as good leads, not verified fact.
- **Our take** — design judgement. This is opinion, not a finding.

Entries without a citation in "Found" are marked *general knowledge* and were not checked.

## 1. Games

### Blox Fruits
- **Found [B]:** The world is split into three seas made of islands, with player level governing which islands, bosses and seas are accessible ([Beebom map guide](https://beebom.com/blox-fruits-map-islands-locations/amp/), [Dot Esports](https://dotesports.com/roblox/news/blox-fruits-map-all-locations-and-npcs-for-the-first-second-third-seas)). Sources conflict on the current level cap, so none is quoted.
- **Learn:** Small, themed, instantly readable places. A player can always name where they are and what is next.
- **Adapt:** Each of our regions has one silhouette landmark, one dominant colour and one local rule.
- **Avoid:** Level as the only key. We gate regions by *what you have restored*, with level as advice.

### Genshin Impact
- **Found [B]:** miHoYo's GDC 2021 talk covered why it chose an anime style, its art pillars and its open-world pipeline ([GDC Vault](https://gdcvault.com/play/1027538/-Genshin-Impact-Crafting-an), [Game Developer](https://gamedeveloper.com/design/learn-about-the-making-of-i-genshin-impact-s-i-open-world-at-gdc-2021)). A separate talk covered scalable AI ([GDC Vault](https://gdcvault.com/play/1026968)).
- **Learn:** One lighting and shading language shared by characters and landscape.
- **Adapt:** One shared toon shader family for everything ([14](14_Visual_Art_Direction.md)).
- **Avoid:** Its reaction system (we make *terrain*, not damage multipliers), gacha, and daily-energy limits.

### Solo Leveling: ARISE
- **Found [B]:** Reviews praise the perfect-dodge slow motion with follow-ups and the satisfying break system, and criticise camera, targeting, grind and repetition ([Pocket Gamer](https://www.pocketgamer.com/solo-leveling-arise/review), [God is a Geek](https://godisageek.com/reviews/solo-leveling-arise-review/), [GamingBolt on Overdrive](https://gamingbolt.com/solo-leveling-arise-overdrive-review-shadowfall)).
- **Learn:** A well-timed dodge should *open* an attack, not just avoid damage.
- **Adapt:** The Clear Moment ([08](08_Combat_System.md)).
- **Avoid:** Camera problems. The camera is a Phase 1 deliverable with its own acceptance test.

### Black Desert Online
- **Found [B]:** Combat built on directional input combos is widely praised; endless grind, gear-breaking enhancement and poor tutorials are widely criticised ([PC Gamer](https://pcgamer.com/black-desert-online-isnt-a-great-mmo-but-it-is-a-great-sandbox-rpg), [RPG Site](https://rpgsite.net/review/4819-black-desert-online-review), [The Escapist](https://escapistmagazine.com/black-desert-online-review-a-colossal-slog)).
- **Learn:** Movement and attack should be one vocabulary.
- **Adapt:** Direction + attack gives different moves with no extra buttons.
- **Avoid:** Upgrades that can fail or destroy items. Ours never fail.

### World of Warcraft
- **Found [B]:** Recent interviews say bosses are being designed to work without add-ons, that designers account for how long players need to identify a response, and that they want eyes on the game world ([PC Gamer](https://www.pcgamer.com/uk/games/world-of-warcraft/world-of-warcraft-midnights-lack-of-combat-addons-lets-the-devs-make-raids-harder-without-resorting-to-shoot-more-bullets-at-you-design-says-encounter-lead/), [Icy Veins](https://www.icy-veins.com/wow/news/blizzard-interview-add-ons-raid-design-and-mythic-in-patch-12-1/)). Blizzard also said it wanted Mythic+ to lean less on affixes and more on the dungeons ([Wowhead recap](https://www.wowhead.com/de/news/mythic-will-put-less-emphasis-on-affixes-raider-io-interview-recap-336001)).
- **Learn:** Telegraphs live on the boss and the floor, not in the UI.
- **Adapt:** Every telegraph has a minimum read time by category ([08](08_Combat_System.md)).
- **Avoid:** Replay modifiers that only add chores.

### Honkai: Star Rail
- **Found [B]:** Enemies have a separate toughness bar; breaking it delays them and applies element-specific effects ([Icy Veins](https://www.icy-veins.com/honkai-star-rail/combat-basics), [GINX](https://www.ginx.tv/en/weakness-break-toughness)). Simulated Universe randomises enemies and events and lets players assemble Blessings per run ([GamesRadar](https://www.gamesradar.com/honkai-star-rail-simulated-universe)).
- **Learn:** A second bar gives every fight a rhythm. Temporary run-only powers make repeats fresh.
- **Adapt:** Composure (stagger) and Variations (dungeon replays).
- **Avoid:** Hard element locks. No enemy is immune to a class.

### Zelda: Breath of the Wild
- **Found [A]:** Nintendo's CEDEC 2017 talks describe triangles as giving a choice of going over or around while hiding what lies behind, at three scales: landmark, view-blocker and pacing. Structures of differing visibility act as "gravity" pulling players off course ([translated notes](https://gist.github.com/idbrii/e39fe96279aa1670319bfa521d907399)).
- **Found [B]:** The "chemistry engine" is a rule-based *state* calculator alongside physics ([GamesBeat](https://gamesbeat.com/the-legend-of-zelda-breath-of-the-wild-makes-chemistry-just-as-important-as-physics/)).
- **Learn / adapt:** These are our terrain layout rules ([02](02_World_Design.md)) and the basis of thinking about Tones as world states ([07](07_Class_And_Skill_System.md)).
- **Avoid:** Its scale. Our regions are deliberately small.

## 2. Anime and film

### Solo Leveling
- **Found [B]:** Gates appear in cities, lead to boss-led dungeons, and stay open until the boss dies; hunters are ranked E to S; some gates trap entrants ([Sportskeeda: gates](https://sportskeeda.com/anime/what-red-gate-solo-leveling-explained), [Sportskeeda: ranks](https://sportskeeda.com/anime/solo-leveling-s-hunter-ranking-system-explained)).
- **Learn:** Dread at the threshold: you know a dungeon is dangerous before you enter.
- **Adapt:** Gates *toll*. You count the bells and decide.
- **Avoid:** Letter ranks, "the System" windows, shadow armies, a lone hero whose only arc is power.

### Black Clover
- **Found [B]:** Most mages have a single magic attribute, expressed through a personal grimoire ([Fiction Horizon](https://fictionhorizon.com/what-is-a-grimoire-in-black-clover/), [fan wiki](https://blackclover.fandom.com/wiki/Light_Magic)).
- **Learn:** One narrow idea, explored deeply, is more memorable than a wide toolkit.
- **Adapt:** Each Calling is one verb.
- **Avoid:** Grimoires, clover symbols, magic knight squads.

### Demon Slayer
- **Found [A]:** Producer Yūma Takahashi says the water effects are almost entirely hand-drawn, with only a little CG in the composite ([Anime News Network](https://www.animenewsnetwork.com/feature/2019-08-28/interview-demon-slayer-producer-yuma-takahashi/.149177)). Another site claims 3D simulation; we trust the interview.
- **Learn:** Effects read as *drawn shapes*, not particle clouds.
- **Adapt:** Mesh ribbons with hand-painted textures stepped at 12 fps.
- **Avoid:** Breathing forms, ukiyo-e wave imagery, haori patterns.

### Sword Art Online
- **Found [B]:** Aincrad is 100 stacked floors with varied climates and towns; beating a floor boss opens the next ([fan wiki](https://swordartonline.fandom.com/wiki/Boss)).
- **Learn:** A boss kill should change what *everyone* can do.
- **Adapt:** Boss victories restore something to the village, visibly.
- **Avoid:** Trapped-in-a-game premise.

### That Time I Got Reincarnated as a Slime
- **Found [B]:** Scholarship treats nation-building as central to the series ([JAMS paper](https://iopn.library.illinois.edu/journals/jams/article/download/922/927/4125)).
- **Learn:** Watching a settlement grow is a reward in its own right.
- **Adapt:** Village Restoration ([10](10_Progression_System.md)).
- **Avoid:** Slime hero, monster-nation plot.

## 3. Findings by topic

| Topic | Principle we adopt |
|---|---|
| World-building | One cause explains gates, monsters, ruins and the villain |
| Dungeon design | Each dungeon teaches, tests and twists one mechanic |
| Boss encounters | Telegraph in the world; the solution uses the dungeon's own mechanic |
| Progression | Sideways choices beat bigger numbers |
| Abilities | Every skill has a use outside combat |
| Combat feedback | Hit-stop, sound and pose before particles |
| Enemy variety | Mix roles, not recolours |
| Environmental storytelling | Rooms show who lived there before anyone explains |
| Exploration rewards | Reward curiosity with knowledge and shortcuts as well as loot |
| Presentation | Shared shading and controlled saturation |

## 4. Technical sources

- [Godot 4.7: optimising 3D performance](https://docs.godotengine.org/en/4.7/tutorials/performance/optimizing_3d_performance.html) **[A]**
- [Godot 4.7: visibility ranges (HLOD)](https://docs.godotengine.org/en/4.7/tutorials/3d/visibility_ranges.html) **[B]**
- [Terrain3D releases](https://github.com/TokisanGames/Terrain3D/releases) **[A]** — 1.1.0 lists Godot 4.5–4.8+
- [LimboAI](https://github.com/limbonaut/limboai) **[A]** — 1.8.x lists Godot 4.6 and 4.7

## 5. Known gaps

No primary source was found for Genshin's elemental design. Reviews were read as summaries, not in full. No film outside the anime above was researched. Names in these documents have **not** been checked against trademarks.
