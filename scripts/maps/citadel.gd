extends "res://scripts/world.gd"
## Hollow Citadel: Lyra'nın sığınağı, iki muhafız, King Aldric ve son seçim.

const Data := preload("res://scripts/data.gd")
const OPEN := [
	Rect2i(18, 44, 8, 8), Rect2i(8, 32, 28, 12), Rect2i(20, 28, 4, 4), Rect2i(12, 20, 20, 8),
	Rect2i(20, 17, 4, 3), Rect2i(12, 10, 20, 7), Rect2i(20, 8, 4, 2), Rect2i(14, 3, 16, 5),
]
const SPIRITS := {
	"ringer": "\"Akşam oldu. Herkes eve döndü. Sağ ol.\"",
	"seamstress": "\"Ceketi bitirdim. Kolları tam oldu.\"",
	"seeker": "\"Sobe! Yine buldum seni.\"",
	"hunter": "\"Rowan burada. İzini artık sürmeme gerek yok.\"",
	"bellows": "\"Ocağı kıstım. Gelen geldi.\"",
	"canary": "\"Cik. Artık sadece şarkı söylüyorum.\"",
	"ghorin": "\"On iki. Sayı tamam.\"",
	"ferryman": "\"Bedava. Herkese bedava.\"",
	"squire": "\"Yeminimi buraya ettim: kimseye vurmayacağım.\"",
	"chronicler": "\"Burada kimse numara değil.\"",
}

var figures := {}

func _at(x: float, y: float) -> Vector2:
	return Vector2(x * TS, y * TS)

func build() -> void:
	MW = 44; MH = 52
	music_name = "citadel"
	night_color = Color(0.82, 0.8, 1.0)
	var open := _carve(OPEN, "stone", "kwall", 111)
	for c in tiles.keys():
		if tiles[c] == "kwall" and open.has(c + Vector2i(0, 1)):
			tiles[c] = "kface"
	for y in range(5, 52):
		for x in range(21, 23):
			if open.has(Vector2i(x, y)):
				tiles[Vector2i(x, y)] = "carpet" + str((x + y * 3) % 3)
	_savepoint(_at(19.5, 48))
	_savepoint(_at(17, 38))
	_savepoint(_at(17, 24))
	_savepoint(_at(17, 13.5))
	for p in [_at(19, 45.5), _at(25, 45.5), _at(10, 34), _at(34, 34), _at(10, 42), _at(34, 42), _at(16, 5), _at(28, 5)]:
		var br := _obj("brazier0", p, 10, 6)
		braziers.append(br); _glow(p + Vector2(0, -20), 0.9)
	for p in [_at(14, 22.5), _at(30, 22.5), _at(14, 27), _at(30, 27), _at(14, 12), _at(30, 12), _at(14, 16), _at(30, 16)]:
		_obj("pillar", p, 14, 8)
	for x in [10.5, 15.5, 28.5, 33.5]:
		_sprite("window", _at(x, 32))
	for x in [17.0, 27.0]:
		_sprite("banner", _at(x, 3))
	_obj("throne", _at(22, 4.4), 28, 10, "throne")
	_npc("lyra", _at(22, 35), "lyra")
	_spirits()
	if result("herald") == "":
		figures["herald"] = _figure("herald", _at(22, 22.5))
		_barrier_row("seal2", "cage", 18, 20, 23)
	if result("headsman") == "":
		figures["headsman"] = _figure("headsman", _at(22, 12.5))
		_barrier_row("seal3", "cage", 8, 20, 23)
	if result("aldric") == "":
		figures["aldric"] = _figure("aldric", _at(22, 5.6))
	if not flag("lyra_met"):
		_barrier_row("seal1", "cage", 29, 20, 23)

## Bağışladıkların Lyra'nın sığınağında.
func _spirits() -> void:
	var spots := [_at(11, 37), _at(13.5, 40.5), _at(16.5, 42), _at(31, 37), _at(29, 40.5), _at(26, 42),
		_at(12, 34.5), _at(32, 34.5), _at(15.5, 35), _at(28.5, 35)]
	var i := 0
	for id in SPIRITS:
		if result(id) == "spared":
			var spr := _obj(Data.ENEMIES[id].art + "_free", spots[i], 0, 0, "spirit_" + id)
			spr.scale = Vector2(0.4, 0.4)
			_glow(spots[i] + Vector2(0, -14), 0.5)
			i += 1

func _figure(art: String, at: Vector2) -> Sprite2D:
	var s := _sprite(art, at)
	s.scale = Vector2(0.6, 0.6)
	_glow(at + Vector2(0, -16), 0.5)
	return s

