extends SceneTree

const Fight := preload("res://scripts/fight.gd")

var failures := 0


func check(cond: bool, label: String) -> void:
	if not cond:
		failures += 1
		print("FAIL: ", label)


func stats(extra := {}) -> Dictionary:
	var s := {"hp": 20, "max_hp": 20, "nationalism": 0, "peace": 0, "persuasion": 0, "xp": 0, "coins": 0, "cheat": false}
	s.merge(extra, true)
	return s


func encounters() -> Dictionary:
	var parsed = JSON.parse_string(FileAccess.get_file_as_string("res://data/encounters.json"))
	return parsed if parsed is Dictionary else {}


func begin(id: String, s: Dictionary, seed_value := 1):
	var cfg: Dictionary = encounters()[id].duplicate(true)
	cfg["seed"] = seed_value
	var f = Fight.new()
	f.start(cfg, s)
	return f


func to_choose(f) -> void:
	for i in 400:
		if f.phase != "dodge":
			return
		f.tick(0.05, Vector2.ZERO)


func _init() -> void:
	var data := encounters()
	for id in ["practice", "keko", "talker"]:
		check(data.has(id), "has " + id)
	for id in data:
		var c: Dictionary = data[id]
		check(str(c.get("actor", "")) != "" and str(c.get("name", "")) != "", "actor/name " + id)
		check(not c.get("words", []).is_empty(), "words " + id)
		check(float(c.get("knife_chance", 0)) + float(c.get("ball_chance", 0)) <= 1.0, "chances " + id)
		# Accessible: a gap always exists because words never overlap in the same column.
		var widest := 0.0
		for w in c.words:
			widest = maxf(widest, w.length() * Fight.CHAR_WIDTH + 4.0)
		var interval := float(c["spawn_interval"])
		for a in c.get("allies", []):
			interval = minf(interval, float(a.get("set", {}).get("spawn_interval", interval)))
		check(float(c["bullet_speed"]) * interval > widest, "word spacing " + id)
		check(float(c["bullet_speed"]) < Fight.PLAYER_SPEED, "slower than player " + id)
	check(data["keko"]["knife_chance"] == 1.0, "keko uses knives")
	check(data["practice"]["actor"] == "ekojan" and data["keko"]["actor"] == "keko" and data["talker"]["actor"] == "talker", "actors")

	test_movement()
	test_round_and_bullets()
	test_practice()
	test_keko()
	test_talker()
	test_damage_and_death()
	test_cheat()
	test_reward_once()
	test_lost_and_balls()

	if failures == 0:
		print("fight tests passed")
	quit(1 if failures > 0 else 0)


func test_movement() -> void:
	var f = begin("practice", stats())
	check(f.player == Vector2(160, 91), "start center")
	f.tick(0.1, Vector2(1, 1))
	check(absf((f.player - Vector2(160, 91)).length() - Fight.PLAYER_SPEED * 0.1) < 0.01, "diagonal normalized")
	f.tick(10.0, Vector2.LEFT)
	check(f.phase == "dodge" or f.phase == "choose", "phase after long tick")
	var g = begin("practice", stats())
	g.tick(2.0, Vector2(-1, -1))
	check(g.player == Vector2(60, 52), "clamped top-left")
	g.tick(5.0, Vector2(1, 1))
	check(g.player == Vector2(260, 130), "clamped bottom-right")
	var h = begin("practice", stats())
	h.tick(0.5, Vector2(5, 0))
	check(absf(h.player.x - 205.0) < 0.01, "big direction still unit speed")


func test_round_and_bullets() -> void:
	var f = begin("practice", stats())
	check(f.phase == "dodge" and f.time_left == 6.0, "starts dodge 6s")
	f.tick(1.0, Vector2.ZERO)
	check(absf(f.time_left - 5.0) < 0.001, "time passes")
	check(f.bullets.size() > 0, "bullets spawn")
	var b: Dictionary = f.bullets[0]
	check(b.has("pos") and b.has("word") and b.has("size"), "bullet keys")
	check(["ama", "yani", "bir de", "şimdi"].has(b["word"]), "bullet word")
	f.tick(5.0, Vector2.ZERO)
	check(f.phase == "choose" and f.time_left == 0.0, "choose after 6s")
	check(f.bullets.is_empty(), "bullets cleared")
	var t: float = f.time_left
	f.tick(1.0, Vector2.RIGHT)
	check(f.time_left == t and f.player == Vector2(160, 91), "no tick in choose")
	f.act("food")
	check(f.phase == "dodge" and f.time_left == 6.0, "food starts new round")
	var k = begin("keko", stats())
	k.tick(1.5, Vector2.ZERO)
	check(k.bullets.size() > 0 and k.bullets[0]["word"] == "", "knife has empty word")


func test_practice() -> void:
	var s := stats()
	var f = begin("practice", s)
	to_choose(f)
	check(f.phase == "choose", "practice choose")
	check(s["hp"] == 20, "practice nonlethal hp")
	check(not f.can_spare(), "practice spare locked")
	f.act("spare")
	check(f.phase == "choose" and s["peace"] == 0 and s["xp"] == 0, "locked spare ignored")
	f.act("talk")
	check(f.can_spare() and s["persuasion"] == 1, "talk unlocks practice spare")
	to_choose(f)
	f.act("spare")
	check(f.phase == "spared" and s["peace"] == 1 and s["xp"] == 5 and s["coins"] == 5, "practice spared reward")

	var s2 := stats()
	var g = begin("practice", s2)
	to_choose(g)
	for i in 6:
		g.act("kick")
		to_choose(g)
	check(g.enemy_hp == 1 and g.phase == "choose", "practice cannot be killed")
	check(g.can_spare() and s2["nationalism"] == 6, "kick unlocks practice spare")


