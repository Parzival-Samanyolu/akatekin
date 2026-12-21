extends Node2D
# Game logic and input. Draws nothing: a subclass (main.gd) reads the public vars and draws them.
# If a subclass overrides _process or _unhandled_input it must call super.

signal event(kind: String, data: Dictionary)

const State := preload("res://scripts/state.gd")
const Fight := preload("res://scripts/fight.gd")
const Prune := preload("res://scripts/prune.gd")

const DATA_DIR := "res://data/"
const SPEED := 60.0
const FOOT_MIN := Vector2(14, 87)
const FOOT_MAX := Vector2(306, 151)
const NEAR_RANGE := 24.0
const NOTICE_TIME := 2.0
const WALK_FRAME := 0.15
const MAX_DELTA := 0.1
const PAUSE_AFTER := ".!?…"
const PAUSE_TIME := 0.25
# Touch controls (phones have no keyboard): a D-pad bottom left, Z and X buttons bottom right.
const PAD_CENTER := Vector2(34, 138)
const PAD_RADIUS := 26.0
const PAD_DEAD := 6.0
const BUTTON_Z := Vector2(294, 132)
const BUTTON_X := Vector2(266, 156)
const BUTTON_RADIUS := 14.0
const FIGHT_ACTIONS := [["kick", "Tekme"], ["talk", "Konuş"], ["spare", "Bağışla"], ["food", "Yemek"]]

var state: State
var s: Dictionary:
	get:
		return state.s
var levels: Dictionary = {}
var characters: Dictionary = {}
var dialogue: Dictionary = {}
var encounters: Dictionary = {}
var puzzles: Dictionary = {}

var mode := "title"
var pos := Vector2(35, 120)
var facing := Vector2.DOWN
var step := 0
var clock := 0.0
var near := ""
var speaker := ""
var line := ""
var shown := 0
var text_speed := 40.0
var fight: Fight
var encounter := ""
var choices: Array = []
var cursor := 0
var typed := ""
var notice := ""
var ending := ""
var fight_cfg: Dictionary = {}
var allies: Array = []
var save_path := "user://slot.json"
var touch_ui := false
var pad_dir := Vector2.ZERO
var touch_down := {}
var prune: Prune
var prune_id := ""
var quiz := ""
var question := ""

var _edit: LineEdit
var _queue: Array = []
var _then := Callable()
var _cancellable := false
var _notice_time := 0.0
var _walk_time := 0.0
var _type_time := 0.0
var _actions: Array = []
var _shop_ids: Array = []
var _bag_ids: Array = []
var _bag_back := "world"
var _level_at_start := 1
var _run_saved := false
var _ending_after := ""
var endings_data: Dictionary = {}
var _quiz_step := 0
var _quiz_owner := ""
var _quiz_then := Callable()
var _prune_owner := ""
var _pad_finger := -1


func _init() -> void:
	state = State.new(DATA_DIR)
	levels = _read("levels.json")
	characters = _read("characters.json")
	dialogue = _read("dialogue.json")
	encounters = _read("encounters.json")
	endings_data = _read("endings.json")
	puzzles = _read("puzzles.json")
	fight = Fight.new()
	prune = Prune.new()
	_edit = LineEdit.new()
	_edit.scale = Vector2.ONE / 3.0
	_edit.position = Vector2(85, 95)
	_edit.visible = false
	_edit.max_length = 64
	add_child(_edit)
	_edit.size.x = 450.0
	_edit.text_changed.connect(func(t: String) -> void: typed = t)
	_edit.text_submitted.connect(func(t: String) -> void: submit_code(t))
	touch_ui = DisplayServer.is_touchscreen_available()
	open_title()


func _read(file: String) -> Dictionary:
	var data = JSON.parse_string(FileAccess.get_file_as_string(DATA_DIR + file))
	return data if typeof(data) == TYPE_DICTIONARY else {}


# ---------------------------------------------------------------- public API

