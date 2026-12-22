extends Node
## Otomatik oynanış testi: demoyu gerçek girdilerle, yol bularak baştan sona oynar.

const Data := preload("res://scripts/data.gd")
var main: Node
var out := OS.get_environment("SHOTS")
var route := "spare"
var fails := 0
var shots := {}
var die_next := false

func _ready() -> void:
	main = get_parent()
	process_mode = Node.PROCESS_MODE_ALWAYS
	if "--kill" in OS.get_cmdline_user_args():
		route = "kill"
	Engine.time_scale = 2.0
	_run()

func shot(n: String) -> void:
	if shots.has(n) or out == "":
		return
	shots[n] = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, route, n])

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func frames(n := 2) -> void:
	for i in n:
		await get_tree().process_frame

func press(a: String) -> void:
	await get_tree().process_frame
	Input.action_press(a); await frames(2); Input.action_release(a); await frames(2)

func check(cond: bool, label: String) -> void:
	print(("OK   " if cond else "FAIL ") + label)
	if not cond:
		fails += 1

func talk(shot_name := "") -> void:
	var guard := 0
	while main.dialog.active and guard < 80:
		if shot_name != "":
			await wait(2.0); await shot(shot_name); shot_name = ""
		if main.dialog.speaker == "Aldric":
			await wait(1.0); await shot("citadel")
		elif main.dialog.speaker == "Calder" and main.world != null and main.world.get("cdoor") != null:
			await wait(1.0); await shot("calder_final")
		await press("ok"); await wait(0.1); guard += 1

func fight() -> void:
	var b: Node = main.battle
	var id: String = b.id
	var turns := 0
	var guard := 0
	while is_instance_valid(b) and main.battle == b and guard < 16000:
		guard += 1
		match b.phase:
			"menu":
				await shot("battle_" + id)
				main.state.hp = 20
				turns += 1
				if b.e.has("survive") or die_next:
					await _menu(0)
				elif route == "kill":
					await _menu(0)
					while b.phase != "aim":
						await frames(1)
					while b.aim_x < 154:
						await frames(1)
					await press("ok")
				elif b.freed:
					await _menu(3)
				else:
					var e: Dictionary = Data.ENEMIES[id]
					await _menu(1)
					while b.phase != "list":
						await frames(1)
					if id == "hunter" and main.state.flags.get("whistle", false) and b.echo >= 2:
						await _list(b.list.find("Tahta düdüğü çal"))
					elif b.echo < e.listen.size():
						await _list(0)
					else:
						await _list(1)
						await frames(4)
						while b.phase != "list":
							await frames(1)
						await shot("answers_" + id)
						await _list(e.right)
			"text":
				await press("ok")
			"dodge":
				if die_next:
					await wait(0.4)
					if b.phase == "dodge":
						main.state.hp = 1; b.inv = 0.0; b._hurt()
				elif b.dodge_t < b.e.time - 2.2:
					await shot("dodge_%s_%s" % [id, b.pattern])
		await wait(0.05)

func die_screen() -> void:
	die_next = false
	var guard := 0
	while main.gameover != null and guard < 200:
		guard += 1
		if main.gameover.msg != "" and main.gameover.shown >= main.gameover.msg.length():
			await shot("gameover")
		await press("ok")
		await wait(0.25)
	await wait(1.0)

func _menu(i: int) -> void:
	var b: Node = main.battle
	while b.sel != i:
		await press("right")
	await press("ok")

func _list(i: int) -> void:
	var b: Node = main.battle
	while b.sel != i:
		await press("down")
	await press("ok")

func _release() -> void:
	for a in ["left", "right", "up", "down"]:
		Input.action_release(a)

func _path(w: Node, to: Vector2) -> PackedVector2Array:
	var g := AStarGrid2D.new()
	g.region = Rect2i(0, 0, w.MW * 2, w.MH * 2)
	g.cell_size = Vector2(8, 8)
	g.offset = Vector2(4, 4)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	g.update()
	for y in w.MH * 2:
		for x in w.MW * 2:
			if w.blocked(Vector2(x * 8 + 4, y * 8 + 4)):
				g.set_point_solid(Vector2i(x, y))
	var a := Vector2i(w.pos / 8.0)
	var b := Vector2i(to / 8.0)
	g.set_point_solid(a, false)
	var p := g.get_point_path(a, b, true)
	return p

