# Prompt: Build "Şeyhül Şah Akatekin" (Mario story + Undertale gameplay)

Copy everything below into an AI coding assistant (Claude, ChatGPT, etc.).

---

You are an expert game developer. Build a playable 2D pixel-art game for a school class project. The game must run as a program on my computer, so the whole class can play it together. I know how to code (I was thinking of C, but you choose), so YOU pick the programming language and game library/engine that best fit this project. Choose the BEST option for making this game (best result, best fit for the features below, and good for an AI agent to build and for me to edit), not just the lightest one. Installing things is fine, but everything together (compiler, library, engine, tools) must stay under 20 GB of disk space. Tell me what you chose and why, exactly what to install, and roughly how big it is. Keep the code simple, well organised and easy for students to edit (characters, dialogue and levels in separate data files). Write the in-game dialogue in Turkish, and write code comments in English.

**Before you write any code, ask me questions** about anything that is unclear or that you need to decide (for example my operating system, screen size, controls, art style, or how a mechanic should work). Ask in small groups of questions, wait for my answers, and only then start building.

## Concept
The story of Super Mario, told in the style of Undertale. Camera: Undertale-style angled top-down view where the player walks freely up, down, left and right. Pixel-art look. Fights are Undertale-style mini games, not Mario stomping. Tone: light-hearted class humour. All characters are based on real classmates, so keep every joke friendly (nothing hateful or humiliating). The story itself has no school in it. It is all Crimea and adventure.

## Story
- Hero (the Mario role): **Şeyhül Şah Akatekin**. Solo hero, no Luigi. He is Muslim. Do not add prayer scenes or prayer times.
- The captive (the Peach role): **Murad**. He is not a princess, just a prisoner.
- Villain (the Bowser role): **Lord Giray Han, Khan of Crimea**. He holds Murad.
- Goal: Şeyhül Şah Akatekin travels to Crimea and rescues Murad.

## Enemies
- **Kekos** (the Goombas): brainless drifters (serseri) who wander around aimlessly. They attack with a knife. You have to beat them up a little before you can spare them. They also say funny lines.
- **İmam Hatipliler**: their attack is endless talking. The words drift across the screen as bullets you dodge, and they deal damage. You have to talk to them (persuade them, "ikna etmek") a little before you can spare them.
- **Feminist girls** with a boss, **Zehra**. Zehra stays an enemy and does not help in the final fight.
- **Tax collectors**: appear on one level where Ethem is running away from them and you help him escape.

## Combat system
- Every fight is a short Undertale-style mini game. When it ends, the player picks what to do: say something (persuade) or kick (attack). It depends on the enemy: Keko usually means kick, İmam Hatipli usually means talk.
- In both kinds of fight the player has a chance to spare the enemy.
- The player gains levels by killing OR sparing enemies.
- Winning fights earns money.

## Stats and endings
- Two stats: **Nationalism** (this is the attack stat, it rises as you fight) and **Peace** (it rises as you spare). Talking enemies around also makes the hero more "religious" in the story.
- Three endings:
  1. **National ending**: Giray Han says "that was a test, and you passed it", and hands Murad over (no hard fight).
  2. **Religious ending**: the player talked many enemies around, and then must fight Giray Han hard.
  3. **Peaceful ending**: the player spared everyone, but Giray Han is the one fight that cannot be avoided.
- Final fight: nearly everyone helps the hero (Ethem distracts Giray Han, Ekojan blocks tennis balls, and so on), except Zehra. **Süleyman** fights on Giray Han's side, throwing tennis balls. The player attacks him normally, so he is fair, not frustrating.

## Characters (all classmates, all talk-only NPCs unless noted)
- **Ekojan**: the hero's real-life teacher. He is the tutorial guide (teaches movement, fighting and sparing) and a friend. He disappears after the tutorial, then pops back in a few times (not always), and helps in the final fight.
- **Ethem**: an old friend of the hero. Rescued from the tax collectors, then helps in the final fight.
- **Rodin**: always on his laptop, eating everything. First line: "Mmm, not now, I'm learning C, playing GTA, and eating." Each time you talk to him, he adds one more thing to the list. He comments on what the player has done in the game (spared the Kekos, ran from the tax collectors, and so on). He has a save star next to him.
- **Bilge**: obsessed with USB Type-C. Has his own house with a save star. Whenever you touch the star he just says "Type-C" (the star still saves normally). The text can get longer each time ("Type-C." then "Type-C..." then "TYPE-C!").
- **Halil Efe**: sits in his house playing the real GTA 6 and spoils it. He says he minds you being there but never turns around. On the 10th conversation he slips you the cheat code (see below).
- **Kütahya**: a friend's surname. There is a town called Kütahya and its mayor is also called Kütahya. He gives incredibly generous gifts, but with a cooldown so the player cannot abuse it. The town has shops where you spend money.
- **Süleyman**: easter egg, an unbeatable tennis player on a secret tennis court. In the final fight he is on Giray Han's side (see above).
- **Mehmet Şen**: the cheat character (see below).
- More classmates will be added later, so build a simple data format (name, personality, location, dialogue lines, role) where adding a new NPC is one new entry.

