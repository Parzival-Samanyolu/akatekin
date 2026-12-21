extends RefCounted
# Headless combat rules: dodge round, choice round, rewards. No drawing or dialogue.

const ARENA := Rect2(60, 52, 200, 78)
const SCREEN := Vector2(320, 180)
const ROUND_SECONDS := 6.0
const STEP := 1.0 / 30.0
const PLAYER_SPEED := 90.0
const PLAYER_HITBOX := Vector2(6, 6)
const LANES := 5
const WORD_HEIGHT := 9.0
const CHAR_WIDTH := 5.0
const KNIFE_SIZE := Vector2(4, 12)
const BALL_SIZE := Vector2(6, 6)

var player := Vector2(160, 91)
var bullets: Array = []
var time_left := ROUND_SECONDS
var invulnerable := 0.0
var enemy_hp := 0
var phase := "dodge"
var kicks := 0
var talks := 0
var rounds := 1
var rewarded := false
# Custom ACT options (encounter "acts"): how often each was used, and the reply to the last one.
var acts := {}
var reply := ""

var _config: Dictionary = {}
var _stats: Dictionary = {}
var _velocities: Array = []
var _spawn_timer := 0.0
var _last_lane := -1
var _rng := RandomNumberGenerator.new()


func start(config: Dictionary, stats: Dictionary) -> void:
	_config = config
	_stats = stats
	if config.has("seed"):
		_rng.seed = int(config["seed"])
	else:
		_rng.randomize()
	enemy_hp = int(config.get("enemy_hp", 20))
	player = ARENA.get_center()
	bullets = []
	_velocities = []
	kicks = 0
	talks = 0
	rounds = 1
	rewarded = false
	invulnerable = 0.0
	acts = {}
	reply = ""
	_begin_round()


func tick(delta: float, direction: Vector2) -> void:
	var remaining := delta
	while remaining > 0.0 and phase == "dodge":
		var step := minf(remaining, STEP)
		remaining -= step
		_step(step, direction)


func act(action: String) -> void:
	if phase != "choose":
		return
	reply = ""
	match action:
		"kick":
			kicks += 1
			_stats["nationalism"] = int(_stats.get("nationalism", 0)) + 1
			var damage := int(_config.get("kick_damage", 10))
			var floor_hp := 1 if _config.get("nonlethal", false) else 0
			enemy_hp = maxi(floor_hp, enemy_hp - damage)
			if enemy_hp <= 0:
				_finish("killed")
			else:
				_next_round()
		"talk":
			talks += 1
			_stats["persuasion"] = int(_stats.get("persuasion", 0)) + 1
			_next_round()
		"spare":
			if can_spare():
				_stats["peace"] = int(_stats.get("peace", 0)) + 1
				_finish("spared")
		"food":
			_next_round()
		_:
			var info: Dictionary = _config.get("acts", {}).get(action, {})
			if info.is_empty():
				return
			acts[action] = int(acts.get(action, 0)) + 1
			_stats["persuasion"] = int(_stats.get("persuasion", 0)) + 1
			reply = String(info.get("line" if acts[action] == 1 else "again", info.get("line", "")))
			_next_round()


# spare_needs keys: kick, talk, either (kick + talk), or the id of a custom act.
func can_spare() -> bool:
	var needs: Dictionary = _config.get("spare_needs", {})
	for key in needs:
		var have := 0
		match key:
			"kick":
				have = kicks
			"talk":
				have = talks
			"either":
				have = kicks + talks
			_:
				have = int(acts.get(key, 0))
		if have < int(needs[key]):
			return false
	return true


func submit(text: String) -> bool:
	if phase != "dodge" and phase != "choose":
		return false
	if not bool(_stats.get("cheat", false)) or text != "Mehmet Şen":
		return false
	bullets = []
	_velocities = []
	phase = "authority"
	return true


func _begin_round() -> void:
	phase = "dodge"
	time_left = ROUND_SECONDS
	_spawn_timer = float(_config.get("first_spawn", 0.8))
	bullets = []
	_velocities = []


# max_rounds > 0 ends the fight as "lost" (no penalty, no reward) after that many rounds.
func _next_round() -> void:
	var limit := int(_config.get("max_rounds", 0))
	if limit > 0 and rounds >= limit:
		phase = "lost"
		bullets = []
		_velocities = []
		return
	rounds += 1
	_begin_round()


