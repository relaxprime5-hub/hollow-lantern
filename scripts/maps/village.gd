extends "res://scripts/world.gd"
## Lowmarsh köyü.

var egate: Sprite2D

func build() -> void:
	MW = 48; MH = 22
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for y in MH:
		for x in MW:
			var r := rng.randf()
			tiles[Vector2i(x, y)] = "grass2" if r > 0.95 else "grass1" if r > 0.8 else "grass0"
	for rect in [Rect2i(3, 10, 45, 2), Rect2i(5, 8, 2, 2), Rect2i(14, 7, 2, 3), Rect2i(25, 8, 2, 2), Rect2i(16, 12, 2, 3), Rect2i(20, 4, 2, 6)]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				tiles[Vector2i(x, y)] = "path"
	for y in range(0, 4):
		for x in range(18, 24):
			tiles[Vector2i(x, y)] = "rock"
			cells[Vector2i(x, y)] = true
	for y in range(15, 19):
		for x in range(23, 31):
			if not ((x == 23 or x == 30) and (y == 15 or y == 18)):
				tiles[Vector2i(x, y)] = "water0"
				cells[Vector2i(x, y)] = true
	_objects()

func _objects() -> void:
	_obj("house_red", Vector2(96, 134), 58, 30, "home")
	_obj("forge", Vector2(240, 118), 58, 30, "forge")
	_obj("house_blue", Vector2(416, 134), 58, 30, "house2")
	_obj("house_red", Vector2(150, 262), 58, 30, "house3")
	_obj("anvil", Vector2(284, 130), 14, 8, "anvil")
	_obj("well", Vector2(330, 236), 30, 14, "well")
	_obj("sign", Vector2(504, 156), 12, 6, "sign")
	egate = _obj("egate_open" if flag("done") else "egate", Vector2(336, 68), 48, 14, "egate")
	for p in [Vector2(130, 156), Vector2(296, 156), Vector2(456, 156), Vector2(304, 210), Vector2(548, 156), Vector2(308, 78), Vector2(364, 78)]:
		_obj("lamp", p, 6, 4)
		_glow(p + Vector2(0, -18), 0.8)
	_campfire(Vector2(536, 214))
	var gx := 37 * TS
	for y in range(1, MH - 1):
		if y != 10 and y != 11:
			_obj("fence_v", Vector2(gx + 8, (y + 1) * TS), 10, 16)
	for p in [Vector2(gx + 8, 158), Vector2(gx + 8, 200)]:
		_obj("lamp", p, 6, 4); _glow(p + Vector2(0, -18), 0.8)
	var rng := RandomNumberGenerator.new(); rng.seed = 5
	for x in range(0, MW * TS + 1, 26):
		var a := rng.randi_range(-4, 4)
		var b := rng.randi_range(34, 46)
		if x < 272 or x > 400:
			_obj("tree", Vector2(x + a, b), 16, 10)
		_obj("tree", Vector2(x + rng.randi_range(-4, 4), MH * TS - rng.randi_range(0, 10)), 16, 10)
	for y in range(70, MH * TS - 20, 30):
		if y < 140 or y > 210:
			_obj("tree", Vector2(10, y), 16, 10)
	for i in 46:
		var p := Vector2(rng.randi_range(39 * TS + 12, MW * TS - 6), rng.randi_range(60, MH * TS - 16))
		if p.y < 154 or p.y > 214:
			_obj("tree", p, 16, 10)
	for p in [Vector2(40, 262), Vector2(64, 300), Vector2(232, 72), Vector2(432, 84), Vector2(530, 100), Vector2(560, 280), Vector2(70, 72)]:
		_obj("tree", p, 16, 10)
	for p in [Vector2(62, 134), Vector2(132, 130), Vector2(382, 132), Vector2(450, 136), Vector2(116, 262), Vector2(352, 292), Vector2(380, 300), Vector2(470, 214), Vector2(40, 196), Vector2(230, 318)]:
		_obj("bush", p, 12, 6)
	for p in [Vector2(202, 116), Vector2(214, 118), Vector2(123, 134)]:
		_obj("barrel", p, 10, 8)
	_npc("brenna", Vector2(264, 140), "brenna")
	_npc("tom_npc", Vector2(366, 232), "tom")
	_npc("child", Vector2(196, 190), "pip")
	_npc("marta", Vector2(196, 270), "marta")
	_fog(36 * TS, 0.45); _fog(36 * TS + 40, 0.33)

