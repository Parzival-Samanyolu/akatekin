extends RefCounted
# Hand-made pixel font so text sits on the same 320x180 grid as the art.
# Each glyph is rows of '#' (pixel) and '.', top to bottom: row 0 = cap height, row 6 = baseline row, rows 7-8 = descenders.
# To support a new character add it to GLYPHS, or to MARKS if it is an accented version of an existing letter.

const LINE := 10
const ASCENT := 3
const CELL_H := 12

const GLYPHS := {
	"A": ".###. #...# #...# ##### #...# #...# #...#",
	"B": "####. #...# #...# ####. #...# #...# ####.",
	"C": ".###. #...# #.... #.... #.... #...# .###.",
	"D": "####. #...# #...# #...# #...# #...# ####.",
	"E": "##### #.... #.... ####. #.... #.... #####",
	"F": "##### #.... #.... ####. #.... #.... #....",
	"G": ".###. #...# #.... #.### #...# #...# .####",
	"H": "#...# #...# #...# ##### #...# #...# #...#",
	"I": "### .#. .#. .#. .#. .#. ###",
	"J": "..### ...#. ...#. ...#. ...#. #..#. .##..",
	"K": "#...# #..#. #.#.. ##... #.#.. #..#. #...#",
	"L": "#.... #.... #.... #.... #.... #.... #####",
	"M": "#...# ##.## #.#.# #.#.# #...# #...# #...#",
	"N": "#...# ##..# #.#.# #..## #...# #...# #...#",
	"O": ".###. #...# #...# #...# #...# #...# .###.",
	"P": "####. #...# #...# ####. #.... #.... #....",
	"Q": ".###. #...# #...# #...# #.#.# #..#. .##.#",
	"R": "####. #...# #...# ####. #.#.. #..#. #...#",
	"S": ".#### #.... #.... .###. ....# ....# ####.",
	"T": "##### ..#.. ..#.. ..#.. ..#.. ..#.. ..#..",
	"U": "#...# #...# #...# #...# #...# #...# .###.",
	"V": "#...# #...# #...# #...# #...# .#.#. ..#..",
	"W": "#...# #...# #...# #.#.# #.#.# ##.## #...#",
	"X": "#...# #...# .#.#. ..#.. .#.#. #...# #...#",
	"Y": "#...# #...# .#.#. ..#.. ..#.. ..#.. ..#..",
	"Z": "##### ....# ...#. ..#.. .#... #.... #####",
	"a": "..... ..... .###. ....# .#### #...# .####",
	"b": "#.... #.... ####. #...# #...# #...# ####.",
	"c": ".... .... .### #... #... #... .###",
	"d": "....# ....# .#### #...# #...# #...# .####",
	"e": "..... ..... .###. #...# ##### #.... .###.",
	"f": "..## .#.. ###. .#.. .#.. .#.. .#..",
	"g": "..... ..... .#### #...# #...# #...# .#### ....# .###.",
	"h": "#.... #.... ####. #...# #...# #...# #...#",
	"i": "# . # # # # #",
	"ı": ". . # # # # #",
	"j": "..# ... ..# ..# ..# ..# ..# #.# .#.",
	"k": "#... #... #..# #.#. ##.. #.#. #..#",
	"l": "#. #. #. #. #. #. .#",
	"m": "..... ..... ##.#. #.#.# #.#.# #.#.# #.#.#",
	"n": ".... .... ###. #..# #..# #..# #..#",
	"o": "..... ..... .###. #...# #...# #...# .###.",
	"p": ".... .... ###. #..# #..# #..# ###. #... #...",
	"q": ".... .... .### #..# #..# #..# .### ...# ...#",
	"r": ".... .... #.## ##.. #... #... #...",
	"s": ".... .... .### #... .##. ...# ###.",
	"t": ".... .#.. ###. .#.. .#.. .#.. ..##",
	"u": ".... .... #..# #..# #..# #..# .###",
	"v": "..... ..... #...# #...# #...# .#.#. ..#..",
	"w": "..... ..... #...# #...# #.#.# #.#.# .#.#.",
	"x": ".... .... #..# #..# .##. #..# #..#",
	"y": ".... .... #..# #..# #..# #..# .### ...# ###.",
	"z": ".... .... #### ...# .##. #... ####",
	"0": ".###. #...# #..## #.#.# ##..# #...# .###.",
	"1": "..#.. .##.. ..#.. ..#.. ..#.. ..#.. .###.",
	"2": ".###. #...# ....# ...#. ..#.. .#... #####",
	"3": "####. ....# ....# .###. ....# ....# ####.",
	"4": "...#. ..##. .#.#. #..#. ##### ...#. ...#.",
	"5": "##### #.... ####. ....# ....# #...# .###.",
	"6": ".###. #.... #.... ####. #...# #...# .###.",
	"7": "##### ....# ...#. ..#.. .#... .#... .#...",
	"8": ".###. #...# #...# .###. #...# #...# .###.",
	"9": ".###. #...# #...# .#### ....# ....# .###.",
	" ": ".. .. .. .. .. .. ..",
	".": ". . . . . . #",
	",": ". . . . . . # #",
	"!": "# # # # # . #",
	"?": ".###. #...# ....# ...#. ..#.. ..... ..#..",
	"'": "# # . . . . .",
	"’": "# # . . . . .",
	":": ". . # . . . #",
	";": ". . # . . . # #",
	"-": "... ... ... ### ... ... ...",
	"_": ".... .... .... .... .... .... ####",
	"/": "....# ...#. ...#. ..#.. .#... .#... #....",
	"(": ".# #. #. #. #. #. .#",
	")": "#. .# .# .# .# .# #.",
	"%": "##..# ##.#. ...#. ..#.. .#... .#.## #..##",
	"+": "..... ..#.. ..#.. ##### ..#.. ..#.. .....",
	"×": "..... #...# .#.#. ..#.. .#.#. #...# .....",
	"=": "..... ..... ##### ..... ##### ..... .....",
	"<": "... ..# .#. #.. .#. ..# ...",
	">": "... #.. .#. ..# .#. #.. ...",
	"\"": "#.# #.# ... ... ... ... ...",
	"“": ".#.# #.#. #.#. .... .... .... ....",
	"”": ".#.# .#.# #.#. .... .... .... ....",
	"…": "..... ..... ..... ..... ..... ..... #.#.#",
	"▶": "#... ##.. ###. #### ###. ##.. #...",
	"▼": "..... ..... ##### .###. ..#.. ..... .....",
	"◆": "..... ..#.. .###. ##### .###. ..#.. .....",
	"→": "..... ..#.. ...#. ##### ...#. ..#.. .....",
	"←": "..... ..#.. .#... ##### .#... ..#.. .....",
}

