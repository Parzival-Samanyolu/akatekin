# Handoff: Şeyhül Şah Akatekin (state as of 2026-12-18)

Godot 4.8 game for Murad's class. The original brief is in `game-prompt.md`, the agreed v1 design in `game-design.md`, the plan in `docs/superpowers/plans/2026-12-18-v1.md`, and the editing guide in `README.md`.

## Status: whole game playable, built and installed
- Route: Kırım kıyısı (Ekojan tutorial, lore stone) → Han yolu (Keko, Rodin, İmam Hatipli) → Kütahya (mayor, shop, Bilge, Halil Efe, Ekojan) → Keko ormanı (two Kekos, Keko Reis; secret tennis court behind the top-left trees with unbeatable Süleyman) → Akmescit çayırı (two debaters, Zehra, who stays an enemy) → Bahçesaray çarşısı (Ethem running from two tax collectors, then joins; börekçi shop) → Han Sarayı (Ekojan, Süleyman guard, Giray Han).
- Endings (`endings.json`, checked when you talk to Giray Han): Milli Son (nationalism ≥ 12 and > peace, no fight), Gönül Sonu (persuasion ≥ 12, hard Giray fight), Barış Sonu (peace ≥ 8, or the default: normal Giray fight). Ethem and Ekojan help in the final fight (fewer bullets, fewer tennis balls), and Süleyman throws balls from Giray's side. An ending screen follows, then the title.
- Engine additions: `story` role, `variants`/`sets`/`again` on characters, `@speaker ` line prefix, encounter `ball_chance`, `max_rounds` (result `lost`), `foes`, `allies`, `final` role, `mode == "end"`, `hp_per_level` (+4 max HP per level), 5 word lanes (standing still in the middle is no longer safe).
- Fights got harder: Keko and İmam Hatipli are faster and deal more damage, with shorter invulnerability.
- Dialog: typewriter text (40 chars/s, `text_speed`); the goal bar was removed.
- Logo: drawn on the title screen (`logo()` in `main.gd`). The app icon is `game/icon.png`, drawn by `tools/make_icon.gd` and used by the project and the macOS/Windows exports. The Godot boot logo is off.
- Screenshots are headless: with `raster` set, `pixels.gd`/`pixelfont.gd` paint into an Image, and `tests/shots.gd` writes `.superpowers/shots/*.png` without opening a window. Imported `art/*.png` sprites are skipped in this mode (none exist yet).

## Added 2026-12-21 (Murad's new story ideas)
- Matematik köyü (side village below Kütahya, sign at the bottom of the square): a sign quiz to get in; Asko the wizard turned Çınar into a tree because his hair hid the board; pruning mini game (`scripts/prune.gd`, cut every curly branch in 20 s) frees him; then Görkem teaches three short lessons, each followed by a question. You can't leave until the lesson is done. Quizzes and the pruning setup live in `data/puzzles.json`.
- Yedi Aras'ın kulübesi (door at the bottom of Keko ormanı): Ömer is Snow White, all seven dwarves are Aras.
- Yavuz (Sleeping Beauty) sleeps on the coast, in the math village, in the bazaar and next to the Han's throne. Nobody wakes him.
- Han Sarayı: talking to Giray Han first plays a cutscene where Sarp tries to assassinate him and Süleyman saves him with a tennis ball (`prelude` on a character). Sarp then stays in the palace (`appears`).
- Zehra is now a Model UN debater (anti-Putin, feminist) who blocks the meadow: custom ACT buttons Söz al / Önerge / Kaynak / Oyla (`actions` + `acts` in encounters.json, `spare_needs` can name an act). She lets you pass and still doesn't join. The two debaters are now MUN delegates.
- Gabar dağı (snowy side area, sign at the top of Han yolu): Kağan Efe, a private security guard on skis, checks your ID.
- Phones: on-screen D-pad (bottom left) and Z/X buttons (bottom right) appear on touch screens; tapping text or the title moves on. Keyboard still works. `tests/touch.gd` plays the start by touch only.
- Rodin's laptop is a ThinkPad (black lid, red TrackPoint).
- Engine: character keys `quiz`, `prelude`, `appears`, role `prune`; fight hints that wrap move up inside the box.
- Web build for itch.io: `./package.sh web` → `dist/Akatekin-Web.zip` (single-threaded, no special headers needed).

## Verify
From `game/`, each with a timeout (a parse error hangs the runner): `godot --headless --script ../tests/{font,fight,state,route,chapters,puzzles,touch}.gd`. All seven pass. `tests/chapters.gd` plays every later chapter, all three endings and the default ending, and checks every data reference.

## Build
`./package.sh` → `dist/Akatekin-{macOS,Windows,Linux}.zip` (rebuilt 2026-12-18 with everything above). The Mac app is installed at `/Applications/Akatekin.app` and runs headless without errors (`--headless --quit-after 120`). Windows and Linux builds have never been run. `dist/Akatekin.app` is an old leftover folder and is not part of the build.

## Decisions and preferences to keep
- Yusuf is the photo reference for the hero. Ekojan has huge shoulders, no glasses and is not nerdy. The two unnamed WhatsApp photos stay out; Giray is the one next to Murad in one of them.
- Photos are references only and are never copied into `game/`.
- Dialogue is in Turkish, code comments in English, with few comments.
- Murad wants short replies, everything tested, and to be asked before any new dependency. Never open a Godot window without asking.
- Rewards are paid once per encounter. The cheat gives no XP or coins.

## Ideas not done
Real sprites from photos (`game/art/<id>.png`), sound (hook the `event` signal), playtesting the difficulty curve with real players, and checking the Windows and Linux builds on those systems.