func goal() -> String:
	if flag("done"):
		return "Demo bitti. Gezebilirsin"
	if not main.state.moth:
		return "Evden çık, yolu takip et"
	if not main.state.sword:
		return "Demirci Brenna ile konuş"
	if result("ringer") == "":
		return "Doğu kapısına git"
	if flag("letter"):
		return "Mektubu Brenna'ya götür"
	return "Doğudaki Mistwood'a git"

func triggers() -> void:
	if not main.state.moth and pos.x > 172:
		_moth_scene()
	elif pos.x > 36 * TS - 2 and pos.x < 37 * TS + 8 and result("ringer") == "":
		if main.state.sword:
			_ringer_scene()
		else:
			_no_sword()
	elif pos.x > MW * TS - 24 and result("ringer") != "":
		locked = true
		main.go_map("forest", Vector2(28, 292))

func prologue() -> void:
	locked = true
	var black := ColorRect.new(); black.color = Color("#07050f")
	black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	await say([
		["", "Yüz yıl önce Eldmere krallığını bir sis yuttu. Adına the Hollow dediler."],
		["", "Sise giren herkes kayboldu. Bazıları geri döndü... ama artık kendileri değildi."],
		["", "Lowmarsh köyü. Gece yarısı. Elindeki fener titreyerek seni uyandırıyor."],
		["Wren", "Fener... Annem gittiğinden beri hiç böyle titrememişti."],
	])
	main.music("village")
	var tw := create_tween(); tw.tween_property(black, "color:a", 0.0, 1.2); await tw.finished
	black.queue_free()
	if main.touch.available:
		await say([["", "Sol tarafta parmağını sürükle: yürü. Sonuna kadar it: koş. A: konuş ve incele."]])
	else:
		await say([["", "Yön tuşları: yürü. Z: konuş. X: koş. ESC: menü."]])
	main.touch.mode("world")
	locked = false

