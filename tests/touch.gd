extends SceneTree
# Phones: the game must be playable with the on-screen D-pad and Z/X buttons alone.

const Controller := preload("res://scripts/controller.gd")
const SAVE := "user://test_touch_slot.json"

var failures := 0
var c


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)


func tap(pos: Vector2, finger := 0) -> void:
	c.touch(finger, pos, true)
	c.touch(finger, pos, false)


func z() -> void:
	tap(c.BUTTON_Z)


func hold_pad(offset: Vector2, seconds: float) -> void:
	c.touch(1, c.PAD_CENTER + offset, true)
	var t := 0.0
	while t < seconds:
		c.advance(0.05, c._held_direction())
		t += 0.05
	c.touch(1, c.PAD_CENTER + offset, false)


func _init() -> void:
	DirAccess.remove_absolute(SAVE)
	c = Controller.new()
	c.save_path = SAVE
	c.text_speed = 0.0
	check(c.mode == "title", "starts on title")
	tap(Vector2(160, 90))
	check(c.mode == "dialog" and c.touch_ui, "tap on title starts a new game")
	var guard := 0
	while c.mode == "dialog" and guard < 20:
		tap(Vector2(160, 60))
		guard += 1
	check(c.mode == "world", "taps read the intro")

	# Walk right with the pad, then up/left toward Ekojan
	var x0: float = c.pos.x
	hold_pad(Vector2(20, 0), 0.5)
	check(c.pos.x > x0 + 20 and c.pad_dir == Vector2.ZERO, "pad walks right and stops on release")
	var target := Vector2(c.characters.ekojan.at[0] - 10, c.characters.ekojan.at[1])
	guard = 0
	while c.near != "ekojan" and guard < 200:
		var d: Vector2 = target - c.pos
		c.touch(1, c.PAD_CENTER + d.normalized() * 20, true)
		c.advance(0.05, c._held_direction())
		guard += 1
	c.touch(1, c.PAD_CENTER, false)
	check(c.near == "ekojan", "pad reaches Ekojan")
	z()
	check(c.mode == "dialog" and c.speaker == "ekojan", "Z button talks")
	guard = 0
	while c.mode == "dialog" and guard < 20:
		z()
		guard += 1
	check(c.mode == "fight", "practice fight starts")
	c.advance(7.0)
	check(c.fight.phase == "choose" and c.cursor == 0, "choose phase")
	c.touch(2, c.PAD_CENTER + Vector2(20, 0), true)
	c.touch(2, c.PAD_CENTER + Vector2(20, 0), false)
	check(c.cursor == 1, "pad moves the fight cursor")
	z()
	check(c.fight.talks == 1, "Z picks Konuş")
	c.advance(7.0)
	c.cursor = 2
	z()
	check(c.mode == "world" and c.s.flags.get("practice", false), "spare with Z")
	tap(c.BUTTON_X)
	check(c.mode == "bag", "X opens the bag")
	tap(c.BUTTON_X)
	check(c.mode == "world", "X closes the bag")

	c.free()
	DirAccess.remove_absolute(SAVE)
	print("touch tests: ", "OK" if failures == 0 else "%d failed" % failures)
	quit(0 if failures == 0 else 1)
