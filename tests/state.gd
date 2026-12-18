extends SceneTree

var fails := 0


func check(ok: bool, name: String) -> void:
	if not ok:
		fails += 1
		print("FAIL: ", name)


func _init() -> void:
	var State = load("res://scripts/state.gd")
	var st = State.new()
	var path := "user://test_slot_state.json"
	DirAccess.remove_absolute(path)

	check(st.s.map == "coast" and st.s.x == 35 and st.s.y == 120 and st.s.hp == 30 and st.s.max_hp == 30, "reset defaults")
	check(st.s.gift_remaining == 0.0 and st.s.cheat == false and st.s.coins == 0, "reset defaults 2")
	check(st.items.etli_ekmek.name == "etli ekmek" and st.items.sirab.name == "şirab", "food names")
	check(st.items.etli_ekmek.heal != st.items.sirab.heal, "different heals")
	check(st.shops.size() > 0, "shops loaded")

	check(st.level() == 1, "level 1")
	st.s.xp = 25
	check(st.level() == 3, "level 3")
	st.s.xp = 0

	check(not st.buy("etli_ekmek"), "buy without coins")
	check(not st.buy("nope"), "buy unknown")
	check(st.gift() == 50 and st.s.coins == 50, "gift")
	check(st.gift() == 0 and st.s.coins == 50, "gift cooldown")
	st.tick(299.0)
	check(st.gift() == 0, "gift still cooling")
	st.tick(1.0)
	check(st.s.gift_remaining == 0.0 and st.gift() == 50, "gift after cooldown")

	st.s.coins = 100
	check(st.buy("etli_ekmek") and st.s.coins == 85 and st.s.inventory.etli_ekmek == 1, "buy")
	check(st.buy("sirab") and st.s.coins == 77, "buy sirab")
	check(not st.eat("etli_ekmek"), "no eat at full hp")
	st.s.hp = 10
	check(st.eat("etli_ekmek") and st.s.hp == 22 and not st.s.inventory.has("etli_ekmek"), "eat heals, consumes")
	check(not st.eat("etli_ekmek"), "eat empty")
	st.s.hp = 28
	check(st.eat("sirab") and st.s.hp == 30, "eat clamps to max")

	st.items["limited"] = {"name": "x", "heal": 1, "price": 1}
	st.shops["test"] = {"stock": [{"item": "limited", "limit": 2}]}
	st.s.coins = 10
	check(st.buy("limited") and st.buy("limited") and not st.buy("limited"), "shop limit")

	st.reset()
	st.s.merge({"x": 200, "map": "kutahya", "xp": 12, "coins": 7, "cheat": true, "gift_remaining": 12.5}, true)
	st.s.flags["met"] = true
	st.s.counts["rodin"] = 3
	st.s.inventory["sirab"] = 2
	check(st.save_game(path), "save")
	var snap: Dictionary = st.s.duplicate(true)
	st.reset()
	check(st.load_game(path), "load")
	check(st.s.x == 200 and typeof(st.s.x) == TYPE_INT and st.s.map == "kutahya" and st.s.cheat == true, "load values")
	check(st.s.gift_remaining == 12.5 and st.s.flags.met == true and st.s.counts.rodin == 3 and typeof(st.s.counts.rodin) == TYPE_INT, "load nested")
	check(st.s.inventory.sirab == 2 and st.s.hash() == snap.hash(), "load equals saved")
	check(st.save_game(path), "overwrite save")
	check(not st.load_game("user://missing_state_slot.json"), "load missing")
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{bad")
	f.close()
	st.reset()
	st.s.coins = 5
	check(not st.load_game(path) and st.s.coins == 5, "load corrupt keeps state")
	f = FileAccess.open(path, FileAccess.WRITE)
	f.store_string('{"hp":"x"}')
	f.close()
	check(not st.load_game(path) and st.s.coins == 5, "load wrong type keeps state")
	DirAccess.remove_absolute(path)

	st.reset()
	check(st.ending() == "", "no ending early")
	st.s.nationalism = 12
	check(st.ending() == "", "no ending before gate")
	st.s.flags["final_chapter"] = true
	check(st.ending() == "national", "national")
	st.s.nationalism = 0
	st.s.persuasion = 12
	check(st.ending() == "religious", "religious")
	st.s.persuasion = 0
	st.s.peace = 8
	check(st.ending() == "peaceful", "peaceful")
	st.s.nationalism = 13
	check(st.ending() == "national", "national beats peace when higher")
	st.s.nationalism = 8
	check(st.ending() == "peaceful", "national needs more than peace")
	st.s.nationalism = 0
	st.s.peace = 0
	check(st.ending() == "", "no match")

	print("state tests: ", "OK" if fails == 0 else "%d failed" % fails)
	quit(0 if fails == 0 else 1)
