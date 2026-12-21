extends SceneTree
# Data integrity and the later chapters: forest, secret court, meadow, bazaar, palace and all endings.

const Controller := preload("res://scripts/controller.gd")
const SAVE := "user://test_chapters_slot.json"

var failures := 0
var c


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)


func read_dialog() -> Array:
	var seen: Array = []
	var guard := 0
	while c.mode == "dialog" and guard < 100:
		seen.append([c.speaker, c.line])
		c.press("accept")
		guard += 1
	return seen


func go(id: String) -> void:
	var at: Array = c.characters[id].at
	c.s.map = c.characters[id].map
	c.pos = Vector2(float(at[0]) - 10.0, float(at[1]))
	c.advance(0.0)
	check(c.near == id, "near " + id + " got " + c.near)


func talk(id: String) -> Array:
	go(id)
	c.press("accept")
	return read_dialog()


func pick(label: String) -> void:
	c.cursor = maxi(c.choices.find(label), 0)
	c.press("accept")


# Plays the current fight to the end: talk or kick until spare opens, then spare (or kick to kill).
func play_fight(kill := false, prefer := "talk") -> void:
	var guard := 0
	while c.mode == "fight" and guard < 60:
		guard += 1
		c.s.max_hp = maxi(c.s.max_hp, 500)
		c.s.hp = c.s.max_hp
		c.advance(7.0)
		if c.mode != "fight" or c.fight.phase != "choose":
			continue
		var needs: Dictionary = c.fight_cfg.get("spare_needs", {})
		if not kill and c.fight.can_spare():
			pick("Bağışla")
		elif kill or int(needs.get("kick", 0)) > c.fight.kicks:
			pick("Tekme")
		elif int(needs.get("talk", 0)) > c.fight.talks:
			pick("Konuş")
		else:
			pick("Konuş" if prefer == "talk" else "Tekme")


func fight(id: String, kill := false, prefer := "talk") -> void:
	go(id)
	c.press("accept")
	read_dialog()
	check(c.mode == "fight", "fight starts " + id)
	play_fight(kill, prefer)
	check(c.mode == "world", "fight ends " + id)


func fresh() -> void:
	if c != null:
		c.free()
	c = Controller.new()
	c.save_path = SAVE
	c.text_speed = 0.0
	c.press("accept")
	read_dialog()


func check_data() -> void:
	var d: Dictionary = c.dialogue
	for id in c.characters:
		var ch: Dictionary = c.characters[id]
		var where: String = "character " + id
		if ch.get("map", "") != "":
			check(c.levels.has(ch.map), where + " map")
		for v in [ch] + ch.get("variants", []):
			if v.has("lines"):
				check(d.has(v.lines), where + " lines " + v.lines)
		if ch.has("encounter"):
			check(c.encounters.has(ch.encounter) and d.has(ch.encounter), where + " encounter + hint")
		if ch.get("role", "") == "exit":
			check(ch.to.size() == 3 and c.levels.has(ch.to[0]), where + " exit target")
		if ch.has("locked"):
			check(d.has(ch.locked), where + " locked text")
		if ch.has("requires"):
			var r: String = ch.requires
			var puzzle_flags := ["practice"]
			for q in c.puzzles.get("quizzes", {}):
				puzzle_flags.append("quiz_" + q)
			for pz in c.puzzles.get("prune", {}).values():
				puzzle_flags.append(pz.get("sets", ""))
			check(c.encounters.has(r) or r in puzzle_flags, where + " requires a fight or puzzle flag")
		if ch.has("quiz"):
			check(c.puzzles.quizzes.has(ch.quiz), where + " quiz")
		if ch.has("prune"):
			check(c.puzzles.prune.has(ch.prune), where + " prune")
		if ch.has("prelude"):
			check(d.has(ch.prelude), where + " prelude lines")
		for flag in ch.get("react", {}):
			check(d.has(ch.react[flag]), where + " react " + flag)
	for e in c.endings_data.endings:
		check(d.has("final_" + e.id) and d.has("ending_" + e.id), "ending lines " + e.id)
		check(e.fight == "" or c.encounters.has(e.fight), "ending fight " + e.id)
	check(c.ending_info(c.endings_data.default).size() > 0, "default ending exists")
	for q in c.puzzles.quizzes.values():
		for k in [q.get("intro", "")] + q.questions.map(func(x): return x.get("teach", "")):
			check(k == "" or d.has(k), "quiz lines " + k)
		for x in q.questions:
			check(int(x.answer) >= 0 and int(x.answer) < x.options.size(), "quiz answer in range " + x.q)
	for pz in c.puzzles.prune.values():
		check(d.has(pz.won) and d.has(pz.lost) and pz.locks.size() > 0, "prune lines and branches")
	for enc in c.encounters:
		var cfg: Dictionary = c.encounters[enc]
		for pair in cfg.get("actions", []):
			check(pair[0] in ["kick", "talk", "spare", "food"] or cfg.get("acts", {}).has(pair[0]), enc + " act " + pair[0])
		for a in c.encounters[enc].get("allies", []):
			check(c.characters.has(a.actor) or a.actor in ["ekojan", "ethem"], "ally " + a.actor)


