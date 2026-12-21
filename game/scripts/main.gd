extends "res://scripts/pixels.gd"
# Draws whatever controller.gd says is happening. All game rules live in controller/fight/state.

const HEART = ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"]

const PixelFont := preload("res://scripts/pixelfont.gd")

var pf := PixelFont.new()


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("141323"))
	_edit.modulate.a = 0.0


# size 16 and up draws the font at 2x, everything else at 1x.
func text(t: String, at: Vector2, size := 8, color := PAPER, width := -1.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	pf.draw(self, t, at, 2 if size >= 16 else 1, color, width, align)


func measure(t: String) -> int:
	return pf.measure(t)


func tr_upper(t: String) -> String:
	return t.replace("i", "İ").replace("ı", "I").to_upper()


func frame(r: Rect2, fill := INK, edge := PAPER) -> void:
	box(r.position.x - 1, r.position.y - 1, r.size.x + 2, r.size.y + 2, edge)
	box(r.position.x, r.position.y, r.size.x, r.size.y, fill)


func _draw() -> void:
	if mode == "title":
		draw_title()
	elif mode == "prune":
		draw_prune()
	elif mode == "end":
		draw_end()
	else:
		if encounter != "":
			draw_fight()
		else:
			draw_world()
			draw_hud()
		if mode == "dialog":
			draw_dialog()
		elif mode == "quiz":
			draw_quiz()
		elif mode in ["shop", "bag"]:
			draw_menu()
		elif mode == "code":
			frame(Rect2(70, 70, 180, 54), INK, GOLD)
			text("Kodu yaz, Enter ile onayla. Esc: vazgeç", Vector2(76, 81), 7, GOLD, 168)
			frame(Rect2(78, 103, 164, 14), Color("0b0a14"), PAPER)
			text(typed + ("_" if int(clock * 3) % 2 == 0 else ""), Vector2(82, 113), 8, PAPER)
	if touch_ui and not mode in ["code", "dialog"]:
		draw_touch()
	if notice != "":
		var w := measure(notice) + 12.0
		var y := 112.0 if encounter != "" else 15.0
		frame(Rect2(160 - w / 2, y, w, 13), INK, GOLD)
		text(notice, Vector2(160 - w / 2, y + 10), 7, PAPER, w, HORIZONTAL_ALIGNMENT_CENTER)


func draw_title() -> void:
	landscape("coast")
	box(0, 0, 320, 180, "14132388")
	logo(22)
	text("Kırım’da bir kurtarma macerası", Vector2(0, 73), 8, MINT, 320, HORIZONTAL_ALIGNMENT_CENTER)
	actor("hero", Vector2(132, 138), 2)
	actor("ekojan", Vector2(190, 138), 2)
	for i in choices.size():
		var c := GOLD if i == cursor else PAPER
		text(("▶ " if i == cursor else "") + choices[i], Vector2(0, 156 + i * 10), 8, c, 320, HORIZONTAL_ALIGNMENT_CENTER)
	text("Yön/WASD: yürü  Z/Enter: seç  X/Esc: çanta", Vector2(0, 176), 6, Color(PAPER, .7), 320, HORIZONTAL_ALIGNMENT_CENTER)


# Title logo: small "ŞEYHÜL ŞAH" over a big outlined "AKATEKİN" between two save stars.
func logo(y: float) -> void:
	var big := tr_upper("Akatekin")
	var w := pf.measure(big, 4)
	var x := roundf(160 - w / 2.0)
	text("ŞEYHÜL ŞAH", Vector2(0, y), 8, PAPER, 320, HORIZONTAL_ALIGNMENT_CENTER)
	for d in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2), Vector2(-2, -2), Vector2(2, -2), Vector2(-2, 2), Vector2(2, 2), Vector2(0, 5), Vector2(-2, 5), Vector2(2, 5)]:
		pf.draw(self, big, Vector2(x, y + 34) + d, 4, INK)
	pf.draw(self, big, Vector2(x, y + 36), 4, Color("a02a39"))
	pf.draw(self, big, Vector2(x, y + 34), 4, GOLD)
	box(x, y + 39, w, 2, "a02a39")
	box(x + 4, y + 39, w - 8, 1, GOLD)
	for side in [-1, 1]:
		star(160 + side * (w / 2.0 + 16), y + 20)


