extends Node2D
signal never   # ölüm sonrası bekleyen hikâye kodunu askıda tutar
## Haritaların ortak motoru: zemin, hareket, çarpışma, etkileşim, hikâye yardımcıları.
## Haritalar (scripts/maps/) build/interact/triggers/goal'u doldurur.

const TS := 16
const SPEED := 72.0

var main: Node
var MW := 48
var MH := 22
var music_name := "village"
var night_color := Color(0.72, 0.74, 0.95)
var locked := false
var tiles := {}            # hücre -> karo adı
var cells := {}            # katı hücreler
var buckets := {}          # hücre -> [Rect2] (nesne çarpışmaları)
var things: Array = []     # {pos, id, size, node}
var entities: Node2D
var ground: Sprite2D
var ground_frames: Array = []
var player: Sprite2D
var pos := Vector2.ZERO
var facing := 0            # 0 aşağı, 1 yukarı, 2 sağ, 3 sol
var walk_t := 0.0
var moth: Sprite2D
var player_glow: Sprite2D
var camera: Camera2D
var t := 0.0
var fires: Array[Sprite2D] = []
var stones: Array[Sprite2D] = []
var braziers: Array[Sprite2D] = []
var barriers := {}         # id -> [[sprite, rect]]
var glows: Array[Sprite2D] = []
var fogs: Array = []
var hud: CanvasLayer
var objective: Label
var prompt: Sprite2D
var _tex := {}

func tex(n: String) -> Texture2D:
	if not _tex.has(n):
		_tex[n] = load("res://art/%s.png" % n)
	return _tex[n]

# ---------- haritaların dolduracağı kısımlar ----------
func build() -> void:
	pass

func interact(_id: String) -> void:
	pass

func triggers() -> void:
	pass

func goal() -> String:
	return ""

func on_enter() -> void:
	locked = false

# ---------- kurulum ----------
func _ready() -> void:
	var night := CanvasModulate.new(); night.color = night_color
	ground = Sprite2D.new(); ground.centered = false; add_child(ground)
	add_child(night)
	entities = Node2D.new(); entities.y_sort_enabled = true; add_child(entities)
	build()
	_bake_ground()
	pos = Vector2(main.state.x, main.state.y)
	player = _actor("wren", pos)
	moth = Sprite2D.new(); moth.texture = tex("moth"); moth.hframes = 2; moth.z_index = 5
	moth.position = pos + Vector2(-14, -18); moth.visible = main.state.moth; add_child(moth)
	player_glow = _glow(pos, 0.7)
	glows.erase(player_glow)
	camera = Camera2D.new(); add_child(camera)
	camera.limit_left = 0; camera.limit_top = 0; camera.limit_right = MW * TS; camera.limit_bottom = MH * TS
	camera.position = pos; camera.make_current()
	_build_hud()

func _bake_ground() -> void:
	# Bütün zemin tek bir dokuya pişirilir: telefonda kare başına tek çizim.
	var images := {}
	var has_water := false
	for n in tiles.values():
		if n in ["water0", "bog0", "lava0"]:
			has_water = true
	for f in (2 if has_water else 1):
		var im := Image.create(MW * TS, MH * TS, false, Image.FORMAT_RGBA8)
		for cell in tiles:
			var n: String = tiles[cell]
			if f == 1 and n in ["water0", "bog0", "lava0"]:
				n = n.replace("0", "1")
			var dark := n.begins_with("*")
			if not images.has(n):
				var src: Image = tex(n.trim_prefix("*")).get_image()
				src.convert(Image.FORMAT_RGBA8)
				if dark:
					for y in TS:
						for x in TS:
							src.set_pixel(x, y, src.get_pixel(x, y).darkened(0.45))
				images[n] = src
			im.blit_rect(images[n], Rect2i(0, 0, TS, TS), cell * TS)
		ground_frames.append(ImageTexture.create_from_image(im))
	ground.texture = ground_frames[0]

func _sprite(n: String, at: Vector2) -> Sprite2D:
	# at: nesnenin yere bastığı orta nokta
	var s := Sprite2D.new()
	s.texture = tex(n); s.centered = false
	s.position = at
	s.offset = Vector2(-s.texture.get_width() / 2.0, -s.texture.get_height())
	entities.add_child(s)
	return s

func _actor(n: String, at: Vector2) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex(n); s.hframes = 3; s.vframes = 3; s.centered = false
	s.offset = Vector2(-8, -19); s.position = at
	entities.add_child(s)
	return s

