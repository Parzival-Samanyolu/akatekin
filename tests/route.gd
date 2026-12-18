extends SceneTree
# Full route through the controller using an isolated save file.

const Controller := preload("res://scripts/controller.gd")
const PixelFont := preload("res://scripts/pixelfont.gd")
const SAVE := "user://test_route_slot.json"

var failures := 0
var c
var events: Array = []


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)


func press(action: String, times := 1) -> void:
	for i in times:
		c.press(action)


# Press accept until the dialog closes; returns the speakers seen.
func read_dialog() -> Array:
	var seen: Array = []
	var guard := 0
	while c.mode == "dialog" and guard < 100:
		seen.append(c.speaker)
		c.press("accept")
		guard += 1
	return seen


func go(id: String) -> void:
	var at: Array = c.characters[id].at
	c.pos = Vector2(float(at[0]) - 10.0, float(at[1]))
	c.advance(0.0)
	check(c.near == id, "near " + id + " got " + c.near)


func talk(id: String) -> Array:
	go(id)
	c.press("accept")
	return read_dialog()


func line_of(id: String) -> String:
	go(id)
	c.press("accept")
	var text: String = c.line
	read_dialog()
	return text


func texts(id: String) -> Array:
	go(id)
	c.press("accept")
	var out: Array = []
	var guard := 0
	while c.mode == "dialog" and guard < 100:
		out.append(c.line)
		c.press("accept")
		guard += 1
	return out


func wait_choose() -> void:
	c.advance(7.0)
	check(c.fight.phase == "choose" and c.mode == "fight", "reaches choose")


func pick(label: String) -> void:
	var i: int = c.choices.find(label)
	check(i >= 0, "choice " + label)
	c.cursor = maxi(i, 0)
	c.press("accept")


func new_controller() -> void:
	c = Controller.new()
	c.save_path = SAVE
	c.text_speed = 0.0
	c.event.connect(func(kind: String, data: Dictionary) -> void: events.append(kind))
	c.open_title()


