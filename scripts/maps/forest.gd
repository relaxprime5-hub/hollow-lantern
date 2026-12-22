extends "res://scripts/world.gd"
## Mistwood: orman, iki Echo, Sir Calder, gizli patika ve Old Hunter.

const OPEN := [
	Rect2i(0, 16, 7, 4),    # giriş
	Rect2i(6, 13, 9, 10),   # kamp
	Rect2i(9, 8, 3, 6), Rect2i(9, 3, 15, 8),        # kuzey açıklığı (Seamstress)
	Rect2i(23, 5, 12, 3), Rect2i(32, 5, 3, 9),
	Rect2i(9, 22, 3, 5), Rect2i(9, 26, 17, 8),      # güney açıklığı (Seeker)
	Rect2i(25, 28, 10, 3), Rect2i(32, 21, 3, 10),
	Rect2i(28, 13, 12, 9),  # kavşak (Calder)
	Rect2i(39, 16, 8, 3),   # dikenli geçit
	Rect2i(46, 11, 12, 13), # avcının meydanı
	Rect2i(35, 27, 8, 2), Rect2i(42, 26, 8, 7),     # gizli patika
]
const SECRET := Rect2i(35, 27, 6, 2)
const THORN_X := 42

var figures := {}
var thorns: Array = []
var cover: Array = []      # gizli patikayı örten ağaçlar

