extends RefCounted
# Headless pruning mini game: move the scissors and cut every curly branch before time runs out.

const AREA := Rect2(70, 20, 180, 128)
const SPEED := 100.0
const SWAY := 3.0

var cursor := Vector2(160, 130)
var locks: Array = []
var time_left := 25.0
var limit := 25.0
var phase := "play"
var clock := 0.0
var reach := 9.0


func start(config: Dictionary) -> void:
	locks = []
	for at in config.get("locks", []):
		locks.append({"at": Vector2(float(at[0]), float(at[1])), "cut": false})
	limit = float(config.get("time", 25.0))
	time_left = limit
	reach = float(config.get("reach", 9.0))
	cursor = Vector2(160, 130)
	clock = 0.0
	phase = "play" if not locks.is_empty() else "won"


func tick(delta: float, direction: Vector2) -> void:
	if phase != "play":
		return
	clock += delta
	var dir := direction.normalized() if direction.length() > 0.0 else Vector2.ZERO
	cursor = (cursor + dir * SPEED * delta).clamp(AREA.position, AREA.end)
	time_left -= delta
	if time_left <= 0.0:
		time_left = 0.0
		phase = "lost"


# Where branch i is now: they sway a little, so aim carefully.
func lock_pos(i: int) -> Vector2:
	var at: Vector2 = locks[i].at
	return at + Vector2(sin(clock * 2.2 + i * 1.7), cos(clock * 1.6 + i)) * SWAY


func left() -> int:
	var n := 0
	for l in locks:
		if not l.cut:
			n += 1
	return n


# Cuts the nearest uncut branch within reach. Returns whether something was cut.
func cut() -> bool:
	if phase != "play":
		return false
	var best := -1
	var best_d := reach
	for i in locks.size():
		if locks[i].cut:
			continue
		var d := cursor.distance_to(lock_pos(i))
		if d <= best_d:
			best_d = d
			best = i
	if best < 0:
		return false
	locks[best].cut = true
	if left() == 0:
		phase = "won"
	return true