## Hedefe yürür; yolda çıkan konuşma ve savaşları halleder. Harita değişirse durur.
func go(to: Vector2) -> bool:
	var w: Node = main.world
	var path := PackedVector2Array()
	var guard := 0
	var stuck := 0
	var last := Vector2.ZERO
	while guard < 6000:
		guard += 1
		if main.gameover != null:
			_release(); await die_screen(); path.clear(); continue
		if main.battle != null:
			_release(); await fight(); path.clear(); continue
		if main.dialog.active:
			_release(); await talk(); path.clear(); continue
		if not is_instance_valid(w) or main.world != w:
			_release(); await wait(2.0); await talk(); return true
		if w.locked:
			_release(); await wait(0.2); path.clear(); continue
		if w.pos.distance_to(to) < 6:
			break
		if path.is_empty():
			path = _path(w, to)
			if path.is_empty():
				break
		while path.size() > 1 and w.pos.distance_to(path[0]) < 2.5:
			path.remove_at(0)
		var d: Vector2 = path[0] - w.pos
		if path.size() == 1 and d.length() < 2.5:
			break
		_release()
		if absf(d.x) > 1.5:
			Input.action_press("right" if d.x > 0 else "left")
		elif absf(d.y) > 1.5:
			Input.action_press("down" if d.y > 0 else "up")
		else:
			path.remove_at(0)
		await frames(1)
		if not is_instance_valid(w):
			continue
		stuck = stuck + 1 if w.pos.distance_to(last) < 0.05 else 0
		last = w.pos
		if stuck > 40:
			stuck = 0; path.clear()
			w.pos += Vector2(randf_range(-1, 1), randf_range(-1, 1))
	_release()
	await frames(2)
	return is_instance_valid(w) and main.world == w and w.pos.distance_to(to) < 14

func use(id: String, shot_name := "") -> void:
	var th := {}
	for x in main.world.things:
		if x.id == id and (th.is_empty() or x.pos.distance_to(main.world.pos) < th.pos.distance_to(main.world.pos)):
			th = x
	if th.is_empty():
		check(false, "nesne yok: " + id)
		return
	var spot: Vector2 = th.pos + Vector2(0, th.size.y / 2 + 9)
	var reached: bool = await go(spot)
	if not reached:
		check(false, "ulaşılamadı: " + id)
		return
	await press("up")
	await press("ok")
	await wait(0.3)
	await talk(shot_name)
	await wait(0.3)
	await talk()

func settle() -> void:
	var guard := 0
	while guard < 200:
		guard += 1
		if main.gameover != null:
			await die_screen()
		elif main.battle != null:
			await fight()
		elif main.dialog.active:
			await talk()
		elif main.world != null and main.world.locked:
			await wait(0.3)
		else:
			await wait(0.6)
			if main.battle == null and not main.dialog.active and (main.world == null or not main.world.locked):
				return

func flag(n: String, d: Variant = false) -> Variant:
	return main.state.flags.get(n, d)