func open_title() -> void:
	_hide_edit()
	_queue = []
	_then = Callable()
	speaker = ""
	line = ""
	encounter = ""
	ending = ""
	_ending_after = ""
	mode = "title"
	choices = ["Yeni oyun"]
	if FileAccess.file_exists(save_path):
		choices.append("Devam")
	cursor = 0


func visible_ids() -> Array:
	var out: Array = []
	for id in characters:
		var c: Dictionary = characters[id]
		if c.get("map", "") != s.map:
			continue
		if c.get("once", false) and s.flags.get(c.get("encounter", ""), false):
			continue
		if c.has("appears") and not s.flags.get(c.appears, false):
			continue
		out.append(id)
	return out


func toast(text: String) -> void:
	if text == "":
		return
	notice = text
	_notice_time = NOTICE_TIME


func enabled(index: int) -> bool:
	if mode == "fight" and index >= 0 and index < _actions.size() and _actions[index] == "spare":
		return fight.can_spare()
	return index >= 0 and index < choices.size()


func advance(delta: float, direction := Vector2.ZERO) -> void:
	clock += delta
	if mode != "title":
		state.tick(delta)
	if notice != "":
		_notice_time -= delta
		if _notice_time <= 0.0:
			notice = ""
	match mode:
		"dialog":
			_type(delta)
		"world":
			_walk(delta, direction)
		"fight":
			if fight.phase == "dodge":
				var hp: int = s.hp
				fight.tick(delta, direction)
				if s.hp < hp:
					_emit("hurt", {"hp": s.hp})
			_sync_fight()
		"prune":
			prune.tick(delta, direction)
			if prune.phase == "won":
				_finish_prune()
			elif prune.phase == "lost":
				_fail_prune()
	queue_redraw()


# action: up down left right accept cancel code
func press(action: String) -> void:
	match mode:
		"title":
			_press_title(action)
		"world":
			_press_world(action)
		"dialog":
			_press_dialog(action)
		"fight":
			_press_fight(action)
		"shop":
			_press_shop(action)
		"bag":
			_press_bag(action)
		"quiz":
			_press_quiz(action)
		"prune":
			_press_prune(action)
		"code":
			if action == "cancel":
				_close_code()
		"end":
			if action == "accept":
				open_title()
	queue_redraw()


func submit_code(text: String) -> bool:
	if mode != "code":
		return false
	typed = text
	if fight.submit(text):
		_close_code()
		_start_authority()
		return true
	typed = ""
	_edit.text = ""
	_emit("code_wrong", {})
	return false


# ---------------------------------------------------------------- real input

func _process(delta: float) -> void:
	var dir := Vector2.ZERO
	if mode in ["world", "fight", "prune"]:
		dir = _held_direction()
	advance(minf(delta, MAX_DELTA), dir)


func _held_direction() -> Vector2:
	var x := int(_held(KEY_D, KEY_RIGHT)) - int(_held(KEY_A, KEY_LEFT))
	var y := int(_held(KEY_S, KEY_DOWN)) - int(_held(KEY_W, KEY_UP))
	if x == 0 and y == 0:
		return pad_dir
	return Vector2(x, y)


func _held(wasd: Key, arrow: Key) -> bool:
	return Input.is_physical_key_pressed(wasd) or Input.is_key_pressed(arrow)


func _input(ev: InputEvent) -> void:
	if mode == "code" and ev is InputEventKey and ev.pressed and not ev.echo \
			and ev.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		press("cancel")


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		touch(ev.index, ev.position, ev.pressed)
		return
	if ev is InputEventScreenDrag:
		drag(ev.index, ev.position)
		return
	if mode == "code" or not (ev is InputEventKey) or not ev.pressed or ev.echo:
		return
	var action := _key_action(ev)
	if action != "":
		press(action)