func draw_end() -> void:
	landscape("palace")
	box(0, 0, 320, 180, "141323aa")
	var info := ending_info(ending)
	text(info.get("title", ""), Vector2(0, 34), 16, GOLD, 320, HORIZONTAL_ALIGNMENT_CENTER)
	text(info.get("text", ""), Vector2(40, 52), 8, PAPER, 240, HORIZONTAL_ALIGNMENT_CENTER)
	var cast := ["hero", "murad"]
	for id in ["ekojan", "ethem"]:
		if id == "ekojan" or s.flags.get("ethem_joined", false):
			cast.append(id)
	for i in cast.size():
		actor(cast[i], Vector2(160 - (cast.size() - 1) * 18 + i * 36, 128), 1)
	text("BİTTİ. Oynadığın için sağ ol!", Vector2(0, 150), 8, MINT, 320, HORIZONTAL_ALIGNMENT_CENTER)
	text("MİLLİYETÇİLİK %d  BARIŞ %d  İKNA %d  SV %d" % [s.nationalism, s.peace, s.persuasion, state.level()], Vector2(0, 162), 6, Color(PAPER, .7), 320, HORIZONTAL_ALIGNMENT_CENTER)
	if int(clock * 2) % 2 == 0:
		text("Z: ana menü", Vector2(0, 174), 6, GOLD, 320, HORIZONTAL_ALIGNMENT_CENTER)


func art_of(id: String) -> String:
	if id in ["hero", "mehmet", "keko", "talker", "ekojan", "murad"]:
		return id
	var c: Dictionary = resolved(id)
	return c.get("art", "exit" if c.get("role", "") == "exit" else id)


func name_of(id: String) -> String:
	if id == "mehmet":
		return "Mehmet Şen"
	if id == "hero":
		return "Şeyhül Şah"
	return resolved(id).get("name", "")


func draw_world() -> void:
	var theme: String = levels.get(s.map, {}).get("theme", "coast")
	landscape(theme)
	if theme == "math":
		text("6 × 7 = ?", Vector2(198, 52), 7, PAPER)
		text("x + 5 = 12", Vector2(198, 63), 7, PAPER)
		text("2 + 3 × 4", Vector2(198, 74), 7, Color(PAPER, .7))
	var list := [[pos.y, "hero"]]
	for id in visible_ids():
		list.append([float(characters[id].at[1]), id])
	list.sort_custom(func(a, b): return a[0] < b[0])
	for e in list:
		if e[1] == "hero":
			actor("hero", pos, 1, facing, step)
		else:
			var at: Array = characters[e[1]].at
			actor(art_of(e[1]), Vector2(at[0], at[1]), 1, Vector2.UP if e[1] == "halil" else Vector2.DOWN)
	if mode == "world" and near != "":
		var at: Array = characters[near].at
		var label := "Z  " + name_of(near)
		var w := measure(label) + 8.0
		var x := roundf(clampf(at[0] - w / 2, 2, 318 - w))
		frame(Rect2(x, at[1] - 48, w, 11), INK, GOLD)
		text(label, Vector2(x, at[1] - 39), 6, PAPER, w, HORIZONTAL_ALIGNMENT_CENTER)


