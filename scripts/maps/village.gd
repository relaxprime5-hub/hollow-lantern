extends "res://scripts/world.gd"
## Lowmarsh köyü.

var egate: Sprite2D
const GATE_SOLID := Rect2(312, 54, 48, 14)

func build() -> void:
	MW = 48; MH = 22
	var rng := RandomNumberGenerator.new(); rng.seed = 11
	for y in MH:
		for x in MW:
			var r := rng.randf()
			tiles[Vector2i(x, y)] = "grass2" if r > 0.95 else "grass1" if r > 0.8 else "grass0"
	for rect in [Rect2i(0, 10, 48, 2), Rect2i(5, 8, 2, 2), Rect2i(14, 7, 2, 3), Rect2i(25, 8, 2, 2), Rect2i(16, 12, 2, 3), Rect2i(20, 4, 2, 6)]:
		for y in range(rect.position.y, rect.end.y):
			for x in range(rect.position.x, rect.end.x):
				tiles[Vector2i(x, y)] = "path"
	for y in range(12, MH):
		for x in range(41, 43):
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
	if flag("done"):
		egate = _sprite("egate_open", Vector2(336, 68))
	else:
		egate = _obj("egate", Vector2(336, 68), 48, 14, "egate")
	for p in [Vector2(130, 156), Vector2(296, 156), Vector2(456, 156), Vector2(304, 210), Vector2(548, 156), Vector2(308, 78), Vector2(364, 78)]:
		_obj("lamp", p, 6, 4)
		_glow(p + Vector2(0, -18), 0.8)
	_savepoint(Vector2(536, 214))
	_savepoint(Vector2(140, 192))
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
		var bx := x + rng.randi_range(-4, 4)
		var by := MH * TS - rng.randi_range(0, 10)
		if bx < 645 or bx > 695:
			_obj("tree", Vector2(bx, by), 16, 10)
	for y in range(70, MH * TS - 20, 30):
		if y < 140 or y > 210:
			_obj("tree", Vector2(10, y), 16, 10)
	for i in 46:
		var p := Vector2(rng.randi_range(39 * TS + 12, MW * TS - 6), rng.randi_range(60, MH * TS - 16))
		if (p.y < 154 or p.y > 214) and not (p.x > 642 and p.x < 702 and p.y > 180):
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
	if result("ghorin") == "spared":
		_npc("dwarf1", Vector2(382, 196), "dwarf")
		_npc("dwarf2", Vector2(406, 198), "dwarf")
	_fog(36 * TS, 0.45); _fog(36 * TS + 40, 0.33)

func goal() -> String:
	if flag("ch3done"):
		return "Bölüm 3 bitti. Gezebilirsin"
	if flag("ch2done"):
		return "Güneydoğu yolundan Ash Keep'e git"
	if flag("done"):
		if result("ghorin") != "" and result("marrow") != "":
			return "Brenna ile konuş"
		if result("ghorin") != "":
			return "Batıdaki Drownmire'a git"
		if result("marrow") != "":
			return "Kuzeydeki Emberpeak'e git"
		return "Kuzey: Emberpeak  Batı: Drownmire"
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
	if flag("ch2done") and not flag("ch3"):
		_ch3_intro()
	elif pos.y > MH * TS - 14 and pos.x > 645 and pos.x < 695:
		if flag("ch3"):
			locked = true
			main.go_map("keep", Vector2(352, 56))
		else:
			_south_blocked()
	elif flag("done") and not flag("ch2"):
		_ch2_intro()
	elif pos.x < 14:
		if flag("done"):
			locked = true
			main.go_map("swamp", Vector2(876, 260))
		else:
			_west_blocked()
	elif flag("done") and pos.y < 80 and absf(pos.x - 336) < 22:
		locked = true
		main.go_map("mine", Vector2(120, 470))
	elif not main.state.moth and pos.x > 172:
		_moth_scene()
	elif pos.x > 36 * TS - 2 and pos.x < 37 * TS + 8 and result("ringer") == "":
		if main.state.sword:
			_ringer_scene()
		else:
			_no_sword()
	elif pos.x > MW * TS - 24 and result("ringer") != "":
		locked = true
		main.go_map("forest", Vector2(28, 292))

