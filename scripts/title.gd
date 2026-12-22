extends Node2D

var main: Node
var sel := 0
var t := 0.0
var items: Array[String] = []
var done := false
var lantern: Texture2D = preload("res://art/title_lantern.png")
var glow: Texture2D = preload("res://art/glow.png")
var fog: Texture2D = preload("res://art/fog.png")

func _ready() -> void:
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	items = ["Yeni Oyun"]
	if main.has_save():
		items.push_front("Devam Et")

func _rect(i: int) -> Rect2:
	return Rect2(110, 130 + i * 17, 100, 16)

func _process(delta: float) -> void:
	t += delta
	position = main.off()
	queue_redraw()
	if done or t < 0.6:
		return
	var d := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
	if d != 0 and items.size() > 1:
		sel = posmod(sel + d, items.size()); main.sfx("move")
	if Input.is_action_just_pressed("ok"):
		_pick()

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and not done and t >= 0.6:
		for i in items.size():
			if _rect(i).has_point(e.position - main.off()):
				sel = i; _pick()

func _pick() -> void:
	done = true
	main.sfx("select")
	if items[sel] == "Devam Et":
		main.continue_game()
	else:
		main.new_game()

func _draw() -> void:
	draw_rect(Rect2(-main.off(), get_viewport_rect().size), Color("#0d0a1c"))
	var f: Font = main.FONT
	var pulse := 1.0 + sin(t * 2.2) * 0.06
	draw_set_transform(Vector2(160, 92), 0, Vector2(pulse, pulse) * 1.5)
	draw_texture(glow, Vector2(-48, -48))
	draw_set_transform(Vector2.ZERO)
	draw_texture(lantern, Vector2(136, 56))
	draw_texture_rect(fog, Rect2(-256 + fmod(t * 7, 128), 70, 768, 128), true, Color(1, 1, 1, 0.55))
	draw_string_outline(f, Vector2(0, 34), "HOLLOW LANTERN", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, 6, Color("#14111f"))
	draw_string(f, Vector2(0, 34), "HOLLOW LANTERN", HORIZONTAL_ALIGNMENT_CENTER, 320, 16, Color("#ffd35a"))
	draw_string(f, Vector2(0, 48), "Yüz yıllık sis", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Color("#8b86a8"))
	for i in items.size():
		var c := Color("#ffd35a") if i == sel else Color("#f4f0e8")
		draw_string_outline(f, _rect(i).position + Vector2(0, 12), items[i], HORIZONTAL_ALIGNMENT_CENTER, 100, 8, 4, Color("#14111f"))
		draw_string(f, _rect(i).position + Vector2(0, 12), ("> %s <" % items[i]) if i == sel else items[i], HORIZONTAL_ALIGNMENT_CENTER, 100, 8, c)
