extends "res://scripts/world.gd"
## Drownmire: bataklık. Ferryman, üç fener direği ve cadı Marrow.

const OPEN := [
	Rect2i(46, 13, 10, 6), Rect2i(38, 10, 9, 12), Rect2i(29, 14, 10, 3), Rect2i(18, 11, 12, 9),
	Rect2i(22, 5, 3, 7), Rect2i(9, 2, 16, 6), Rect2i(22, 19, 3, 5), Rect2i(11, 23, 18, 7),
	Rect2i(11, 14, 8, 3), Rect2i(2, 9, 10, 13),
]

var figures := {}

func _at(x: float, y: float) -> Vector2:
	return Vector2(x * TS, y * TS)

func build() -> void:
	MW = 56; MH = 32
	music_name = "swamp"
	night_color = Color(0.7, 0.86, 0.82)
	var open := _carve(OPEN, "mud", "bog0", 77)
	var rng := RandomNumberGenerator.new(); rng.seed = 12
	for y in range(2, MH - 1):
		for x in MW:
			var c := Vector2i(x, y)
			if open.has(c):
				if rng.randf() < 0.07:
					_sprite("tuft", Vector2(c * TS) + Vector2(rng.randi_range(4, 12), rng.randi_range(8, 15)))
				continue
			var near: bool = open.has(c + Vector2i(1, 0)) or open.has(c + Vector2i(-1, 0)) or open.has(c + Vector2i(0, 1)) or open.has(c + Vector2i(0, -1))
			var at := Vector2(c * TS) + Vector2(rng.randi_range(4, 12), rng.randi_range(10, 16))
			if near and rng.randf() < 0.45:
				_sprite("reeds", at)
			elif rng.randf() < 0.035:
				_sprite("lily", at)
			elif not near and rng.randf() < 0.02:
				_sprite("tree_dead", at)
	_savepoint(_at(47.5, 15))
	_savepoint(_at(19.5, 13))
	_savepoint(_at(17.3, 15.2))
	_npc("nib", _at(41, 20), "nib")
	for l in [["lamp1", _at(43, 11.5)], ["lamp2", _at(11, 3.8)], ["lamp3", _at(27.5, 29)]]:
		_obj("marshlamp_on" if flag(l[0]) else "marshlamp", l[1], 10, 6, l[0])
		if flag(l[0]):
			_glow(l[1] + Vector2(0, -18), 0.9)
	if not flag("frog"):
		_obj("frog", _at(13, 28.5), 0, 0, "frog")
	for p in [_at(14, 3), _at(20, 24.5), _at(4, 11)]:
		_obj("stump", p, 14, 8)
	_obj("log", _at(40, 13), 28, 8)
	_obj("well", _at(9, 19), 30, 14, "cauldron")
	if result("ferryman") == "":
		figures["ferryman"] = _figure("ferryman", _at(24.5, 16))
	if result("marrow") == "":
		figures["marrow"] = _figure("marrow", _at(5.5, 16))
	if result("ferryman") == "" or lamps() < 3:
		_barrier("roots", "roots", 15, 14, 16)
	_fog(0, 0.3); _fog(80, 0.22)

func lamps() -> int:
	return int(flag("lamp1")) + int(flag("lamp2")) + int(flag("lamp3"))

func _figure(art: String, at: Vector2) -> Sprite2D:
	var s := _sprite(art, at)
	s.scale = Vector2(0.6, 0.6)
	_glow(at + Vector2(0, -16), 0.5)
	return s

func goal() -> String:
	if result("marrow") != "":
		return "Köye dön (doğu)"
	if result("ferryman") == "":
		return "Sandalcıyı bul (batı)"
	if lamps() < 3:
		return "Fener direklerini yak %d/3" % lamps()
	return "Batıda Marrow'u bul"

func on_enter() -> void:
	if not flag("swamp_seen"):
		locked = true
		set_flag("swamp_seen")
		await say([
			["", "Drownmire. Su kıpırdamıyor ama bir şeyler seni izliyor."],
			["Moth", "Madenden sonra ıslak çoraplar. Harika." if result("ghorin") != "" else "Çamurdan ayrılma. Su derin."],
			["Moth", "Marrow'un yolu köklerle kapalı. Üç fener direği yanmalı ve sandalcı yolu açmalı."],
		])
		autosave()
	locked = false

