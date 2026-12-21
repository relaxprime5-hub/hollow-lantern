extends Node2D
## Lowmarsh köyü: harita, hareket, çarpışma, etkileşim, hikâye tetikleri.

const TS := 16
const MW := 48
const MH := 22
const SPEED := 72.0

var main: Node
var locked := false
var solids: Array[Rect2] = []
var things: Array = []        # {pos, id}
var tiles := {}
var entities: Node2D
var player: Sprite2D
var pos := Vector2.ZERO
var facing := 0              # 0 aşağı, 1 yukarı, 2 sağ, 3 sol
var walk_t := 0.0
var moth: Sprite2D
var camera: Camera2D
var t := 0.0
var fires: Array[Sprite2D] = []
var glows: Array[Sprite2D] = []
var hud: CanvasLayer
var objective: Label
var prompt: Sprite2D
var npcs := {}

var _tex := {}

func tex(n: String) -> Texture2D:
	# Kalıcı önbellek: _draw ile çizilen dokular yaşamaya devam etmeli.
	if not _tex.has(n):
		_tex[n] = load("res://art/%s.png" % n)
	return _tex[n]

func _ready() -> void:
	_build_map()
	var night := CanvasModulate.new(); night.color = Color(0.72, 0.74, 0.95); add_child(night)
	entities = Node2D.new(); entities.y_sort_enabled = true; add_child(entities)
	_build_objects()
	pos = Vector2(main.state.x, main.state.y)
	player = _actor("wren", pos)
	moth = Sprite2D.new(); moth.texture = tex("moth"); moth.hframes = 2; moth.z_index = 5
	moth.position = pos + Vector2(-14, -18); moth.visible = main.state.moth; add_child(moth)
	camera = Camera2D.new(); add_child(camera)
	camera.limit_left = 0; camera.limit_top = 0; camera.limit_right = MW * TS; camera.limit_bottom = MH * TS
	camera.position = pos; camera.make_current()
	_build_fog()
	_build_hud()
	main.touch.mode("world")

func _build_map() -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for y in MH:
		for x in MW:
			var r := rng.randf()
			tiles[Vector2i(x, y)] = "grass2" if r > 0.95 else "grass1" if r > 0.8 else "grass0"
	# yollar
	for rect in [Rect2i(3, 10, 45, 2), Rect2i(5, 8, 2, 2), Rect2i(14, 7, 2, 3), Rect2i(25, 8, 2, 2), Rect2i(16, 12, 2, 3)]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				tiles[Vector2i(x, y)] = "path"
	# gölet
	for y in range(15, 19):
		for x in range(23, 31):
			if not ((x == 23 or x == 30) and (y == 15 or y == 18)):
				tiles[Vector2i(x, y)] = "water0"
				solids.append(Rect2(x * TS, y * TS, TS, TS))

func _draw() -> void:
	var wf := "water%d" % (int(t * 1.6) % 2)
	for cell in tiles:
		var n: String = tiles[cell]
		if n == "water0":
			n = wf
		draw_texture(tex(n), Vector2(cell) * TS)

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

func _obj(n: String, at: Vector2, w: float, h: float, id := "") -> Sprite2D:
	var s := _sprite(n, at)
	if w > 0:
		solids.append(Rect2(at.x - w / 2, at.y - h, w, h))
	if id != "":
		things.append({"pos": at + Vector2(0, -h / 2), "id": id, "size": Vector2(w, h)})
	return s

func _glow(at: Vector2, scale_: float) -> Sprite2D:
	var g := Sprite2D.new()
	g.texture = tex("glow"); g.position = at; g.scale = Vector2.ONE * scale_
	var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	g.material = m; g.z_index = 2
	add_child(g); glows.append(g)
	return g