func draw_hud() -> void:
	var lv: Dictionary = levels.get(s.map, {})
	box(0, 0, 320, 12, "19172add")
	text(lv.get("name", ""), Vector2(4, 9), 7, GOLD)
	text("CAN %d/%d  AKÇE %d  SV %d" % [s.hp, s.max_hp, s.coins, state.level()], Vector2(0, 9), 6, PAPER, 316, HORIZONTAL_ALIGNMENT_RIGHT)
	box(0, 168, 320, 12, "19172add")
	text("MİLLİYETÇİLİK %d  BARIŞ %d" % [s.nationalism, s.peace], Vector2(0, 177), 6, PAPER, 316, HORIZONTAL_ALIGNMENT_RIGHT)


func draw_fight() -> void:
	var enc: Dictionary = fight_cfg
	box(0, 0, 320, 180, "141323")
	for i in 12:
		box(0, 6 + i * 15, 320, 1, "211d35")
	var bowing := mode == "dialog" and speaker == "bow"
	var lord := mode == "dialog" and speaker in ["mehmet", "bow"]
	actor(enc.get("actor", ""), Vector2(160 if not lord else 120, 47), 1, Vector2.DOWN, 0, bowing)
	if not lord:
		var foes: Array = enc.get("foes", [])
		for i in foes.size():
			actor(foes[i], Vector2(210 + i * 30, 47), 1)
	for i in allies.size():
		actor(allies[i], Vector2(30 if i % 2 == 0 else 290, 100 + (i / 2) * 32), 1, Vector2.UP)
	if lord:
		actor("mehmet", Vector2(200, 47), 1)
		if bowing:
			actor("hero", Vector2(242, 47), 1, Vector2.LEFT, 0, true)
	text(enc.get("name", ""), Vector2(8, 12), 8, GOLD)
	var full := float(maxi(1, int(enc.get("enemy_hp", 1))))
	box(8, 16, 50, 4, INK)
	box(8, 16, 50.0 * fight.enemy_hp / full, 4, ROSE)
	frame(Rect2(60, 52, 200, 78), Color("0b0a14"), PAPER)
	if fight.phase == "dodge" and mode != "dialog":
		for b in fight.bullets:
			var r := Rect2(b.pos - b.size / 2, b.size)
			if r.end.x < 62 or r.position.x > 258 or r.end.y < 54 or r.position.y > 128:
				continue
			if b.get("kind", "") == "ball":
				box(r.position.x + 1, r.position.y, 4, 6, "d7f05a")
				box(r.position.x, r.position.y + 1, 6, 4, "d7f05a")
				box(r.position.x + 1, r.position.y + 2, 4, 1, PAPER)
			elif b.word == "":
				box(r.position.x + 1, r.position.y, 2, 8, "d9dfe8")
				box(r.position.x, r.position.y + 8, 4, 4, "7a3e32")
			else:
				text(b.word, Vector2(r.position.x + floorf((r.size.x - measure(b.word)) / 2.0), r.position.y + 8), 7, ROSE)
		if fight.invulnerable <= 0 or int(clock * 12) % 2 == 0:
			for y in HEART.size():
				for x in 7:
					if HEART[y][x] == "1":
						box(fight.player.x - 3 + x, fight.player.y - 3 + y, 1, 1, ROSE)
		box(60, 132, 200.0 * fight.time_left / 6.0, 2, GOLD)
		text("Kaç!" + ("   C: kod" if s.cheat else ""), Vector2(60, 144), 7, PAPER)
	elif fight.phase == "choose":
		var flavor: Array = enc.get("flavor", [])
		if fight.reply != "" and mode != "code":
			text(fight.reply, Vector2(66, 72), 7, MINT, 188, HORIZONTAL_ALIGNMENT_CENTER)
		elif not flavor.is_empty() and mode != "code":
			text(flavor[(fight.rounds - 1) % flavor.size()], Vector2(66, 72), 7, PAPER, 188, HORIZONTAL_ALIGNMENT_CENTER)
		var hint: String = dialogue.get(encounter, "")
		var hint_y := 120.0 if pf.wrap_lines(hint, 200).size() < 2 else 112.0
		text(hint, Vector2(60, hint_y), 7, Color(PAPER, .6), 200, HORIZONTAL_ALIGNMENT_CENTER)
		for i in choices.size():
			var r := Rect2(60 + i * 51, 136, 47, 13)
			var on := i == cursor and mode == "fight"
			frame(r, Color("3c2a3e") if on else INK, GOLD if on else Color(PAPER, .5))
			text(choices[i], r.position + Vector2(0, 10), 7, (GOLD if on else PAPER) if enabled(i) else Color(PAPER, .35), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)
	text("CAN %d/%d" % [s.hp, s.max_hp], Vector2(60, 162), 7, PAPER)
	box(116, 156, 60, 5, INK)
	box(116, 156, 60.0 * s.hp / maxi(1, s.max_hp), 5, MINT)
	text("Yemek: X sonra Z" if fight.phase == "choose" else "", Vector2(0, 162), 6, Color(PAPER, .6), 260, HORIZONTAL_ALIGNMENT_RIGHT)