func _key_action(ev: InputEventKey) -> String:
	match ev.keycode:
		KEY_Z, KEY_ENTER, KEY_KP_ENTER:
			return "accept"
		KEY_X, KEY_ESCAPE:
			return "cancel"
		KEY_C:
			return "code"
		KEY_UP:
			return "up"
		KEY_DOWN:
			return "down"
		KEY_LEFT:
			return "left"
		KEY_RIGHT:
			return "right"
	match ev.physical_keycode:
		KEY_W:
			return "up"
		KEY_S:
			return "down"
		KEY_A:
			return "left"
		KEY_D:
			return "right"
	return ""


# ---------------------------------------------------------------- touch

# A finger down or up at pos (in the 320x180 game screen).
func touch(index: int, pos: Vector2, pressed: bool) -> void:
	touch_ui = true
	if not pressed:
		touch_down.erase(index)
		if index == _pad_finger:
			_pad_finger = -1
			pad_dir = Vector2.ZERO
		queue_redraw()
		return
	if pos.distance_to(PAD_CENTER) <= PAD_RADIUS + 8.0:
		_pad_finger = index
		drag(index, pos)
	elif pos.distance_to(BUTTON_Z) <= BUTTON_RADIUS + 4.0:
		touch_down[index] = "accept"
		press("accept")
	elif pos.distance_to(BUTTON_X) <= BUTTON_RADIUS + 4.0:
		touch_down[index] = "cancel"
		press("cancel")
	elif mode in ["title", "dialog", "end"]:
		press("accept")


func drag(index: int, pos: Vector2) -> void:
	if index != _pad_finger:
		return
	var d := pos - PAD_CENTER
	var dir := Vector2.ZERO
	if d.length() > PAD_DEAD:
		var a := d.normalized()
		dir = Vector2(signf(a.x) if absf(a.x) > 0.38 else 0.0, signf(a.y) if absf(a.y) > 0.38 else 0.0)
	if dir != pad_dir:
		pad_dir = dir
		if dir != Vector2.ZERO:
			var action := ("right" if dir.x > 0 else "left") if absf(d.x) >= absf(d.y) else ("down" if dir.y > 0 else "up")
			press(action)
	queue_redraw()


# ---------------------------------------------------------------- helpers

func _emit(kind: String, data: Dictionary = {}) -> void:
	event.emit(kind, data)


func _text(key: String) -> String:
	var v = dialogue.get(key, "")
	return v if typeof(v) == TYPE_STRING else ""


func _lines(key: String) -> Array:
	var v = dialogue.get(key, [])
	if typeof(v) == TYPE_ARRAY:
		return v.duplicate()
	if typeof(v) == TYPE_STRING:
		return [v]
	return []


func _count(id: String) -> int:
	var key := "talk_" + id
	s.counts[key] = int(s.counts.get(key, 0)) + 1
	return s.counts[key]


func _nav(action: String) -> bool:
	if choices.is_empty():
		return false
	match action:
		"up", "left":
			cursor = wrapi(cursor - 1, 0, choices.size())
		"down", "right":
			cursor = wrapi(cursor + 1, 0, choices.size())
		_:
			return false
	_emit("move_cursor", {"cursor": cursor})
	return true


func _sync_pos() -> void:
	s.x = roundi(pos.x)
	s.y = roundi(pos.y)


func _start_world() -> void:
	pos = Vector2(s.x, s.y).clamp(FOOT_MIN, FOOT_MAX)
	step = 0
	encounter = ""
	choices = []
	cursor = 0
	mode = "world"
	_update_near()


func _update_near() -> void:
	near = ""
	var best := NEAR_RANGE
	for id in visible_ids():
		var at: Array = characters[id].get("at", [])
		if at.size() < 2:
			continue
		var d := pos.distance_to(Vector2(float(at[0]), float(at[1])))
		if d <= best:
			best = d
			near = id