func _build_objects() -> void:
	_obj("house_red", Vector2(96, 134), 58, 30, "home")
	_obj("forge", Vector2(240, 118), 58, 30, "forge")
	_obj("house_blue", Vector2(416, 134), 58, 30, "house2")
	_obj("house_red", Vector2(150, 262), 58, 30, "house3")
	_obj("anvil", Vector2(284, 130), 14, 8, "anvil")
	_obj("well", Vector2(330, 236), 30, 14, "well")
	_obj("sign", Vector2(504, 156), 12, 6, "sign")
	for p in [Vector2(130, 156), Vector2(296, 156), Vector2(456, 156), Vector2(304, 210), Vector2(548, 156)]:
		_obj("lamp", p, 6, 4)
		_glow(p + Vector2(0, -18), 0.8)
	var fire := _obj("fire0", Vector2(536, 214), 14, 8, "fire")
	fires.append(fire); _glow(Vector2(536, 206), 1.0)
	# köy çiti ve kapı (doğu). Yol açıklığı 10-11. satırlar.
	var gx := 37 * TS
	for y in range(1, MH - 1):
		if y != 10 and y != 11:
			_obj("fence_v", Vector2(gx + 8, (y + 1) * TS), 10, 16)
	_obj("lamp", Vector2(gx + 8, 158), 6, 4); _glow(Vector2(gx + 8, 140), 0.8)
	_obj("lamp", Vector2(gx + 8, 200), 6, 4); _glow(Vector2(gx + 8, 182), 0.8)
	# ağaçlar: kenarlar + çitin doğusunda orman
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for x in range(0, MW * TS + 1, 26):
		_obj("tree", Vector2(x + rng.randi_range(-4, 4), rng.randi_range(34, 46)), 16, 10)
		_obj("tree", Vector2(x + rng.randi_range(-4, 4), MH * TS - rng.randi_range(0, 10)), 16, 10)
	for y in range(70, MH * TS - 20, 30):
		if y < 140 or y > 210:
			_obj("tree", Vector2(10, y), 16, 10)
	for i in 46:
		var p := Vector2(rng.randi_range(39 * TS + 12, MW * TS - 6), rng.randi_range(60, MH * TS - 16))
		if p.y < 154 or p.y > 214:
			_obj("tree", p, 16, 10)
	for p in [Vector2(40, 262), Vector2(64, 300), Vector2(232, 72), Vector2(356, 84), Vector2(530, 100), Vector2(560, 280), Vector2(70, 72)]:
		_obj("tree", p, 16, 10)
	for p in [Vector2(62, 134), Vector2(132, 130), Vector2(382, 132), Vector2(450, 136), Vector2(116, 262), Vector2(186, 262), Vector2(352, 292), Vector2(380, 300), Vector2(470, 214), Vector2(330, 130), Vector2(40, 196), Vector2(230, 318)]:
		_obj("bush", p, 12, 6)
	for p in [Vector2(202, 116), Vector2(214, 118), Vector2(123, 134)]:
		_obj("barrel", p, 10, 8)
	# insanlar
	npcs["brenna"] = _npc("brenna", Vector2(264, 140), "brenna")
	npcs["tom"] = _npc("villager", Vector2(366, 232), "tom")
	npcs["pip"] = _npc("child", Vector2(196, 190), "pip")

func _npc(n: String, at: Vector2, id: String) -> Sprite2D:
	var s := _actor(n, at)
	solids.append(Rect2(at.x - 6, at.y - 6, 12, 6))
	things.append({"pos": at + Vector2(0, -4), "id": id, "size": Vector2(12, 8)})
	return s

func _build_fog() -> void:
	for i in 2:
		var f := TextureRect.new()
		f.texture = tex("fog"); f.stretch_mode = TextureRect.STRETCH_TILE
		f.size = Vector2(MW * TS - 36 * TS + 128, MH * TS + 128)
		f.position = Vector2(36 * TS + i * 40, -64); f.z_index = 8
		f.modulate.a = 0.45 - i * 0.12
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.set_meta("base", f.position)
		f.add_to_group("fog")
		add_child(f)

func _build_hud() -> void:
	hud = CanvasLayer.new(); hud.layer = 10; add_child(hud)
	objective = Label.new(); objective.position = Vector2(5, 4)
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

func _goal() -> String:
	if not main.state.moth:
		return "Evden çık, yolu takip et"
	if not main.state.sword:
		return "Demirci Brenna ile konuş"
	if main.state.ringer == "":
		return "Doğu kapısına git"
	return "Sisin içine yürü"

func _blocked(p: Vector2) -> bool:
	var r := Rect2(p.x - 5, p.y - 5, 10, 5)
	if r.position.x < 16 or r.end.x > MW * TS - 2 or r.position.y < 40 or r.end.y > MH * TS - 4:
		return true
	for s in solids:
		if r.intersects(s):
			return true
	return false

func _near() -> Dictionary:
	var dirs := [Vector2.DOWN, Vector2.UP, Vector2.RIGHT, Vector2.LEFT]
	var probe: Vector2 = pos + Vector2(0, -3) + dirs[facing] * 10
	for th in things:
		var r := Rect2(th.pos - th.size / 2, th.size).grow(5)
		if r.has_point(probe):
			return th
	return {}