func _solid(r: Rect2) -> void:
	for y in range(int(r.position.y) / TS, int(r.end.y) / TS + 1):
		for x in range(int(r.position.x) / TS, int(r.end.x) / TS + 1):
			var c := Vector2i(x, y)
			if not buckets.has(c):
				buckets[c] = []
			buckets[c].append(r)

func _unsolid(r: Rect2) -> void:
	for c in buckets:
		buckets[c].erase(r)

func _thing(id: String, at: Vector2, size: Vector2, node: Node = null) -> void:
	things.append({"pos": at, "id": id, "size": size, "node": node})

func _remove_thing(id: String) -> void:
	for th in things.duplicate():
		if th.id == id:
			if th.node:
				th.node.queue_free()
			things.erase(th)

func _obj(n: String, at: Vector2, w: float, h: float, id := "") -> Sprite2D:
	var s := _sprite(n, at)
	if w > 0:
		_solid(Rect2(at.x - w / 2, at.y - h, w, h))
	if id != "":
		# küçük nesnelerin de rahat tutulacak bir alanı olsun
		_thing(id, at + Vector2(0, -h / 2 if w > 0 else -5.0), Vector2(maxf(w, 14), maxf(h, 10)), s)
	return s

func _npc(n: String, at: Vector2, id: String) -> Sprite2D:
	var s := _actor(n, at)
	_solid(Rect2(at.x - 6, at.y - 6, 12, 6))
	_thing(id, at + Vector2(0, -4), Vector2(12, 8), s)
	return s

func _glow(at: Vector2, scale_: float) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = tex("glow"); g.position = at; g.scale = Vector2.ONE * scale_
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = m; g.z_index = 2
	add_child(g); glows.append(g)
	return g

## Kayıt noktası: canı doldurur; ölünce buradan başlanır.
func _savepoint(at: Vector2) -> void:
	var st := _obj("save0", at, 12, 6, "save")
	stones.append(st); _glow(at + Vector2(0, -16), 0.9)

func _campfire(at: Vector2) -> void:
	var fire := _obj("fire0", at, 14, 8, "fire")
	fires.append(fire); _glow(at + Vector2(0, -8), 1.0)

## Yatay engel (kapı parmaklığı).
func _barrier_row(id: String, art: String, y: int, from_x: int, to_x: int) -> void:
	barriers[id] = []
	for x in range(from_x, to_x + 1):
		var p := Vector2((x + 0.5) * TS, (y + 1) * TS)
		var s := _sprite(art, p)
		var r := Rect2(p.x - 8, p.y - 16, 16, 16)
		_solid(r)
		barriers[id].append([s, r])

## Koşul sağlanınca kalkan engel (diken, moloz, kök).
func _barrier(id: String, art: String, x: int, from_y: int, to_y: int) -> void:
	barriers[id] = []
	for y in range(from_y, to_y + 1):
		var p := Vector2((x + 0.5) * TS, (y + 1) * TS)
		var s := _sprite(art, p)
		var r := Rect2(p.x - 8, p.y - 16, 16, 16)
		_solid(r)
		barriers[id].append([s, r])

func open_barrier(id: String) -> bool:
	if not barriers.has(id):
		return false
	for b in barriers[id]:
		b[0].queue_free()
		_unsolid(b[1])
	barriers.erase(id)
	return true

## OPEN dikdörtgenlerinden oda/yol haritası çıkarır; kalan hücreler duvar.
func _carve(rects: Array, floor_tile: String, wall_tile: String, seed_: int) -> Dictionary:
	var open := {}
	for r in rects:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				open[Vector2i(x, y)] = true
	var rng := RandomNumberGenerator.new(); rng.seed = seed_
	for y in MH:
		for x in MW:
			var c := Vector2i(x, y)
			if open.has(c):
				tiles[c] = floor_tile + str(2 if rng.randf() > 0.93 else 1 if rng.randf() > 0.75 else 0)
			else:
				cells[c] = true
				tiles[c] = wall_tile
	return open

func _fog(x: float, alpha: float) -> void:
	var f := TextureRect.new()
	f.texture = tex("fog"); f.stretch_mode = TextureRect.STRETCH_TILE
	f.size = Vector2(MW * TS - x + 128, MH * TS + 128)
	f.position = Vector2(x, -64); f.z_index = 8
	f.modulate.a = alpha
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(f)
	fogs.append([f, x])