func _walk(delta: float, direction: Vector2) -> void:
	var before := step
	if direction.length() > 0.0:
		var dir := direction.normalized()
		pos = (pos + dir * SPEED * delta).clamp(FOOT_MIN, FOOT_MAX)
		if absf(dir.x) >= absf(dir.y):
			facing = Vector2(signf(dir.x), 0)
		else:
			facing = Vector2(0, signf(dir.y))
		_walk_time += delta
		step = 1 + int(_walk_time / WALK_FRAME) % 2
	else:
		_walk_time = 0.0
		step = 0
	if step != before and step != 0:
		_emit("step", {"step": step})
	_sync_pos()
	_update_near()


# ---------------------------------------------------------------- dialog

# who is one speaker id for all lines, or an array with one id per line.
func _say(lines: Array, who = "", then := Callable(), cancellable := false) -> void:
	_queue = []
	for i in lines.size():
		var sp := ""
		if who is Array:
			if not who.is_empty():
				sp = String(who[mini(i, who.size() - 1)])
		else:
			sp = String(who)
		var text := String(lines[i])
		if text.begins_with("@") and text.contains(" "):
			sp = text.substr(1, text.find(" ") - 1)
			sp = "" if sp == "-" else sp
			text = text.substr(text.find(" ") + 1)
		_queue.append([sp, text])
	_then = then
	_cancellable = cancellable
	mode = "dialog"
	choices = []
	if _queue.is_empty():
		_end_dialog(true)
	else:
		_next_line()


func _next_line() -> void:
	var item: Array = _queue.pop_front()
	speaker = item[0]
	line = item[1]
	shown = 0 if text_speed > 0.0 else line.length()
	_type_time = 0.0
	_emit("line", {"speaker": speaker})


func typing() -> bool:
	return shown < line.length()


func _type(delta: float) -> void:
	_type_time += delta
	while typing():
		var wait := 1.0 / text_speed
		if shown > 0 and line[shown - 1] in PAUSE_AFTER and line[shown] == " ":
			wait = PAUSE_TIME
		if _type_time < wait:
			break
		_type_time -= wait
		shown += 1
		if line[shown - 1] != " ":
			_emit("type", {})


func _end_dialog(accepted: bool) -> void:
	var cb := _then
	_then = Callable()
	_cancellable = false
	_queue = []
	speaker = ""
	line = ""
	shown = 0
	mode = "world"
	_update_near()
	if accepted and cb.is_valid():
		cb.call()


func _press_dialog(action: String) -> void:
	if typing() and action in ["accept", "cancel"]:
		shown = line.length()
	elif action == "accept":
		if _queue.is_empty():
			_end_dialog(true)
		else:
			_next_line()
	elif action == "cancel" and _cancellable and _queue.is_empty():
		_end_dialog(false)


# ---------------------------------------------------------------- title

func _press_title(action: String) -> void:
	if _nav(action) or action != "accept":
		return
	if cursor == 0:
		state.reset()
		_run_saved = false
		_say(_lines("intro"), "", _start_world)
	elif state.load_game(save_path):
		_run_saved = true
		_emit("load", {})
		_start_world()
	else:
		open_title()


# ---------------------------------------------------------------- world

func _press_world(action: String) -> void:
	if action == "accept":
		_interact()
	elif action == "cancel":
		_open_bag("world")


func _interact() -> void:
	if near == "":
		return
	var id := near
	var c := resolved(id)
	var need: String = c.get("requires", "")
	if need != "" and not s.flags.get(need, false):
		toast(_text(c.get("locked", "locked")))
		_emit("locked", {"id": id})
		return
	_emit("interact", {"id": id})
	var qid: String = c.get("quiz", "")
	if qid != "" and not s.flags.get("quiz_" + qid, false):
		_start_quiz(id, qid, _act.bind(id, c))
		return
	var pre: String = c.get("prelude", "")
	if pre != "" and not s.flags.get("seen_" + pre, false):
		s.flags["seen_" + pre] = true
		_say(_lines(pre), id, _act.bind(id, c))
		return
	_act(id, c)