func _moth_scene() -> void:
	locked = true
	facing = 2
	moth.visible = true
	moth.position = pos + Vector2(90, -60)
	await get_tree().create_timer(0.9, false).timeout
	await say([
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
	await say([["Moth", "Dur! Silahsız sise mi? Önce Brenna'ya git."]])
	pos.x -= 14
	locked = false

func _ringer_scene() -> void:
	var res: String = await encounter("ringer", "ringer", pos + Vector2(56, 6), [
		["", "Sisin içinden bir çan sesi geliyor. Dan... Dan..."],
		["Moth", "Bir Hollowed! Sakin ol. Onlar da bir zamanlar insandı."],
		["Moth", "Onu kesebilirsin... ya da dinleyebilirsin. Seçim senin."],
	])
	if res == "spared":
		await say([
			["", "Çan sustu. Sis biraz aralandı."],
			["Moth", "Onu duydun... Yüz yıldır kimse bunu yapmamıştı. Kanatlarım ısındı!"],
		])
	else:
		await say([
			["", "Fenerin alevi bir anda büyüdü. İçinden bir çan sesi geçti."],
			["Moth", "...Fener onu içti, Wren. Gördün mü? Ben... biraz üşüdüm."],
		])
	await say([["Moth", "Yol açıldı. Doğuda Mistwood var. Gitmeden köylülerle konuş, yardım isteyen olabilir."]])
	autosave()
	main.touch.mode("world")
	locked = false

func interact(id: String) -> void:
	var s: Dictionary = main.state
	var r := result("ringer")
	match id:
		"brenna":
			await _brenna()
		"tom":
			await _tom()
		"pip":
			await _pip()
		"marta":
			await _marta()
		"sign":
			await say([["", "DOĞU KAPISI - Mistwood. Güneş batınca geçmek yasaktır."]])
		"well":
			await say([["", "Kuyunun dibinde kendi fenerinin yansıması var. Bir an iki fener gördün."]])
		"anvil":
			await say([["", "Örs hâlâ sıcak."]])
		"home":
			await say([["", "Evin. Annenin atkısı hâlâ kapının arkasında asılı."]])
		"egate":
			await say([["", "Emberpeak kapısı açık. Ötesi bir sonraki bölümde." if flag("done") else "Emberpeak kapısı. Ağır demir parmaklıklar kilitli."]])
		_:
			await say([["", "Kapı kilitli. İçeriden horlama sesi geliyor."]])
	if s.moth and r != "":
		autosave()

func _brenna() -> void:
	var s: Dictionary = main.state
	if not s.moth:
		await say([["Brenna", "Gece gece ne geziyorsun, küçük fenerci?"]])
	elif not s.sword:
		await say([
			["Brenna", "Fener titredi, öyle mi? Lyra gittiği gece de titremişti."],
			["Brenna", "Al şunu. Sade demirdir. Ben Hollowed'lardan silah yapmam."],
			["Brenna", "Bir de ekmek. Aç karnına sise girilmez."],
			["", "Kılıç ve 1 ekmek aldın."],
			["Brenna", "Doğu kapısına dikkat et. Geceleri oradan çan sesi geliyor."],
		])
		s.sword = true
		main.give("bread")
		main.sfx("heal")
	elif flag("letter") and not flag("done"):
		await _finale()
	elif flag("done"):
		await say([["Brenna", "Emberpeak'te eski dostum Ghorin'i bul. Ve kendine dikkat et."]])
	elif result("ringer") == "":
		await say([["Brenna", "Kılıcın keskin. Ama her kapı kılıçla açılmaz."]])
	elif main.kills() == 0:
		await say([["Brenna", "Çan sustu, kılıcında tek çizik yok. İyi iş, kızım. Gerçekten iyi iş."]])
	else:
		await say([["Brenna", "Fenerin çok parlak. Eskiden şövalyelerinki de böyle parlardı. Hoşuma gitmedi."]])

func _tom() -> void:
	var q := int(flag("q_tom", 0))
	var r := result("seeker")
	if q >= 2:
		await say([["Old Tom", "Kurdelesi bende. Yüz yıl sonra bile aynı kırmızı."]])
	elif r != "":
		set_flag("q_tom", 2)
		if r == "spared":
			await say([
				["", "Tom'a kırmızı kurdeleyi verdin."],
				["Wren", "Saklambacı kazandığını söylememi istedi."],
				["Old Tom", "...Ah, Elsie. Hep kazanırdın."],
				["Old Tom", "Al, bunlar onun sevdiği otlardan. İkişer fincan yeter."],
			])
		else:
			await say([
				["", "Tom'a kırmızı kurdeleyi verdin."],
				["Old Tom", "Bunu nerede... Sorma. Cevabını duymak istemiyorum."],
				["Old Tom", "Yine de getirdin. Al şu çayları."],
			])
		main.give("tea", 2)
		main.sfx("heal")
		await say([["", "2 ot çayı aldın."]])
	elif result("ringer") == "":
		await say([["Old Tom", "Ben küçükken bir çancı vardı. Akşam olunca bizi eve o çağırırdı."]])
	else:
		await say([
			["Old Tom", "Çan sustu demek. O akşam kız kardeşim Elsie eve dönmemişti."],
			["Old Tom", "Saklambaç oynuyorduk. Ormanda bir iz görürsen... bana haber ver."],
		])
		set_flag("q_tom", 1)

func _pip() -> void:
	var q := int(flag("q_pip", 0))
	if not main.state.moth:
		await say([["Pip", "Uyuyamıyorum. Sis bu gece çite kadar geldi."]])
	elif q >= 2:
		await say([["Pip", "Düğme burnunu geri diktim. Artık çok yakışıklı."]])
	elif flag("bunny"):
		set_flag("q_pip", 2)
		main.give("cake", 2)
		main.sfx("heal")
		await say([["Pip", "PAMUK! Pamuk'u buldun!"], ["Pip", "Al, annemin ballı keklerinden. İkisi de senin."], ["", "2 ballı kek aldın."]])
	elif q == 0:
		set_flag("q_pip", 1)
		await say([["Pip", "Güven parlıyor! Ona isim verdin mi?"], ["Moth", "Benim zaten bir ismim var, ufaklık."], ["Pip", "Rüzgâr bez tavşanımı ormana uçurdu. Pamuk orada üşür..."]])
	else:
		await say([["Pip", "Pamuk beyaz. Boynunda kırmızı ipi var."]])

func _marta() -> void:
	var q := int(flag("q_marta", 0))
	var n := int(flag("mush1")) + int(flag("mush2")) + int(flag("mush3"))
	if q >= 2:
		await say([["Marta", "Çorbanın kokusunu duyan sise bile dönüp gelir."]])
	elif n >= 3:
		set_flag("q_marta", 2)
		main.give("soup", 2)
		main.sfx("heal")
		await say([["Marta", "Üç ışıklı mantar! Dur, hemen kaynatayım."], ["", "2 mantar çorbası aldın."]])
	elif q == 0:
		set_flag("q_marta", 1)
		await say([["Marta", "Lyra'nın kızı... Ne kadar zayıflamışsın."], ["Marta", "Mistwood'da mavi mavi parlayan mantarlar olur. Üç tane getirirsen sana çorba yaparım."]])
	else:
		await say([["Marta", "Elinde %d mantar var. Üç olsun." % n]])

func _finale() -> void:
	main.touch.mode("none")
	await say([
		["", "Brenna'ya Calder'ın mektubunu verdin."],
		["Brenna", "\"Fener, canavarların canıyla yanar. Bunu bilerek avlanıyorum.\""],
		["Brenna", "...Demek biliyormuş. Order yüz yıldır kendi halkını yakıyor."],
		["Brenna", "Emberpeak'teki Ghorin bunu kanıtlayabilir. Kapının anahtarı bende. Gel."],
	])
	var black_time := 1.2
	var cam := create_tween()
	camera.top_level = true
	set_process(false)
	cam.tween_property(camera, "position", Vector2(336, 90), black_time)
	await cam.finished
	main.sfx("spare")
	egate.texture = tex("egate_open")
	_glow(Vector2(336, 40), 1.6)
	main.music("ending")
	await get_tree().create_timer(1.0, false).timeout
	await say([
		["", "Demir parmaklıklar gıcırdayarak kalktı. Ardından sıcak bir ışık sızıyor."],
		["Lyra", "Wren...? Sen misin?"],
		["Wren", "ANNE!"],
		["Lyra", "Gelme. Henüz değil. Fener seninle geldikçe... onlar yanar."],
		["Moth", "O ses... Wren, ben o sesi tanıyorum."],
	])
	set_flag("done")
	autosave()
	var black := ColorRect.new(); black.color = Color(0.03, 0.02, 0.06, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.5); await tw.finished
	objective.visible = false
	var res: Array = main.state.results.values()
	await say([
		["", "DEMONUN SONU. Devamı yakında: Bölüm 2, Emberpeak."],
		["", "Bağışlanan Hollowed: %d   Öldürülen: %d" % [res.count("spared"), res.count("killed")]],
		["", "Yan görev: %d/3   Gizli patika: %s" % [quests_done(), "bulundu" if flag("secret") else "bulunamadı"]],
		["", "Oynadığın için teşekkürler!"],
	])
	main.show_title()
