extends Node
## Oyunun kökü: durum, ses, harita geçişleri, kayıt, duraklatma.

const SAVE := "user://save2.json"
const CHECKPOINT := "user://checkpoint.json"
const OPTS := "user://options.cfg"
const BASE := Vector2(320, 180)
var FONT: FontVariation
const Dialog := preload("res://scripts/dialog.gd")
const Battle := preload("res://scripts/battle.gd")
const Title := preload("res://scripts/title.gd")
const Touch := preload("res://scripts/touch.gd")
const Pause := preload("res://scripts/pause.gd")
const GameOver := preload("res://scripts/gameover.gd")
const Data := preload("res://scripts/data.gd")
const MAPS := {"village": "res://scripts/maps/village.gd", "forest": "res://scripts/maps/forest.gd",
	"mine": "res://scripts/maps/mine.gd", "swamp": "res://scripts/maps/swamp.gd",
	"keep": "res://scripts/maps/keep.gd",
	"citadel": "res://scripts/maps/citadel.gd"}

var state := {}
var dialog: CanvasLayer
var touch: CanvasLayer
var pause: CanvasLayer
var stage: Node
var world: Node
var battle: Node
var fader: ColorRect
var music_player: AudioStreamPlayer
var current_music := ""
var sounds := {}
var deaths := 0
var gameover: Node
var safe := Vector2.ZERO   # (sol, sağ) çentik payı, oyun pikseli

func off() -> Vector2:
	return ((get_viewport().get_visible_rect().size - BASE) / 2.0).floor()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Engine.max_fps = 60
	_setup_input()
	var ff: FontFile = load("res://fonts/pressstart.ttf")
	ff.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	ff.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	FONT = FontVariation.new()
	FONT.base_font = ff
	FONT.spacing_top = 1
	FONT.spacing_bottom = 2
	stage = Node.new(); stage.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(stage)
	music_player = AudioStreamPlayer.new(); music_player.volume_db = -9; add_child(music_player)
	for n in ["select", "move", "text", "hurt", "heal", "strike", "spare", "echo"]:
		var p := AudioStreamPlayer.new()
		p.stream = load("res://audio/%s.wav" % n)
		p.volume_db = -16 if n == "text" else -8
		add_child(p); sounds[n] = p
	touch = Touch.new(); touch.main = self; add_child(touch)
	dialog = Dialog.new(); dialog.main = self; dialog.process_mode = Node.PROCESS_MODE_PAUSABLE; add_child(dialog)
	pause = Pause.new(); pause.main = self; add_child(pause)
	var top := CanvasLayer.new(); top.layer = 50; add_child(top)
	fader = ColorRect.new(); fader.color = Color(0, 0, 0, 0)
	fader.set_anchors_preset(Control.PRESET_FULL_RECT)
	fader.mouse_filter = Control.MOUSE_FILTER_IGNORE; top.add_child(fader)
	var cfg := ConfigFile.new()
	if cfg.load(OPTS) == OK:
		set_muted(cfg.get_value("audio", "muted", false))
	_update_safe()
	get_viewport().size_changed.connect(_update_safe)
	reset_state()
	show_title()
	if "--autotest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/autotest.gd").new())
	elif "--touchtest" in OS.get_cmdline_user_args():
		add_child(load("res://scripts/touchtest.gd").new())

func _update_safe() -> void:
	safe = Vector2.ZERO
	if not OS.has_feature("mobile"):
		return
	var screen := Vector2(DisplayServer.window_get_size())
	var r := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or r.size.x <= 0:
		return
	var k: float = get_viewport().get_visible_rect().size.x / screen.x
	safe = Vector2(maxf(0, r.position.x), maxf(0, screen.x - r.end.x)) * k

func set_muted(m: bool) -> void:
	AudioServer.set_bus_mute(0, m)
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "muted", m)
	cfg.save(OPTS)

func muted() -> bool:
	return AudioServer.is_bus_mute(0)

func buzz(ms: int) -> void:
	if OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func _setup_input() -> void:
	var map := {
		"up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
		"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
		"ok": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_E], "back": [KEY_X, KEY_SHIFT],
		"pause": [KEY_ESCAPE, KEY_P],
	}
	for action in map:
		InputMap.add_action(action, 0.15)
		for key in map[action]:
			var ev := InputEventKey.new(); ev.physical_keycode = key
			InputMap.action_add_event(action, ev)

