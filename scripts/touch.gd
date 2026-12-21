extends CanvasLayer
## Dokunmatik ekranlar için yön tuşları ve A/B butonları.

var buttons := {}
var available := false

func _ready() -> void:
	layer = 30
	available = DisplayServer.is_touchscreen_available()
	_add("left", Vector2(2, 138), "<", 22)
	_add("right", Vector2(46, 138), ">", 22)
	_add("up", Vector2(24, 116), "^", 22)
	_add("down", Vector2(24, 158), "v", 22)
	_add("ok", Vector2(292, 134), "Z", 26)
	_add("back", Vector2(266, 154), "X", 24)

func _tex(size: int, alpha: float) -> ImageTexture:
	var im := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in size:
		for x in size:
			var r := Vector2(x + 0.5 - size / 2.0, y + 0.5 - size / 2.0).length()
			if r < size / 2.0:
				im.set_pixel(x, y, Color(0.96, 0.94, 0.91, alpha if r < size / 2.0 - 1.5 else alpha * 2.5))
	return ImageTexture.create_from_image(im)

func _add(action: String, pos: Vector2, label: String, size: int) -> void:
	var b := TouchScreenButton.new()
	b.texture_normal = _tex(size, 0.14)
	b.texture_pressed = _tex(size, 0.35)
	b.position = pos
	b.action = action
	b.passby_press = true
	var l := Label.new()
	l.text = label
	l.add_theme_font_size_override("font_size", 8)
	l.size = Vector2(size, size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.modulate.a = 0.7
	b.add_child(l)
	add_child(b)
	buttons[action] = b

func mode(m: String) -> void:
	for a in buttons:
		buttons[a].visible = available and (m == "world" or (m == "dodge" and a not in ["ok", "back"]))