func _run() -> void:
	DirAccess.remove_absolute(main.SAVE)
	await wait(1.6)
	await shot("title")
	await press("ok")
	await wait(2.5)
	await settle()
	check(main.world != null, "prolog bitti")
	await shot("village")
	await go(Vector2(200, 172)); await settle()
	check(main.state.moth, "Moth katıldı")
	await use("brenna", "brenna")
	check(main.state.sword, "kılıç alındı")
	await use("marta")
	await use("pip")
	check(flag("q_marta", 0) == 1 and flag("q_pip", 0) == 0, "aynı anda tek görev")
	await press("pause"); await wait(0.3); await shot("pause"); check(main.pause.visible, "duraklatma açıldı"); await press("pause")
	check(not main.pause.visible, "duraklatma kapandı")
	await use("save")
	await go(Vector2(590, 172)); await settle()
	check(main.state.results.has("ringer"), "Bell Ringer bitti")
	await use("tom")
	check(flag("q_tom", 0) == 0, "Tom sırasını bekliyor")
	await go(Vector2(764, 176)); await settle()
	check(main.state.map == "forest", "ormana geçildi")
	await shot("forest_entry")
	await use("sign")
	# ana menüye dönüp devam et
	await press("pause")
	main.pause._pick(2); await wait(1.2)
	check(main.world == null, "ana menüye dönüldü")
	await shot("title_continue")
	await press("ok"); await wait(2.0); await settle()
	check(main.world != null and main.state.map == "forest" and main.state.sword, "kayıttan devam")
	await use("mush1")
	await use("save")
	die_next = true
	await go(Vector2(352, 120)); await settle()
	check(main.deaths == 1 and main.gameover == null, "ölüm ekranı ve kayda dönüş")
	check(main.state.map == "forest" and main.state.hp == 20 and not main.state.results.has("seamstress") and flag("mush1"), "kayıt noktasından devam")
	await go(Vector2(352, 120)); await settle()
	check(main.state.results.has("seamstress"), "Seamstress bitti")
	await shot("forest_north")
	await use("bunny")
	await use("mush2")
	await go(Vector2(384, 490)); await settle()
	check(main.state.results.has("seeker"), "Seeker bitti")
	await use("mush3")
	await settle()
	check(flag("calder"), "Calder karşılaşması")
	await shot("forest_cross")
	await use("chest")
	check(flag("whistle") and flag("secret"), "gizli patika ve düdük")
	await use("grave", "grave")
	await use("save")
	await go(Vector2(840, 292)); await settle()
	check(main.state.results.has("hunter"), "Old Hunter bitti")
	await wait(2.0); await settle()
	check(flag("letter") and main.state.map == "village", "mektupla köye dönüldü")
	await use("marta")
	check(flag("q_marta", 0) == 2, "Marta teslim")
	await use("tom")
	check(flag("q_tom", 0) == 2, "Tom: al ve teslim et")
	await use("pip")
	check(main.world.quests_done() == 3, "3 yan görev tamam " + str(main.state.flags))
	await shot("village_back")
	var expect := "spared" if route == "spare" else "killed"
	var res: Array = [main.state.results.ringer, main.state.results.seamstress, main.state.results.seeker, main.state.results.hunter]
	check(res.count(expect) == 4, "sonuçlar: " + str(res))
	# final
	var spot := Vector2(264, 154)
	await go(spot); await press("up"); await press("ok"); await wait(0.5)
	await wait(0.5)
	var guard := 0
	while (main.dialog.active or main.world.locked) and guard < 150:
		guard += 1
		if main.dialog.active:
			if main.dialog.speaker == "Lyra":
				await wait(1.0); await shot("lyra")
			await press("ok")
		await wait(0.3)
	check(flag("done") and flag("ch2"), "bölüm 2 başladı")
	await shot("ch2_village")
	await chapter2()
	print("SONUC: %d hata" % fails)
	get_tree().quit(1 if fails else 0)

func chapter2() -> void:
	# Emberpeak
	await go(Vector2(336, 70)); await settle()
	check(main.state.map == "mine", "madene girildi")
	await shot("mine_entry")
	await use("dunna")
	await use("save")
	await go(Vector2(528, 262)); await settle()
	check(main.state.results.has("bellows"), "Bellows bitti")
	await shot("mine_forge")
	await go(Vector2(288, 90)); await settle()
	check(main.state.results.has("canary"), "Canary bitti")
	await use("helmet")
	await use("dunna")
	check(flag("q_dunna", 0) == 2, "Dunna görevi")
	await use("plate")
	await use("save")
	await shot("mine_mid")
	await go(Vector2(800, 248)); await settle()
	await wait(2.0); await settle()
	check(main.state.results.has("ghorin"), "Ghorin bitti")
	check(main.state.map == "village" and main.state.results.has("calder2"), "köye dönüş ve Calder 2")
	await shot("village_mid")
	# Drownmire
	await go(Vector2(4, 176)); await settle()
	check(main.state.map == "swamp", "bataklığa girildi")
	await shot("swamp_entry")
	await use("nib")
	await use("lamp1")
	await use("save")
	await go(Vector2(392, 262)); await settle()
	check(main.state.results.has("ferryman"), "Ferryman bitti")
	await shot("swamp_mid")
	await use("lamp2")
	await use("frog")
	await use("lamp3")
	await use("nib")
	check(flag("q_nib", 0) == 2, "Nib görevi")
	await use("save")
	await shot("swamp_cross")
	await go(Vector2(88, 260)); await settle()
	check(main.state.results.has("marrow"), "Marrow bitti")
	await wait(2.0); await settle()
	check(flag("ch2done") and flag("ch3"), "bölüm 3 başladı")
	await chapter3()

