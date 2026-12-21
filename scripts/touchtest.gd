extends "res://scripts/autotest.gd"
## Dokunmatik testi: telefon oranında, gerçek dokunma olaylarıyla.

var k := 4.0

func _run() -> void:
	Engine.time_scale = 1.0
	route = "touch"
	DirAccess.remove_absolute(main.SAVE)
	main.touch.available = true
	await wait(1.2)
	k = DisplayServer.window_get_size().x / get_viewport().get_visible_rect().size.x
	var off: Vector2 = main.off()
	await shot("1_title")
	await tap(Vector2(160, 138) + off)
	await wait(2.5)
	var guard := 0
	while guard < 40 and (main.world == null or main.world.locked or main.dialog.active):
		await tap(Vector2(160, 90) + off); await wait(0.3); guard += 1
	await wait(0.5)
	var w: Node = main.world
	var s: Vector2 = get_viewport().get_visible_rect().size
	await shot("2_world")
	# joystick: sağa sürükle
	var from: Vector2 = w.pos
	await touch(0, Vector2(50, s.y - 45), true)
	await drag(0, Vector2(50, s.y - 45), Vector2(76, s.y - 45))
	await wait(0.6)
	await shot("3_stick")
	check(w.pos.x > from.x + 25, "joystick yürütüyor (%.0f px)" % (w.pos.x - from.x))
	check(main.touch.running, "sonuna kadar itince koşuyor")
	await touch(0, Vector2(76, s.y - 45), false)
	from = w.pos
	await wait(0.4)
	check(w.pos.distance_to(from) < 1, "parmak kalkınca duruyor")
	# A butonu: tabelanın altında incele
	w.pos = Vector2(504, 172); w.facing = 1; main.state.moth = true
	await wait(0.4)
	await tap(Vector2(s.x - 30, s.y - 38))
	await wait(0.6)
	check(main.dialog.active, "A butonu inceliyor")
	await tap(Vector2(160, 150) + off); await wait(0.2); await tap(Vector2(160, 150) + off); await wait(0.6)
	check(not main.dialog.active and not w.locked, "dokununca konuşma kapanıyor")
	# duraklat
	await tap(Vector2(s.x - 13, 13)); await wait(0.4)
	check(main.pause.visible, "duraklat butonu")
	await shot("4_pause")
	await tap(Vector2(60, 128) + off); await wait(0.4)
	check(not main.pause.visible, "devam et")
	# savaş
	main.state.sword = true
	w.locked = true
	main.start_battle("seamstress")
	while main.battle == null:
		await frames(2)
	await wait(1.2)
	var b: Node = main.battle
	guard = 0
	while b.phase != "menu" and guard < 30:
		await tap(Vector2(160, 110) + off); await wait(0.3); guard += 1
	await shot("5_battle_menu")
	await tap(Vector2(52 + 54 + 26, 168) + off)      # LISTEN
	await wait(0.4)
	check(b.phase == "list", "LISTEN dokunuşu")
	await tap(Vector2(60, 89) + off)                  # Dinle
	guard = 0
	while b.phase != "dodge" and guard < 30:
		await wait(0.3); await tap(Vector2(160, 110) + off); guard += 1
	check(b.phase == "dodge", "kaçış aşaması")
	var h: Vector2 = b.heart
	await touch(1, Vector2(50, s.y - 45), true)
	await drag(1, Vector2(50, s.y - 45), Vector2(30, s.y - 45))
	await wait(0.35)
	await shot("6_dodge")
	check(b.heart.x < h.x - 8, "joystick kalbi hareket ettiriyor")
	await touch(1, Vector2(30, s.y - 45), false)
	print("SONUC: %d hata" % fails)
	get_tree().quit(1 if fails else 0)

func touch(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i; e.position = at * k; e.pressed = down
	Input.parse_input_event(e)
	await frames(3)

func drag(i: int, from: Vector2, to: Vector2) -> void:
	for n in 4:
		var e := InputEventScreenDrag.new()
		e.index = i; e.position = from.lerp(to, (n + 1) / 4.0) * k
		Input.parse_input_event(e)
		await frames(1)

func tap(at: Vector2) -> void:
	await touch(0, at, true)
	await touch(0, at, false)