func _build_hud() -> void:
	hud = CanvasLayer.new(); hud.layer = 10; add_child(hud)
	objective = Label.new()
	objective.add_theme_color_override("font_outline_color", Color("#14111f"))
	objective.add_theme_constant_override("outline_size", 4)
	objective.add_theme_color_override("font_color", Color("#ffd35a"))
	objective.add_theme_font_size_override("font_size", 8)
	hud.add_child(objective)
	prompt = Sprite2D.new(); prompt.texture = tex("heart"); prompt.z_index = 20; prompt.visible = false
	add_child(prompt)

func set_active(on: bool) -> void:
	visible = on
	hud.visible = on
	locked = not on
	process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	for c in get_children():
		if c is CanvasModulate:
			c.visible = on
	camera.enabled = on
	if on:
		camera.make_current()

# ---------- hareket ----------
func blocked(p: Vector2) -> bool:
	var r := Rect2(p.x - 5, p.y - 5, 10, 5)
	if r.position.x < 2 or r.end.x > MW * TS - 2 or r.position.y < 40 or r.end.y > MH * TS - 4:
		return true
	for y in range(int(r.position.y) / TS, int(r.end.y - 0.01) / TS + 1):
		for x in range(int(r.position.x) / TS, int(r.end.x - 0.01) / TS + 1):
			var c := Vector2i(x, y)
			if cells.has(c):
				return true
			for s in buckets.get(c, []):
				if r.intersects(s):
					return true
	return false

