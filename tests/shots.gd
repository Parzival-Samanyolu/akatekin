extends SceneTree
# Renders key screens to ../.superpowers/shots for visual checks. Headless: main.gd paints into an Image.

var g
var out := ProjectSettings.globalize_path("res://").path_join("../.superpowers/shots")


func shot(name: String) -> void:
	g.advance(0.0)
	g.raster = Image.create(320, 180, false, Image.FORMAT_RGBA8)
	g.raster.fill(Color("141323"))
	g._draw()
	g.raster.save_png(out.path_join(name + ".png"))
	g.raster = null


func goto(id: String) -> void:
	var need: String = g.characters[id].get("requires", "")
	if need != "":
		g.s.flags[need] = true
	var at: Array = g.characters[id].at
	g.s.map = g.characters[id].map
	g.pos = Vector2(at[0] - 12, at[1])
	g.advance(0.0)


func finish_dialog() -> void:
	var guard := 0
	while g.mode == "dialog" and guard < 50:
		g.press("accept")
		guard += 1


func talk_shot(id: String, name: String) -> void:
	goto(id)
	g.press("accept")
	shot(name)
	finish_dialog()


func fight_shot(id: String, name: String) -> void:
	goto(id)
	g.press("accept")
	finish_dialog()
	for i in 35:
		g.advance(0.1, Vector2(0, -1 if i % 20 < 10 else 1))
	shot(name + "-dodge")
	g.advance(7.0)
	shot(name + "-choose")
	g._end_fight("spared")
	g.s.flags[g.characters[id].get("encounter", "")] = true


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(out)
	g = load("res://scenes/main.tscn").instantiate()
	g.save_path = "user://shot_slot.json"
	g.text_speed = 0.0
	g.open_title()
	root.add_child(g)
	_run.call_deferred()


func _run() -> void:
	shot("01-title")
	g.press("accept")
	shot("02-intro")
	finish_dialog()
	goto("stone")
	shot("03-coast")
	talk_shot("ekojan", "04-ekojan")
	g.advance(3.5, Vector2.UP)
	shot("05-practice-dodge")
	g.advance(3.0)
	shot("06-choose")
	g._end_fight("spared")
	g.s.flags["practice"] = true
	goto("rodin")
	g.press("accept")
	shot("07-rodin")
	g.shown = 30
	shot("07b-typing")
	finish_dialog()
	goto("ekojan_town")
	shot("08-town")
	goto("merchant")
	g.press("accept")
	g.s.coins = 40
	shot("09-shop")
	g.press("cancel")
	talk_shot("halil", "10-halil")
	goto("bilge")
	shot("11-bilge")
	goto("keko2")
	shot("12-forest")
	fight_shot("kekoreis", "13-reis")
	goto("hollow")
	shot("14-hollow")
	goto("suleyman")
	shot("15-court")
	fight_shot("suleyman", "16-tennis")
	goto("debater1")
	shot("17-meadow")
	fight_shot("zehra", "18-zehra")
	goto("ethem")
	shot("19-bazaar")
	fight_shot("tax2", "20-tax")
	goto("ekojan_palace")
	shot("21-palace")
	g.s.flags["ethem_joined"] = true
	g.s.flags["suleyman_final"] = true
	g.s.peace = 9
	goto("giray")
	g.press("accept")
	shot("22-giray")
	finish_dialog()
	g.advance(3.0, Vector2.UP)
	shot("23-final-dodge")
	g.advance(5.0)
	shot("24-final-choose")
	g._end_fight("spared")
	shot("25-ending-line")
	finish_dialog()
	shot("26-ending")
	g.s.map = "road"
	g.s.cheat = true
	g.s.hp = g.s.max_hp
	g.mode = "world"
	g.s.flags.erase("keko")
	goto("keko")
	g.press("accept")
	finish_dialog()
	g.advance(7.0)
	g.press("code")
	shot("27-code")
	g.submit_code("Mehmet Şen")
	g.press("accept")
	g.press("accept")
	shot("28-bow")
	g._end_fight("spared")
	g.mode = "world"
	goto("rodin")
	shot("29-rodin-thinkpad")
	goto("mathgate")
	g.press("accept")
	finish_dialog()
	shot("30-math-gate-quiz")
	g.cursor = 1
	g.press("accept")
	goto("asko")
	shot("31-math-village")
	talk_shot("cinar", "32-cinar-tree")
	g.prune.cursor = g.prune.lock_pos(0)
	g.press("accept")
	g.advance(1.5, Vector2.UP)
	shot("33-prune")
	g._finish_prune()
	finish_dialog()
	goto("gorkem")
	g.press("accept")
	shot("34-gorkem-lesson")
	finish_dialog()
	shot("35-gorkem-quiz")
	g.press("cancel")
	talk_shot("yavuz_math", "36-yavuz")
	goto("omer")
	shot("37-cabin")
	talk_shot("aras4", "38-aras")
	goto("sarp")
	shot("39-palace-sarp")
	talk_shot("sarp", "40-sarp")
	goto("kagan")
	shot("41-gabar")
	talk_shot("kagan", "42-kagan")
	g.touch_ui = true
	g.pad_dir = Vector2.RIGHT
	goto("kagan")
	shot("43-touch-world")
	talk_shot("kagan", "44-touch-dialog")
	g.pad_dir = Vector2.ZERO
	g.open_title()
	shot("45-touch-title")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://shot_slot.json"))
	quit()
