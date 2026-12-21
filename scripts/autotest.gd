extends Node
## Otomatik oynanış testi: gerçek tuş girdileriyle demoyu baştan sona oynar.

var main: Node
var out := OS.get_environment("SHOTS")
var route := "spare"
var fails := 0

func _ready() -> void:
	main = get_parent()
	if "--kill" in OS.get_cmdline_user_args():
		route = "kill"
	Engine.time_scale = 1.0
	_run()

func shot(n: String) -> void:
	await RenderingServer.frame_post_draw
	if out != "":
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

func world() -> Node:
	for c in main.stage.get_children():
		if c.get_script() == main.World and not c.is_queued_for_deletion():
			return c
	return null

func battle() -> Node:
	for c in main.stage.get_children():
		if c.get_script() == main.Battle and not c.is_queued_for_deletion():
			return c
	return null

## Diyalog bitene kadar Z'ye basar.
func talk(shot_name := "") -> void:
	await wait(0.2)
	var guard := 0
	var taken := false
	while main.dialog.active and guard < 80:
		if not taken and shot_name != "":
			await wait(1.4); await shot(shot_name); taken = true
		await press("ok"); await wait(0.1); guard += 1
	await wait(0.2)

## Wren'i hedefe yürütür (yatay sonra dikey), diyalog açılırsa durur.
func walk(target: Vector2, limit := 14.0) -> bool:
	var w := world()
	var t := 0.0
	while t < limit:
		if main.dialog.active or w.locked:
			break
		var d: Vector2 = target - w.pos
		if d.length() < 3:
			break
		for a in ["left", "right", "up", "down"]:
			Input.action_release(a)
		if absf(d.x) > 2:
			Input.action_press("right" if d.x > 0 else "left")
		elif absf(d.y) > 2:
			Input.action_press("down" if d.y > 0 else "up")
		await frames(1)
		t += get_process_delta_time()
	for a in ["left", "right", "up", "down"]:
		Input.action_release(a)
	await frames(2)
	return w.pos.distance_to(target) < 4

func menu_pick(i: int) -> void:
	var b := battle()
	while b.phase != "menu":
		if b.phase == "text" or b.phase == "done":
			await press("ok")
		await wait(0.1)
	while b.sel != i:
		await press("right")
	await press("ok")

func list_pick(i: int) -> void:
	var b := battle()
	while b.phase != "list":
		await frames(2)
	while b.sel != i:
		await press("down")
	await press("ok")

## Metinleri geçer, kaçış aşamasını bekler, menüye döner.
func to_menu(shot_name := "") -> void:
	var guard := 0
	var taken := false
	while guard < 400:
		var b := battle()
		if b == null or b.phase == "menu":
			return
		if b.phase == "text" or b.phase == "done":
			await press("ok")
		elif b.phase == "dodge":
			if not taken and shot_name != "" and b.dodge_t < 3.5:
				await shot(shot_name); taken = true
		await wait(0.08); guard += 1

func _run() -> void:
	DirAccess.remove_absolute(main.SAVE)
	await wait(0.8)
	await shot("01_title")
	await press("ok")
	await wait(1.2)
	await talk("02_prologue")
	await wait(1.6)
	await talk()
	var w := world()
	check(w != null and not w.locked, "prolog bitti, oyuncu serbest")
	await shot("03_village")
	await walk(Vector2(96, 168)); await walk(Vector2(182, 168))
	await wait(1.2)
	await talk("04_moth")
	check(main.state.moth, "Moth katıldı")
	# silahsız kapıya
	await walk(Vector2(580, 172))
	await talk("05_nosword")
	check(main.state.ringer == "" and world().pos.x < 580, "kılıçsız kapı geçilmiyor")
	await walk(Vector2(264, 172)); await walk(Vector2(264, 154))
	await press("up")
	await press("ok")
	await talk("06_brenna")
	check(main.state.sword, "Brenna kılıcı verdi")
	await walk(Vector2(264, 172)); await walk(Vector2(536, 172)); await walk(Vector2(536, 224), 3)
	await walk(Vector2(515, 210), 3)
	await press("right")
	await press("ok")
	await talk("07_save")
	check(main.has_save(), "ateşte kayıt")
	await walk(Vector2(515, 172)); await walk(Vector2(584, 172), 5)
	await wait(1.5)
	await talk("08_encounter")
	while battle() == null:
		await frames(2)
	await wait(2.0)
	await shot("09_battle_intro")
	await to_menu()
	await shot("10_menu")
	if route == "spare":
		main.state.hp = 20
		await menu_pick(1); await list_pick(0); await to_menu("11_dodge_a")
		main.state.hp = 20
		await menu_pick(1); await list_pick(0); await to_menu("12_dodge_b")
		main.state.hp = 20
		await menu_pick(1); await list_pick(1); await list_pick(1); await to_menu("13_dodge_c")
		check(battle().freed, "doğru cevap özgürleştiriyor")
		await shot("14_freed")
		await menu_pick(3); await to_menu()
	else:
		for i in 8:
			var b := battle()
			if b == null or b.enemy_hp <= 0:
				break
			main.state.hp = 20
			await menu_pick(0)
			while b.phase != "aim":
				await frames(1)
			if i == 0:
				await wait(0.3); await shot("11_aim")
			while b.aim_x < 156:
				await frames(1)
			await press("ok")
			await wait(1.0)
			if is_instance_valid(b) and b.enemy_hp > 0:
				await to_menu("12_dodge" if i == 0 else "")
		await to_menu()
	await wait(1.6)
	await talk("15_after")
	check(main.state.ringer == ("spared" if route == "spare" else "killed"), "savaş sonucu: " + str(main.state.ringer))
	await shot("16_after_world")
	await walk(Vector2(720, 172), 12)
	await wait(0.3)
	await talk("17_ending")
	await wait(2.0)
	await talk("18_end_card")
	await wait(0.5)
	check(world() == null, "demo sonu başlığa döndü")
	await shot("19_title_again")
	print("SONUC: %d hata" % fails)
	get_tree().quit(1 if fails else 0)