func _act(id: String, c: Dictionary) -> void:
	if c.has("sets"):
		s.flags[c.sets] = true
	match c.get("role", ""):
		"exit":
			_take_exit(c)
		"fight":
			_talk_fight(id, c)
		"save":
			_save_at(id, c)
		"list":
			_say(_list_lines(id, c), id)
		"talk":
			_say(_escalating(id, c), id)
		"story":
			_say(_lines(c.get("lines", "")), id)
		"secret":
			_secret(id, c)
		"gift":
			_gift(id)
		"shop":
			_open_shop(c)
		"final":
			_final(id, c)
		"prune":
			_say(_lines(c.get("lines", "")), id, _begin_prune.bind(id, String(c.get("prune", ""))))


# A character entry with its "variants" applied: each variant whose "if" flag is set overrides keys.
func resolved(id: String) -> Dictionary:
	var c: Dictionary = characters.get(id, {}).duplicate(true)
	for v in c.get("variants", []):
		if s.flags.get(v.get("if", ""), false):
			c.merge(v, true)
	return c


func _take_exit(c: Dictionary) -> void:
	var to: Array = c.get("to", [])
	if to.size() < 3 or not levels.has(to[0]):
		return
	s.map = String(to[0])
	pos = Vector2(float(to[1]), float(to[2])).clamp(FOOT_MIN, FOOT_MAX)
	_sync_pos()
	_update_near()
	_emit("map", {"map": s.map})


func _escalating(id: String, c: Dictionary) -> Array:
	var parts := _lines(c.get("lines", ""))
	var n := _count(id)
	if parts.is_empty():
		return []
	return [parts[mini(n, parts.size()) - 1]]


func _list_lines(id: String, c: Dictionary) -> Array:
	var n := _count(id)
	var out: Array = []
	var react: Dictionary = c.get("react", {})
	for flag in react:
		if s.flags.get(flag, false):
			out.append(_text(react[flag]))
			break
	var parts := _lines(c.get("lines", ""))
	if parts.is_empty():
		return out
	var extra := _text("extra")
	var pieces: Array = []
	for i in n:
		if i < parts.size():
			pieces.append(parts[i])
		elif extra != "":
			pieces.append(extra.replace("{n}", str(i + 1)))
	if pieces.size() > 4:
		pieces = [pieces[0], "…"] + pieces.slice(-3)
	out.append("".join(pieces) + ".")
	return out


func _secret(id: String, c: Dictionary) -> void:
	var parts := _lines(c.get("lines", ""))
	var n := _count(id)
	if n >= int(c.get("threshold", 10)):
		if not s.cheat:
			s.cheat = true
			_emit("cheat_unlocked", {})
		_say([_text("secret")], id)
	elif not parts.is_empty():
		_say([parts[(n - 1) % parts.size()]], id)


func _gift(id: String) -> void:
	var amount := state.gift()
	if amount > 0:
		_emit("gift", {"amount": amount})
		_say([_text("gift").replace("{n}", str(amount))], id)
	elif s.gift_remaining > 0.0:
		_say([_text("wait").replace("{n}", str(ceili(s.gift_remaining)))], id)


func _save_at(id: String, c: Dictionary) -> void:
	var old_hp: int = s.hp
	s.hp = s.max_hp
	_sync_pos()
	if state.save_game(save_path):
		_run_saved = true
		toast(_text("saved"))
		_emit("save", {})
	else:
		s.hp = old_hp
		toast(_text("failed"))
		_emit("denied", {})
	if c.has("lines"):
		_say(_escalating(id, c), id)


# ---------------------------------------------------------------- fights

func _talk_fight(id: String, c: Dictionary) -> void:
	var enc: String = c.get("encounter", "")
	if not encounters.has(enc):
		return
	if s.flags.get(enc, false):
		var pre := _lines(c.get("again", ""))
		pre.append(_text("repeat"))
		_say(pre, id, _begin_fight.bind(enc), true)
	else:
		_say(_lines(c.get("lines", "")), id, _begin_fight.bind(enc))


