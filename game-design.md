# Şeyhül Şah Akatekin — v1 proposal

A single-player classroom adventure on the Crimean coast. Yusuf is the visual reference for Şeyhül Şah Akatekin, travelling to rescue Murad from Giray Han. Turkish dialogue, friendly jokes, no school or prayer scenes. English code comments. Students should be able to change the adventure without changing the engine.

## Approaches and setup
Murad chose Godot 4 Standard + GDScript for its 2D editor and desktop exports over Python + pygame-ce, which needs more per-platform packaging. After permission, download the stable macOS Standard universal editor, move Godot.app into Applications and install matching templates through Editor → Manage Export Templates. Budget roughly 2–4 GB including downloads, below 20 GB. No .NET or plugins. Use Compatibility rendering.

## Proposed playable route
1. Start or continue → Kırım coast. Ekojan teaches movement, dodging, kicking, talking and sparing in a safe practice round. He leaves after training.
2. Coast road → Keko knife encounter → Rodin's star → İmam Hatipli word encounter. Rodin adds an activity each conversation and responds to earlier choices.
3. Kütahya square → mayor's repeatable gift with a five-minute active-play cooldown, food shop, Bilge and Halil Efe interiors. Bilge's star saves with escalating Type-C lines. Halil Efe faces his game and reveals the cheat on conversation ten. Allow backtracking and optional repeat encounters to try it. End v1 with a marked onward road, not a fake ending.

## Presentation and controls
Original chunky, nearest-filtered pixel art, 320×180 world, integer scaling, Turkish text in a hand-made pixel font on the same grid. Compact four-direction sprites and dialogue portraits like Ekojan v2 (broad shoulders, confident stance). Use named photos as private references only; exclude the two unnamed images. Use replaceable placeholders for missing or ambiguous references. Arrows/WASD move, Enter/Z interact or confirm, Esc/X cancel or open inventory, C opens cheat input in a fight. Suppress shortcuts during text entry. No audio yet; emit events for later sound.

## Rules to review
Dodge for six seconds, then choose kick, persuade, spare or food. Kick once to unlock Keko mercy; persuade twice for the talker. Kicks raise Nationalism and damage; spare raises Peace; track persuasion separately. Zero enemy HP or mercy grants XP and coins once per encounter. Food restores different amounts up to max HP. Exact case-sensitive `Mehmet Şen` after discovery resolves one encounter by authority with Turkish lines and bows, no damage, no kill or mercy credit. Stars persist map, position, stats, inventory, flags, dialogue counters and cooldown locally; defeat restores last save or restarts the coast.

## Structure and verification
Keep `game/` separate from photos. `scenes/` contains reusable world, fight and UI scenes; `scripts/` handles generic movement, triggers, dialogue, combat, shops, saves and rule evaluation. `data/` has separate JSON for levels, characters, dialogue, encounters, items, shops, progression and endings, linked by stable IDs. `art/` holds original sprites only. Builder chooses tuning and file layouts. README covers running, exporting and adding each content type.

Validate references and Turkish text, play both combat outcomes, test wrong and correct cheat input, gift cooldown, shop limits, save/reload and defeat. Check packages exclude photos and include JSON. Export macOS app, Windows exe and Linux executable as separate archives. Test locally on Mac; mark other platforms unverified until run there. Signing or notarization may require separate credentials.

Later: extended Keko route, Zehra, Ethem and tax collectors, secret tennis, Süleyman and Giray Han, allies and three endings. Defer overlapping ending conditions until those chapters are designed.
