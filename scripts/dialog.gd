extends CanvasLayer
## Alt kutuda daktilo efektli konuşma ve seçimler.

signal _advance
signal _chosen(i: int)

var main: Node
var box: Node2D
var active := false
var speaker := ""
var text := ""
var shown := 0.0
var options: Array = []
var sel := 0
var opened_at := 0
var epoch := 0
const SPEAKER_COLORS := {"Wren": "#8fd6b8", "Brenna": "#f0a060", "Moth": "#c4a8ff", "Old Tom": "#9fb4f0", "Pip": "#f08a86", "Marta": "#f2c27a", "Calder": "#ff7a70", "Ghorin": "#ffb04a", "Dunna": "#e8a070", "Marrow": "#8fe08a", "Nib": "#8fd6ff", "Ferryman": "#9fb4f0", "Ede": "#d8d0e8", "Aldric": "#ffb04a", "Lyra": "#ffe9a8"}

func _ready() -> void:
	layer = 40
	box = Node2D.new()
	box.draw.connect(_draw_box)
	add_child(box)
	box.visible = false

## Ana menüye dönülürken açık konuşmayı yarıda keser (bekleyen kod da düşer).
func cancel() -> void:
	epoch += 1
	active = false; box.visible = false; options = []
	for c in _advance.get_connections():
		_advance.disconnect(c.callable)
	for c in _chosen.get_connections():
		_chosen.disconnect(c.callable)

## lines: [["İsim", "metin"], ...]  İsim "" ise anlatıcı.
func say(lines: Array) -> void:
	var prev: String = main.touch.current
	main.touch.mode("none")
	for l in lines:
		speaker = l[0]; text = l[1]; shown = 0.0; options = []
		active = true; box.visible = true; opened_at = Engine.get_process_frames()
		await _advance
	_close(prev)
	await get_tree().process_frame
	await get_tree().process_frame

func choose(prompt: String, opts: Array, who := "") -> int:
	var prev: String = main.touch.current
	main.touch.mode("none")
	speaker = who; text = prompt; shown = 999.0; options = opts; sel = 0
	active = true; box.visible = true; opened_at = Engine.get_process_frames()
	var i: int = await _chosen
	_close(prev)
	await get_tree().process_frame
	await get_tree().process_frame
	return i

func _close(prev_touch: String) -> void:
	active = false; box.visible = false; options = []
	main.touch.mode(prev_touch)

func _opt_rect(i: int) -> Rect2:
	return Rect2(16, 176 - (options.size() - i) * 13 - 2, 288, 13)

func _box_rect() -> Rect2:
	var top := 124.0
	if not options.is_empty():
		top = 176 - options.size() * 13 - 42
	return Rect2(6, top, 308, 178 - top)

func _process(delta: float) -> void:
	if not active:
		return
	box.position = main.off()
	box.queue_redraw()
	if shown < text.length():
		var before := int(shown)
		shown = min(shown + delta * 45.0, text.length())
		if int(shown) / 3 != before / 3:
			main.sfx("text")
	if Engine.get_process_frames() == opened_at:
		return
	if not options.is_empty():
		var d := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
		if d != 0:
			sel = posmod(sel + d, options.size()); main.sfx("move")
		if Input.is_action_just_pressed("ok"):
			main.sfx("select"); _chosen.emit(sel)
	elif Input.is_action_just_pressed("ok") or Input.is_action_just_pressed("back"):
		_next()

func _next() -> void:
	if shown < text.length():
		shown = text.length()
	else:
		_advance.emit()

func _input(e: InputEvent) -> void:
	if not active or main.pause.visible or Engine.get_process_frames() == opened_at or not (e is InputEventMouseButton and e.pressed):
		return
	if options.is_empty():
		_next()
	else:
		for i in options.size():
			if _opt_rect(i).has_point(e.position - main.off()):
				main.sfx("select"); _chosen.emit(i)

func _draw_box() -> void:
	var f: Font = main.FONT
	var r := _box_rect()
	box.draw_rect(r, Color("#0b0912"))
	box.draw_rect(r.grow(-1), Color("#f4f0e8"), false, 2)
	var y := r.position.y + 13
	if speaker != "":
		box.draw_string(f, Vector2(14, y), speaker, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(SPEAKER_COLORS.get(speaker, "#ffd35a")))
		y += 14
	box.draw_multiline_string(f, Vector2(14, y), text.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, 294, 8, 3)
	if options.is_empty():
		if shown >= text.length() and Time.get_ticks_msec() % 800 < 500:
			box.draw_rect(Rect2(300, 170, 5, 3), Color("#ffd35a"))
	else:
		for i in options.size():
			var p := _opt_rect(i).position
			box.draw_string(f, p + Vector2(0, 11), ("> " if i == sel else "  ") + str(options[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ffd35a") if i == sel else Color("#f4f0e8"))