func _near() -> Dictionary:
	var dirs := [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
	var probe: Vector2 = pos + Vector2(0, -3) + dirs[facing] * 10
	for th in things:
		if Rect2(th.pos - th.size / 2, th.size).grow(5).has_point(probe):
			return th
	return {}

func _process(delta: float) -> void:
	t += delta
	var dir := Vector2.ZERO
	if not locked and not main.dialog.active:
		dir = Input.get_vector("left", "right", "up", "down")
	if dir.length() > 0.1:
		var run := 1.5 if (Input.is_action_pressed("back") or main.touch.running) else 1.0
		var strength := clampf(dir.length(), 0.45, 1.0)
		dir = dir.normalized()
		if absf(dir.x) > absf(dir.y) * 1.1:
			facing = 2 if dir.x > 0 else 3
		else:
			facing = 0 if dir.y > 0 else 1
		var step := dir * SPEED * strength * run * delta
		if not blocked(pos + Vector2(step.x, 0)):
			pos.x += step.x
		if not blocked(pos + Vector2(0, step.y)):
			pos.y += step.y
		walk_t += delta * 7.0 * run
		player.frame_coords = Vector2i([1, 0, 2, 0][int(walk_t) % 4], mini(facing, 2))
	else:
		walk_t = 0.0
		player.frame_coords = Vector2i(0, mini(facing, 2))
	player.flip_h = facing == 3
	player.position = pos.round()
	var back: Vector2 = [Vector2(-12, -22), Vector2(12, -6), Vector2(-16, -16), Vector2(16, -16)][facing]
	moth.position = moth.position.lerp(pos + back + Vector2(0, sin(t * 4) * 2), 1.0 - pow(0.02, delta))
	moth.frame = int(t * 8) % 2
	# öldürdükçe fener parlar, Moth solar
	var k: int = main.kills()
	player_glow.position = pos + Vector2(0, -8)
	player_glow.scale = Vector2.ONE * (0.6 + 0.3 * mini(k, 3))
	moth.modulate = Color(1, 1, 1).lerp(Color(0.45, 0.45, 0.6, 0.75), minf(k / 3.0, 1.0))
	camera.position = pos.round()
	for f in fires:
		f.texture = tex("fire%d" % (int(t * 6) % 2))
	for br in braziers:
		br.texture = tex("brazier%d" % (int(t * 5) % 2))
	for st in stones:
		st.texture = tex("save%d" % (int(t * 2.5) % 2))
	for i in glows.size():
		glows[i].modulate.a = 0.85 + sin(t * 3.0 + i * 1.7) * 0.15
	for f in fogs:
		f[0].position.x = f[1] + sin(t * 0.25 + f[0].modulate.a * 20) * 30
	if ground_frames.size() > 1:
		ground.texture = ground_frames[int(t * 1.6) % 2]
	objective.text = "" if locked else "- " + goal()
	objective.position = Vector2(5 + main.safe.x, 4)
	prompt.visible = false
	if locked or main.dialog.active:
		return
	var near := _near()
	if not near.is_empty():
		prompt.visible = true
		prompt.position = near.pos + Vector2(0, -24 + sin(t * 5) * 1.5)
		if Input.is_action_just_pressed("ok"):
			_do_interact(near.id)
			return
	triggers()

func _do_interact(id: String) -> void:
	locked = true
	main.sfx("select")
	if id == "save":
		main.state.hp = 20
		main.save_checkpoint(pos)
		main.sfx("spare")
		await say([["", _save_line()], ["", "HP doldu. Oyun kaydedildi."]])
	elif id == "fire":
		await say([["", "Ateşin sıcaklığı parmaklarını çözdü."]])
	else:
		await interact(id)
	locked = false

func _save_line() -> String:
	return {
		"village": "Evinin yakınındaki fener taşı. Annen her akşam buna dokunurdu.",
		"forest": "Ağaçların arasında tek sıcak ışık. Bu seni kararlılıkla dolduruyor.",
		"mine": "Uzaktan kazma sesleri. Taşın ışığı yine de titremiyor.",
		"swamp": "Kurbağalar sustu. Fener taşı suya altın bir yol çiziyor.",
		"keep": "Order'ın taşlarının arasında bir tanesi hâlâ temiz yanıyor.",
		"citadel": "Kalenin kalbinde bile bir taş yanıyor. Lyra onu hiç söndürmemiş.",
	}[main.state.map]

# ---------- hikâye yardımcıları ----------
func say(lines: Array) -> void:
	await main.dialog.say(lines)

func flag(n: String, fallback: Variant = false) -> Variant:
	return main.state.flags.get(n, fallback)

func set_flag(n: String, v: Variant = true) -> void:
	main.state.flags[n] = v

func result(id: String) -> String:
	return main.state.results.get(id, "")

func autosave() -> void:
	main.state.x = pos.x; main.state.y = pos.y
	main.save_game()

## Düşmanın dünyadaki silüeti belirir, konuşma olur, savaş başlar.
func encounter(id: String, art: String, at: Vector2, lines: Array, existing: Sprite2D = null) -> String:
	locked = true
	facing = 2 if at.x >= pos.x else 3
	main.music("")
	var ghost := existing
	if ghost == null:
		ghost = _sprite(art, at)
		ghost.scale = Vector2(0.6, 0.6); ghost.modulate.a = 0.0
		create_tween().tween_property(ghost, "modulate:a", 1.0, 0.8)
	main.sfx("echo")
	await get_tree().create_timer(1.0, false).timeout
	await say(lines)
	var res: String = await main.start_battle(id)
	locked = true
	ghost.queue_free()
	return res

func journal() -> Array:
	var q: Array = []
	var f: Dictionary = main.state.flags
	if f.get("q_pip", 0) > 0:
		q.append(["Pip'in bez tavşanını bul", f.q_pip >= 2])
	if f.get("q_marta", 0) > 0:
		var n := int(f.get("mush1", false)) + int(f.get("mush2", false)) + int(f.get("mush3", false))
		q.append(["Marta: ışıklı mantar %d/3" % n, f.q_marta >= 2])
	if f.get("q_tom", 0) > 0:
		q.append(["Tom: Elsie'den bir iz", f.q_tom >= 2])
	if f.get("q_dunna", 0) > 0:
		q.append(["Dunna: kardeşinin miğferi", f.q_dunna >= 2])
	if f.get("q_nib", 0) > 0:
		q.append(["Nib: kurbağa Lokum'u bul", f.q_nib >= 2])
	if f.get("q_ede", 0) > 0:
		q.append(["Ede: isim defteri", f.q_ede >= 2])
	q.push_front([goal(), false])
	return q

const QUEST_GIVERS := {"q_pip": "Pip", "q_marta": "Marta", "q_tom": "Tom", "q_dunna": "Dunna", "q_nib": "Nib", "q_ede": "Ede"}

## Aynı anda tek yan görev: süren görevin sahibinin adı, yoksa "".
func busy_with() -> String:
	for k in QUEST_GIVERS:
		if int(flag(k, 0)) == 1:
			return QUEST_GIVERS[k]
	return ""

func quests_done() -> int:
	var n := 0
	for k in QUEST_GIVERS:
		if int(flag(k, 0)) >= 2:
			n += 1
	return n
