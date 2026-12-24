<p align="center"><img src="game/icon.png" width="128" alt="Akatekin icon"></p>

<h1 align="center">Şeyhül Şah Akatekin</h1>

<p align="center">
  A funny Undertale-style adventure on the road from the Crimean coast to the Khan's palace.<br>
  Made for and about a school class. The game is in Turkish.
</p>

<p align="center">
  <a href="https://parzival-samanyolu.itch.io/akatekin"><strong>▶ Play it in your browser</strong></a><br>
  Free, on a computer or a phone, with nothing to install
</p>

## The game

You are Şeyhül Şah Akatekin, and you have to get Murad back from Giray Han.

- **Seven chapters:** Kırım kıyısı, Han yolu, Kütahya, Keko ormanı, Akmescit, Bahçesaray and Han Sarayı, with side areas for people who look around.
- **Fight or talk.** Dodge flying words, knives and tennis balls, then kick, persuade, spare or eat.
- **Three endings.** Which one you get depends on how you treated people along the way.
- **Mini games and jokes:** math questions, a hair-pruning race, a Model UN debate and a secret tennis court.

### Controls

| | Keyboard | Phone |
|---|---|---|
| Move | Arrows or WASD | On-screen D-pad |
| Talk, confirm | Z or Enter | Z button, or tap the text |
| Bag, cancel | X or Esc | X button |
| Cheat code | C in a fight, after Halil Efe's 10th talk | |

Your game is saved at the stars, so touch one before a hard fight.

### Not there yet