func _process(delta: float) -> void:
	t += delta
	var dir := Vector2.ZERO
	if not locked and not main.dialog.active:
		dir = Input.get_vector("left", "right", "up", "down")
	if dir.length() > 0.1:
		dir = dir.normalized()
		if absf(dir.x) > absf(dir.y):
			facing = 2 if dir.x > 0 else 3
		else:
			facing = 0 if dir.y > 0 else 1
		var run := 1.45 if Input.is_action_pressed("back") else 1.0
		var step := dir * SPEED * run * delta
		if not _blocked(pos + Vector2(step.x, 0)):
			pos.x += step.x
		if not _blocked(pos + Vector2(0, step.y)):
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
	camera.position = pos.round()
	for f in fires:
		f.texture = tex("fire%d" % (int(t * 6) % 2))
	for i in glows.size():
		glows[i].modulate.a = 0.85 + sin(t * 3.0 + i * 1.7) * 0.15
	for f in get_tree().get_nodes_in_group("fog"):
		f.position.x = f.get_meta("base").x + sin(t * 0.25 + f.modulate.a * 20) * 30
	objective.text = "" if locked else "- " + _goal()
	queue_redraw()
	prompt.visible = false
	if locked or main.dialog.active:
		return
	var near := _near()
	if not near.is_empty():
		prompt.visible = true
		prompt.position = near.pos + Vector2(0, -24 + sin(t * 5) * 1.5)
		if Input.is_action_just_pressed("ok"):
			_interact(near.id)
			return
	_triggers()

func _say(lines: Array) -> void:
	await main.dialog.say(lines)

func _triggers() -> void:
	var s: Dictionary = main.state
	if not s.moth and pos.x > 172:
		_moth_scene()
	elif pos.x > 36 * TS - 2 and s.ringer == "" and pos.x < 37 * TS + 8:
		if s.sword:
			_ringer_scene()
		else:
			_no_sword()
	elif pos.x > MW * TS - 56 and s.ringer != "":
		_ending()

func prologue() -> void:
	locked = true
	var black := ColorRect.new(); black.color = Color("#07050f"); black.size = Vector2(320, 180); hud.add_child(black)
	await _say([
		["", "Yüz yıl önce Eldmere krallığını bir sis yuttu. Adına the Hollow dediler."],
		["", "Sise giren herkes kayboldu. Bazıları geri döndü... ama artık kendileri değildi."],
		["", "Lowmarsh köyü. Gece yarısı. Elindeki fener titreyerek seni uyandırıyor."],
		["Wren", "Fener... Annem gittiğinden beri hiç böyle titrememişti."],
	])
	main.music("village")
	var tw := create_tween(); tw.tween_property(black, "color:a", 0.0, 1.2); await tw.finished
	black.queue_free()
	await _say([["", "Yön tuşları: yürü.  Z: konuş ve incele.  X: koş."]])
	locked = false

func _moth_scene() -> void:
	locked = true
	facing = 2
	moth.visible = true
	moth.position = pos + Vector2(90, -60)
	await get_tree().create_timer(0.9).timeout
	await _say([
		["Moth", "Sonunda uyandın! Ben Moth. Bir güve ruhuyum, ısırmam."],
		["Moth", "O feneri taşıyan birini uzun zamandır bekliyordum."],
		["Wren", "Annemi tanıyor musun?"],
		["Moth", "Lyra doğudaki sise yürüdü. Ama eli boş gidersen dönemezsin."],
		["Moth", "Demirci Brenna'ya uğra. Ocağı hemen yukarıda."],
	])
	main.state.moth = true
	locked = false

func _no_sword() -> void:
	locked = true
	await _say([["Moth", "Dur! Silahsız sise mi? Önce Brenna'ya git."]])
	pos.x -= 14
	locked = false

