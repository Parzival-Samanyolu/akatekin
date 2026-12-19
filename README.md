# Şeyhül Şah Akatekin

Godot 4.8 (GDScript). The whole story is in `game/data/*.json`; the engine is in `game/scripts/`.

## Play / run
- Players: unzip `dist/Akatekin-<system>.zip` and double-click. macOS: first launch right-click → Open (the app is not notarized).
- Developers: `godot --path game` (or open `game/project.godot` in Godot).
- iPhone/iPad/Android: put the contents of `dist/Akatekin-Web.zip` on any https host (itch.io as an HTML game, GitHub Pages, Netlify) and open the link in Safari. Share → "Add to Home Screen" makes it full screen like an app and keeps the save safe (Safari may clear site data after 7 days without a visit otherwise).
- GitHub Pages: `.github/workflows/pages.yml` tests, builds and publishes the web version on every push to `main`. One-time setup: repo Settings → Pages → Source: "GitHub Actions". The site is public to anyone with the link.
- Touch: on-screen stick (walk, move menu cursor), Z and X buttons, C in a fight once the cheat is unlocked; tapping the picture moves dialog on. Landscape puts the controls at the sides, portrait below the game. They appear at the first touch (`scripts/touch.gd`).
- Controls: arrows/WASD move, Z/Enter talk/confirm, X/Esc bag/cancel, C cheat code in a fight (after Halil Efe's 10th talk).

## Test and build
```
cd game
godot --headless --script ../tests/fight.gd
godot --headless --script ../tests/state.gd
godot --headless --script ../tests/route.gd
godot --headless --script ../tests/chapters.gd   # later chapters, all endings, data references
godot --headless --script ../tests/touch.gd      # on-screen controls
godot --headless --script ../tests/font.gd       # every character has a glyph, every line fits its box
godot --headless --script ../tests/shots.gd      # screenshots to .superpowers/shots (no window)
godot --headless --script ../tools/make_icon.gd  # redraws game/icon.png
cd .. && ./package.sh                # dist/Akatekin-macOS.zip, -Windows.zip, -Linux.zip, -Web.zip (+ dist/web/)
```
Needs Godot 4.8 and its export templates (Editor → Manage Export Templates).

## Files
| File | What it holds |
|---|---|
| `levels.json` | maps: name, scenery `theme` (coast, road, town, house, gamer, forest, court, meadow, bazaar, palace) |
| `characters.json` | everyone/everything on a map: NPCs, enemies, save stars, exits |
| `dialogue.json` | all Turkish text, referenced by key |
| `encounters.json` | fight tuning: HP, damage, bullet words, spare rule, reward |
| `items.json`, `shops.json` | food (heal, price) and what each shop sells |
| `progression.json` | gift amount/cooldown, XP per level, `hp_per_level` |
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
