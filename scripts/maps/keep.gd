extends "res://scripts/world.gd"
## Ash Keep: Order of the Lantern'ın eski kalesi. Moth'un anıları ve Calder.

const OPEN := [
	Rect2i(18, 2, 8, 8), Rect2i(10, 10, 24, 9),
	Rect2i(2, 12, 8, 4), Rect2i(2, 16, 7, 10), Rect2i(34, 12, 8, 4), Rect2i(35, 16, 7, 10),
	Rect2i(20, 19, 4, 4), Rect2i(13, 23, 18, 7), Rect2i(20, 30, 4, 2), Rect2i(8, 32, 28, 8),
]
const PEACE_KILLS := 1   # bu kadar ya da daha az öldürdüysen Calder yanında savaşır

var figures := {}
var cdoor: Sprite2D

func _at(x: float, y: float) -> Vector2:
	return Vector2(x * TS, y * TS)

func build() -> void:
	MW = 44; MH = 42
	music_name = "keep"
	night_color = Color(0.86, 0.82, 0.96)
	var open := _carve(OPEN, "stone", "kwall", 93)
	for c in tiles.keys():
		if tiles[c] == "kwall" and open.has(c + Vector2i(0, 1)):
			tiles[c] = "kface"
	for r in [Rect2i(21, 3, 2, 16), Rect2i(21, 19, 2, 13), Rect2i(21, 32, 2, 8)]:
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				tiles[Vector2i(x, y)] = "carpet" + str((x + y * 3) % 3)
	_savepoint(_at(19.5, 7))
	_savepoint(_at(18, 17.5))
	_savepoint(_at(17, 28))
	for p in [_at(19, 4), _at(25, 4), _at(13, 12), _at(31, 12), _at(16, 25), _at(28, 25), _at(12, 34), _at(30, 34)]:
		var br := _obj("brazier0", p, 10, 6)
		braziers.append(br); _glow(p + Vector2(0, -20), 0.9)
	for x in [12.5, 16.5, 27.5, 31.5]:
		_sprite("banner", _at(x, 10.5))
	for x in [14.5, 29.5]:
		_sprite("banner", _at(x, 23.5))
	for p in [_at(3, 13.5), _at(8, 24), _at(36, 13.5), _at(15, 23.8), _at(10, 33), _at(14, 38.8)]:
		_obj("cage", p, 14, 8)
	for p in [_at(11, 18), _at(33, 18), _at(3, 25), _at(29, 29.5)]:
		_obj("barrel", p, 10, 8)
	_npc("ede", _at(26, 14), "ede")
	for s in [["shard1", _at(12, 15)], ["shard2", _at(3.5, 21)], ["shard3", _at(40.5, 21)]]:
		if not flag(s[0]):
			_obj("shard", s[1], 0, 0, s[0])
			_glow(s[1] + Vector2(0, -8), 0.5)
	if not flag("book"):
		_obj("book", _at(37, 25), 0, 0, "book")
	cdoor = _obj("cdoor_open" if flag("ch3done") else "cdoor", _at(28, 32.6), 48, 14, "cdoor")
	if result("squire") == "":
		figures["squire"] = _figure("squire", _at(5.5, 18.5))
	if result("chronicler") == "":
		figures["chronicler"] = _figure("chronicler", _at(38.5, 18.5))
	if result("mothe") == "":
		figures["mothe"] = _figure("mothe", _at(22, 27))
		_barrier_row("seal2", "cage", 30, 20, 23)
	if not _can_open_seal():
		_barrier_row("seal", "cage", 20, 20, 23)

func _figure(art: String, at: Vector2) -> Sprite2D:
	var s := _sprite(art, at)
	s.scale = Vector2(0.6, 0.6)
	_glow(at + Vector2(0, -16), 0.5)
	return s

func shards() -> int:
	return int(flag("shard1")) + int(flag("shard2")) + int(flag("shard3"))

func _can_open_seal() -> bool:
	return result("squire") != "" and result("chronicler") != "" and shards() >= 3

