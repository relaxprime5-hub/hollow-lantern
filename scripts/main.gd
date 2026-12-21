extends Node
## Oyunun kökü: durum, ses, sahne geçişleri, kayıt.

const SAVE := "user://save.json"
var FONT: FontVariation
const Dialog := preload("res://scripts/dialog.gd")
const World := preload("res://scripts/world.gd")
const Battle := preload("res://scripts/battle.gd")
const Title := preload("res://scripts/title.gd")
const Touch := preload("res://scripts/touch.gd")

var state := {}
var dialog: CanvasLayer
var touch: CanvasLayer
var stage: Node
var fader: ColorRect
var music_player: AudioStreamPlayer
var current_music := ""
var sounds := {}

func _ready() -> void:
	_setup_input()
	var ff: FontFile = load("res://fonts/pressstart.ttf")
	ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	FONT = FontVariation.new()
	FONT.base_font = ff
	FONT.spacing_top = 1
	FONT.spacing_bottom = 2
	stage = Node.new(); add_child(stage)
	music_player = AudioStreamPlayer.new(); music_player.volume_db = -9; add_child(music_player)
	for n in ["select", "move", "text", "hurt", "heal", "strike", "spare", "echo"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		p.volume_db = -16 if n == "text" else -8
		add_child(p); sounds[n] = p
	touch = Touch.new(); add_child(touch)
	dialog = Dialog.new(); dialog.main = self; add_child(dialog)
	var top := CanvasLayer.new(); top.layer = 50; add_child(top)
	fader = ColorRect.new(); fader.color = Color(0, 0, 0, 0); fader.size = Vector2(320, 180)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(fader)
	reset_state()
	show_title()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/autotest.gd").new())

func _setup_input() -> void:
	var map := {
		"up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
		"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
		"ok": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_E], "back": [KEY_X, KEY_ESCAPE, KEY_SHIFT],
	}
	for action in map:
		InputMap.add_action(action)
		for key in map[action]:
			var ev := InputEventKey.new(); ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

func reset_state() -> void:
	state = {"sword": false, "moth": false, "ringer": "", "hp": 20, "bread": 2, "tea": 1, "x": 88.0, "y": 150.0}

func sfx(n: String) -> void:
	sounds[n].play()

func music(n: String) -> void:
	if n == current_music:
		return
	current_music = n
	music_player.stop()
	if n == "":
		return
	var s: AudioStream = load("res://audio/%s.ogg" % n)
	s.loop = true
	music_player.stream = s
	music_player.play()

func fade(to: float, time := 0.35) -> void:
	var t := create_tween()
	t.tween_property(fader, "color:a", to, time)
	await t.finished

func _swap(node: Node) -> Node:
	for c in stage.get_children():
		c.queue_free()
	node.set("main", self)
	stage.add_child(node)
	return node

func show_title() -> void:
	touch.mode("menu")
	_swap(Title.new())
	music("title")

func new_game() -> void:
	reset_state()
	await fade(1.0)
	music("")
	var w: Node = _swap(World.new())
	w.locked = true
	await fade(0.0, 0.1)
	await w.prologue()

func continue_game() -> void:
	if not load_game():
		new_game(); return
	await fade(1.0)
	_swap(World.new())
	music("village")
	await fade(0.0)

func start_battle(world: Node) -> String:
	for i in 3:
		await fade(1.0, 0.08); await fade(0.0, 0.08)
	await fade(1.0, 0.25)
	music("battle")
	world.set_active(false)
	var b := Battle.new(); b.main = self
	stage.add_child(b)
	touch.mode("menu")
	await fade(0.0, 0.25)
	var result: String = await b.finished
	await fade(1.0, 0.5)
	b.queue_free()
	state.ringer = result
	world.set_active(true)
	touch.mode("world")
	music("village")
	await fade(0.0, 0.5)
	return result

func save_game() -> void:
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))

func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func load_game() -> bool:
	if not has_save():
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	reset_state()
	state.merge(d, true)
	for k in ["hp", "bread", "tea"]:
		state[k] = int(state[k])
	return true
