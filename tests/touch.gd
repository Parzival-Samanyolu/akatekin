extends SceneTree
# On-screen controls: layout in both orientations, stick walking, menu steps, Z/X buttons, dialog taps.

var failures := 0
var g
var pad


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)


func touch(finger: int, at: Vector2, down := true) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = finger
	ev.position = at
	ev.pressed = down
	pad._input(ev)


func drag(finger: int, at: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = finger
	ev.position = at
	pad._input(ev)


func tap(at: Vector2) -> void:
	touch(0, at)
	touch(0, at, false)


func button(action: String) -> Vector2:
	return pad.buttons[action][0]


func inside(p: Vector2, size: Vector2) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x <= size.x and p.y <= size.y


func _initialize() -> void:
	g = load("res://scenes/main.tscn").instantiate()
	g.save_path = "user://test_touch_slot.json"
	g.text_speed = 0.0
	root.add_child(g)
	run.call_deferred()


func run() -> void:
	for n in g.find_children("*", "Node2D", true, false):
		if n.has_method("enable"):
			pad = n
	check(pad != null, "touch pad exists")
	pad.enable()
	check(g.touch, "game knows touch is on")

	for size in [Vector2(390, 180), Vector2(320, 545), Vector2(320, 240)]:
		pad.layout(size)
		check(inside(pad.stick, size), "stick on screen %s" % size)
		for a in pad.buttons:
			check(inside(button(a), size), "%s on screen %s" % [a, size])
			check(button(a).distance_to(pad.stick) > pad.stick_r * 2.2 + 8.0, "%s clear of stick %s" % [a, size])
		check(button("accept").distance_to(button("cancel")) > pad.buttons.accept[1] + pad.buttons.cancel[1], "Z and X apart %s" % size)

	pad.layout(Vector2(390, 180))
	# Title: stick down/up moves the cursor, Z starts, taps on the game read the intro.
	g.open_title()
	g.choices.append("Devam")
	touch(1, pad.stick + Vector2(0, 15))
	check(g.cursor == 1, "stick down moves cursor")
	drag(1, pad.stick + Vector2(0, -15))
	check(g.cursor == 0, "stick up moves cursor")
	touch(1, pad.stick, false)
	check(g.touch_dir == Vector2.ZERO, "release stops")
	tap(button("accept"))
	check(g.mode == "dialog", "Z starts a new game")
	var guard := 0
	while g.mode == "dialog" and guard < 50:
		tap(pad.game_rect.get_center())
		guard += 1
	check(g.mode == "world", "tapping the game reads the intro")

	# World: holding the stick right walks right, even while another finger presses Z.
	var x0: float = g.pos.x
	touch(1, pad.stick + Vector2(20, 0))
	touch(2, button("accept"))
	for i in 10:
		g._process(0.1)
	check(g.pos.x > x0 + 20.0, "stick walks right")
	touch(2, button("accept"), false)
	touch(1, pad.stick, false)
	tap(button("cancel"))
	check(g.mode == "bag", "X opens the bag")
	tap(button("cancel"))
	check(g.mode == "world", "X closes the bag")

	# The C button only shows in a fight once the cheat is unlocked.
	pad.layout(Vector2(390, 180))
	check(not pad.buttons.has("code"), "no C outside fights")
	g.mode = "fight"
	g.s.cheat = true
	pad.layout(Vector2(390, 180))
	check(pad.buttons.has("code"), "C in a fight with the cheat")
	g.mode = "world"

	DirAccess.remove_absolute(ProjectSettings.globalize_path(g.save_path))
	print("touch tests: OK" if failures == 0 else "touch tests: %d failures" % failures)
	quit(1 if failures > 0 else 0)