func _begin_fight(enc: String) -> void:
	encounter = enc
	fight_cfg = encounters[enc].duplicate(true)
	allies = []
	var flavor: Array = fight_cfg.get("flavor", [])
	for a in fight_cfg.get("allies", []):
		if s.flags.get(a.get("if", ""), false):
			fight_cfg.merge(a.get("set", {}), true)
			allies.append(a.get("actor", ""))
			if a.has("line"):
				flavor.append(a.line)
	fight_cfg["flavor"] = flavor
	fight.start(fight_cfg, s)
	if s.flags.get("paid_" + enc, false):
		fight.rewarded = true
	_level_at_start = state.level()
	choices = []
	cursor = 0
	mode = "fight"
	_emit("fight_start", {"encounter": enc})


func _sync_fight() -> void:
	match fight.phase:
		"dodge":
			choices = []
			_actions = []
		"choose":
			if choices.is_empty():
				_actions = []
				for pair in fight_cfg.get("actions", FIGHT_ACTIONS):
					_actions.append(pair[0])
					choices.append(pair[1])
				cursor = 0
				_emit("choose", {})
		"killed", "spared", "lost":
			_finish_fight(fight.phase)
		"dead":
			_defeat()


func _press_fight(action: String) -> void:
	if action == "code":
		_open_code()
	elif action == "cancel" and fight.phase == "choose":
		_open_bag("fight")
	elif fight.phase == "choose" and not _nav(action) and action == "accept":
		_choose(_actions[cursor])


func _choose(act: String) -> void:
	if act == "food":
		_open_bag("fight")
		return
	if act == "spare" and not fight.can_spare():
		toast(_text(encounter))
		_emit("denied", {})
		return
	fight.act(act)
	_emit(act, {"encounter": encounter})
	choices = []
	_sync_fight()


func _finish_fight(result: String) -> void:
	var enc := encounter
	var other := "_killed" if result == "spared" else "_spared"
	s.flags[enc] = true
	s.flags[enc + "_" + result] = true
	s.flags.erase(enc + other)
	s.flags["paid_" + enc] = true
	toast(_text(result))
	var gained := state.level() - _level_at_start
	if gained > 0:
		var extra := gained * int(state.progression.get("hp_per_level", 0))
		s.max_hp += extra
		s.hp += extra
	_end_fight(result)
	if gained > 0:
		_emit("level_up", {"level": state.level()})


func _end_fight(result: String) -> void:
	var enc := encounter
	encounter = ""
	choices = []
	_actions = []
	allies = []
	mode = "world"
	_update_near()
	_emit("fight_end", {"encounter": enc, "result": result})
	if _ending_after != "" and result != "dead":
		_show_ending(_ending_after)


func _defeat() -> void:
	_ending_after = ""
	if not (_run_saved and FileAccess.file_exists(save_path) and state.load_game(save_path)):
		state.reset()
	if s.hp <= 0:
		s.hp = s.max_hp
	_end_fight("dead")
	_start_world()
	toast(_text("dead"))


func _start_authority() -> void:
	var enc := encounter
	var actor: String = encounters[enc].get("actor", "")
	var lines := _lines("authority")
	var who: Array = []
	for i in lines.size():
		who.append("bow" if i == lines.size() - 1 else (actor if i == 0 else "mehmet"))
	choices = []
	_emit("authority", {"encounter": enc})
	_say(lines, who, _finish_authority.bind(enc))


func _finish_authority(enc: String) -> void:
	s.flags[enc] = true
	s.flags[enc + "_authority"] = true
	encounter = enc
	_end_fight("authority")


# ---------------------------------------------------------------- final and endings