func _step(delta: float, direction: Vector2) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	var dir := direction.normalized() if direction.length() > 0.0 else Vector2.ZERO
	var moved := player + dir * PLAYER_SPEED * delta
	player = Vector2(
		clampf(moved.x, ARENA.position.x, ARENA.end.x),
		clampf(moved.y, ARENA.position.y, ARENA.end.y))

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer += float(_config.get("spawn_interval", 1.0))
		_spawn()
	_move_bullets(delta)
	_check_hits()
	if phase != "dodge":
		return
	time_left -= delta
	if time_left <= 0.0001:
		time_left = 0.0
		bullets = []
		_velocities = []
		phase = "choose"


func _spawn() -> void:
	var speed := float(_config.get("bullet_speed", 50.0))
	var roll := _rng.randf()
	var knife := float(_config.get("knife_chance", 0.0))
	if roll < knife:
		var x := _rng.randf_range(ARENA.position.x, ARENA.end.x)
		bullets.append({"pos": Vector2(x, -KNIFE_SIZE.y), "word": "", "kind": "knife", "size": KNIFE_SIZE})
		_velocities.append(Vector2(0, speed))
		return
	if roll < knife + float(_config.get("ball_chance", 0.0)):
		var bx := _rng.randf_range(ARENA.position.x + 10.0, ARENA.end.x - 10.0)
		bullets.append({"pos": Vector2(bx, ARENA.position.y - 30.0), "word": "", "kind": "ball", "size": BALL_SIZE})
		_velocities.append(Vector2(_rng.randf_range(-1.0, 1.0) * speed * 0.6, speed * 0.8))
		return
	var words: Array = _config.get("words", [])
	if words.is_empty():
		return
	var word: String = words[_rng.randi_range(0, words.size() - 1)]
	var size := Vector2(word.length() * CHAR_WIDTH + 4.0, WORD_HEIGHT)
	var lane := _rng.randi_range(0, LANES - 1)
	if lane == _last_lane:
		lane = (lane + 1) % LANES
	_last_lane = lane
	var y := ARENA.position.y + 6.0 + lane * (ARENA.size.y - 12.0) / (LANES - 1)
	bullets.append({"pos": Vector2(SCREEN.x + size.x / 2.0, y), "word": word, "kind": "word", "size": size})
	_velocities.append(Vector2(-speed, 0))


func _move_bullets(delta: float) -> void:
	for i in range(bullets.size() - 1, -1, -1):
		var b: Dictionary = bullets[i]
		b["pos"] = b["pos"] + _velocities[i] * delta
		if b.get("kind", "") == "ball" and (b["pos"].x < ARENA.position.x or b["pos"].x > ARENA.end.x):
			_velocities[i].x = -_velocities[i].x
			b["pos"].x = clampf(b["pos"].x, ARENA.position.x, ARENA.end.x)
		var half: Vector2 = b["size"] / 2.0
		var pos: Vector2 = b["pos"]
		if pos.x + half.x < -4.0 or pos.x - half.x > SCREEN.x + 80.0 or pos.y - half.y > SCREEN.y + 4.0:
			bullets.remove_at(i)
			_velocities.remove_at(i)


func _check_hits() -> void:
	if invulnerable > 0.0:
		return
	var hitbox := Rect2(player - PLAYER_HITBOX / 2.0, PLAYER_HITBOX)
	for b in bullets:
		var size: Vector2 = b["size"]
		if Rect2(b["pos"] - size / 2.0, size).intersects(hitbox):
			invulnerable = float(_config.get("invulnerable", 1.5))
			if not _config.get("nonlethal", false):
				var hp := maxi(0, int(_stats.get("hp", 0)) - int(_config.get("damage", 1)))
				_stats["hp"] = hp
				if hp <= 0:
					bullets = []
					_velocities = []
					phase = "dead"
			return


func _finish(result: String) -> void:
	phase = result
	bullets = []
	_velocities = []
	if rewarded:
		return
	rewarded = true
	var reward: Dictionary = _config.get("reward", {})
	_stats["xp"] = int(_stats.get("xp", 0)) + int(reward.get("xp", 0))
	_stats["coins"] = int(_stats.get("coins", 0)) + int(reward.get("coins", 0))