## Items and shop
- Food heals you. Items: **etli ekmek** and **şirab** (based on the Azerbaijani drink). Different foods heal different amounts. Food is sold in Kütahya town.

## Save points
- Respawn stars (like Undertale save points). Rodin and Bilge each have one, and the game has more along the way.

## Secret cheat code
- Halil Efe gives the code on the 10th conversation.
- The cheat is that the player must type **Mehmet Şen** (same name every time, the Turkish Ş makes it a little tricky, one typo means it does not work) each time they want to land a kill-hit.
- When the cheat is used, the enemy says something different from normal: "The owner of Konya is coming, I gotta go!" Then Mehmet Şen appears, says "I own Konya", and everyone bows. No damage, no fight. The cheat ends the fight by authority.

## Art
- Pixel-art sprites. I will provide photos of my classmates, and the art pipeline will turn them into pixelated characters. Use placeholder sprites until then, and make it easy to swap each character's image file.

## The story must stay editable (very important)
Everything above is only the starting draft. The story will change while we build the game: characters, plot, dialogue, enemies, stats, endings and levels can all be edited, replaced, added or removed at any time. So:
- Never hard-code the story into the engine code. Keep the whole story (plot, levels, characters, dialogue, endings, stat rules) in plain, easy-to-read text or data files that I can open and change without touching the code.
- When I tell you "change this part of the story", update the story files and only touch the code if a new mechanic is really needed.
- Do not treat anything in this prompt as final. If I give new instructions later, they override this prompt.

## Design for growth
We will keep adding new levels, characters, enemies, items, dialogue and endings as we go, so build it as a flexible, data-driven framework rather than a fixed game:
- Levels, characters, enemies, items, shops, dialogue and endings live in separate data files (for example JSON or plain text), not hard-coded. Adding a new level or character should mean adding a new file or entry, with little or no change to the engine code.
- Use one generic system for each thing: one fight system that different enemies plug into, one dialogue system, one save-star system, one shop system, one stats system (Nationalism and Peace), one ending check.
- Do not limit the number of levels, characters or items. The class is large and we will add more people over time.
- Include a short guide (README) showing, step by step, how to add a new level, a new NPC, a new enemy, a new item and a new ending.
- Keep the code modular so a new feature can be added without breaking old ones.

## Playing in class
Everyone in the class will play on their own computer, and the computers are a mix of systems. The game must run on Windows, macOS and Linux. Give each system its own easy download (for example an .exe for Windows, a .app for macOS, a binary for Linux) that people can just double-click, with no installing needed on the players' side. Explain how to build each version. The number of classmates in the story is not decided yet, so plan for any number.

## Sound
No sound for now: no music and no sound effects in the first versions. Sound will be added later, so structure the code so music and sound effects can be plugged in easily afterwards.

## Ask questions whenever you are unsure
If anything is unclear, missing or could be done in more than one way, stop and ask me instead of guessing. This applies at every step, not only at the start: unclear story details, a mechanic that could work two ways, a missing character detail, a design choice, a technical choice that affects me. Ask short, specific questions, wait for my answer, and then continue.

## What I want from you
1. Your questions for me first, then a short plan (language and library choice with the reason, install steps, folder structure, list of scenes/levels).
2. A working first version with: the opening in Crimea with Ekojan's tutorial, one Keko fight, one İmam Hatipli fight, the stats system, the save star, Rodin, Bilge, Halil Efe and the cheat code, and the town of Kütahya with the shop.
3. Clear steps to run it, and how to add a new character, a new level and new dialogue.
Then continue building level by level (Kekos level, feminist girls and Zehra, tax collectors and Ethem, the secret tennis court, final fight with all three endings).