func goal() -> String:
	if flag("ch3done"):
		return "Büyük kapıdan geç"
	if result("mothe") != "":
		return "Avluya in"
	if _can_open_seal():
		return "Güneydeki şapele gir"
	if result("squire") == "":
		return "Batı kanadını ara"
	if result("chronicler") == "":
		return "Doğu kanadını ara"
	return "Anı parçalarını bul %d/3" % shards()

func on_enter() -> void:
	if not flag("keep_seen"):
		locked = true
		set_flag("keep_seen")
		await say([
			["", "Ash Keep. Duvarlarda yüzlerce boş fener. Hepsinin camı is tutmuş."],
			["Moth", "Burayı biliyorum. Ayaklarım... eskiden ayaklarım vardı, buraları yürüdü."],
			["Moth", "Üç anı parçam ve iki Echo iç kapıyı tutuyor."],
		])
		autosave()
	locked = false

func triggers() -> void:
	if flag("ch3done") and pos.distance_to(_at(28, 33)) < 18:
		locked = true
		main.go_map("citadel", Vector2(352, 800))
		return
	if pos.y < 48:
		locked = true
		main.go_map("village", Vector2(672, 316))
		return
	for id in figures:
		var fig: Sprite2D = figures[id]
		if pos.distance_to(fig.position) < (56.0 if id == "mothe" else 40.0):
			figures.erase(id)
			_fight(id, fig)
			return
	if not flag("ch3done") and result("mothe") != "" and pos.y > 34 * TS:
		_finale()

func _fight(id: String, fig: Sprite2D) -> void:
	var lines := {
		"squire": [["", "Zırh sehpalarının arasında bir çocuk nöbet tutuyor."], ["Moth", "Daha çok genç..."]],
		"chronicler": [["", "Kitap yığınlarının ortasında biri durmadan yazıyor."], ["Moth", "Order'ın katibi. Her şeyi yazardı."]],
		"mothe": [["", "Şapelin ortasında kocaman yanık kanatlar açıldı."], ["Wren", "Moth... bu sen misin?"], ["Moth", "Benden kalan. İçimde tutamadığım kısım."]],
	}
	var res: String = await encounter(id, id, fig.position, lines[id], fig)
	main.state.hp = mini(20, main.state.hp + 6)
	if id == "mothe":
		open_barrier("seal2")
		if res == "spared":
			await say([["Moth", "Hatırlıyorum. Hepsini. Aldric bana 'bir can yeter' demişti."], ["Moth", "Yetmedi. Hiçbir zaman yetmeyecek. Bunu Lyra da biliyor."]])
		else:
			await say([["Moth", "...Onu yaktın. O anılar da gitti. Sorun değil. Sanırım."]])
	else:
		await say([["Moth", "Huzur buldu." if res == "spared" else "...Fener yine doydu."]])
		await _try_seal()
	autosave()
	main.touch.mode("world")
	locked = false

func _try_seal() -> void:
	if _can_open_seal() and open_barrier("seal"):
		main.sfx("strike")
		await say([["", "Güneydeki iç kapının parmaklıkları kalktı."]])

func interact(id: String) -> void:
	match id:
		"shard1", "shard2", "shard3":
			set_flag(id)
			_remove_thing(id)
			main.sfx("echo")
			var memory: Array = [
				["ANI: \"İlk yeminimi ettim. Fener elimde ısındı, gurur duydum.\""],
				["ANI: \"Vurduğum canavar düşerken bir ninni söyledi. Duymamış gibi yaptım.\""],
				["ANI: \"Aldric'e 'bu insanlar yaşıyor' dedim. 'Biliyorum,' dedi.\""],
			][shards() - 1]
			await say([["", memory[0]], ["", "Anı parçası %d/3." % shards()]])
			await _try_seal()
		"book":
			set_flag("book")
			_remove_thing("book")
			main.sfx("heal")
			await say([["", "Kurumla kaplı bir defter. Sayfalarca isim."]])
		"cdoor":
			if flag("ch3done"):
				await say([["", "Hollow Citadel'e giden yol."]])
			else:
				await say([["", "Dev bir kapı. Arkasından mor bir ışık sızıyor."]])
		"ede":
			await _ede()
	autosave()