func _init() -> void:
	DirAccess.remove_absolute(SAVE)
	new_controller()
	root.add_child(c)

	# Title and intro
	check(c.mode == "title" and c.choices == ["Yeni oyun"], "title without save")
	press("accept")
	check(c.mode == "dialog" and c.line == c.dialogue.intro[0] and c.speaker == "", "intro line 1")
	press("accept")
	check(c.line == c.dialogue.intro[1], "intro line 2")
	press("accept", c.dialogue.intro.size() - 1)
	check(c.mode == "world" and c.pos == Vector2(35, 120) and is_same(c.s, c.state.s), "world start")
	check(c.visible_ids().has("ekojan") and not c.visible_ids().has("keko"), "coast ids")

	# Movement and clamp
	c.advance(0.1, Vector2.RIGHT)
	check(c.pos.x > 35 and c.step in [1, 2] and c.facing == Vector2.RIGHT, "walk")
	c.advance(0.1)
	check(c.step == 0, "idle")
	c.advance(10.0, Vector2(-1, -1))
	check(c.pos == Vector2(14, 87), "clamp low")
	c.advance(10.0, Vector2(1, 1))
	check(c.pos == Vector2(306, 151), "clamp high")
	c.advance(0.0, Vector2.UP)
	check(c.facing == Vector2.UP, "facing vertical")

	# Locked exit, Ekojan practice
	go("east")
	press("accept")
	check(c.mode == "world" and c.notice == c.dialogue.locked_practice, "locked exit names practice")
	c.advance(2.1)
	check(c.notice == "", "notice expires")
	var seen := talk("ekojan")
	check(seen.size() == c.dialogue.lesson.size() and seen.count("ekojan") == seen.size() and c.mode == "fight" and c.encounter == "practice", "lesson then fight")
	c.s.hp = 25
	wait_choose()
	check(c.choices == ["Tekme", "Konuş", "Bağışla", "Yemek"], "fight labels")
	pick("Bağışla")
	check(c.mode == "fight" and c.notice == c.dialogue.practice, "spare blocked shows hint")
	pick("Tekme")
	check(c.fight.phase == "dodge" and c.choices == [] and c.s.nationalism == 1, "kick starts next round")
	wait_choose()
	press("cancel")
	check(c.mode == "bag" and c.choices == [], "X opens bag in fight")
	press("cancel")
	check(c.mode == "fight" and c.choices.size() == 4, "bag cancel returns")
	pick("Bağışla")
	check(c.mode == "world" and c.notice == c.dialogue.spared and c.s.flags.practice and c.s.xp == 5 and c.s.coins == 5, "practice spared + reward")
	check(c.s.peace == 1 and not c.visible_ids().has("ekojan"), "ekojan leaves")
	check(c.s.hp == 25, "practice is harmless")

	# Save star (camp)
	c.s.hp = 10
	talk("camp")
	check(c.s.hp == c.s.max_hp and c.notice == c.dialogue.saved and FileAccess.file_exists(SAVE), "camp save heals")

	# Road, Keko
	go("east")
	press("accept")
	check(c.s.map == "road" and c.pos == Vector2(44, 120) and c.near == "", "to road, clear of exit")
	press("cancel")
	check(c.mode == "bag", "bag opens")
	press("cancel")
	check(c.mode == "world", "bag closes")
	c.s.hp = 999
	c.s.max_hp = 999
	seen = talk("keko")
	check(seen.size() == c.dialogue.knife.size() and seen.count("keko") == seen.size() and c.mode == "fight", "keko intro then fight")
	wait_choose()
	pick("Bağışla")
	check(c.mode == "fight" and c.notice == c.dialogue.keko, "keko spare needs kick")
	pick("Tekme")
	wait_choose()
	pick("Bağışla")
	check(c.mode == "world" and c.s.flags.keko_spared and not c.s.flags.has("keko_killed"), "keko spared")
	check(c.s.xp == 20 and c.s.coins == 15, "keko reward")

	# Rodin: growing list and reaction
	var r1 := texts("rodin")
	check(r1.size() == 2 and r1[0] == c.dialogue.mercy, "rodin reacts to mercy")
	check(r1[1] == c.dialogue.busy[0] + ".", "rodin first list")
	var r2 := texts("rodin")
	check(r2[1] == c.dialogue.busy[0] + c.dialogue.busy[1] + ".", "rodin list grows")
	var n: int = c.dialogue.busy.size() + 1
	for i in n - 3:
		texts("rodin")
	var rn := texts("rodin")
	check(rn[1].ends_with(c.dialogue.extra.replace("{n}", str(n)) + ".") and not rn[1].contains("%d. " % (n + 1)), "rodin extra uses n")
	var pf := PixelFont.new()
	var rodin_rows := 0
	for i in 10:
		rodin_rows = maxi(rodin_rows, pf.wrap_lines(texts("rodin")[1], 244).size())
	check(texts("rodin")[1].length() < 170 and rodin_rows <= 3, "rodin list stays short")

	# Repeat prompt: cancel, then confirm and kill
	go("keko")
	press("accept")
	check(c.line == c.dialogue.repeat and c.speaker == "keko", "repeat prompt")
	press("cancel")
	check(c.mode == "world", "repeat cancel")
	go("keko")
	press("accept")
	press("accept")
	check(c.mode == "fight" and c.encounter == "keko", "repeat starts fight")
	var coins: int = c.s.coins
	for i in 3:
		wait_choose()
		pick("Tekme")
	check(c.mode == "world" and c.s.flags.keko_killed and not c.s.flags.has("keko_spared"), "keko killed")
	check(c.notice == c.dialogue.killed and c.s.coins == coins, "no second reward")
	check(texts("rodin")[0] == c.dialogue.attack, "rodin reacts to attack")

	# Talker needs two talks, gate locked until then
	go("gate")
	press("accept")
	check(c.mode == "world" and c.notice == c.dialogue.locked, "gate locked")
	talk("talker")
	check(c.mode == "fight", "talker fight")
	wait_choose()
	pick("Konuş")
	wait_choose()
	pick("Bağışla")
	check(c.mode == "fight" and c.notice == c.dialogue.talker, "talker spare needs two talks")
	pick("Konuş")
	wait_choose()
	pick("Bağışla")
	check(c.mode == "world" and c.s.flags.talker_spared and c.s.persuasion == 2, "talker spared")

	# Road star saves
	talk("roadstar")
	check(c.notice == c.dialogue.saved, "road star saves")

	# Town
	go("gate")
	press("accept")
	check(c.s.map == "town" and c.near == "", "to town, clear of exit")
	c.s.coins = 0
	seen = talk("mayor")
	check(c.s.coins == 50 and c.line == "" and seen.size() == 1, "gift")
	go("mayor")
	press("accept")
	check(c.s.coins == 50 and c.line.contains("300"), "gift cooldown message")
	read_dialog()
	c.advance(299.0)
	go("mayor")
	press("accept")
	check(c.s.coins == 50 and c.line.contains("1 saniye"), "still cooling")
	read_dialog()
	c.advance(1.0)
	talk("mayor")
	check(c.s.coins == 100, "gift again")

	# Shop and bag
	go("merchant")
	press("accept")
	check(c.mode == "shop" and c.choices.size() == 3 and c.choices[0].begins_with("etli ekmek"), "shop opens")
	press("accept")
	check(c.s.inventory.get("etli_ekmek", 0) == 1 and c.s.coins == 85, "buy")
	c.s.coins = 0
	press("accept")
	check(c.s.inventory.etli_ekmek == 1 and c.s.coins == 0, "cannot afford")
	press("cancel")
	check(c.mode == "world", "shop closes")
	c.s.hp = c.s.max_hp
	press("cancel")
	check(c.mode == "bag" and c.choices == ["etli ekmek x1"], "bag lists food")
	press("accept")
	check(c.s.inventory.etli_ekmek == 1, "full hp keeps food")
	c.s.hp = c.s.max_hp - 5
	press("accept")
	check(c.s.hp == c.s.max_hp and c.s.inventory.is_empty() and c.choices == [], "eat heals")
	press("cancel")

	# Bilge escalates, star saves
	c.s.map = "usb"
	check(texts("bilge") == [c.dialogue.bilge[0]], "bilge")
	check(line_of("bilge") == c.dialogue.bilge[1], "bilge escalates")
	check(line_of("bilge") == "Type-C." and line_of("bilge") == "Type-C.", "bilge clamps")
	c.s.hp = 3
	go("plug")
	press("accept")
	check(c.line == "Type-C." and c.s.hp == c.s.max_hp and c.notice == c.dialogue.saved, "plug saves with Type-C")
	read_dialog()
	check(line_of("plug") == "Type-C...", "plug escalates")

	# Halil threshold
	c.s.map = "console"
	check(not c.s.cheat, "no cheat yet")
	for i in 9:
		check(line_of("halil") == c.dialogue.spoiler[i % c.dialogue.spoiler.size()], "halil spoiler %d" % (i + 1))
	check(not c.s.cheat, "no cheat before 10")
	go("halil")
	press("accept")
	check(c.line == c.dialogue.secret and c.s.cheat, "halil secret on tenth")
	read_dialog()
	check(events.has("cheat_unlocked"), "cheat event")

	# Authority on the repeat talker fight
	c.s.map = "road"
	c.s.coins = 7
	var before: Dictionary = {"xp": c.s.xp, "coins": c.s.coins, "n": c.s.nationalism, "p": c.s.peace, "t": c.s.persuasion}
	go("talker")
	press("accept")
	check(c.mode == "dialog" and c.line == c.dialogue.repeat, "repeat prompt before authority")
	press("accept")
	check(c.mode == "fight", "talker again")
	press("code")
	check(c.mode == "code" and c.typed == "", "code opens")
	press("cancel")
	check(c.mode == "fight", "code cancel")
	press("code")
	check(not c.submit_code("Mehmet Sen") and c.mode == "code" and c.typed == "", "wrong code")
	check(not c.submit_code("mehmet şen") and c.mode == "code", "code is case sensitive")
	check(c.submit_code("Mehmet Şen") and c.mode == "dialog", "right code")
	check(c.fight.phase == "authority" and c.line == c.dialogue.authority[0] and c.speaker == "talker", "authority enemy line")
	press("accept")
	check(c.speaker == "mehmet" and c.line == c.dialogue.authority[1], "mehmet line")
	press("accept")
	check(c.speaker == "bow" and c.line == c.dialogue.authority[2], "bow line")
	press("accept")
	check(c.mode == "world" and c.s.flags.talker_authority, "authority done")
	check(c.s.xp == before.xp and c.s.coins == before.coins and c.s.nationalism == before.n and c.s.peace == before.p and c.s.persuasion == before.t, "authority gives no credit")

	# Code is locked without the cheat
	c.s.cheat = false
	talk("keko")
	check(c.mode == "fight", "keko again")
	press("code")
	check(c.mode == "fight", "code needs cheat")
	c.s.cheat = true

	# Defeat restores the last save
	c.s.hp = 1
	c.s.coins = 123
	c.fight.bullets.append({"pos": c.fight.player, "word": "", "size": Vector2(4, 12)})
	c.fight._velocities.append(Vector2.ZERO)
	c.advance(0.05)
	check(c.mode == "world" and c.notice == c.dialogue.dead, "defeat returns to world")
	check(c.s.hp == c.s.max_hp and c.s.coins != 123 and c.s.map == "usb", "defeat restores last save")

	# Defeat without a save restarts the coast
	var nosave := Controller.new()
	nosave.save_path = SAVE
	nosave.text_speed = 0.0
	check(FileAccess.file_exists(SAVE), "old save exists")
	for i in nosave.dialogue.intro.size() + 1:
		nosave.press("accept")
	check(nosave.mode == "world", "nosave reaches world")
	nosave.s.flags["talker"] = true
	nosave.s.hp = 1
	nosave._begin_fight("keko")
	nosave.fight.bullets.append({"pos": nosave.fight.player, "word": "", "size": Vector2(4, 12)})
	nosave.fight._velocities.append(Vector2.ZERO)
	nosave.advance(0.05)
	check(nosave.mode == "world" and nosave.s.map == "coast" and nosave.s.hp == 30 and nosave.s.flags.is_empty(), "defeat restarts coast")
	nosave.free()

	# Fight food restores and uses a round
	c.s.map = "road"
	c.s.inventory["sirab"] = 1
	c._begin_fight("keko")
	wait_choose()
	c.s.hp = c.s.max_hp - 100
	var hp_before: int = c.s.hp
	pick("Yemek")
	check(c.mode == "bag" and c.choices == ["şirab x1"], "fight bag")
	press("accept")
	check(c.mode == "fight" and c.s.hp == hp_before + 6 and c.fight.phase == "dodge" and c.fight.rounds == 2, "fight food heals, new round")
	c.mode = "world"

	# Continue loads the save
	c.save_path = SAVE
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var saved_map: String = saved.map
	var second := Controller.new()
	second.save_path = SAVE
	second.open_title()
	check(second.choices == ["Yeni oyun", "Devam"], "title with save")
	second.cursor = 1
	second.press("accept")
	check(second.mode == "world" and second.s.map == saved_map and second.s.counts.talk_plug == 1, "continue loads")
	second.free()

	# Typewriter: letters appear over time, accept first finishes the line
	var tw := Controller.new()
	tw.save_path = "user://test_tw_slot.json"
	tw.press("accept")
	var first: String = tw.line
	check(tw.mode == "dialog" and tw.shown == 0 and tw.typing(), "typewriter starts empty")
	tw.advance(0.11)
	check(tw.shown == 4, "typewriter 40 chars/s")
	tw.press("accept")
	check(tw.line == first and tw.shown == first.length() and not tw.typing(), "accept finishes line")
	tw.press("accept")
	check(tw.line == tw.dialogue.intro[1] and tw.shown == 0, "accept then next line")
	tw.line = "Ah. Evet"
	tw.shown = 0
	tw.advance(0.08)
	check(tw.shown == 3, "types up to the period")
	tw.advance(0.2)
	check(tw.shown == 3, "pauses after the period")
	tw.advance(0.1)
	check(tw.shown > 3, "resumes after pause")
	tw.free()

	DirAccess.remove_absolute(SAVE)
	print("route tests: ", "OK" if failures == 0 else "%d failed" % failures)
	quit(0 if failures == 0 else 1)
