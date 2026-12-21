extends Node2D
## Sıra tabanlı savaş: STRIKE / LISTEN / ITEM / SPARE + mermiden kaçma.

signal finished(result: String)
signal _picked(i: int)
signal _confirmed

const MENU := ["STRIKE", "LISTEN", "ITEM", "SPARE"]
const MAX_HP := 20
const ENEMY_MAX := 30

var main: Node
var enemy_hp := ENEMY_MAX
var echo := 0              # 0 bilinmiyor, 1 ipucu, 2 anı açıldı
var freed := false
var turn := 0
var phase := "busy"        # menu, list, text, aim, dodge, busy
var sel := 0
var list: Array = []
var msg := ""
var shown := 0.0
var t := 0.0
var aim_x := 0.0
var box := Rect2(115, 82, 90, 58)
var heart := Vector2(160, 110)
var bullets: Array = []    # {p, v, k, a}
var inv := 0.0
var dodge_t := 0.0
var spawn_t := 0.0
var pattern := 0
var shake := 0.0
var flash := 0.0
var enemy_alpha := 1.0
var popup := ""
var popup_t := 0.0
var rng := RandomNumberGenerator.new()
var tex := {}

func _ready() -> void:
	rng.randomize()
	for n in ["ringer", "ringer_free", "heart", "b_bell", "b_note", "b_orb"]:
		tex[n] = load("res://art/%s.png" % n)
	_run()

func _run() -> void:
	await _text("Bell Ringer yolunu kesti. Çanı yavaşça sallıyor.")
	await _text("İpucu: LISTEN ile anısını öğren. Saldırırken kalbinle kaç.")
	while true:
		var acted := false
		while not acted:
			var i: int = await _menu()
			match MENU[i]:
				"STRIKE": acted = await _strike()
				"LISTEN": acted = await _listen()
				"ITEM": acted = await _item()
				"SPARE": acted = await _spare()
		if enemy_hp <= 0:
			await _kill()
			return
		if not is_inside_tree():
			return
		if phase == "done":
			return
		await _enemy_turn()
		if main.state.hp <= 0:
			main.state.hp = MAX_HP
			enemy_hp = ENEMY_MAX
			echo = 0; freed = false; turn = 0
			await _text("Gözlerin karardı... Fener seni bırakmadı.")
			await _text("Kalk, Wren. Bir daha dene.")

func _flavor() -> String:
	if freed:
		return "Bell Ringer çanı göğsüne bastırmış, sana bakıyor."
	if enemy_hp <= 10:
		return "Çan elinden düşmek üzere."
	if echo == 2:
		return "\"Eve dön... eve dön...\" Ona cevap verebilirsin."
	return ["Uzaktan akşam yemeği kokusu geliyor. Garip.", "Bell Ringer sayı sayıyor: \"Bir... iki... bir eksik.\"", "Sis, çanın her vuruşunda titriyor."][turn % 3]

# ---------- oyuncu eylemleri ----------
func _menu() -> int:
	phase = "menu"; msg = _flavor(); shown = 0
	var i: int = await _picked
	phase = "busy"
	return i

func _list(items: Array) -> int:
	phase = "list"; list = items + ["Geri"]; sel = 0
	var i: int = await _picked
	phase = "busy"
	sel = 0
	return -1 if i < 0 or i == list.size() - 1 else i

func _text(s: String) -> void:
	phase = "text"; msg = s; shown = 0
	await _confirmed
	phase = "busy"

func _strike() -> bool:
	phase = "aim"; aim_x = 62.0; msg = ""
	await _confirmed
	var off := absf(aim_x - 160.0)
	phase = "busy"
	var dmg := 0
	if off < 98:
		dmg = int(round(lerpf(14.0, 4.0, clampf(off / 90.0, 0, 1))))
	if dmg <= 0:
		popup = "ISKA"
	else:
		enemy_hp = maxi(0, enemy_hp - dmg)
		popup = str(dmg); shake = 0.35; main.sfx("strike")
	popup_t = 1.0
	await get_tree().create_timer(0.8).timeout
	return true

