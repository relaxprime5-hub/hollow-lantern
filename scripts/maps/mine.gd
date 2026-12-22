extends "res://scripts/world.gd"
## Emberpeak: cüce madeni. İki Echo, levha ve ustabaşı Ghorin.

const OPEN := [
	Rect2i(2, 22, 12, 10), Rect2i(6, 16, 4, 7), Rect2i(4, 9, 12, 8), Rect2i(15, 12, 10, 3),
	Rect2i(24, 8, 13, 11), Rect2i(27, 3, 4, 6), Rect2i(13, 2, 16, 5),
	Rect2i(29, 19, 4, 5), Rect2i(20, 23, 16, 7),
	Rect2i(36, 13, 9, 3), Rect2i(44, 6, 11, 17),
]
const LAVA := [Rect2i(26, 16, 4, 2), Rect2i(34, 9, 2, 3), Rect2i(45, 7, 3, 3), Rect2i(51, 19, 3, 3), Rect2i(22, 27, 3, 2), Rect2i(12, 9, 3, 2)]

var figures := {}

func _at(x: float, y: float) -> Vector2:
	return Vector2(x * TS, y * TS)

func build() -> void:
	MW = 56; MH = 32
	music_name = "mine"
	night_color = Color(0.92, 0.8, 0.78)
	var open := _carve(OPEN, "cave", "cavewall", 41)
	for c in tiles.keys():
		if tiles[c] == "cavewall" and open.has(c + Vector2i(0, 1)):
			tiles[c] = "caveface"
	for r in [Rect2i(7, 15, 1, 17), Rect2i(8, 13, 37, 1)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if open.has(Vector2i(x, y)):
					tiles[Vector2i(x, y)] = "rail"
	for r in LAVA:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				tiles[Vector2i(x, y)] = "lava0"
				cells[Vector2i(x, y)] = true
		_glow(Vector2(r.get_center() * TS), 0.9)
	var rng := RandomNumberGenerator.new(); rng.seed = 8
	for c in open:
		var edge: bool = not open.has(c + Vector2i(-1, 0)) or not open.has(c + Vector2i(1, 0))
		if edge and rng.randf() < 0.09 and not cells.has(c) and c.x > 1:
			var n: String = "crystal_blue" if rng.randf() < 0.6 else "crystal_red"
			var p := Vector2(c * TS) + Vector2(8, 15)
			_sprite(n, p)
			if rng.randf() < 0.4:
				_glow(p + Vector2(0, -8), 0.35)
	_savepoint(_at(4.5, 25))
	_savepoint(_at(25.5, 10))
	_savepoint(_at(38, 14.8))
	for p in [_at(10, 20), _at(20, 13), _at(30, 22), _at(46, 12), _at(53, 14)]:
		_obj("lamp", p, 6, 4); _glow(p + Vector2(0, -18), 0.8)
	_npc("dunna", _at(11, 25), "dunna")
	if not flag("helmet"):
		_obj("helmet", _at(14.5, 5), 0, 0, "helmet")
	_obj("plate", _at(34, 25), 22, 6, "plate")
	for p in [_at(23, 24.5), _at(32, 28.5), _at(11, 30)]:
		_obj("minecart", p, 20, 8)
	for p in [_at(27.5, 29), _at(6, 11.5), _at(48, 21.5), _at(19, 6)]:
		_obj("barrel", p, 10, 8)
	if result("bellows") == "":
		figures["bellows"] = _figure("bellows", _at(33, 16))
	if result("canary") == "":
		figures["canary"] = _figure("canary", _at(18, 5.2))
	if result("ghorin") == "":
		figures["ghorin"] = _figure("ghorin", _at(50, 15.5))
	if result("bellows") == "" or result("canary") == "":
		_barrier("rubble", "rubble", 40, 13, 15)

func _figure(art: String, at: Vector2) -> Sprite2D:
	var s := _sprite(art, at)
	s.scale = Vector2(0.6, 0.6)
	_glow(at + Vector2(0, -16), 0.5)
	return s

func goal() -> String:
	if result("ghorin") != "":
		return "Köye dön (güney)"
	if result("bellows") == "" and result("canary") == "":
		return "Madendeki Echo'ları bul"
	if result("bellows") == "":
		return "Ocağın Echo'sunu bul (doğu)"
	if result("canary") == "":
		return "Ötüşün geldiği yeri bul"
	return "Doğuda Ghorin'i bul"

func on_enter() -> void:
	if not flag("mine_seen"):
		locked = true
		set_flag("mine_seen")
		await say([
			["", "Emberpeak. Sıcak, kurum kokusu ve çok aşağıdan gelen kazma sesleri."],
			["Moth", "Cadıdan sonra burası bana neredeyse sıcak geliyor." if result("marrow") != "" else "Taşın altında hiç ay yok. Yakınımda kal."],
			["Moth", "Ghorin'in yolu göçükle kapalı. Madendeki iki Echo'yu huzura erdirmeden açılmaz."],
		])
		autosave()
	locked = false

func triggers() -> void:
	if pos.y > MH * TS - 12:
		locked = true
		main.go_map("village", Vector2(336, 92))
		return
	for id in figures:
		var fig: Sprite2D = figures[id]
		if pos.distance_to(fig.position) < (62.0 if id == "ghorin" else 40.0):
			figures.erase(id)
			_fight(id, fig)
			return

func _fight(id: String, fig: Sprite2D) -> void:
	var lines := {
		"bellows": [["", "Sönmüş bir ocağın başında biri durmadan körük basıyor."], ["Moth", "Isıya dikkat!"]],
		"canary": [["", "Karanlığın ortasında altın bir kafes. İçindeki kuş neredeyse senin boyunda."], ["Moth", "Ötüşünü dinle. Bir şey anlatıyor."]],
		"ghorin": [["", "Demir bir kapının önünde yaşlı bir cüce. Sırtı kapıya dönük."], ["Ghorin", "Bir adım daha yok. Bu kapı kapalı kalacak."], ["Moth", "Güçlü biri bu. Fener taşına dokunduysan iyi ettin."]],
	}
	var res: String = await encounter(id, id, fig.position, lines[id], fig)
	main.state.hp = mini(20, main.state.hp + 6)
	if id == "ghorin":
		if res == "spared":
			await say([["", "Demir kapı gıcırdadı. Arkasından kayıp cüceler birer birer çıktı."]])
		else:
			await say([["", "Demir kapı paslanıp çöktü. Arkasında yalnızca boş miğferler var."]])
		var i: int = await main.dialog.choose("Köye dönelim mi?", ["Evet, dönelim", "Biraz daha dolaşayım"], "Moth")
		if i == 0:
			autosave()
			main.go_map("village", Vector2(336, 92))
			return
	else:
		await say([["Moth", "Huzur buldu." if res == "spared" else "...Fener yine doydu."]])
		if result("bellows") != "" and result("canary") != "":
			open_barrier("rubble")
			main.sfx("strike")
			await say([["", "Doğuda taşlar yuvarlandı. Göçük açıldı."]])
	main.music(music_name)
	autosave()
	main.touch.mode("world")
	locked = false

func interact(id: String) -> void:
	match id:
		"plate":
			set_flag("plate")
			await say([
				["", "Bronz levha: \"ORDER OF THE LANTERN MADENİ.\""],
				["", "\"Fener camı burada dökülür. Alevi Hollowed canıyla beslenir.\""],
				["Moth", "Yazmışlar. Utanmadan yazıp duvara asmışlar."],
			])
		"helmet":
			set_flag("helmet")
			_remove_thing("helmet")
			main.sfx("heal")
			await say([["", "Ezik bir miğfer. İçine \"BOLLI\" kazınmış."]])
		"dunna":
			await _dunna()
	autosave()

func _dunna() -> void:
	var q := int(flag("q_dunna", 0))
	if q >= 2:
		await say([["Dunna", "Miğfer duvarımda asılı. Bolli artık evde."]])
	elif q == 0 and busy_with() != "":
		await say([["Dunna", "Üstünde başka bir söz var senin. %s'in işi bitsin, öyle gel." % busy_with()]])
	elif q == 0:
		set_flag("q_dunna", 1)
		await say([["Dunna", "Kardeşim Bolli kanaryanın oralarda çalışırdı."], ["Dunna", "Miğferini bulursan getir. Gömecek bir şeyim olsun."]])
		if flag("helmet"):
			await say([["Wren", "Sanırım bu onun."]])
			await _dunna()
	elif flag("helmet"):
		set_flag("q_dunna", 2)
		main.give("soup")
		main.give("bread", 2)
		main.sfx("heal")
		await say([["Dunna", "...Bu o. Al, yolluğum senin olsun."], ["", "1 mantar çorbası ve 2 ekmek aldın."]])
	else:
		await say([["Dunna", "Kuzeybatıda, kuşun öttüğü yer. Oraya bak."]])