func _process(_d: float) -> void:
	if Input.is_action_just_pressed("pause"):
		toggle_pause()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if world == null and battle == null:
			get_tree().quit()
		else:
			toggle_pause()
	elif what == NOTIFICATION_APPLICATION_PAUSED and pause and world != null and not pause.visible:
		toggle_pause()

func toggle_pause() -> void:
	if pause.visible:
		pause.close()
	elif gameover == null and (world != null or battle != null):
		pause.open()

func reset_state() -> void:
	state = {"sword": false, "moth": false, "hp": 20, "items": {"bread": 2}, "flags": {}, "results": {},
		"map": "village", "x": 88.0, "y": 150.0, "deaths": 0}

func kills() -> int:
	return state.results.values().count("killed")

func give(item: String, n := 1) -> void:
	state.items[item] = int(state.items.get(item, 0)) + n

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

func _clear_stage() -> void:
	for c in stage.get_children():
		c.queue_free()
	world = null
	battle = null
	gameover = null

func show_title() -> void:
	touch.mode("none")
	_clear_stage()
	var t := Title.new(); t.main = self; stage.add_child(t)
	music("title")

func _load_map(map: String, at: Vector2) -> Node:
	_clear_stage()
	state.map = map; state.x = at.x; state.y = at.y
	world = load(MAPS[map]).new()
	world.main = self
	stage.add_child(world)
	return world

func go_map(map: String, at: Vector2) -> void:
	touch.mode("none")
	if world:
		world.locked = true
	await fade(1.0)
	var w := _load_map(map, at)
	save_game()
	music(w.music_name)
	await fade(0.0)
	touch.mode("world")
	w.on_enter()

func new_game() -> void:
	reset_state()
	deaths = 0
	await fade(1.0)
	music("")
	save_checkpoint(Vector2(state.x, state.y))
	var w := _load_map("village", Vector2(state.x, state.y))
	w.locked = true
	await fade(0.0, 0.1)
	await w.prologue()

func continue_game() -> void:
	if not load_game():
		new_game(); return
	if not FileAccess.file_exists(CHECKPOINT):
		_write(CHECKPOINT)
	await fade(1.0)
	var w := _load_map(state.map, Vector2(state.x, state.y))
	music(w.music_name)
	await fade(0.0)
	touch.mode("world")

func start_battle(id: String) -> String:
	world.locked = true
	touch.mode("none")
	for i in 3:
		await fade(1.0, 0.08); await fade(0.0, 0.08)
	await fade(1.0, 0.25)
	music("bgm_" + Data.ENEMIES[id].music)
	var w := world
	w.set_active(false)
	battle = Battle.new(); battle.main = self; battle.id = id
	battle.position = off()
	stage.add_child(battle)
	touch.mode("menu")
	await fade(0.0, 0.25)
	var result: String = await battle.finished
	touch.mode("none")
	if result == "dead":
		_game_over(id, battle.heart)
		await w.never   # harita yeniden yüklenecek; bekleyen hikâye kodu burada biter
	await fade(1.0, 0.5)
	battle.queue_free()
	battle = null
	state.results[id] = result
	w.set_active(true)
	w.locked = true
	music(w.music_name)
	await fade(0.0, 0.5)
	return result

func _write(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(state))

## Otomatik kayıt ("Devam Et" buradan sürer).
func save_game() -> void:
	_write(SAVE)

## Kayıt noktası: ölünce buradan başlanır.
func save_checkpoint(at: Vector2) -> void:
	state.x = at.x; state.y = at.y
	state.deaths = deaths
	_write(CHECKPOINT)
	_write(SAVE)

func _game_over(id: String, heart_at: Vector2) -> void:
	deaths += 1
	var died_in: Node = battle
	gameover = GameOver.new(); gameover.main = self; gameover.killer = id; gameover.from = heart_at
	stage.add_child(gameover)
	died_in.queue_free()
	battle = null
	await gameover.done
	await fade(1.0, 0.6)
	var keep := deaths
	_read(CHECKPOINT)
	deaths = keep
	state.deaths = keep
	state.hp = 20
	var w := _load_map(state.map, Vector2(state.x, state.y))
	save_game()
	gameover = null
	music(w.music_name)
	await fade(0.0, 0.6)
	touch.mode("world")

func has_save() -> bool:
	return FileAccess.file_exists(SAVE)

func load_game() -> bool:
	return _read(SAVE)

func _read(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var d = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(d) != TYPE_DICTIONARY:
		return false
	reset_state()
	state.merge(d, true)
	state.hp = int(state.hp)
	deaths = int(state.deaths)
	for k in state.items:
		state.items[k] = int(state.items[k])
	return true