func test_keko() -> void:
	var s := stats()
	var f = begin("keko", s)
	f.player = Vector2(60, 130)
	to_choose_safe(f, s)
	f.act("talk")
	check(not f.can_spare(), "keko talk doesn't unlock")
	f.act("spare")
	check(f.phase != "spared", "keko spare locked")
	to_choose_safe(f, s)
	f.act("kick")
	check(f.can_spare() and s["nationalism"] == 1 and f.enemy_hp == 18, "keko kick unlocks")
	to_choose_safe(f, s)
	f.act("kick")
	to_choose_safe(f, s)
	f.act("kick")
	check(f.phase == "killed" and f.enemy_hp == 0, "keko killed")
	check(s["xp"] == 15 and s["coins"] == 10 and s["peace"] == 0, "keko kill reward")
	f.act("spare")
	check(f.phase == "killed", "no action after kill")


func to_choose_safe(f, s) -> void:
	s["hp"] = 20
	to_choose(f)
	s["hp"] = 20
	if f.phase == "dead":
		f.phase = "choose"


func test_talker() -> void:
	var s := stats()
	var f = begin("talker", s)
	to_choose_safe(f, s)
	f.act("talk")
	check(not f.can_spare(), "talker one talk not enough")
	to_choose_safe(f, s)
	f.act("kick")
	check(not f.can_spare(), "talker kick doesn't count")
	to_choose_safe(f, s)
	f.act("talk")
	check(f.can_spare() and s["persuasion"] == 2, "talker two talks")
	to_choose_safe(f, s)
	f.act("spare")
	check(f.phase == "spared" and s["peace"] == 1 and s["xp"] == 20 and s["coins"] == 15, "talker spared reward")


func test_damage_and_death() -> void:
	# Stand still in a lane until a bullet hits; hp drops and invulnerability follows.
	var s := stats({"hp": 6})
	var f = begin("talker", s, 3)
	f.player = Vector2(100, 80)
	var hit := false
	for i in 400:
		f.tick(0.05, Vector2.ZERO)
		if s["hp"] < 6:
			hit = true
			check(f.invulnerable > 0.0, "invulnerable after hit")
			check(s["hp"] == 6 - int(encounters()["talker"]["damage"]), "damage amount")
			break
		if f.phase != "dodge":
			f.act("food")
			f.player = Vector2(100, 80)
	check(hit, "player can be hit")
	var s2 := stats({"hp": 1})
	var g = begin("talker", s2, 3)
	g.player = Vector2(100, 80)
	for i in 800:
		if g.phase == "dead":
			break
		if g.phase == "choose":
			g.act("food")
			g.player = Vector2(100, 80)
		g.tick(0.05, Vector2.ZERO)
	check(g.phase == "dead" and s2["hp"] == 0 and s2["xp"] == 0, "death without reward")
	g.act("spare")
	g.tick(1.0, Vector2.ZERO)
	check(g.phase == "dead", "dead stays dead")


func test_cheat() -> void:
	var s := stats()
	var f = begin("keko", s)
	check(not f.submit("Mehmet Şen"), "cheat locked")
	check(f.phase == "dodge", "locked cheat no effect")
	s["cheat"] = true
	check(not f.submit("mehmet şen"), "case sensitive")
	check(not f.submit("Mehmet Sen"), "turkish letters")
	check(not f.submit("Mehmet Şen "), "exact")
	check(f.phase == "dodge", "wrong text no effect")
	f.tick(1.0, Vector2.ZERO)
	check(f.submit("Mehmet Şen") and f.phase == "authority", "cheat in dodge")
	check(f.bullets.is_empty(), "authority clears bullets")
	check(s["hp"] == 20 and s["xp"] == 0 and s["coins"] == 0 and s["peace"] == 0 and s["nationalism"] == 0, "authority no credit")
	check(not f.submit("Mehmet Şen"), "no double authority")
	f.act("spare")
	check(f.phase == "authority", "authority is final")
	var g = begin("talker", s)
	to_choose(g)
	check(g.submit("Mehmet Şen") and g.phase == "authority", "cheat in choose")


func test_reward_once() -> void:
	var s := stats()
	var f = begin("practice", s)
	to_choose(f)
	f.act("kick")
	to_choose(f)
	f.act("spare")
	f.act("spare")
	f.act("kick")
	f.tick(2.0, Vector2.ZERO)
	check(s["xp"] == 5 and s["coins"] == 5 and s["peace"] == 1, "reward once")
	check(f.phase == "spared", "spared is final")


func test_lost_and_balls() -> void:
	var s := stats()
	var f = begin("suleyman_court", s)
	var saw_ball := false
	for i in 400:
		if f.phase != "dodge":
			break
		f.tick(0.05, Vector2.ZERO)
		for b in f.bullets:
			saw_ball = saw_ball or b.get("kind", "") == "ball"
			if b.get("kind", "") == "ball" and b.pos.y > Fight.ARENA.position.y:
				check(b.pos.x >= Fight.ARENA.position.x and b.pos.x <= Fight.ARENA.end.x, "ball stays in arena")
	check(saw_ball and s["hp"] == 20, "tennis balls, no damage")
	for i in 3:
		check(not f.can_spare(), "suleyman never spared")
		f.act("kick")
		to_choose(f)
	check(f.phase == "lost" and f.enemy_hp >= 1 and s["xp"] == 0, "suleyman unbeatable, ends lost after 3 rounds")