func _listen() -> bool:
	var opts := ["Dinle"]
	if echo == 2 and not freed:
		opts.append("Cevap ver")
	var i := await _list(opts)
	if i < 0:
		return false
	if i == 0:
		main.sfx("echo"); flash = 0.6
		if echo == 0:
			echo = 1
			await _text("Çanın içinden bir ses: \"Güneş batıyor çocuklar... eve!\"")
		elif echo == 1:
			echo = 2
			await _text("ECHO: Her akşam çocukları eve o çağırırdı. Bir akşam, biri dönmedi.")
			await _text("O günden beri çalıyor. Birinin \"döndüm\" demesini bekliyor.")
		else:
			await _text("Aynı anı: çan, akşam, dönmeyen bir çocuk.")
		return true
	var answers := ["\"O çocuk artık dönmeyecek.\"", "\"Seni duydum. Eve geldim.\"", "\"Sus artık! Herkes uyuyor.\""]
	var a := await _list(answers)
	if a < 0:
		return false
	if a == 1:
		freed = true; main.sfx("spare"); flash = 1.0
		await _text("Çan durdu. \"...Geldin mi? Hava kararmadan geldin...\"")
		await _text("Bell Ringer artık seninle savaşmak istemiyor. SPARE!")
	else:
		shake = 0.3; echo = 2
		await _text("Çan öfkeyle çınladı. Aradığı cevap bu değil.")
	return true

func _item() -> bool:
	var names: Array = []
	var keys: Array = []
	if main.state.bread > 0:
		names.append("Ekmek x%d  (+8 HP)" % main.state.bread); keys.append("bread")
	if main.state.tea > 0:
		names.append("Ot çayı x%d  (+14 HP)" % main.state.tea); keys.append("tea")
	if names.is_empty():
		await _text("Çantan boş.")
		return false
	var i := await _list(names)
	if i < 0:
		return false
	var k: String = keys[i]
	main.state[k] -= 1
	main.state.hp = mini(MAX_HP, main.state.hp + (8 if k == "bread" else 14))
	main.sfx("heal")
	await _text("Ekmeği yedin. Hâlâ sıcak." if k == "bread" else "Çayı içtin. İçin ısındı.")
	return true

func _spare() -> bool:
	if not freed:
		await _text("Elini uzattın ama seni henüz duymuyor. Önce onu dinle.")
		return true
	phase = "done"; main.sfx("spare"); flash = 1.0
	await _text("Bell Ringer çanı yere bıraktı. \"Teşekkür ederim.\"")
	await _fade_enemy()
	finished.emit("spared")
	return true

func _kill() -> void:
	phase = "busy"
	main.music("")
	await _fade_enemy()
	await _text("Bell Ringer küle döndü. Lantern daha parlak yanıyor.")
	finished.emit("killed")

func _fade_enemy() -> void:
	var tw := create_tween(); tw.tween_property(self, "enemy_alpha", 0.0, 1.2); await tw.finished

# ---------- düşman sırası ----------
func _enemy_turn() -> void:
	main.touch.mode("dodge")
	phase = "dodge"; bullets.clear(); dodge_t = 6.0; spawn_t = 0.4; inv = 0
	heart = box.get_center()
	pattern = turn % 3
	turn += 1
	while dodge_t > 0 and main.state.hp > 0:
		await get_tree().process_frame
	bullets.clear()
	main.touch.mode("menu")
	phase = "busy"