const MARKS := {
	"Ç": ["C", "cedilla"], "Ş": ["S", "cedilla"], "Ğ": ["G", "breve"],
	"İ": ["I", "dot"], "Ö": ["O", "umlaut"], "Ü": ["U", "umlaut"],
	"ç": ["c", "cedilla"], "ş": ["s", "cedilla"], "ğ": ["g", "breve"],
	"ö": ["o", "umlaut"], "ü": ["u", "umlaut"],
}

var _glyphs := {}
var _atlas: ImageTexture


func _init() -> void:
	var shapes := {}
	for ch in GLYPHS:
		shapes[ch] = _parse(GLYPHS[ch])
	for ch in MARKS:
		var base: String = MARKS[ch][0]
		shapes[ch] = _mark(shapes[base], MARKS[ch][1], base == base.to_upper())
	var total := 0
	for ch in shapes:
		total += shapes[ch].w + 1
	var img := Image.create(total, CELL_H, false, Image.FORMAT_RGBA8)
	var x := 0
	for ch in shapes:
		for p in shapes[ch].px:
			img.set_pixel(x + p.x, p.y + ASCENT, Color.WHITE)
		_glyphs[ch] = {"x": x, "w": shapes[ch].w, "px": shapes[ch].px}
		x += shapes[ch].w + 1
	_atlas = ImageTexture.create_from_image(img)


func _parse(src: String) -> Dictionary:
	var rows := src.split(" ")
	var px: Array = []
	for y in rows.size():
		for x in rows[y].length():
			if rows[y][x] == "#":
				px.append(Vector2i(x, y))
	return {"w": rows[0].length(), "px": px}


func _mark(base: Dictionary, kind: String, upper: bool) -> Dictionary:
	var even: bool = base.w % 2 == 0
	var rows: Array = []
	match kind:
		"dot":
			rows = [[-2, "#"]]
		"umlaut":
			rows = [[-2 if upper else 0, "#..#" if even else "#.#"]]
		"breve":
			var top := -3 if upper else -1
			rows = [[top, "#..#" if even else "#.#"], [top + 1, ".##." if even else ".#."]]
		"cedilla":
			rows = [[7, "#"], [8, "#.."]]
	var px: Array = base.px.duplicate()
	for r in rows:
		var p: String = r[1]
		var x0: int = (base.w - p.length()) / 2
		for i in p.length():
			if p[i] == "#":
				px.append(Vector2i(x0 + i, r[0]))
	return {"w": base.w, "px": px}


func has(ch: String) -> bool:
	return _glyphs.has(ch)


func measure(t: String, s := 1) -> int:
	var w := 0
	for ch in t:
		w += _glyphs[ch].w + 1 if _glyphs.has(ch) else 4
	return maxi(w - 1, 0) * s


func wrap_lines(t: String, width: float, s := 1) -> PackedStringArray:
	var out := PackedStringArray()
	for para in t.split("\n"):
		var line := ""
		for word in para.split(" "):
			var trial: String = word if line == "" else line + " " + word
			if line != "" and measure(trial, s) > width:
				out.append(line)
				line = word
			else:
				line = trial
		out.append(line)
	return out


# at.y is the baseline (bottom of capital letters), like Godot's draw_string.
func draw(ci: CanvasItem, t: String, at: Vector2, s: int, color: Color, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var lines: PackedStringArray = wrap_lines(t, width, s) if width > 0 else t.split("\n")
	for i in lines.size():
		var x := roundf(at.x)
		if width > 0:
			var free := width - measure(lines[i], s)
			if align == HORIZONTAL_ALIGNMENT_CENTER:
				x += floorf(free / 2.0)
			elif align == HORIZONTAL_ALIGNMENT_RIGHT:
				x += free
		var top := roundf(at.y) - (7 + ASCENT) * s + i * LINE * s
		var paint: bool = ci.get("raster") != null
		for ch in lines[i]:
			if paint and _glyphs.has(ch):
				for p in _glyphs[ch].px:
					ci.box(x + p.x * s, top + (p.y + ASCENT) * s, s, s, color)
				x += (_glyphs[ch].w + 1) * s
				continue
			if not _glyphs.has(ch):
				if paint:
					x += 4 * s
					continue
				ci.draw_rect(Rect2(x, top + ASCENT * s, 3 * s, 7 * s), color, false)
				x += 4 * s
				continue
			var g: Dictionary = _glyphs[ch]
			ci.draw_texture_rect_region(_atlas, Rect2(x, top, g.w * s, CELL_H * s), Rect2(g.x, 0, g.w, CELL_H), color)
			x += (g.w + 1) * s