func goal() -> String:
	if result("aldric") != "":
		return "Tahta yaklaş"
	if not flag("lyra_met"):
		return "Kuzeye ilerle"
	if result("herald") == "" or result("headsman") == "":
		return "Muhafızları geç"
	return "Tahta yürü"

func on_enter() -> void:
	if not flag("citadel_seen"):
		locked = true
		set_flag("citadel_seen")
		main.save_checkpoint(pos)
		await say([
			["", "Hollow Citadel. Sisin ortasında, ama içerisi sessiz ve sıcak."],
			["Moth", "Burada biri ışıkları yakık tutmuş."],
		])
	locked = false

func triggers() -> void:
	if pos.y > MH * TS - 10:
		locked = true
		main.go_map("keep", Vector2(448, 564))
		return
	if not flag("lyra_met") and pos.y < 41 * TS:
		_lyra_scene()
		return
	if result("aldric") != "" and pos.y < 7 * TS:
		_final_choice()
		return
	for id in figures:
		var fig: Sprite2D = figures[id]
		if pos.distance_to(fig.position) < (52.0 if id == "aldric" else 40.0):
			figures.erase(id)
			_fight(id, fig)
			return

func _lyra_scene() -> void:
	locked = true
	facing = 1
	main.music("ending")
	var lines: Array = []
	if main.kills() >= 3:
		lines = [["Lyra", "Dur. Fenerin gözümü alıyor. Sen kimsin?"], ["Wren", "Anne... benim. Wren."],
			["Lyra", "Benim kızım kimseyi yakmazdı. ...Geç. Krala git."]]
	else:
		lines = [["Lyra", "Wren. Ne kadar büyümüşsün."], ["Wren", "Neden dönmedin?"],
			["Lyra", "Ben gidersem onlar dağılır. İsimlerini unutur, birbirini parçalar."],
			["Lyra", "Yıllardır onları burada bir arada tutuyorum. Sen yaklaştıkça fener onları çekti."]]
		if int(flag("q_ede", 0)) >= 2:
			lines.append(["Lyra", "İsim defterini okumuşlar sana. Güzel. İsimler her şeydir."])
		lines.append(["Lyra", "Kral tahtında. Onu dinle. Sonra... ne yapacağına sen karar ver."])
		lines.append(["Lyra", "Al. Uzun yoldan geldin, aç olmalısın."])
	lines.append(["Moth", "Konuşmak istersen geri dönebilirsin. Sığınakta tanıdık yüzler var."])
	await say(lines)
	set_flag("lyra_met")
	main.give("soup", 2)
	main.give("tea", 2)
	main.state.hp = 20
	open_barrier("seal1")
	main.music(music_name)
	autosave()
	locked = false

func _fight(id: String, fig: Sprite2D) -> void:
	var lines := {
		"herald": [["", "Fermanlarla dolu koridorda biri boru çalıyor."], ["Moth", "Kralın tellalı. Sesi hiç kısılmadı."]],
		"headsman": [["", "Sütunların arasında başlıklı bir dev bekliyor."], ["Moth", "Bakışlarını kaçırıyor. Dinle onu."]],
		"aldric": [["Aldric", "Fener taşıyıcısı. Otur demeyeceğim; taht bir kişilik."],
			["Aldric", "Gerçeği istiyorsun: Hollow'u durdurmanın tek yolu feneri bir canla beslemek."],
			["Aldric", "Yüz yıldır her yıl bir can. Karşılığında on bin kişi uyudu."],
			["Wren", "Onlar da insandı."]],
	}
	if id == "aldric" and main.kills() <= 1:
		lines.aldric.append(["Calder", "Yeminimi geri aldım, majeste. Fenerci yalnız değil."])
	var res: String = await encounter(id, id, fig.position, lines[id], fig)
	main.state.hp = 20
	if id == "aldric":
		await say([["Aldric", "Öyleyse yükü sen taşı. Fener artık senin elinde." if res == "spared" else "...Şimdi karar senin. Benden daha iyisini yap."]])
		await _final_choice()
		return
	open_barrier("seal2" if id == "herald" else "seal3")
	main.sfx("strike")
	await say([["Moth", "Huzur buldu." if res == "spared" else "...Fener yine doydu."], ["", "Kuzeydeki parmaklıklar kalktı."]])
	autosave()
	main.touch.mode("world")
	locked = false