func _spawn() -> void:
	var soft := 0.7 if freed else 1.0
	match pattern:
		0: # yağan çanlar
			spawn_t = 0.42 / soft
			bullets.append({"p": Vector2(rng.randf_range(box.position.x + 5, box.end.x - 5), box.position.y - 8), "v": Vector2(0, 46 * soft), "k": "b_bell", "a": 26.0 * soft})
		1: # çan halkası, bir boşlukla
			spawn_t = 1.25 / soft
			var c := Vector2(160, 111)
			var gap := rng.randi_range(0, 11)
			for i in 12:
				if i == gap or i == (gap + 1) % 12 or i == (gap + 2) % 12:
					continue
				var d := Vector2.from_angle(TAU * i / 12.0)
				bullets.append({"p": c + d * 66, "v": -d * 34 * soft, "k": "b_orb", "a": 0.0, "life": 1.9 / soft})
		2: # dalgalanan notalar
			spawn_t = 0.55 / soft
			var left := rng.randf() < 0.5
			bullets.append({"p": Vector2(box.position.x - 8 if left else box.end.x + 8, rng.randf_range(box.position.y + 10, box.end.y - 10)), "v": Vector2(52 if left else -52, 0) * soft, "k": "b_note", "a": 0.0, "wave": rng.randf() * TAU})

func _dodge(delta: float) -> void:
	dodge_t -= delta
	inv = maxf(0, inv - delta)
	var dir := Input.get_vector("left", "right", "up", "down")
	heart += dir * 62.0 * delta
	heart.x = clampf(heart.x, box.position.x + 5, box.end.x - 5)
	heart.y = clampf(heart.y, box.position.y + 5, box.end.y - 5)
	spawn_t -= delta
	if spawn_t <= 0 and dodge_t > 0.9:
		_spawn()
	for b in bullets:
		b.v.y += b.a * delta
		b.p += b.v * delta
		if b.has("wave"):
			b.wave += delta * 5.0
			b.p.y += sin(b.wave) * 26.0 * delta
		if b.has("life"):
			b.life -= delta
		if inv <= 0 and b.p.distance_to(heart) < 5.5:
			main.state.hp = maxi(0, main.state.hp - 2)
			inv = 1.1; shake = 0.25; main.sfx("hurt")
	bullets = bullets.filter(func(b): return b.get("life", 1.0) > 0 and Rect2(40, 30, 240, 160).has_point(b.p))

# ---------- döngü ----------
func _process(delta: float) -> void:
	t += delta
	shake = maxf(0, shake - delta)
	flash = maxf(0, flash - delta * 1.5)
	popup_t = maxf(0, popup_t - delta)
	if shown < msg.length():
		var before := int(shown)
		shown = minf(shown + delta * 55.0, msg.length())
		if int(shown) / 3 != before / 3:
			main.sfx("text")
	var ok := Input.is_action_just_pressed("ok")
	match phase:
		"menu":
			var d := int(Input.is_action_just_pressed("right")) - int(Input.is_action_just_pressed("left"))
			if d != 0:
				sel = posmod(sel + d, 4); main.sfx("move")
			if ok:
				main.sfx("select"); _picked.emit(sel)
		"list":
			var d := int(Input.is_action_just_pressed("down")) - int(Input.is_action_just_pressed("up"))
			if d != 0:
				sel = posmod(sel + d, list.size()); main.sfx("move")
			if ok:
				main.sfx("select"); _picked.emit(sel)
			elif Input.is_action_just_pressed("back"):
				_picked.emit(-1)
		"text":
			if ok:
				_advance_text()
		"done":
			if ok:
				_advance_text()
		"aim":
			aim_x += delta * 150.0
			if ok or aim_x >= 258.0:
				_confirmed.emit()
		"dodge":
			_dodge(delta)
	queue_redraw()

func _advance_text() -> void:
	if shown < msg.length():
		shown = msg.length()
	else:
		_confirmed.emit()

func _menu_rect(i: int) -> Rect2:
	return Rect2(52 + i * 54, 160, 52, 17)

func _list_rect(i: int) -> Rect2:
	return Rect2(16, 86 + i * 13, 288, 13)

func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed):
		return
	var p: Vector2 = e.position
	match phase:
		"menu":
			for i in 4:
				if _menu_rect(i).has_point(p):
					sel = i; main.sfx("select"); _picked.emit(i)
		"list":
			for i in list.size():
				if _list_rect(i).has_point(p):
					main.sfx("select"); _picked.emit(i)
		"text", "done":
			if p.y < 144:
				_advance_text()
		"aim":
			if p.y < 144:
				_confirmed.emit()