func chapter3() -> void:
	await go(Vector2(672, 346)); await settle()
	check(main.state.map == "keep", "kaleye girildi")
	await shot("keep_entry")
	await use("ede")
	await use("save")
	await shot("keep_hall")
	await use("shard1")
	await go(Vector2(88, 300)); await settle()
	check(main.state.results.has("squire"), "Squire bitti")
	await use("shard2")
	await go(Vector2(616, 300)); await settle()
	check(main.state.results.has("chronicler"), "Chronicler bitti")
	await use("shard3")
	await use("book")
	await use("ede")
	check(flag("q_ede", 0) == 2, "Ede görevi")
	await use("save")
	await go(Vector2(352, 436)); await settle()
	check(main.state.results.has("mothe"), "Mothe bitti")
	await shot("keep_chapel")
	await use("save")
	await go(Vector2(352, 560))
	var guard := 0
	while (main.state.map != "citadel" or main.battle != null or main.dialog.active or main.world.locked) and guard < 400:
		guard += 1
		if main.battle != null:
			await fight()
		elif main.dialog.active:
			await press("ok")
		await wait(0.3)
	check(main.state.map == "citadel", "bölüm 3 sonu, kaleye geçildi")
	await chapter4()
	print("SONUC: %d hata" % fails)
	get_tree().quit(1 if fails else 0)

func chapter4() -> void:
	await shot("citadel_entry")
	await go(Vector2(352, 600)); await settle()
	check(flag("lyra_met"), "Lyra ile buluşma")
	await shot("sanctuary")
	if route == "spare":
		await use("spirit_hunter")
	await use("save")
	await go(Vector2(352, 370)); await settle()
	check(main.state.results.has("herald"), "Herald bitti")
	await use("save")
	await go(Vector2(352, 210)); await settle()
	check(main.state.results.has("headsman"), "Headsman bitti")
	await use("save")
	await go(Vector2(352, 160)); await settle()
	Input.action_press("up"); await wait(1.0); Input.action_release("up")
	if route == "kill":
		await finale_run(0, "yak")
	else:
		await finale_run(2, "isimler")
		check(main.state.results.has("aldric"), "Aldric ve Hollow bitti")
		await wait(1.0)
		await press("ok"); await wait(3.0)
		check(main.world != null and main.state.map == "citadel", "Devam Et son seçime dönüyor")
		Input.action_press("up"); await wait(1.5); Input.action_release("up")
		await finale_run(1, "sondur")

func finale_run(index: int, tag: String) -> void:
	var guard := 0
	var chosen := false
	while main.world != null and guard < 2000:
		guard += 1
		if main.gameover != null:
			await die_screen()
		elif main.battle != null:
			await fight()
		elif main.dialog.active:
			var opts: Array = main.dialog.options
			if not opts.is_empty():
				var want := 0
				if str(opts[0]).begins_with("Lantern"):
					want = index
					chosen = true
					await shot("choice_" + tag)
				while main.dialog.sel != want:
					await press("down")
			elif main.dialog.text.begins_with("SON "):
				await wait(1.5); await shot("end_" + tag)
			await press("ok")
		await wait(0.2)
	check(chosen and main.world == null, "son: " + tag)
