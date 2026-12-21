extends SceneTree
# New scenes: Matematik köyü (gate quiz, Asko, Çınar pruning, Görkem's lessons), Yedi Aras'ın kulübesi,
# Yavuz sleeping everywhere, Rodin's ThinkPad.

const Controller := preload("res://scripts/controller.gd")
const Prune := preload("res://scripts/prune.gd")
const SAVE := "user://test_puzzles_slot.json"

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


func answer(index: int) -> void:
	c.cursor = index
	c.press("accept")


# Steers the scissors onto the nearest branch and cuts it.
func cut_one() -> bool:
	var target := -1
	for i in c.prune.locks.size():
		if not c.prune.locks[i].cut:
			target = i
			break
	if target < 0:
		return false
	var guard := 0
	while c.prune.cursor.distance_to(c.prune.lock_pos(target)) > 2.0 and guard < 200:
		var d: Vector2 = c.prune.lock_pos(target) - c.prune.cursor
		c.advance(minf(0.02, d.length() / Prune.SPEED), d)
		guard += 1
	c.press("accept")
	return c.prune.locks[target].cut


func test_prune_unit() -> void:
	var p := Prune.new()
	p.start({"time": 5, "reach": 9, "locks": [[100, 50], [200, 50]]})
	check(p.phase == "play" and p.left() == 2, "prune starts")
	check(not p.cut(), "cut far away misses")
	p.cursor = p.lock_pos(0)
	check(p.cut() and p.left() == 1, "cut near a branch")
	p.tick(10.0, Vector2.ZERO)
	check(p.phase == "lost" and p.time_left == 0.0, "time runs out")
	p.start({"time": 5, "locks": [[100, 50]]})
	p.tick(30.0, Vector2.LEFT)
	check(p.cursor.x == Prune.AREA.position.x, "scissors stay in the area")