func _west_blocked() -> void:
	locked = true
	pos.x += 12
	await say([["Moth", "Batıda Drownmire var. Bataklık. Daha değil, Wren."]])
	locked = false

func _ch2_intro() -> void:
	locked = true
	set_flag("ch2")
	await say([
		["", "BÖLÜM 2: İKİ YOL"],
		["Brenna", "Kuzeyde Emberpeak madenleri. Ghorin her şeyi biliyor olmalı."],
		["Brenna", "Batıda Drownmire. Cadı Marrow, anneni son gören kişi."],
		["Moth", "Hangisine önce gideceğin sana kalmış. Fener taşlarına dokunmayı unutma."],
	])
	autosave()
	main.touch.mode("world")
	locked = false

func _south_blocked() -> void:
	locked = true
	pos.y -= 12
	await say([["Moth", "O yol eski kaleye gider. Oraya... henüz hazır değilim."]])
	locked = false

func _ch3_intro() -> void:
	locked = true
	set_flag("ch3")
	objective.visible = true
	var lines: Array = [["", "BÖLÜM 3: GERÇEK"]]
	if main.kills() == 0:
		lines.append(["Brenna", "Güve konuştu demek. Tek can almadan buraya geldin. Lyra bunu görmeli."])
	elif main.kills() == 1:
		lines.append(["Brenna", "Fenerinde bir leke var ama hâlâ sensin. Dikkat et."])
	else:
		lines.append(["Brenna", "Fenerine bakamıyorum, Wren. Kaç kişiyi yaktın?"])
	lines.append_array([
		["Moth", "Anılarım parça parça. Order'ın eski kalesinde, Ash Keep'te duruyorlar."],
		["Moth", "Güneydoğudaki yoldan git. Calder da oraya gidecektir."],
	])
	await say(lines)
	autosave()
	main.touch.mode("world")
	locked = false

func on_enter() -> void:
	locked = true
	var g := result("ghorin")
	var m := result("marrow")
	if flag("done") and not flag("ch2done") and g != "" and m != "":
		await _moth_truth()
		return
	if flag("done") and not flag("calder2") and (g != "" or m != ""):
		await _calder_returns(g != "")
	locked = false

func _calder_returns(mine_first: bool) -> void:
	var knight := _actor("calder_npc", pos + Vector2(0, 40))
	knight.frame_coords = Vector2i(0, 1)
	main.music("")
	facing = 0
	var lines: Array = [["Calder", "Emberpeak'teki levhayı okudun demek. Onu kıracaktım." if mine_first else "Cadının testinden geçmişsin. Kimse ondan sağ dönmez sanırdım."]]
	if main.kills() == 0:
		lines.append(["Calder", "Ve hâlâ tek bir can almadın. Nasıl? NASIL?"])
	else:
		lines.append(["Calder", "Fenerin parlıyor. Sen de avlanıyorsun. Aramızda fark kalmadı."])
	lines.append(["Calder", "Yine de o fener Order'ın."])
	await say(lines)
	await main.start_battle("calder2")
	locked = true
	set_flag("calder2")
	await say([
		["", "Calder diz çöktü. Fenerinin camı çatlamıştı."],
		["Calder", "Ağabeyim sise girdiğinde... onu tanımadım. Kılıcımı çektim."],
		["Calder", "Canavar olmalıydı. Değilse ben neyim?"],
	])
	var tw := create_tween(); tw.tween_property(knight, "modulate:a", 0.0, 1.0); await tw.finished
	knight.queue_free()
	await say([["Moth", "Diğer yol hâlâ bekliyor, Wren."]])
	main.music(music_name)
	autosave()
	main.touch.mode("world")

