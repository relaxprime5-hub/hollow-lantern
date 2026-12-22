extends CanvasLayer
## Duraklatma menüsü: çanta, görevler, ses.

const Data := preload("res://scripts/data.gd")
var main: Node
var canvas: Node2D
var sel := 0
var opened := 0

func _ready() -> void:
	layer = 45
	process_mode = Node.PROCESS_MODE_ALWAYS
	visible = false
	canvas = Node2D.new(); canvas.draw.connect(_draw_menu); add_child(canvas)

func open() -> void:
	main.touch.release()
	visible = true
	sel = 0
	opened = Engine.get_process_frames()
	get_tree().paused = true

func close() -> void:
	visible = false
	get_tree().paused = false

func _items() -> Array:
	return ["Devam et", "Ses: " + ("kapalı" if main.muted() else "açık"), "Ana menü"]

func _rect(i: int) -> Rect2:
	return Rect2(14, 120 + i * 18, 130, 16)

func _pick(i: int) -> void:
	main.sfx("select")
	match i:
		0: close()
		1: main.set_muted(not main.muted())
		2:
			close()
			main.touch.mode("none")
			main.dialog.cancel()
			main.show_title()

func _process(_d: float) -> void:
	if not visible:
		return
	canvas.position = main.off()
	canvas.queue_redraw()
	if Engine.get_process_frames() == opened:
		return
	var d := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
	if d != 0:
		sel = posmod(sel + d, 3); main.sfx("move")
	if Input.is_action_just_pressed("ok"):
		_pick(sel)

func _input(e: InputEvent) -> void:
	if visible and e is InputEventMouseButton and e.pressed and Engine.get_process_frames() != opened:
		for i in 3:
			if _rect(i).has_point(e.position - main.off()):
				_pick(i)
		get_viewport().set_input_as_handled()

func _draw_menu() -> void:
	var f: Font = main.FONT
	var W := Color("#f4f0e8")
	var Y := Color("#ffd35a")
	var G := Color("#8b86a8")
	canvas.draw_rect(Rect2(-main.off(), canvas.get_viewport_rect().size), Color(0.02, 0.01, 0.05, 0.92))
	canvas.draw_string(f, Vector2(14, 20), "DURAKLATILDI", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y)
	canvas.draw_string(f, Vector2(14, 38), "HP %d/20" % main.state.hp, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, W)
	var y := 52.0
	for k in Data.ITEMS:
		var n: int = main.state.items.get(k, 0)
		if n > 0:
			canvas.draw_string(f, Vector2(14, y), "%s x%d" % [Data.ITEMS[k].name, n], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, G)
			y += 11
	canvas.draw_string(f, Vector2(160, 20), "GÖREVLER", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y)
	y = 36.0
	if main.world != null or main.battle != null:
		var w: Node = main.world
		var done := 0
		for q in (w.journal() if w else []):
			if q[1]:
				done += 1
				continue
			canvas.draw_multiline_string(f, Vector2(160, y), "- " + q[0], HORIZONTAL_ALIGNMENT_LEFT, 152, 8, 3, W)
			y += f.get_multiline_string_size("- " + q[0], HORIZONTAL_ALIGNMENT_LEFT, 152, 8).y + 4
		if done > 0:
			canvas.draw_string(f, Vector2(160, y), "Biten: %d/6" % done, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, G)
	for i in 3:
		var r := _rect(i)
		canvas.draw_rect(r, Color("#2a1c10") if i == sel else Color("#0b0912"))
		canvas.draw_rect(r.grow(-0.5), Y if i == sel else G, false, 1)
		canvas.draw_string(f, r.position + Vector2(8, 11), _items()[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y if i == sel else W)
