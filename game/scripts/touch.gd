extends Node2D
# On-screen controls for phones and tablets: a stick on the left, Z/X (and C in a fight) on the right.
# Turns itself on at the first touch, or at start when the device has a touchscreen.
# Landscape: the game sits in the middle and the controls use the side margins.
# Portrait: the game sits at the top and the controls go below it.

const STICK := 22.0
const DEAD := 5.0
const REPEAT_FIRST := 0.4
const REPEAT_NEXT := 0.15
const DIRS := {"right": Vector2.RIGHT, "left": Vector2.LEFT, "down": Vector2.DOWN, "up": Vector2.UP}

var game
var on := false
var stick := Vector2.ZERO
var stick_r := STICK
var buttons := {}  # action -> [center, radius, label]
var game_rect := Rect2(0, 0, 320, 180)
var _stick_finger := -1
var _held := {}  # finger -> action
var _knob := Vector2.ZERO
var _dir := ""
var _repeat := 0.0


func _ready() -> void:
	if DisplayServer.is_touchscreen_available():
		enable()


func enable() -> void:
	if on:
		return
	on = true
	get_tree().root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	if game:
		game.touch = true


func layout(size: Vector2) -> void:
	var portrait := size.x / size.y < 320.0 / 180.0 + 0.01
	if portrait:
		var top := floorf(minf(maxf(size.y - 180.0 - 120.0, 0.0), 24.0))
		game_rect = Rect2(floorf((size.x - 320.0) / 2.0), top, 320, 180)
		var k := clampf((size.y - game_rect.end.y) / 140.0, 1.0, 1.5)
		stick_r = STICK * k
		var y := minf(game_rect.end.y + (size.y - game_rect.end.y) / 2.0, size.y - stick_r - 6.0)
		stick = Vector2(game_rect.position.x + 20 + stick_r * 1.4, y)
		_place_buttons(Vector2(game_rect.end.x - 20 - 16 * k, y), k)
	else:
		game_rect = Rect2(floorf((size.x - 320.0) / 2.0), 0, 320, 180)
		var margin := game_rect.position.x
		stick_r = STICK
		stick = Vector2(maxf(margin / 2.0, stick_r + 4.0), size.y - stick_r - 18.0)
		_place_buttons(Vector2(size.x - maxf(margin / 2.0, 18.0), size.y - 50.0), 0.8 if margin < 40.0 else 1.0)


func _place_buttons(at: Vector2, k: float) -> void:
	buttons = {
		"accept": [at + Vector2(0, -16) * k, 13.0 * k, "Z"],
		"cancel": [at + Vector2(-14, 18) * k, 11.0 * k, "X"],
	}
	if game and game.mode in ["fight", "code"] and game.s.cheat:
		buttons["code"] = [at + Vector2(0, -48) * k, 9.0 * k, "C"]


func _process(delta: float) -> void:
	if not on or not game:
		return
	var size := get_viewport().get_visible_rect().size
	layout(size)
	game.position = game_rect.position
	if _dir != "":
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = REPEAT_NEXT
			game.press(_dir)
	queue_redraw()


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		enable()
		if ev.pressed:
			_touch_down(ev.index, ev.position)
		else:
			_touch_up(ev.index)
	elif ev is InputEventScreenDrag and ev.index == _stick_finger:
		_move_stick(ev.position)
	else:
		return
	get_viewport().set_input_as_handled()


func _touch_down(finger: int, at: Vector2) -> void:
	for action in buttons:
		var b: Array = buttons[action]
		if at.distance_to(b[0]) <= b[1] + 8.0:
			_held[finger] = action
			game.press(action)
			return
	if at.distance_to(stick) <= stick_r * 2.2 or (at.x < game_rect.position.x + 120.0 and not game_rect.has_point(at)):
		_stick_finger = finger
		_move_stick(at)
	elif game.mode in ["dialog", "end"] or (game.mode == "title" and game_rect.has_point(at)):
		game.press("accept")


func _touch_up(finger: int) -> void:
	_held.erase(finger)
	if finger == _stick_finger:
		_stick_finger = -1
		_knob = Vector2.ZERO
		_dir = ""
		game.touch_dir = Vector2.ZERO


func _move_stick(at: Vector2) -> void:
	var d := at - stick
	_knob = d.limit_length(stick_r)
	if d.length() < DEAD:
		game.touch_dir = Vector2.ZERO
		_dir = ""
		return
	game.touch_dir = d.normalized()
	var dir := ""
	if absf(d.x) >= absf(d.y):
		dir = "right" if d.x > 0 else "left"
	else:
		dir = "down" if d.y > 0 else "up"
	if dir != _dir:
		_dir = dir
		_repeat = REPEAT_FIRST
		game.press(dir)


func box(x: float, y: float, w: float, h: float, c: Color) -> void:
	draw_rect(Rect2(x, y, w, h), c)


func _draw() -> void:
	if not on:
		return
	var paper := Color(1, 0.94, 0.8, 0.35)
	var gold := Color(1, 0.8, 0.38, 0.55)
	draw_circle(stick, stick_r, Color(0.1, 0.09, 0.17, 0.45))
	draw_arc(stick, stick_r, 0, TAU, 32, paper, 1.0)
	for v in DIRS.values():
		var tip: Vector2 = stick + v * (stick_r - 4)
		var side: Vector2 = v.orthogonal() * 3
		draw_colored_polygon(PackedVector2Array([tip, tip - v * 4 + side, tip - v * 4 - side]), paper)
	draw_circle(stick + _knob, stick_r * 0.4, gold if _stick_finger >= 0 else paper)
	for action in buttons:
		var b: Array = buttons[action]
		var down: bool = action in _held.values()
		draw_circle(b[0], b[1], Color(0.1, 0.09, 0.17, 0.55) if not down else Color(1, 0.8, 0.38, 0.45))
		draw_arc(b[0], b[1], 0, TAU, 32, gold, 1.0)
		game.pf.draw(self, b[2], b[0] + Vector2(-game.pf.measure(b[2]) / 2.0, 3), 1, Color(1, 0.94, 0.8, 0.9))
