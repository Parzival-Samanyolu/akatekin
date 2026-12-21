extends SceneTree
# Every character shown on screen (data JSON text and UI strings in main.gd) must have a pixel glyph,
# and every dialogue line must fit the box it is shown in.

const PixelFont := preload("res://scripts/pixelfont.gd")

var pf := PixelFont.new()
var missing := {}
var too_long: Array = []

const TOASTS := ["saved", "failed", "dead", "spared", "killed", "lost"]
var speaker_re := RegEx.create_from_string("^@\\S+ ")
const SKIP := ["title", "busy", "extra"]


func fits(t: String, width: float, rows: int, where: String) -> void:
	if pf.wrap_lines(t, width).size() > rows or pf.measure(t) > width * rows:
		too_long.append("%s: %s" % [where, t])


func check_sizes() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/dialogue.json"))
	var e: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/encounters.json"))
	for k in d:
		if k in SKIP:
			continue
		var lines: Array = d[k] if d[k] is Array else [d[k]]
		for l in lines:
			var t := speaker_re.sub(String(l), "").replace("{n}", "300")
			if e.has(k):
				fits(t, 200, 2, k + " fight hint")
			elif k in TOASTS or k.begins_with("locked"):
				fits(t, 300, 1, k)
			elif k == "intro":
				fits(t, 290, 4, k)
			else:
				fits(t, 244, 3, k)
	for k in e:
		for l in e[k].get("flavor", []):
			fits(l, 188, 3, k + " flavor")
		for a in e[k].get("allies", []):
			fits(a.get("line", ""), 188, 3, k + " ally")
		for act in e[k].get("acts", {}).values():
			for l in [act.get("line", ""), act.get("again", "")]:
				fits(l, 188, 3, k + " act")
		for pair in e[k].get("actions", []):
			fits(pair[1], 45, 1, k + " action label")
	var pz: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/puzzles.json"))
	for q in pz.get("quizzes", {}).values():
		for x in q.questions:
			fits(x.q, 244, 1, "quiz question")
			for o in x.options:
				fits("▶ " + o, 230, 1, "quiz option")
	var en: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/endings.json"))
	for x in en.endings:
		fits(x.title, 160, 1, "ending title")
		fits(x.text, 240, 5, "ending text")


func scan(v, where: String) -> void:
	match typeof(v):
		TYPE_STRING:
			for ch in speaker_re.sub(String(v), "").replace("{n}", "1"):
				if not pf.has(ch):
					missing[ch] = where
		TYPE_ARRAY:
			for x in v:
				scan(x, where)
		TYPE_DICTIONARY:
			for k in v:
				scan(v[k], where)


func _init() -> void:
	for f in DirAccess.get_files_at("res://data"):
		if f.ends_with(".json"):
			scan(JSON.parse_string(FileAccess.get_file_as_string("res://data/" + f)), f)
	var re := RegEx.create_from_string("\"([^\"\\\\]*)\"")
	for m in re.search_all(FileAccess.get_file_as_string("res://scripts/main.gd")):
		scan(m.get_string(1), "main.gd")
	for ch in "AaÇçĞğIıİiÖöŞşÜü0123456789":
		if not pf.has(ch):
			missing[ch] = "alphabet"
	var ok := pf.measure("İ") == 3 and pf.measure("ab") == 11 and pf.wrap_lines("bir iki üç", 21).size() == 2
	check_sizes()
	for t in too_long:
		print("FAIL: too long for its box: ", t)
	ok = ok and too_long.is_empty()
	for ch in missing:
		print("FAIL: no glyph for '%s' (%s)" % [ch, missing[ch]])
	if not ok:
		print("FAIL: measure/wrap")
	print("font tests: ", "OK" if missing.is_empty() and ok else "FAILED")
	quit(0 if missing.is_empty() and ok else 1)