func draw_dialog() -> void:
	box(0, 176, 320, 4, "141323")
	frame(Rect2(5, 118, 310, 57), INK, GOLD)
	var x := 12.0
	if speaker != "" and speaker != "bow":
		box(10, 123, 42, 47, "53314b")
		var art := art_of(speaker)
		if art == "cinartree":
			actor(art, Vector2(31, 174), 1)
		elif art == "yavuz":
			actor(art, Vector2(28, 160), 2)
		else:
			actor(art, Vector2(31, 187 if not art in ["star", "sign", "door", "exit", "stone"] else 160), 2, Vector2.UP if speaker == "halil" else Vector2.DOWN)
		box(52, 118, 263, 57, INK)
		box(5, 170, 47, 5, INK)
		box(4, 175, 312, 1, GOLD)
		box(0, 176, 320, 4, "141323")
		x = 58
		text(tr_upper(name_of(speaker)), Vector2(x, 129), 7, GOLD)
	var left := shown
	var y := 141.0 if x > 12 else 131.0
	for row in pf.wrap_lines(line, 302 - x):
		if left <= 0:
			break
		text(row.left(left), Vector2(x, y), 8, PAPER)
		left -= row.length() + 1
		y += pf.LINE
	if not typing() and int(clock * 2) % 2 == 0:
		text("▼", Vector2(303, 172), 6, GOLD)


func draw_menu() -> void:
	var shop := mode == "shop"
	var r := Rect2(176, 30, 132, 18 + maxi(1, choices.size()) * 11)
	frame(r, INK, GOLD)
	text(("Lokanta" if shop else "Çanta") + "   akçe: %d" % s.coins, r.position + Vector2(6, 10), 7, GOLD)
	if choices.is_empty():
		text("Boş", r.position + Vector2(10, 22), 7, Color(PAPER, .6))
	for i in choices.size():
		text(("▶ " if i == cursor else "  ") + choices[i], r.position + Vector2(6, 22 + i * 11), 7, GOLD if i == cursor else PAPER)
	if not shop and _bag_ids.size() > cursor:
		var item: Dictionary = state.items.get(_bag_ids[cursor], {})
		text("+%d can" % int(item.get("heal", 0)), r.position + Vector2(0, r.size.y - 3), 6, MINT, r.size.x - 6, HORIZONTAL_ALIGNMENT_RIGHT)


func draw_quiz() -> void:
	var r := Rect2(30, 40, 260, 40 + choices.size() * 13)
	frame(r, INK, GOLD)
	text(question, r.position + Vector2(8, 13), 8, GOLD, r.size.x - 16)
	for i in choices.size():
		var on := i == cursor
		text(("▶ " if on else "  ") + String(choices[i]), r.position + Vector2(14, 30 + i * 13), 8, GOLD if on else PAPER)
	text("Yön: seç  Z: cevapla  X: vazgeç", Vector2(r.position.x, r.end.y - 4), 6, Color(PAPER, .6), r.size.x, HORIZONTAL_ALIGNMENT_CENTER)