There is no sound, and the characters are simple drawn figures for now. The browser version is the newest. The [Windows download](https://github.com/Parzival-Samanyolu/akatekin/releases/tag/v1.0.0) is an older, untested build without the latest scenes.

---

The rest of this page is for people who want to change the game or add to it.

## Work on it

It's made with Godot 4.8 (GDScript). The whole story is in `game/data/*.json`; the engine is in `game/scripts/`.

```
git clone https://github.com/Parzival-Samanyolu/akatekin.git
cd akatekin
godot --path game        # or open game/project.godot in Godot
```

## Test and build
```
cd game
godot --headless --script ../tests/fight.gd
godot --headless --script ../tests/state.gd
godot --headless --script ../tests/route.gd
godot --headless --script ../tests/chapters.gd   # later chapters, all endings, data references
godot --headless --script ../tests/puzzles.gd    # math village, pruning, cabin, Yavuz
godot --headless --script ../tests/touch.gd      # phone controls: on-screen D-pad and Z/X
godot --headless --script ../tests/font.gd       # every character has a glyph, every line fits its box
godot --headless --script ../tests/shots.gd      # screenshots to .superpowers/shots (no window)
godot --headless --script ../tools/make_icon.gd  # redraws game/icon.png
cd .. && ./package.sh                # dist/Akatekin-macOS.zip, -Windows.zip, -Linux.zip
./package.sh web                     # dist/Akatekin-Web.zip for itch.io (HTML5, index.html at the root)
```
Needs Godot 4.8 and its export templates (Editor → Manage Export Templates). The zips land in `dist/`. The macOS app isn't notarized, so right-click it and choose Open the first time.

## Files
| File | What it holds |
|---|---|
| `levels.json` | maps: name, scenery `theme` (coast, road, snow, town, house, gamer, math, forest, cabin, court, meadow, bazaar, palace) |
| `characters.json` | everyone/everything on a map: NPCs, enemies, save stars, exits |
| `dialogue.json` | all Turkish text, referenced by key |
| `encounters.json` | fight tuning: HP, damage, bullet words, spare rule, reward |
| `items.json`, `shops.json` | food (heal, price) and what each shop sells |
| `progression.json` | gift amount/cooldown, XP per level, `hp_per_level` |
| `puzzles.json` | quizzes and the pruning mini game |
| `endings.json` | ending rules, titles, texts and the final fight for each ending |

Route: coast → Han yolu → Kütahya → Keko ormanı (secret tennis court behind the top-left trees) → Akmescit çayırı (Zehra) → Bahçesaray çarşısı (Ethem, tax collectors) → Han Sarayı (Süleyman, Giray Han, ending).

Text is a pixel font (`scripts/pixelfont.gd`). A character without a glyph shows as a box; add it to `GLYPHS` (or `MARKS` for accented letters). In a dialogue line, `@murad ` at the start makes Murad the speaker for that line; `@- ` makes it narration.

## Add a new NPC
1. Add lines to `dialogue.json`: `"ali": ["Selam!", "Yine mi sen?"]`
2. Add an entry to `characters.json`:
   `"ali": {"name": "Ali", "map": "town", "at": [200, 130], "role": "talk", "lines": "ali"}`
   Each talk shows the next line, then repeats the last one. Use `"role": "story"` to play all lines in one conversation.
3. Art: drop a pixel PNG at `game/art/ali.png` (feet at the bottom centre, ~26 px tall). Without it a placeholder figure is drawn; give it a colour in `COATS` in `scripts/pixels.gd`.

Roles: `talk`, `list` (Rodin-style growing line), `save`, `gift`, `shop` (+`"shop"`), `secret` (+`"threshold"`), `fight` (+`"encounter"`, `"once"`), `exit` (+`"to": [map, x, y]`). `final` (the Han: picks the ending). Any entry can have `"requires": "<flag>"` (+ `"locked": "<dialogue key>"`), e.g. `"keko"` after the Keko fight, `"sets": "<flag>"`, `"again": "<dialogue key>"` (lines before a repeat fight) and `"variants": [{"if": "<flag>", ...keys to override}]`, e.g. Ethem switches lines and joins you after the tax collectors.

## Add a new level
1. `levels.json`: `"bazaar": {"name": "Bahçesaray", "theme": "town"}`
2. `characters.json`: an exit into it from an existing map and one back:
   `"to_bazaar": {"name": "Bahçesaray →", "map": "town", "at": [300,150], "role": "exit", "to": ["bazaar", 34, 120]}`
Walkable area is x 14–306, y 87–151.

## Add a new enemy
1. `encounters.json`: copy `keko`, rename to e.g. `"feminist"`, change `name`, `actor`, `words`, `knife_chance` (falling knives), `ball_chance` (bouncing tennis balls; the rest are words), `spare_needs` (`{"talk": 2}`, `{"kick": 1}` or `{"either": 1}`), `reward`.
2. `dialogue.json`: opening line(s) and a hint line keyed by the encounter id.
3. `characters.json`: `{"name": "...", "map": "...", "at": [x,y], "role": "fight", "encounter": "feminist", "lines": "<dialogue key>"}`.
Win/spare sets flags `feminist`, `feminist_spared` or `feminist_killed`.
Extras: `"max_rounds": 3` ends the fight as `lost` (Süleyman), `"nonlethal": true` means nobody gets hurt, `"foes": ["suleyman"]` draws helpers next to the enemy, `"allies": [{"if": "ethem_joined", "actor": "ethem", "set": {"spawn_interval": 0.75}, "line": "..."}]` lets friends change the fight.

## Add a new item
`items.json`: `"ayran": {"name": "ayran", "heal": 4, "price": 5}`, then list it in a shop in `shops.json` (`"limit": 0` = unlimited).

## Add a new ending
`endings.json` lists endings in priority order; the first whose `when` conditions all hold wins when you talk to Giray Han (`default` if none). A condition: `{"key": "peace", "op": ">=", "value": 5}`; keys can be stats, `flags.x` or `counts.x`. Each ending has a `title`, `text`, an optional `fight` (encounter id, `""` = no fight) and lines `final_<id>` (before) and `ending_<id>` (after) in `dialogue.json`.

## Sound later
`controller.gd` emits `event(kind, data)` for steps, hits, menus, fights, saves etc. Connect a sound player to that signal.

Character photos stay outside `game/` and are never exported.