func triggers() -> void:
	if pos.x > MW * TS - 10:
		locked = true
		main.go_map("village", Vector2(28, 176))
		return
	for id in figures:
		var fig: Sprite2D = figures[id]
		if pos.distance_to(fig.position) < (62.0 if id == "marrow" else 40.0):
			figures.erase(id)
			_fight(id, fig)
			return

func _fight(id: String, fig: Sprite2D) -> void:
	var lines := {
		"ferryman": [["", "Çamura oturmuş bir sandal. Kürekçisi sana boş elini uzatıyor."], ["Moth", "Ücret istiyor. Paran yok, biliyorum."]],
		"marrow": [["", "Kazanın başında sivri şapkalı bir kadın."], ["Marrow", "Geldin demek. Annen de tam orada durmuştu."], ["Marrow", "Geçmek isteyen testimi verir."], ["Moth", "Dikkatli dinle. Üç soru soracak."]],
	}
	var res: String = await encounter(id, id, fig.position, lines[id], fig)
	main.state.hp = mini(20, main.state.hp + 6)
	if id == "marrow":
		set_flag("necklace")
		await say([
			["", "Lyra'nın kolyesini aldın. İçinde küçük bir güve resmi var."],
			["Moth", "Bu resim... Ben bunu biliyorum."],
		])
		var i: int = await main.dialog.choose("Köye dönelim mi?", ["Evet, dönelim", "Biraz daha dolaşayım"], "Moth")
		if i == 0:
			autosave()
			main.go_map("village", Vector2(28, 176))
			return
	else:
		await say([["Moth", "Yol verdi." if res == "spared" else "Su... çok sessiz şimdi."]])
		await _try_roots()
	main.music(music_name)
	autosave()
	main.touch.mode("world")
	locked = false

func _try_roots() -> void:
	if result("ferryman") != "" and lamps() >= 3 and open_barrier("roots"):
		main.sfx("strike")
		await say([["", "Batıdaki kökler suya çekildi."]])

func interact(id: String) -> void:
	match id:
		"lamp1", "lamp2", "lamp3":
			if flag(id):
				await say([["", "Direk yeşil yeşil yanıyor."]])
			else:
				set_flag(id)
				for th in things:
					if th.id == id:
						th.node.texture = tex("marshlamp_on")
						_glow(th.node.position + Vector2(0, -18), 0.9)
				main.sfx("echo")
				await say([["", "Fenerinden bir kıvılcım verdin. Direk yandı. (%d/3)" % lamps()]])
				await _try_roots()
		"frog":
			set_flag("frog")
			_remove_thing("frog")
			main.sfx("heal")
			await say([["", "Kurbağa avucuna atladı. Boynunda minik bir ip var."]])
		"cauldron":
			await say([["", "Kazan fokurduyor. Kokusu... çorba. Sadece çorba."]])
		"nib":
			await _nib()
	autosave()

func _nib() -> void:
	var q := int(flag("q_nib", 0))
	if q >= 2:
		await say([["Nib", "Lokum uyuyor. Şşş."]])
	elif q == 0 and busy_with() != "":
		await say([["Nib", "%s'in işini bitirmeden bana söz verme. Büyükler hep unutuyor." % busy_with()]])
	elif q == 0:
		set_flag("q_nib", 1)
		await say([["Nib", "Kurbağam Lokum kaçtı. Güneydeki adaya zıpladı."], ["Nib", "Bulursan kekimi veririm."]])
		if flag("frog"):
			await say([["Wren", "Bu mu Lokum?"]])
			await _nib()
	elif flag("frog"):
		set_flag("q_nib", 2)
		main.give("cake", 2)
		main.give("tea")
		main.sfx("heal")
		await say([["Nib", "LOKUM! Al, söz sözdür."], ["", "2 ballı kek ve 1 ot çayı aldın."]])
	else:
		await say([["Nib", "Güneyde. Vırak diye ses çıkar, duyarsın."]])