# The final boss: the ending is decided by state.ending() when you reach him (default from endings.json).
func _final(id: String, c: Dictionary) -> void:
	s.flags[endings_data.get("requires_flag", "final_chapter")] = true
	var e := state.ending()
	if e == "":
		e = String(endings_data.get("default", ""))
	var info := ending_info(e)
	var enc: String = info.get("fight", "")
	if encounters.has(enc):
		_say(_lines("final_" + e), id, _start_final.bind(enc, e))
	else:
		_say(_lines("final_" + e), id, _show_ending.bind(e))


func _start_final(enc: String, e: String) -> void:
	_ending_after = e
	_begin_fight(enc)


func ending_info(e: String) -> Dictionary:
	for x in endings_data.get("endings", []):
		if x.get("id", "") == e:
			return x
	return {}


func _show_ending(e: String) -> void:
	_ending_after = ""
	s.flags["ending_" + e] = true
	_emit("ending", {"ending": e})
	_say(_lines("ending_" + e), "", _enter_end.bind(e))


func _enter_end(e: String) -> void:
	ending = e
	choices = []
	mode = "end"


# ---------------------------------------------------------------- rewards outside fights

func _reward(reward: Dictionary) -> void:
	var before := state.level()
	s.xp = int(s.xp) + int(reward.get("xp", 0))
	s.coins = int(s.coins) + int(reward.get("coins", 0))
	var gained := state.level() - before
	if gained > 0:
		var extra := gained * int(state.progression.get("hp_per_level", 0))
		s.max_hp += extra
		s.hp += extra
		_emit("level_up", {"level": state.level()})


# ---------------------------------------------------------------- quiz (puzzles.json "quizzes")
# A character with "quiz" asks its questions first; each question may have "teach" lines before it.
# All answered: flag quiz_<id>, optional reward, then the character acts as usual.

func quiz_info() -> Dictionary:
	return puzzles.get("quizzes", {}).get(quiz, {})


func _start_quiz(id: String, qid: String, then: Callable) -> void:
	quiz = qid
	_quiz_step = 0
	_quiz_owner = id
	_quiz_then = then
	var intro := _lines(quiz_info().get("intro", ""))
	if intro.is_empty():
		_ask()
	else:
		_say(intro, id, _ask)


func _ask() -> void:
	var qs: Array = quiz_info().get("questions", [])
	if _quiz_step >= qs.size():
		_finish_quiz()
		return
	var q: Dictionary = qs[_quiz_step]
	var teach := _lines(q.get("teach", ""))
	if teach.is_empty():
		_show_question()
	else:
		_say(teach, _quiz_owner, _show_question)


func _show_question() -> void:
	var q: Dictionary = quiz_info().get("questions", [])[_quiz_step]
	question = String(q.get("q", ""))
	choices = q.get("options", []).duplicate()
	cursor = 0
	mode = "quiz"
	_emit("quiz", {"quiz": quiz, "step": _quiz_step})


func _press_quiz(action: String) -> void:
	if _nav(action):
		return
	if action == "cancel":
		_close_quiz()
		_update_near()
	elif action == "accept":
		var q: Dictionary = quiz_info().get("questions", [])[_quiz_step]
		if cursor == int(q.get("answer", 0)):
			_emit("right", {"quiz": quiz})
			toast(_text(quiz_info().get("right", "quiz_right")))
			_quiz_step += 1
			mode = "world"
			_ask()
		else:
			_emit("wrong", {"quiz": quiz})
			toast(_text(quiz_info().get("wrong", "quiz_wrong")))


func _finish_quiz() -> void:
	var then := _quiz_then
	s.flags["quiz_" + quiz] = true
	_reward(quiz_info().get("reward", {}))
	_close_quiz()
	_emit("quiz_done", {})
	if then.is_valid():
		then.call()


func _close_quiz() -> void:
	quiz = ""
	question = ""
	choices = []
	cursor = 0
	_quiz_then = Callable()
	mode = "world"


# ---------------------------------------------------------------- pruning (puzzles.json "prune")