func _draw() -> void:
	var f: Font = main.FONT
	var W := Color("#f4f0e8")
	var Y := Color("#ffd35a")
	draw_rect(Rect2(0, 0, 320, 180), Color("#0b0912"))
	for i in 9:
		var y := 8 + i * 8
		draw_rect(Rect2(fmod(t * (6 + i) + i * 70, 420) - 100, y, 100, 2), Color(0.4, 0.42, 0.7, 0.10))
	var off := Vector2(rng.randf_range(-3, 3), rng.randf_range(-1, 1)) if shake > 0 and phase != "dodge" else Vector2.ZERO
	var bob := Vector2(0, round(sin(t * 1.8) * 2))
	if enemy_alpha > 0:
		draw_texture(tex["ringer_free" if freed else "ringer"], Vector2(124, 6) + off + bob, Color(1, 1, 1, enemy_alpha))
	draw_string(f, Vector2(8, 14), "Bell Ringer", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y if freed else W)
	draw_rect(Rect2(8, 18, 60, 4), Color("#742c30"))
	draw_rect(Rect2(8, 18, 60.0 * enemy_hp / ENEMY_MAX, 4), Color("#6fcf6a"))
	var echo_label: String = ["???", "Echo: çan", "Echo: eve dönüş"][echo]
	draw_string(f, Vector2(8, 34), echo_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8b86a8"))
	if popup_t > 0:
		draw_string(f, Vector2(196, 30 + popup_t * 8), popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7a70"))

	if phase == "dodge":
		var r := box
		draw_rect(r, Color.BLACK)
		draw_rect(r.grow(1), W, false, 2)
		if inv <= 0 or int(t * 14) % 2 == 0:
			draw_texture(tex["heart"], (heart - Vector2(3.5, 3.5)).round())
		for b in bullets:
			var tx: Texture2D = tex[b.k]
			draw_texture(tx, (b.p - tx.get_size() / 2).round())
	else:
		var panel := Rect2(8, 82, 304, 60)
		draw_rect(panel, Color.BLACK)
		draw_rect(panel.grow(-1), W, false, 2)
		if phase == "list":
			for i in list.size():
				draw_string(f, _list_rect(i).position + Vector2(0, 11), ("> " if i == sel else "  ") + str(list[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y if i == sel else W)
		elif phase == "aim":
			draw_rect(Rect2(62, 100, 196, 24), Color("#1a1630"))
			draw_rect(Rect2(130, 100, 60, 24), Color("#3a3560"))
			draw_rect(Rect2(150, 100, 20, 24), Color("#d9902b"))
			draw_rect(Rect2(aim_x - 1, 96, 3, 32), W)
			draw_string(f, Vector2(0, 137), "Z / dokun: vur!", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Color("#8b86a8"))
		else:
			draw_multiline_string(f, Vector2(16, 98), msg.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, 290, 8, 3)

	var hp: int = main.state.hp
	draw_string(f, Vector2(64, 155), "WREN", HORIZONTAL_ALIGNMENT_LEFT, -1, 8, W)
	draw_rect(Rect2(108, 147, 60, 7), Color("#742c30"))
	draw_rect(Rect2(108, 147, 3.0 * hp, 7), Y)
	draw_string(f, Vector2(174, 155), "HP %d/%d" % [hp, MAX_HP], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, W)
	for i in 4:
		var r := _menu_rect(i)
		var on := phase == "menu" and i == sel
		var c := Y if on else Color("#c8702f")
		if MENU[i] == "SPARE" and freed:
			c = Y if (on or int(t * 4) % 2 == 0) else W
		draw_rect(r, Color("#2a1c10") if on else Color.BLACK)
		draw_rect(r.grow(-0.5), c, false, 1)
		draw_string(f, r.position + Vector2(0, 12), MENU[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, c)
	if flash > 0:
		draw_rect(Rect2(0, 0, 320, 180), Color(1, 0.95, 0.8, flash * 0.5))
