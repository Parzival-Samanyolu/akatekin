extends SceneTree
# Draws the app icon (32x32 pixel art, scaled to 512) into game/icon.png. Run from game/: godot --headless --script ../tools/make_icon.gd

func _initialize() -> void:
	var g = load("res://scenes/main.tscn").instantiate()
	g.raster = Image.create(32, 32, false, Image.FORMAT_RGBA8)
	g.raster.fill(Color(0, 0, 0, 0))
	g.box(1, 0, 30, 32, "19172a")
	g.box(0, 1, 32, 30, "19172a")
	for i in 8:
		g.box(2, 2 + i * 2, 28, 2, Color("804c7c").lerp(Color("ffb66a"), i / 7.0))
	for i in range(-5, 6):
		var r := roundi(sqrt(25 - i * i))
		g.box(22 - r, 10 + i, r * 2, 1, "ffe39b")
	g.box(2, 16, 28, 5, "396978")
	g.box(2, 21, 28, 9, "52805a")
	g.actor("hero", Vector2(14, 41), 1)
	g.xform()
	for r in [[25, 21, 1, 7], [22, 24, 7, 1], [24, 23, 3, 3]]:
		g.box(r[0], r[1], r[2], r[3], g.GOLD)
	g.box(25, 24, 1, 1, g.PAPER)
	for r in [[2, 1, 28, 1], [2, 30, 28, 1], [1, 2, 1, 28], [30, 2, 1, 28]]:
		g.box(r[0], r[1], r[2], r[3], g.GOLD)
	g.box(1, 31, 30, 1, "19172a")
	var img: Image = g.raster
	img.resize(512, 512, Image.INTERPOLATE_NEAREST)
	img.save_png(ProjectSettings.globalize_path("res://icon.png"))
	g.free()
	quit()