func _ede() -> void:
	var q := int(flag("q_ede", 0))
	if q >= 2:
		await say([["Ede", "Her akşam bir sayfa okuyorum. İsimleri duysunlar diye."]])
	elif q == 0 and busy_with() != "":
		await say([["Ede", "Başkasına verdiğin söz bitsin, sonra %s'ten bana gel." % busy_with()]])
	elif q == 0:
		set_flag("q_ede", 1)
		await say([["Ede", "Burada kayıt tutardım... Order dağılınca gidemedim."], ["Ede", "Katibin sakladığı bir isim defteri vardı. Doğu kanadında. Getirir misin?"]])
		if flag("book"):
			await say([["Wren", "Bu defter mi?"]])
			await _ede()
	elif flag("book"):
		set_flag("q_ede", 2)
		main.give("soup", 2)
		main.give("tea", 2)
		main.sfx("heal")
		await say([["Ede", "Bu o. Aren, Elsie, Bolli... Hepsi burada."], ["", "2 mantar çorbası ve 2 ot çayı aldın."]])
	else:
		await say([["Ede", "Doğu kanadının en dibine bak."]])

func _finale() -> void:
	locked = true
	facing = 0
	main.music("")
	var peace: bool = main.kills() <= PEACE_KILLS
	var knight := _actor("calder_npc", pos + Vector2(0, 30))
	knight.frame_coords = Vector2i(0, 1)
	var boss := "orsic" if peace else "calder3"
	var ghost: Sprite2D = null
	if peace:
		await say([
			["Calder", "Dur. Seni durdurmaya gelmedim."],
			["Calder", "Fenerine baktım. Temiz. Demek başka bir yol varmış."],
			["", "Avlunun ortasında yanan bir taç belirdi."],
			["Moth", "Orsic. İlk üstat. Feneri ilk o döktü."],
			["Calder", "Ona yemin etmiştim. Bu yemini bu gece bozuyorum. Yanındayım."],
		])
		ghost = _sprite("orsic", pos + Vector2(0, -34))
		ghost.scale = Vector2(0.6, 0.6)
	else:
		await say([
			["Calder", "Geldin. Fenerin kaledeki her şeyden parlak."],
			["Calder", "Beni dinlemeni isterdim. Ama sen de dinlemeyi bırakmışsın."],
			["Moth", "Wren... haklı olabilir. Yine de geçmek zorundayız."],
		])
	var res: String = await main.start_battle(boss)
	locked = true
	if ghost:
		ghost.queue_free()
	main.state.hp = 20
	main.music("ending")
	if peace:
		await say([
			["Calder", "Bitti. Yemin, Order, hepsi."],
			["Calder", "Köyüne döndüğünde beni sorarlarsa... nöbette de."],
		])
	elif res == "spared":
		await say([["Calder", "Bunca şeyden sonra beni sağ bırakıyorsun. Fenerin bile şaşırdı."]])
	else:
		knight.visible = false
		await say([["Moth", "...Gitti. Kapıyı açacak kadar parlaksın artık. İstediğin bu muydu?"]])
	set_flag("ch3done")
	for th in things:
		if th.id == "cdoor":
			th.node.texture = tex("cdoor_open")
	_glow(_at(28, 31.5), 1.8)
	main.sfx("spare")
	await say([
		["", "Büyük kapı ağır ağır açıldı. Ötesinde sisin ortasında bir kale: Hollow Citadel."],
		["Aldric", "Fener taşıyıcısı. Seni bekliyordum."],
		["Aldric", "Annen sana her şeyi anlatmadı. Gel de anlatayım."],
	])
	autosave()
	var black := ColorRect.new(); black.color = Color(0.03, 0.02, 0.06, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.5); await tw.finished
	objective.visible = false
	var r: Array = main.state.results.values()
	await say([
		["", "BÖLÜM 3 BİTTİ."],
		["", "Bağışlanan: %d   Öldürülen: %d   Düşme: %d" % [r.count("spared"), r.count("killed"), main.deaths]],
		["", "BÖLÜM 4: HOLLOW CITADEL"],
	])
	main.go_map("citadel", Vector2(352, 800))