func prune_info() -> Dictionary:
	return puzzles.get("prune", {}).get(prune_id, {})


func _begin_prune(id: String, pid: String) -> void:
	if not puzzles.get("prune", {}).has(pid):
		return
	prune_id = pid
	_prune_owner = id
	prune.start(prune_info())
	choices = []
	mode = "prune"
	_emit("prune_start", {"prune": pid})


func _press_prune(action: String) -> void:
	if action == "accept":
		_emit("cut" if prune.cut() else "miss", {})
		if prune.phase == "won":
			_finish_prune()
	elif action == "cancel":
		_end_prune()


func _finish_prune() -> void:
	var info := prune_info()
	if info.has("sets"):
		s.flags[info.sets] = true
	if not s.flags.get("paid_prune_" + prune_id, false):
		s.flags["paid_prune_" + prune_id] = true
		_reward(info.get("reward", {}))
	var owner := _prune_owner
	var won := _lines(info.get("won", ""))
	_end_prune()
	_say(won, owner)


func _fail_prune() -> void:
	var owner := _prune_owner
	var lost := _lines(prune_info().get("lost", ""))
	_end_prune()
	_say(lost, owner)


func _end_prune() -> void:
	prune_id = ""
	_prune_owner = ""
	mode = "world"
	_update_near()


# ---------------------------------------------------------------- code entry

func _open_code() -> void:
	if not s.cheat or (fight.phase != "dodge" and fight.phase != "choose"):
		return
	mode = "code"
	typed = ""
	_edit.text = ""
	_edit.visible = true
	if _edit.is_inside_tree():
		_edit.grab_focus()


func _close_code() -> void:
	_hide_edit()
	mode = "fight"


func _hide_edit() -> void:
	_edit.visible = false
	if _edit.has_focus():
		_edit.release_focus()


# ---------------------------------------------------------------- shop and bag

func _open_shop(c: Dictionary) -> void:
	var shop: Dictionary = state.shops.get(c.get("shop", ""), {})
	_shop_ids = []
	choices = []
	for entry in shop.get("stock", []):
		var id: String = entry.get("item", "")
		if state.items.has(id):
			_shop_ids.append(id)
			choices.append("%s  %d akçe" % [state.items[id].name, int(state.items[id].get("price", 0))])
	_shop_ids.append("")
	choices.append("Çık")
	cursor = 0
	mode = "shop"


func _press_shop(action: String) -> void:
	if _nav(action):
		return
	if action == "cancel":
		_close_menu("world")
	elif action == "accept":
		var id: String = _shop_ids[cursor]
		if id == "":
			_close_menu("world")
		elif state.buy(id):
			_emit("buy", {"item": id})
		else:
			_emit("denied", {})


func _open_bag(back: String) -> void:
	_bag_back = back
	_refresh_bag()
	cursor = 0
	mode = "bag"


func _refresh_bag() -> void:
	_bag_ids = s.inventory.keys()
	_bag_ids.sort()
	choices = []
	for id in _bag_ids:
		choices.append("%s x%d" % [state.items[id].name if state.items.has(id) else id, int(s.inventory[id])])
	cursor = clampi(cursor, 0, maxi(choices.size() - 1, 0))


func _press_bag(action: String) -> void:
	if _nav(action):
		return
	if action == "cancel":
		_close_menu(_bag_back)
	elif action == "accept" and not _bag_ids.is_empty():
		var id: String = _bag_ids[cursor]
		if not state.eat(id):
			_emit("denied", {})
			return
		_emit("eat", {"item": id})
		if _bag_back == "fight":
			_close_menu("fight")
			fight.act("food")
			_emit("food", {"encounter": encounter})
			_sync_fight()
		else:
			_refresh_bag()


func _close_menu(back: String) -> void:
	mode = back
	choices = []
	cursor = 0
	if back == "fight":
		_sync_fight()
	else:
		_update_near()