func to_palace() -> void:
	for f in ["practice", "keko", "talker", "keko2", "keko3", "kekoreis", "debate1", "debate2", "zehra", "tax1", "tax2", "suleyman_final"]:
		c.s.flags[f] = true
	c.s.flags["ethem_joined"] = true


func _init() -> void:
	DirAccess.remove_absolute(SAVE)
	fresh()
	check_data()

	# Speaker prefixes in lines
	c._say(["@murad Merhaba", "@- Anlatıcı", "Düz"], "giray")
	check(c.speaker == "murad" and c.line == "Merhaba", "@speaker sets speaker")
	c.press("accept")
	check(c.speaker == "" and c.line == "Anlatıcı", "@- is narration")
	c.press("accept")
	check(c.speaker == "giray" and c.line == "Düz", "plain line keeps default speaker")
	c.press("accept")

	# Town now leads to the forest
	for f in ["practice", "keko", "talker"]:
		c.s.flags[f] = true
	go("forestgate")
	c.press("accept")
	check(c.s.map == "forest", "town → forest")

	# Forest: Kekos in order, Reis gates the exit, all vanish after
	go("fnext")
	c.press("accept")
	check(c.s.map == "forest" and c.notice == c.dialogue.locked_forest, "forest exit locked")
	go("keko3")
	c.press("accept")
	check(c.mode == "world" and c.notice == c.dialogue.locked_keko3, "keko3 needs keko2")
	var hp_before: int = c.s.max_hp
	fight("keko2", false, "kick")
	fight("keko3", false, "kick")
	fight("kekoreis", false, "kick")
	check(c.s.flags.get("kekoreis_spared", false) and c.s.max_hp > hp_before, "reis spared, max hp grows with level")
	check(not c.visible_ids().has("keko2") and not c.visible_ids().has("kekoreis"), "kekos leave")
	check(talk("rodin")[0][1] == c.dialogue.rodin_kekos, "rodin knows about reis")

	# Secret court: Süleyman cannot be beaten
	go("hollow")
	c.press("accept")
	check(c.s.map == "court", "hollow leads to court")
	go("suleyman")
	c.press("accept")
	read_dialog()
	play_fight()
	check(c.s.flags.get("suleyman_court_lost", false) and c.notice == c.dialogue.lost, "tennis lost")
	var again := talk("suleyman")
	check(again[0][1] == c.dialogue.tennis_again[0], "suleyman remembers")
	if c.mode == "fight":
		play_fight()

	# Meadow: debaters in order, Zehra stays an enemy afterwards
	fight("debater1")
	fight("debater2")
	var p: int = c.s.persuasion
	go("zehra")
	c.press("accept")
	read_dialog()
	check(c.mode == "fight" and c.fight_cfg.has("acts"), "zehra is a Model UN session")
	c.advance(7.0)
	check(c.choices == ["Söz al", "Önerge", "Kaynak", "Oyla"], "zehra act labels")
	pick("Oyla")
	check(c.mode == "fight" and c.notice == c.dialogue.zehra, "vote needs all three acts")
	for label in ["Söz al", "Söz al", "Önerge", "Kaynak"]:
		c.advance(7.0)
		pick(label)
	check(c.fight.reply == c.encounters.zehra.acts.source.line, "act reply shown")
	c.advance(7.0)
	pick("Oyla")
	check(c.mode == "world" and c.s.flags.get("zehra_spared", false) and c.s.persuasion >= p + 4, "zehra won over with points and motions")
	var z := talk("zehra")
	check(c.mode == "world" and z[0] == ["zehra", c.dialogue.zehra_after[0]], "zehra talks, no fight, no help")
	check(not c.s.flags.has("zehra_joined"), "zehra never joins")

	# Bazaar: Ethem runs, tax collectors, then Ethem joins
	check(talk("ethem")[0][1] == c.dialogue.ethem_run[0] and not c.s.flags.has("ethem_joined"), "ethem running")
	go("bnext")
	c.press("accept")
	check(c.s.map == "bazaar", "palace locked before tax")
	fight("tax1")
	fight("tax2", false, "kick")
	check(talk("ethem")[0][1] == c.dialogue.ethem_free[0] and c.s.flags.get("ethem_joined", false), "ethem joins")
	go("bazaar_food")
	c.press("accept")
	check(c.mode == "shop" and c.choices[0].begins_with("çiğ börek"), "bazaar shop")
	c.press("cancel")
	go("bnext")
	c.press("accept")
	check(c.s.map == "palace", "bazaar → palace")

	# Palace: Süleyman guards the Han
	go("giray")
	c.press("accept")
	check(c.mode == "world" and c.notice == c.dialogue.locked_palace, "han needs suleyman")
	fight("guard")

	# Peaceful ending (spare-heavy run): allies help, then ending screen
	c.s.nationalism = 0
	c.s.persuasion = 0
	c.s.peace = 9
	check(not c.visible_ids().has("sarp"), "sarp hidden before the attack")
	go("giray")
	c.press("accept")
	var lines := read_dialog()
	var n_pre: int = c.dialogue.sarp_attack.size()
	check(lines[1][0] == "sarp" and lines[2][0] == "suleyman" and lines[4][0] == "giray", "sarp attacks, suleyman saves the han")
	check(lines[n_pre][0] == "giray" and lines[n_pre + 2][0] == "murad", "final speakers")
	check(c.visible_ids().has("sarp") and c.s.flags.get("seen_sarp_attack", false), "sarp stays in the palace")
	check(c.mode == "fight" and c.encounter == "giray", "peaceful → giray fight")
	check(c.allies.has("ekojan") and c.allies.has("ethem") and c.fight_cfg.spawn_interval == 0.75 and c.fight_cfg.ball_chance == 0.05, "allies change the fight")
	check(c.fight_cfg.flavor.size() == c.encounters.giray.flavor.size() + 2, "ally lines added")
	play_fight()
	check(c.mode == "dialog" and c.line == c.dialogue.ending_peaceful[0], "ending lines after fight")
	read_dialog()
	check(c.mode == "end" and c.ending == "peaceful" and c.s.flags.ending_peaceful, "peaceful ending screen")
	c.press("accept")
	check(c.mode == "title", "end returns to title")

	# National ending: no fight
	fresh()
	to_palace()
	c.s.nationalism = 14
	c.s.peace = 3
	go("giray")
	c.press("accept")
	read_dialog()
	check(c.encounter == "", "national: no fight")
	read_dialog()
	check(c.mode == "end" and c.ending == "national", "national ending")

	# Religious ending: the hard fight
	fresh()
	to_palace()
	c.s.persuasion = 12
	c.s.peace = 20
	go("giray")
	c.press("accept")
	read_dialog()
	check(c.encounter == "giray_hard" and c.fight_cfg.enemy_hp > c.encounters.giray.enemy_hp, "religious → hard fight")
	play_fight()
	read_dialog()
	check(c.mode == "end" and c.ending == "religious", "religious ending")

	# No stat high enough: default ending
	fresh()
	to_palace()
	go("giray")
	c.press("accept")
	read_dialog()
	check(c.encounter == "giray", "default → peaceful fight")

	# Losing the final fight cancels the ending and restores the save
	c.s.hp = 1
	c.fight.bullets.append({"pos": c.fight.player, "word": "", "size": Vector2(4, 12)})
	c.fight._velocities.append(Vector2.ZERO)
	c.advance(0.05)
	check(c.mode == "world" and c.ending == "" and c._ending_after == "", "defeat cancels ending")

	c.free()
	DirAccess.remove_absolute(SAVE)
	print("chapter tests: ", "OK" if failures == 0 else "%d failed" % failures)
	quit(0 if failures == 0 else 1)