func _ringer_scene() -> void:
	locked = true
	facing = 2
	main.music("")
	var ghost := _sprite("ringer", pos + Vector2(56, 6))
	ghost.scale = Vector2(0.6, 0.6); ghost.modulate.a = 0.0
	create_tween().tween_property(ghost, "modulate:a", 1.0, 1.0)
	main.sfx("echo")
	await get_tree().create_timer(1.2).timeout
	await _say([
		["", "Sisin içinden bir çan sesi geliyor. Dan... Dan..."],
		["Moth", "Bir Hollowed! Sakin ol. Onlar da bir zamanlar insandı."],
		["Moth", "Onu kesebilirsin... ya da dinleyebilirsin. Seçim senin."],
	])
	var result: String = await main.start_battle(self)
	locked = true
	ghost.queue_free()
	if result == "spared":
		await _say([
			["", "Çan sustu. Sis biraz aralandı."],
			["Moth", "Onu duydun... Yüz yıldır kimse bunu yapmamıştı. Kanatlarım ısındı!"],
		])
	else:
		await _say([
			["", "Fenerin alevi bir anda büyüdü. İçinden bir çan sesi geçti."],
			["Moth", "...Fener onu içti, Wren. Gördün mü? Ben... biraz üşüdüm."],
		])
	locked = false

func _ending() -> void:
	locked = true
	facing = 2
	await _say([["", "Sisin ötesinde Mistwood başlıyor. Uzaktan bir kadın sesi ninni söylüyor."], ["Wren", "...Anne?"]])
	main.music("ending")
	var black := ColorRect.new(); black.color = Color(0.03, 0.02, 0.06, 0); black.size = Vector2(320, 180); hud.add_child(black)
	var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.5); await tw.finished
	objective.visible = false
	await _say([
		["", "DEMONUN SONU. Devamı Mistwood'da..."],
		["", "Seçimin: " + ("Hollowed'ı bağışladın." if main.state.ringer == "spared" else "Hollowed'ı öldürdün.")],
		["", "Oynadığın için teşekkürler!"],
	])
	main.show_title()

func _interact(id: String) -> void:
	locked = true
	main.sfx("select")
	var s: Dictionary = main.state
	match id:
		"brenna":
			if not s.moth:
				await _say([["Brenna", "Gece gece ne geziyorsun, küçük fenerci?"]])
			elif not s.sword:
				await _say([
					["Brenna", "Fener titredi, öyle mi? Lyra gittiği gece de titremişti."],
					["Brenna", "Al şunu. Sade demirdir. Ben Hollowed'lardan silah yapmam."],
					["", "Kılıcı aldın."],
					["Brenna", "Doğu kapısına dikkat et. Geceleri oradan çan sesi geliyor."],
				])
				s.sword = true
				main.sfx("heal")
			elif s.ringer == "":
				await _say([["Brenna", "Kılıcın keskin. Ama her kapı kılıçla açılmaz."]])
			elif s.ringer == "spared":
				await _say([["Brenna", "Çan sustu... Kılıcında tek çizik yok. İyi iş, kızım. Gerçekten iyi iş."]])
			else:
				await _say([["Brenna", "Fenerin çok parlak. Eskiden şövalyelerinki de böyle parlardı. Hoşuma gitmedi."]])
		"tom":
			if s.ringer == "spared":
				await _say([["Old Tom", "Çan bu gece son bir kez çaldı, sonra sustu. Babam da öyle yapardı... akşam duasından sonra."]])
			elif s.ringer == "killed":
				await _say([["Old Tom", "Çan sustu. Sevinmem lazım, değil mi? Neden içim burkuldu?"]])
			else:
				await _say([["Old Tom", "Ben küçükken bir çancı vardı. Akşam olunca bizi eve o çağırırdı."], ["Old Tom", "Kardeşim Elsie o akşam dönmedi. Çancı da sise aramaya girdi."]])
		"pip":
			await _say([["Pip", "Güven parlıyor! Ona isim verdin mi?"], ["Moth", "Benim zaten bir ismim var, ufaklık."]] if s.moth else [["Pip", "Uyuyamıyorum. Sis bu gece çite kadar geldi."]])
		"fire":
			s.hp = 20; s.x = pos.x; s.y = pos.y
			main.save_game()
			main.sfx("heal")
			await _say([["", "Ateşin sıcaklığı içine işledi. HP doldu. Oyun kaydedildi."]])
		"sign":
			await _say([["", "DOĞU KAPISI - Mistwood. Güneş batınca geçmek yasaktır."]])
		"well":
			await _say([["", "Kuyunun dibinde kendi fenerinin yansıması var. Bir an iki fener gördün."]])
		"anvil":
			await _say([["", "Örs hâlâ sıcak."]])
		"home":
			await _say([["", "Evin. Annenin atkısı hâlâ kapının arkasında asılı."]])
		_:
			await _say([["", "Kapı kilitli. İçeriden horlama sesi geliyor."]])
	locked = false