func _moth_truth() -> void:
	main.music("ending")
	await say([
		["", "Ghorin'in levhası ve Lyra'nın kolyesi yan yana: fener ikisinde de oyulu."],
		["Moth", "Wren. Dur. Söylemem gereken bir şey var."],
		["Moth", "Kolyeyi görünce hatırladım. Ben sadece bir güve değilim."],
		["Moth", "Senden önceki fener taşıyıcısıydım. Adım Mothe'ydi."],
		["Moth", "Feneri hep yaktım. Dinlemedim. Sonunda içine ben de yandım."],
		["Wren", "Düştüğümde duyduğum ses..."],
		["Moth", "Sanırım o bendim. Kalkmanı istiyordum. Benim kalkamadığım yerden."],
		["", "Kuzeydeki kalede, Hollow Citadel'de bir ışık yandı."],
		["Lyra", "Artık biliyorsun. O zaman gel, Wren. Acele et."],
	])
	set_flag("ch2done")
	autosave()
	var black := ColorRect.new(); black.color = Color(0.03, 0.02, 0.06, 0)
	black.set_anchors_preset(Control.PRESET_FULL_RECT); hud.add_child(black)
	var tw := create_tween(); tw.tween_property(black, "color:a", 1.0, 1.5); await tw.finished
	objective.visible = false
	var res: Array = main.state.results.values()
	await say([
		["", "BÖLÜM 2 BİTTİ. Devamı yakında: Bölüm 3, Gerçek."],
		["", "Bağışlanan: %d   Öldürülen: %d   Düşme: %d" % [res.count("spared"), res.count("killed"), main.deaths]],
		["", "Yan görev: %d/5" % quests_done()],
	])
	black.queue_free()
	main.music(music_name)
	await _ch3_intro()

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
	await say([["Moth", "Yol açıldı. Doğuda Mistwood var. Gitmeden köylülerle konuş, yardım isteyen olabilir."], ["Moth", "Parlayan fener taşlarına dokun. Düşersen oradan başlarsın."]])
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
			await say([["", "Emberpeak kapısı. Ağır demir parmaklıklar kilitli."]])
		"dwarf":
			await say([["", "\"Yüz yıl karanlıkta kazdık. Ustabaşı kapıyı kapatmasa hiçbirimiz çıkamazdı.\""]])
		_:
			await say([["", "Kapı kilitli. İçeriden horlama sesi geliyor."]])
	if s.moth and r != "":
		autosave()

func _brenna() -> void:
	var s: Dictionary = main.state
	if flag("ch3"):
		await say([["Brenna", "Ne olursa olsun evin yolu açık, kızım." if main.kills() <= 1 else "Ghorin hayatta olsaydı... Boş ver. Git işini bitir."]])
	elif not s.moth:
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
		await say([["Brenna", "Kuzeyde Emberpeak, batıda Drownmire. İkisi de seni bekliyor."]])
	elif result("ringer") == "":
		await say([["Brenna", "Kılıcın keskin. Ama her kapı kılıçla açılmaz."]])
	elif main.kills() == 0:
		await say([["Brenna", "Çan sustu, kılıcında tek çizik yok. İyi iş, kızım. Gerçekten iyi iş."]])
	else:
		await say([["Brenna", "Fenerin çok parlak. Eskiden şövalyelerinki de böyle parlardı. Hoşuma gitmedi."]])

func _tom() -> void:
	var q := int(flag("q_tom", 0))
	var r := result("seeker")
	if flag("ch3") and q >= 2:
		await say([["Old Tom", "Sisten dönen olursa isimlerini sor. Belki tanırım." if main.kills() <= 1 else "Fenerin çok parlak. Elsie'yi de mi..."]])
		return
	if q == 0 and result("ringer") != "":
		if busy_with() != "":
			await say([["Old Tom", "Elin dolu görünüyor. Önce %s'e verdiğin sözü tut, sonra gel." % busy_with()]])
			return
		set_flag("q_tom", 1)
		q = 1
		await say([
			["Old Tom", "Çan sustu demek. O akşam kız kardeşim Elsie eve dönmemişti."],
			["Old Tom", "Saklambaç oynuyorduk. Ormanda bir iz görürsen... bana haber ver."],
		])
		if r == "":
			return
		await say([["Wren", "Bir şey gördüm bile."]])
	if q >= 2:
		await say([["Old Tom", "Kurdelesi bende. Yüz yıl sonra bile aynı kırmızı."]])
	elif q == 1 and r != "":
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
	elif q == 1:
		await say([["Old Tom", "Ormanda Elsie'den bir iz var mı?"]])
	else:
		await say([["Old Tom", "Ben küçükken bir çancı vardı. Akşam olunca bizi eve o çağırırdı."]])