func _final_choice() -> void:
	locked = true
	facing = 1
	autosave()
	var opts: Array = ["Lantern'i yak", "Lantern'i söndür"]
	if main.kills() == 0:
		opts.append("İsimlerini çağır")
	var i: int = await main.dialog.choose("Fener elinde titriyor. Ne yapacaksın?", opts, "Wren")
	var sure: int = await main.dialog.choose("Bu kararın dönüşü yok. Emin misin?", ["Evet", "Biraz düşüneyim"], "Moth")
	if sure != 0:
		pos.y = 8.5 * TS
		main.touch.mode("world")
		locked = false
		return
	match i:
		0: await _ending_burn()
		1: await _ending_dark()
		2: await _ending_names()

func _ending_burn() -> void:
	main.music("ending")
	var lines: Array = [
		["", "Wren feneri göğsüne bastırdı. Alev göğe fırladı."],
		["", "Sis bir anda tutuştu. Binlerce ses aynı anda sustu."],
		["Lyra", "Wren, hayır... Onların yanında kalmalıyım."],
		["", "Eldmere kurtuldu. Sabah güneşi boş sığınağa vurdu."],
		["Moth", "Parlak. Çok parlak. ...Ben de böyle parlamıştım."],
	]
	if main.kills() >= 3:
		lines.append(["", "Lyra son anda bile kızını tanımadı."])
	lines.append(["", "Lowmarsh'ta artık herkes güvende. Fenerci ise hiç uyuyamıyor."])
	await _finish_game(lines, "SON 1/3: Yanan Fener")

func _ending_dark() -> void:
	main.music("ending")
	await _finish_game([
		["", "Wren feneri üfledi. Alev küçüldü, küçüldü ve söndü."],
		["", "Sis kaleden taştı. Ama içindekiler artık kimseye yakıt değil."],
		["Lyra", "Onlar özgür. Ben de yanlarındayım."],
		["Wren", "Ben de."],
		["", "Sis her yıl biraz daha ilerliyor. Ama içinden artık şarkılar geliyor."],
		["Moth", "Karanlık. ...İlk defa dinlenebiliyorum."],
	], "SON 2/3: Sönen Fener")

func _ending_names() -> void:
	await say([
		["Wren", "Onları yakmayacağım. Bırakıp gitmeyeceğim de."],
		["Moth", "O zaman isimlerini geri vereceğiz. Hepsinin."],
		["Lyra", "Bunu kimse başaramadı. Ben bile."],
		["", "Sis tahtın önünde toplanıp ayağa kalktı."],
	])
	main.save_checkpoint(pos)
	await main.start_battle("hollow")
	locked = true
	main.music("ending")
	await _finish_game([
		["", "Aren. Elsie. Rowan. Bolli. Bram. Wystan. Mothe."],
		["", "Her isim söylendiğinde bir Hollowed insan olarak uyandı."],
		["Calder", "Bram..." ],
		["", "Ağabeyi ona sarıldı. Calder kılıcını çamura bıraktı."],
		["Lyra", "Eve gidelim, Wren."],
		["Moth", "Benim evim burasıydı: senin omzun. Ama artık uyuyabilirim."],
		["", "Küçük güve ışığa karışmadan önce bir kere daha omzuna kondu."],
		["", "Lowmarsh'ta o akşam bütün lambalar yandı. Kimse fener yakmadı."],
	], "SON 3/3: İsimler")

func _finish_game(lines: Array, title: String) -> void:
	await say(lines)
	var black := ColorRect.new(); black.color = Color(0.03, 0.02, 0.06, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.5); await tw.finished
	objective.visible = false
	var r: Array = main.state.results.values()
	await say([
		["", title],
		["", "Bağışlanan: %d   Öldürülen: %d   Düşme: %d" % [r.count("spared"), r.count("killed"), main.deaths]],
		["", "Yan görev: %d/6" % quests_done()],
		["", "HOLLOW LANTERN. Oynadığın için teşekkürler!"],
		["", "Devam Et ile son seçime dönüp başka bir son görebilirsin."],
	])
	main.show_title()

func interact(id: String) -> void:
	if id.begins_with("spirit_"):
		await say([["", SPIRITS[id.substr(7)]]])
	elif id == "lyra":
		if main.kills() >= 3:
			await say([["Lyra", "Git artık."]])
		else:
			await say([["Lyra", "Fener taşı sıcak. Gitmeden dokun." if result("aldric") == "" else "Ne seçersen seç, seni seviyorum."]])
	elif id == "throne":
		await say([["", "Yüz yıllık taht. Minderi hiç ezilmemiş."]])
