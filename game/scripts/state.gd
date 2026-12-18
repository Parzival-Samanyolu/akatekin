extends RefCounted

const INT_KEYS := ["x", "y", "hp", "max_hp", "nationalism", "peace", "persuasion", "xp", "coins"]

var s: Dictionary = {}
var items: Dictionary = {}
var shops: Dictionary = {}
var progression: Dictionary = {}
var endings: Dictionary = {}


func _init(data_dir: String = "res://data/") -> void:
	items = _read_json(data_dir + "items.json")
	shops = _read_json(data_dir + "shops.json")
	progression = _read_json(data_dir + "progression.json")
	endings = _read_json(data_dir + "endings.json")
	reset()


func _read_json(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("Cannot open " + path)
		return {}
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_error("Invalid JSON in " + path)
		return {}
	return data


func reset() -> void:
	s = {
		"map": "coast", "x": 35, "y": 120,
		"hp": 30, "max_hp": 30,
		"nationalism": 0, "peace": 0, "persuasion": 0,
		"xp": 0, "coins": 0, "cheat": false,
		"counts": {}, "flags": {}, "inventory": {},
		"gift_remaining": 0.0,
	}


func save_game(path: String = "user://slot.json") -> bool:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(s))
	f.close()
	if FileAccess.file_exists(path) and DirAccess.remove_absolute(path) != OK:
		return false
	return DirAccess.rename_absolute(tmp, path) == OK


func load_game(path: String = "user://slot.json") -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY:
		return false
	var old := s
	reset()
	var loaded := s
	for k in loaded.keys():
		if not data.has(k):
			continue
		var v = data[k]
		var want := typeof(loaded[k])
		if k in INT_KEYS and typeof(v) in [TYPE_FLOAT, TYPE_INT]:
			loaded[k] = int(v)
		elif want == TYPE_FLOAT and typeof(v) in [TYPE_FLOAT, TYPE_INT]:
			loaded[k] = maxf(float(v), 0.0)
		elif typeof(v) == want:
			loaded[k] = v
		else:
			s = old
			return false
	for k in loaded.inventory.keys():
		loaded.inventory[k] = int(loaded.inventory[k])
	for k in loaded.counts.keys():
		loaded.counts[k] = int(loaded.counts[k])
	return true


func tick(delta: float) -> void:
	if delta > 0.0 and s.gift_remaining > 0.0:
		s.gift_remaining = maxf(0.0, s.gift_remaining - delta)


func gift() -> int:
	if s.gift_remaining > 0.0:
		return 0
	var cfg: Dictionary = progression.get("gift", {})
	var amount := int(cfg.get("amount", 0))
	if amount <= 0:
		return 0
	s.coins += amount
	s.gift_remaining = float(cfg.get("cooldown", 300.0))
	_bump("gifts")
	return amount


func _stock_entry(id: String) -> Dictionary:
	for shop in shops.values():
		for entry in shop.get("stock", []):
			if entry.get("item", "") == id:
				return entry
	return {}


func buy(id: String) -> bool:
	if not items.has(id):
		return false
	var entry := _stock_entry(id)
	if entry.is_empty():
		return false
	var limit := int(entry.get("limit", 0))
	if limit > 0 and int(s.counts.get("bought_" + id, 0)) >= limit:
		return false
	var price := int(items[id].get("price", 0))
	if s.coins < price:
		return false
	s.coins -= price
	s.inventory[id] = int(s.inventory.get(id, 0)) + 1
	_bump("bought_" + id)
	return true


func eat(id: String) -> bool:
	if not items.has(id) or int(s.inventory.get(id, 0)) <= 0 or s.hp >= s.max_hp:
		return false
	s.inventory[id] -= 1
	if s.inventory[id] <= 0:
		s.inventory.erase(id)
	s.hp = mini(s.max_hp, s.hp + int(items[id].get("heal", 0)))
	return true


func level() -> int:
	var lv := 0
	for t in progression.get("xp_levels", [0]):
		if s.xp >= int(t):
			lv += 1
	return maxi(lv, 1)


func ending() -> String:
	var gate: String = endings.get("requires_flag", "")
	if gate != "" and not s.flags.get(gate, false):
		return ""
	for e in endings.get("endings", []):
		if _all_hold(e.get("when", [])):
			return String(e.get("id", ""))
	return ""


func _all_hold(conds: Array) -> bool:
	for c in conds:
		if not _holds(c):
			return false
	return true


func _holds(c: Dictionary) -> bool:
	var a = _lookup(c.get("key", ""))
	var b = _lookup(c.get("value", 0))
	if a == null or b == null:
		return false
	match c.get("op", ""):
		">=": return a >= b
		">": return a > b
		"<=": return a <= b
		"<": return a < b
		"==": return a == b
		"!=": return a != b
	return false


# Strings name a state key ("peace", "flags.x", "counts.x"); other values are literals.
func _lookup(ref):
	if typeof(ref) != TYPE_STRING:
		return ref
	var parts: PackedStringArray = ref.split(".", false, 1)
	if parts.size() == 2 and s.has(parts[0]) and typeof(s[parts[0]]) == TYPE_DICTIONARY:
		return s[parts[0]].get(parts[1], 0)
	return s.get(ref)


func _bump(key: String) -> void:
	s.counts[key] = int(s.counts.get(key, 0)) + 1
