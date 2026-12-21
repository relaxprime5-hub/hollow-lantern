extends CanvasLayer
## Dokunmatik kontroller: kayan joystick, A/B ve duraklat butonu.

const R := 26.0
var main: Node
var available := false
var current := "none"
var canvas: Node2D
var stick_id := -1
var origin := Vector2.ZERO
var knob := Vector2.ZERO
var held := {}             # parmak -> aksiyon
var running := false

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	available = DisplayServer.is_touchscreen_available()
	canvas = Node2D.new(); canvas.draw.connect(_draw_controls); add_child(canvas)
	get_viewport().size_changed.connect(canvas.queue_redraw)

func mode(m: String) -> void:
	if m != current:
		release()
	current = m
	canvas.visible = available and m != "none"
	canvas.queue_redraw()

func release() -> void:
	stick_id = -1
	running = false
	for a in ["left", "right", "up", "down"]:
		Input.action_release(a)
	for a in held.values():
		Input.action_release(a)
	held.clear()
	if canvas:
		canvas.queue_redraw()

func _size() -> Vector2:
	return canvas.get_viewport_rect().size

func _sticks() -> bool:
	return current == "world" or current == "dodge"

func _home() -> Vector2:
	return Vector2(42 + main.safe.x, _size().y - 40)

func buttons() -> Dictionary:
	var s := _size()
	var right: float = s.x - main.safe.y
	var b := {}
	if current == "world":
		b["ok"] = [Vector2(right - 30, s.y - 38), 19.0, "A"]
		b["back"] = [Vector2(right - 68, s.y - 20), 13.0, "B"]
	if current == "world" or current == "menu" or current == "dodge":
		b["pause"] = [Vector2(right - 13, 13), 10.0, "II"]
	return b

func _input(e: InputEvent) -> void:
	if not available or not canvas.visible or main.pause.visible:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var btn := buttons()
			for a in btn:
				if e.position.distance_to(btn[a][0]) <= btn[a][1] + 6:
					if a == "pause":
						main.toggle_pause()
					else:
						held[e.index] = a
						Input.action_press(a)
					canvas.queue_redraw()
					return
			if _sticks() and stick_id < 0 and e.position.x < _size().x * 0.55 and e.position.y > 34:
				stick_id = e.index
				origin = e.position
				knob = e.position
				canvas.queue_redraw()
		else:
			if e.index == stick_id:
				stick_id = -1
				running = false
				for a in ["left", "right", "up", "down"]:
					Input.action_release(a)
			elif held.has(e.index):
				Input.action_release(held[e.index])
				held.erase(e.index)
			canvas.queue_redraw()
	elif e is InputEventScreenDrag and e.index == stick_id:
		var v: Vector2 = e.position - origin
		if v.length() > R:
			origin += v.normalized() * (v.length() - R)   # taban parmağı takip eder
			v = v.normalized() * R
		knob = origin + v
		_apply(v / R)
		canvas.queue_redraw()

func _apply(v: Vector2) -> void:
	if v.length() < 0.2:
		v = Vector2.ZERO
	# kaçış sırasında küçük itişlerde bile hızlı tepki
	if current == "dodge":
		v = (v * 1.4).limit_length(1.0)
	running = current == "world" and v.length() > 0.97
	for p in [["left", -v.x], ["right", v.x], ["up", -v.y], ["down", v.y]]:
		if p[1] > 0.15:
			Input.action_press(p[0], p[1])
		else:
			Input.action_release(p[0])

func _draw_controls() -> void:
	var white := Color(0.96, 0.94, 0.91)
	if _sticks():
		var on := stick_id >= 0
		var base := origin if on else _home()
		var k := knob if on else _home()
		canvas.draw_circle(base, R + 4, Color(white, 0.08 if not on else 0.14))
		canvas.draw_arc(base, R + 4, 0, TAU, 32, Color(white, 0.3), 1.0)
		canvas.draw_circle(k, 11, Color(white, 0.3 if not on else 0.55))
	var btn := buttons()
	for a in btn:
		var p: Vector2 = btn[a][0]
		var down: bool = a in held.values()
		canvas.draw_circle(p, btn[a][1], Color(white, 0.35 if down else 0.14))
		canvas.draw_arc(p, btn[a][1], 0, TAU, 28, Color(white, 0.45), 1.0)
		var label: String = btn[a][2]
		canvas.draw_string(main.FONT, p + Vector2(-label.length() * 4, 4), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color(white, 0.85))