func _pip() -> void:
	var q := int(flag("q_pip", 0))
	if not main.state.moth:
		await say([["Pip", "Uyuyamıyorum. Sis bu gece çite kadar geldi."]])
	elif flag("ch3") and q >= 2:
		await say([["Pip", "Moth'un kanadı mı yandı? Ona Pamuk'un atkısını ver!" if main.kills() <= 1 else "Annem artık sana yaklaşma diyor..."]])
	elif q >= 2:
		await say([["Pip", "Düğme burnunu geri diktim. Artık çok yakışıklı."]])
	elif q == 0 and busy_with() != "":
		await say([["Pip", "Sen %s için bir iş yapıyorsun. Bitince bana da uğra, olur mu?" % busy_with()]])
	elif q == 0:
		set_flag("q_pip", 1)
		await say([["Pip", "Güven parlıyor! Ona isim verdin mi?"], ["Moth", "Benim zaten bir ismim var, ufaklık."], ["Pip", "Rüzgâr bez tavşanımı ormana uçurdu. Pamuk orada üşür..."]])
		if flag("bunny"):
			await say([["Wren", "Bu mu?"]])
			await _pip()
	elif flag("bunny"):
		set_flag("q_pip", 2)
		main.give("cake", 2)
		main.sfx("heal")
		await say([["Pip", "PAMUK! Pamuk'u buldun!"], ["Pip", "Al, annemin ballı keklerinden. İkisi de senin."], ["", "2 ballı kek aldın."]])
	else:
		await say([["Pip", "Pamuk beyaz. Boynunda kırmızı ipi var."]])

func _marta() -> void:
	var q := int(flag("q_marta", 0))
	var n := int(flag("mush1")) + int(flag("mush2")) + int(flag("mush3"))
	if flag("ch3") and q >= 2:
		await say([["Marta", "Dönünce sıcak çorba hazır. Söz." if main.kills() <= 1 else "Kapımı gece açmıyorum artık. Kusura bakma."]])
	elif q >= 2:
		await say([["Marta", "Çorbanın kokusunu duyan sise bile dönüp gelir."]])
	elif q == 0 and busy_with() != "":
		await say([["Marta", "%s'e söz vermişsin, yüzünden belli. Önce onu bitir, sonra konuşalım." % busy_with()]])
	elif q == 0:
		set_flag("q_marta", 1)
		await say([["Marta", "Lyra'nın kızı... Ne kadar zayıflamışsın."], ["Marta", "Mistwood'da mavi mavi parlayan mantarlar olur. Üç tane getirirsen sana çorba yaparım."]])
		if n >= 3:
			await say([["Wren", "Zaten topladım."]])
			await _marta()
	elif n >= 3:
		set_flag("q_marta", 2)
		main.give("soup", 2)
		main.sfx("heal")
		await say([["Marta", "Üç ışıklı mantar! Dur, hemen kaynatayım."], ["", "2 mantar çorbası aldın."]])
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
	_unsolid(GATE_SOLID)
	for th in things.duplicate():
		if th.id == "egate":
			things.erase(th)
	var res: Array = main.state.results.values()
	await say([
		["", "BÖLÜM 1 BİTTİ."],
		["", "Bağışlanan: %d   Öldürülen: %d" % [res.count("spared"), res.count("killed")]],
		["", "Gizli patika: %s" % ("bulundu" if flag("secret") else "bulunamadı")],
	])
	camera.top_level = false
	set_process(true)
	main.music(music_name)
	await _ch2_intro()