func _init() -> void:
	DirAccess.remove_absolute(SAVE)
	test_prune_unit()
	c = Controller.new()
	c.save_path = SAVE
	c.text_speed = 0.0
	c.press("accept")
	read_dialog()

	# Yavuz sleeps in five places and never wakes up
	var beds := 0
	for id in c.characters:
		if c.characters[id].get("art", "") == "yavuz":
			beds += 1
			var a := talk(id)
			var b := talk(id)
			check(a.size() == 1 and b.size() == 1 and b[0][1] == talk(id)[0][1], "yavuz repeats his last line " + id)
	check(beds >= 4, "yavuz sleeps everywhere")

	# Rodin's computer is a ThinkPad
	check(c.dialogue.attack.contains("ThinkPad") and c.dialogue.rodin_zehra.contains("ThinkPad"), "rodin has a ThinkPad")
	check(not JSON.stringify(c.dialogue).to_lower().contains("apple"), "no apple computer")

	# Math village: the sign asks first; wrong answer keeps you out
	var xp0: int = c.s.xp
	go("mathgate")
	c.press("accept")
	read_dialog()
	check(c.mode == "quiz" and c.choices.size() == 3 and c.question.contains("15 + 27"), "gate quiz")
	answer(0)
	check(c.mode == "quiz" and c.notice == c.dialogue.quiz_wrong and c.s.map == "town", "wrong answer keeps you out")
	answer(1)
	check(c.s.map == "math" and c.s.flags.get("quiz_math_gate", false) and c.s.xp == xp0 + 5, "right answer opens the village")
	c.s.map = "town"
	go("mathgate")
	c.press("accept")
	check(c.s.map == "math" and c.mode == "world", "gate quiz only once")

	# Trapped until the lesson is over, and the teacher can't see the board
	go("mathback")
	c.press("accept")
	check(c.s.map == "math" and c.notice == c.dialogue.locked_math, "no leaving before the lesson")
	go("gorkem")
	c.press("accept")
	check(c.mode == "world" and c.notice == c.dialogue.locked_gorkem, "gorkem needs the board")
	check(talk("asko")[2][1] == c.dialogue.asko[2], "asko explains the spell")

	# Pruning: fail once by waiting, then cut every curl
	var pre := talk("cinar")
	check(pre[1][0] == "cinar" and c.mode == "prune", "cinar asks for help, pruning starts")
	c.advance(25.0)
	check(c.mode == "dialog" and c.dialogue.cinar_lost[0].ends_with(c.line), "too slow: branches grow back")
	read_dialog()
	check(not c.s.flags.get("cinar", false), "still a tree")
	talk("cinar")
	check(c.mode == "prune", "try again")
	var n: int = c.prune.locks.size()
	var cut := 0
	for i in n:
		if cut_one():
			cut += 1
	check(cut == n, "every branch cut (%d/%d)" % [cut, n])
	check(c.mode == "dialog" and c.dialogue.cinar_won[0].ends_with(c.line), "cinar is free")
	read_dialog()
	check(c.s.flags.get("cinar", false) and c.resolved("cinar").name == "Çınar" and c.resolved("cinar").art == "cinar", "tree turns back into Çınar")
	check(talk("cinar")[0][1] == c.dialogue.cinar_free[0], "cinar thanks you")
	check(talk("asko")[0][1] == c.dialogue.asko_after[0], "asko reacts")

	# Görkem teaches three things, each followed by a question
	var coins: int = c.s.coins
	go("gorkem")
	c.press("accept")
	var lesson := read_dialog()
	check(lesson[0][0] == "gorkem" and lesson[0][1] == c.dialogue.gorkem_l1[0], "first lesson")
	check(c.mode == "quiz" and c.question == "6 × 7 = ?", "first question")
	answer(1)
	read_dialog()
	check(c.question.begins_with("2 + 3 × 4"), "second question")
	answer(0)
	check(c.mode == "quiz" and c.notice == c.dialogue.quiz_wrong, "wrong stays")
	answer(1)
	read_dialog()
	check(c.question.begins_with("x + 5"), "third question")
	c.press("cancel")
	check(c.mode == "world" and not c.s.flags.get("quiz_gorkem", false), "you can walk away mid lesson")
	go("gorkem")
	c.press("accept")
	read_dialog()
	answer(1)
	read_dialog()
	answer(1)
	read_dialog()
	answer(0)
	var after := read_dialog()
	check(c.s.flags.get("quiz_gorkem", false) and after[0][1] == c.dialogue.gorkem_after[0] and c.s.coins == coins + 15, "lesson done, reward")
	go("mathback")
	c.press("accept")
	check(c.s.map == "town", "free to go")
	check(talk("gorkem").size() == c.dialogue.gorkem_after.size(), "no second quiz")

	# Snow White Ömer and seven dwarves, all called Aras
	c.s.flags["practice"] = true
	go("cabindoor")
	c.press("accept")
	check(c.s.map == "cabin", "forest → cabin")
	var dwarves := 0
	for id in c.visible_ids():
		if c.characters[id].get("art", "") == "aras":
			dwarves += 1
			check(c.characters[id].name == "Aras" and talk(id).size() == 1, "dwarf is Aras " + id)
	check(dwarves == 7, "seven Arases")
	check(talk("omer")[0][1].contains("Pamuk Prenses"), "omer is Snow White")
	go("cabinout")
	c.press("accept")
	check(c.s.map == "forest", "cabin → forest")

	# Gabar dağı: Kağan Efe, a private security guard on skis, checks your ID
	c.s.map = "road"
	go("gabarpath")
	c.press("accept")
	check(c.s.map == "gabar", "road → Gabar dağı")
	var k1 := talk("kagan")
	var k2 := talk("kagan")
	check(k1[0][0] == "kagan" and k1[0][1] == c.dialogue.kagan[0] and k2[0][1] == c.dialogue.kagan[1], "kagan checks your ID")
	go("gabarback")
	c.press("accept")
	check(c.s.map == "road", "Gabar dağı → road")

	# Save and load keep the puzzle flags
	go("forest_star")
	c.press("accept")
	read_dialog()
	c.s.flags.erase("cinar")
	check(c.state.load_game(SAVE) and c.s.flags.get("cinar", false) and c.s.flags.get("quiz_gorkem", false), "puzzle flags saved")

	c.free()
	DirAccess.remove_absolute(SAVE)
	print("puzzle tests: ", "OK" if failures == 0 else "%d failed" % failures)
	quit(0 if failures == 0 else 1)