# Big Çınar tree: every curl is a branch to cut with the scissors.
func draw_prune() -> void:
	landscape("math")
	box(0, 0, 320, 180, "14132399")
	xform(Vector2(160, 150), Vector2(2, 2))
	box(-5, -28, 10, 28, "5b3a26")
	box(-4, -28, 3, 28, "7a5236")
	box(-3, -18, 2, 2, INK)
	box(2, -18, 2, 2, INK)
	box(-1, -12, 3, 1, "874454")
	xform()
	for i in prune.locks.size():
		if not prune.locks[i].cut:
			branch(Vector2(160, 96), prune.lock_pos(i))
	for i in prune.locks.size():
		if not prune.locks[i].cut:
			var p := prune.lock_pos(i)
			curl(p.x, p.y, 1.5)
	var c := prune.cursor.round()
	for side in [-1, 1]:
		box(c.x + side * 3 - 2, c.y + 2, 4, 4, INK)
		box(c.x + side * 3 - 1, c.y + 3, 2, 2, ROSE)
		box(c.x - 1 + side, c.y - 8, 1, 10, "d9dfe8")
	box(c.x - 1, c.y, 2, 1, INK)
	box(0, 0, 320, 12, "19172add")
	text("Çınar’ın saçlarını buda!", Vector2(4, 9), 7, GOLD)
	text("KALAN %d" % prune.left(), Vector2(0, 9), 6, PAPER, 316, HORIZONTAL_ALIGNMENT_RIGHT)
	box(10, 160, 300, 3, INK)
	box(10, 160, 300.0 * prune.time_left / maxf(prune.limit, 0.1), 3, GOLD)
	text("Yön: makas  Z: kes  X: vazgeç", Vector2(0, 174), 6, Color(PAPER, .7), 320, HORIZONTAL_ALIGNMENT_CENTER)


func branch(a: Vector2, b: Vector2) -> void:
	var n := int(a.distance_to(b) / 2.0)
	for i in n:
		var p := a.lerp(b, float(i) / maxf(n, 1))
		box(p.x - 1, p.y - 1, 3, 3, "5b3a26")


func disc(c: Vector2, r: float, col: Color) -> void:
	for y in range(-int(r), int(r) + 1):
		var w := floorf(sqrt(r * r - y * y))
		box(c.x - w, c.y + y, w * 2 + 1, 1, col)


# On-screen D-pad and Z/X buttons for phones.
func draw_touch() -> void:
	disc(PAD_CENTER, PAD_RADIUS, Color(INK, .45))
	disc(PAD_CENTER, PAD_RADIUS - 2, Color(PAPER, .12))
	for d in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var on: bool = (d.x != 0 and signf(pad_dir.x) == d.x) or (d.y != 0 and signf(pad_dir.y) == d.y)
		var tip: Vector2 = PAD_CENTER + d * 18
		var col: Color = Color(GOLD, .9) if on else Color(PAPER, .55)
		for i in 4:
			var side: Vector2 = Vector2(-d.y, d.x) * (3 - i)
			var at: Vector2 = tip - d * i
			box(minf(at.x - side.x, at.x + side.x), minf(at.y - side.y, at.y + side.y), absf(side.x) * 2 + 1, absf(side.y) * 2 + 1, col)
	disc(PAD_CENTER + pad_dir.normalized() * 8 if pad_dir != Vector2.ZERO else PAD_CENTER, 6, Color(PAPER, .35))
	for b in [[BUTTON_Z, "Z", "accept"], [BUTTON_X, "X", "cancel"]]:
		var held: bool = touch_down.values().has(b[2])
		disc(b[0], BUTTON_RADIUS, Color(INK, .5))
		disc(b[0], BUTTON_RADIUS - 2, Color(GOLD, .6) if held else Color(PAPER, .22))
		text(b[1], b[0] + Vector2(-8, 4), 8, PAPER, 17, HORIZONTAL_ALIGNMENT_CENTER)