func build() -> void:
	MW = 60; MH = 36
	music_name = "forest"
	night_color = Color(0.68, 0.74, 0.96)
	var open := {}
	for r in OPEN:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				open[Vector2i(x, y)] = true
	var rng := RandomNumberGenerator.new(); rng.seed = 23
	for y in MH:
		for x in MW:
			var c := Vector2i(x, y)
			var n := "moss%d" % (2 if rng.randf() > 0.93 else 1 if rng.randf() > 0.75 else 0)
			if not open.has(c):
				cells[c] = true
				n = "*" + n
			tiles[c] = n
	# patika izleri
	for r in [Rect2i(0, 17, 10, 2), Rect2i(10, 8, 1, 10), Rect2i(10, 18, 1, 9), Rect2i(10, 6, 24, 1), Rect2i(33, 6, 1, 12), Rect2i(11, 29, 23, 1), Rect2i(33, 18, 1, 12), Rect2i(33, 17, 20, 1)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if open.has(Vector2i(x, y)):
					tiles[Vector2i(x, y)] = "trail"
	_trees(open, rng)
	_decor(open, rng)
	_contents()

func _trees(open: Dictionary, rng: RandomNumberGenerator) -> void:
	var kinds := ["tree", "tree", "tree", "tree_round", "tree_round", "tree_violet", "tree_dead"]
	for by in range(0, MH, 2):
		for bx in range(0, MW, 2):
			var block := [Vector2i(bx, by), Vector2i(bx + 1, by), Vector2i(bx, by + 1), Vector2i(bx + 1, by + 1)]
			var solid: Array = block.filter(func(c): return not open.has(c))
			if solid.is_empty():
				continue
			var near := false
			for dy in range(-3, 6):
				for dx in range(-4, 6):
					if open.has(Vector2i(bx + dx, by + dy)):
						near = true
			if not near:
				continue
			var j := Vector2(rng.randi_range(-7, 7), rng.randi_range(-5, 1))
			if solid.size() == 4:
				var tr := _sprite(kinds[rng.randi() % kinds.size()], Vector2(bx * TS + 16, by * TS + 31) + j)
				tr.flip_h = rng.randf() < 0.5
			else:
				for c in solid:
					_sprite("bush", Vector2(c * TS) + Vector2(8, 15) + j * 0.4)
	for y in range(SECRET.position.y, SECRET.end.y, 2):
		for x in range(SECRET.position.x, SECRET.end.x, 2):
			var tr := _sprite("tree", Vector2(x * TS + 16, y * TS + 33))
			tr.modulate = Color(0.92, 1.0, 0.95)
			cover.append(tr)

## Yürünebilir alanlara ot, çiçek ve her açıklığa kendine özgü birkaç eşya.
func _decor(open: Dictionary, rng: RandomNumberGenerator) -> void:
	for c in open:
		var r := rng.randf()
		if r < 0.11 and not tiles[c] == "trail":
			var n: String = "tuft" if r < 0.07 else ("flower_blue" if r < 0.09 else "flower_violet")
			_sprite(n, Vector2(c * TS) + Vector2(rng.randi_range(4, 12), rng.randi_range(8, 15)))
	# kuzey: terzinin makaraları; güney: saklanacak kütük ve fıçılar; meydan: avcının okları
	for p in [_at(20.5, 8), _at(23, 9.5), _at(19, 5.5), _at(21, 10.2)]:
		_sprite("spool", p)
	for p in [_at(14, 27.5), _at(21, 32.5), _at(24.5, 27.5)]:
		_obj("log", p, 28, 8)
	for p in [_at(18, 33), _at(25, 33.2)]:
		_obj("barrel", p, 10, 8)
	for p in [_at(49, 13.5), _at(55.5, 16), _at(50, 21.5), _at(56, 21)]:
		_obj("stump", p, 14, 8)
		_sprite("arrows", p + Vector2(0, -6))

func _at(x: float, y: float) -> Vector2:
	return Vector2(x * TS, y * TS)

func _contents() -> void:
	_obj("sign", _at(5, 17), 12, 6, "sign")
	_savepoint(_at(10, 16))
	_savepoint(_at(38, 15.5))
	_savepoint(_at(44.5, 17))
	_campfire(_at(13, 20))
	for p in [_at(7, 14.5), _at(14, 22), _at(31, 14.5), _at(47, 13)]:
		_obj("lamp", p, 6, 4); _glow(p + Vector2(0, -18), 0.7)
	for m in [["mush1", _at(13, 4.5)], ["mush2", _at(11, 33)], ["mush3", _at(29.5, 14.5)]]:
		if not flag(m[0]):
			_obj("mushroom", m[1], 0, 0, m[0])
			_thing(m[0] + "_l", Vector2(-99, -99), Vector2.ZERO, _glow(m[1] + Vector2(0, -6), 0.35))
	_obj("stump", _at(16, 28.5), 14, 8, "stump")
	if not flag("bunny"):
		_obj("bunny", _at(17.2, 28.6), 0, 0, "bunny")
	_obj("chest", _at(46, 28), 14, 8, "chest")
	_obj("grave", _at(48, 30.5), 14, 8, "grave")
	_glow(_at(48, 29.5), 0.6)
	for p in [_at(12, 9), _at(20, 4), _at(20, 27), _at(13, 32), _at(30, 21), _at(48, 22), _at(56, 13), _at(43, 32)]:
		_obj("bush", p, 12, 6)
	# Echo'lar
	if result("seamstress") == "":
		figures["seamstress"] = _figure("seamstress", _at(22, 6.8))
	if result("seeker") == "":
		figures["seeker"] = _figure("seeker", _at(23.5, 30.6))
	if result("hunter") == "":
		figures["hunter"] = _figure("hunter", _at(53, 18))
	if not _thorns_open():
		for y in range(16, 19):
			var p := _at(THORN_X + 0.5, y + 1)
			var s := _obj("thorns", p, 16, 16, "thorn")
			thorns.append([s, Rect2(p.x - 8, p.y - 16, 16, 16)])
	_fog(0, 0.22); _fog(60, 0.16)

func _figure(art: String, at: Vector2) -> Sprite2D:
	var s := _sprite(art, at)
	s.scale = Vector2(0.6, 0.6)
	_glow(at + Vector2(0, -16), 0.5)
	return s

func _thorns_open() -> bool:
	return result("seamstress") != "" and result("seeker") != ""

func goal() -> String:
	if flag("letter"):
		return "Köye dön (batı)"
	if result("seamstress") == "" and result("seeker") == "":
		return "Kuzeyi ve güneyi araştır"
	if result("seamstress") == "":
		return "Kuzeydeki Echo'yu bul"
	if result("seeker") == "":
		return "Güneydeki Echo'yu bul"
	return "Doğuda avcıyı bul"

func on_enter() -> void:
	if not flag("forest_seen"):
		locked = true
		set_flag("forest_seen")
		await say([
			["", "Mistwood. Ağaçlar o kadar sık ki fenerin ışığı birkaç adımda ölüyor."],
			["Moth", "Old Hunter bu ormanın koruyucusu. Ona giden yol dikenlerle kapalı."],
			["Moth", "Dikenler iki Echo'dan besleniyor: biri kuzeyde, biri güneyde."],
		])
		autosave()
	locked = false

func _process(delta: float) -> void:
	super(delta)
	var inside := Rect2(Vector2(SECRET.position * TS), Vector2(SECRET.size * TS)).grow(20).has_point(pos)
	for tr in cover:
		tr.modulate.a = move_toward(tr.modulate.a, 0.35 if inside else 1.0, delta * 3)

func triggers() -> void:
	if pos.x < 10:
		locked = true
		main.go_map("village", Vector2(728, 176))
		return
	for id in figures:
		var fig: Sprite2D = figures[id]
		if pos.distance_to(fig.position) < (62.0 if id == "hunter" else 40.0):
			figures.erase(id)
			_fight(id, fig)
			return
	if not flag("calder") and Rect2(_at(29, 14), _at(10, 7)).has_point(pos):
		_calder()
	elif not flag("secret") and pos.x > 42.5 * TS and pos.y > 25 * TS:
		_secret()

func _secret() -> void:
	locked = true
	set_flag("secret")
	main.sfx("spare")
	await say([["Moth", "Bir gizli patika! Burayı... nereden biliyor gibiyim?"]])
	autosave()
	locked = false

func _fight(id: String, fig: Sprite2D) -> void:
	var lines := {
		"seamstress": [["", "Bir kütüğün üstünde biri dikiş dikiyor. İğne her geçişte ıslık çalıyor."], ["Moth", "Dinle onu, Wren. Acele etme."]],
		"seeker": [["", "Biri yüzünü bir ağaca yaslamış, sayı sayıyor."], ["Moth", "Küçücük... Bu bir çocuk."]],
		"hunter": [["", "Meydanın ortasında yaşlı bir avcı. Yerde küçük çizme izlerine bakıyor."], ["Old Hunter", "Bir adım daha atma. Ormanım artık kimseyi yutmayacak."], ["Moth", "Canı çok, saldırıları sert. Çantanı kontrol et!"]],
	}
	var res: String = await encounter(id, id, fig.position, lines[id], fig)
	main.state.hp = mini(20, main.state.hp + 6)
	if id == "hunter":
		await _after_hunter(res)
	else:
		if res == "spared":
			await say([["Moth", "Huzur buldu. Bunu sen yaptın."]])
		else:
			var cold := "Kanatlarım ağırlaşıyor, Wren..." if main.kills() > 1 else "Fener yine içti. Çok parlak."
			await say([["Moth", cold]])
		if _thorns_open():
			for th in thorns:
				_unsolid(th[1])
			_remove_thing("thorn")
			thorns.clear()
			main.sfx("echo")
			await say([["", "Doğudan bir çatırtı geldi. Dikenler çekildi."]])
	autosave()
	main.touch.mode("world")
	locked = false

func _calder() -> void:
	locked = true
	set_flag("calder")
	var knight := _actor("calder_npc", pos + Vector2(52, 0))
	knight.frame_coords = Vector2i(0, 2); knight.flip_h = true
	main.music("")
	facing = 2
	await get_tree().create_timer(0.6, false).timeout
	await say([
		["Calder", "Dur. Order of the Lantern adına."],
		["Calder", "O fener bir köylü çocuğunun taşıyacağı şey değil. Onu bana ver."],
		["Wren", "Annemin feneri bu. Hayır."],
		["Calder", "O zaman alırım."],
	])
	await main.start_battle("calder")
	locked = true
	await say([
		["", "Moth fenerin önüne atıldı. Kanatlarından bir ışık patladı."],
		["Moth", "KOŞ DEĞİL, DUR! O artık bizi göremiyor."],
		["Calder", "Bir güve mi?! ...Sen. Seni tanıyorum, küçük şey."],
		["Calder", "Onları dinlemeye devam et, çocuk. Bir gün sana bağıracaklar."],
	])
	var tw := create_tween(); tw.tween_property(knight, "modulate:a", 0.0, 1.0); await tw.finished
	knight.queue_free()
	await say([["Wren", "Seni nereden tanıyor?"], ["Moth", "...Bilmiyorum. Gerçekten."]])
	autosave()
	main.touch.mode("world")
	locked = false

func _after_hunter(res: String) -> void:
	if res == "spared":
		await say([["Old Hunter", "O şövalye bunu düşürdü. Bende durmasın."]])
	else:
		await say([["", "Avcının durduğu yerde mühürlü bir kâğıt var."]])
	await say([
		["", "CALDER'IN MEKTUBU: \"Fener, canavarların canıyla yanar.\""],
		["", "\"Bunu bilerek avlanıyorum. Krallık karanlıkta kalacağına onlar yansın.\""],
		["Wren", "Canavar dediği... insanlar."],
		["Moth", "Brenna bunu görmeli."],
	])
	set_flag("letter")
	autosave()
	var i: int = await main.dialog.choose("Köye dönelim mi?", ["Moth yolu göstersin", "Biraz daha dolaşayım"], "Moth")
	if i == 0:
		main.go_map("village", Vector2(264, 176))

func interact(id: String) -> void:
	match id:
		"sign":
			await say([["", "MISTWOOD. Altına çakıyla kazınmış: \"Rowan, düdüğünü unutma.\""]])
		"mush1", "mush2", "mush3":
			set_flag(id)
			_remove_thing(id)
			for th in things:
				if th.id == id + "_l":
					glows.erase(th.node)
			_remove_thing(id + "_l")
			main.sfx("heal")
			await say([["", "Işıklı bir mantar topladın. (%d/3)" % (int(flag("mush1")) + int(flag("mush2")) + int(flag("mush3")))]])
		"bunny":
			set_flag("bunny")
			_remove_thing("bunny")
			main.sfx("heal")
			await say([["", "Bez bir tavşan. Boynunda kırmızı ip var."]])
		"stump":
			await say([["", "Eski bir kütük. Üstünde çentikler: biri günleri saymış."]])
		"chest":
			if flag("whistle"):
				await say([["", "Sandık boş."]])
			else:
				set_flag("whistle")
				main.give("cake")
				main.sfx("spare")
				await say([["", "Sandıkta küçük bir tahta düdük var. Üstünde \"R\" harfi."], ["", "Tahta düdük ve 1 ballı kek aldın."], ["Moth", "Bunu kime ait olduğunu bilen biri olabilir."]])
		"grave":
			await say([
				["", "Yosunlu bir taş: \"Fenerci Mothe. Dinlemeyi geç öğrendi.\""],
				["", "Altında küçük bir güve oyulmuş."],
				["Moth", "...Burada çok durmayalım, olur mu?"],
			])
	autosave()
