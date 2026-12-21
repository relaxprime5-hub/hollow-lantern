extends Node2D
## Sıra tabanlı savaş: STRIKE / LISTEN / ITEM / SPARE + mermiden kaçma. Düşman verisi data.gd'den.

signal finished(result: String)
signal _picked(i: int)
signal _confirmed

const Data := preload("res://scripts/data.gd")
const MENU := ["STRIKE", "LISTEN", "ITEM", "SPARE"]
const MAX_HP := 20

var main: Node
var id := "ringer"
var e := {}
var enemy_hp := 30
var echo := 0
var freed := false
var turn := 0
var phase := "busy"        # menu, list, text, aim, dodge, busy, done
var sel := 0
var list: Array = []
var msg := ""
var shown := 0.0
var t := 0.0
var aim_x := 0.0
var box := Rect2(110, 82, 100, 60)
var heart := Vector2(160, 110)
var bullets: Array = []    # {p, v, k, a, ...}
var hazards: Array = []    # {r, warn, live, col}
var inv := 0.0
var dodge_t := 0.0
var spawn_t := 0.0
var pattern := ""
var shake := 0.0
var flash := 0.0
var enemy_alpha := 1.0
var popup := ""
var popup_t := 0.0
var over := false
var rng := RandomNumberGenerator.new()
var tex := {}

func _ready() -> void:
	rng.randomize()
	e = Data.ENEMIES[id]
	enemy_hp = e.hp
	for n in ["heart", "b_bell", "b_note", "b_orb", "b_needle", "b_button", "b_acorn", "b_eye", "b_arrow", "b_hound"]:
		tex[n] = load("res://art/%s.png" % n)
	tex["enemy"] = load("res://art/%s.png" % e.art)
	tex["free"] = load("res://art/%s_free.png" % e.art) if ResourceLoader.exists("res://art/%s_free.png" % e.art) else tex["enemy"]
	_run()

func _run() -> void:
	for line in e.intro:
		await _text(line)
	while not over:
		var acted := false
		while not acted and not over:
			var i: int = await _menu()
			match MENU[i]:
				"STRIKE": acted = await _strike()
				"LISTEN": acted = await _listen()
				"ITEM": acted = await _item()
				"SPARE": acted = await _spare()
		if over:
			return
		if enemy_hp <= 0:
			await _kill()
			return
		await _enemy_turn()
		if e.has("survive"):
			if turn >= e.survive or main.state.hp <= 1:
				await _rescue()
				return
		elif main.state.hp <= 0:
			main.state.hp = MAX_HP
			enemy_hp = e.hp
			echo = 0; freed = false; turn = 0
			await _text("Gözlerin karardı... Fener seni bırakmadı.")
			await _text("Kalk, Wren. Bir daha dene.")

func _finish(result: String) -> void:
	over = true
	phase = "busy"
	finished.emit(result)

func _flavor() -> String:
	if freed:
		return "%s artık seninle savaşmak istemiyor." % e.name
	if not e.has("survive") and enemy_hp <= e.hp / 3:
		return "%s zor ayakta duruyor." % e.name
	if not e.has("survive") and echo >= e.listen.size():
		return e.ready
	return e.flavor[turn % e.flavor.size()]

# ---------- oyuncu eylemleri ----------
func _menu() -> int:
	phase = "menu"; msg = _flavor(); shown = 0
	var i: int = await _picked
	phase = "busy"
	return i

func _list(items: Array) -> int:
	phase = "list"; list = items + ["Geri"]; sel = 0
	var i: int = await _picked
	var n := list.size()
	phase = "busy"
	sel = 0
	return -1 if i < 0 or i == n - 1 else i

func _text(s: String) -> void:
	phase = "text"; msg = s; shown = 0
	await _confirmed
	phase = "busy"

func _strike() -> bool:
	phase = "aim"; aim_x = 62.0; msg = ""
	await _confirmed
	var off := absf(aim_x - 160.0)
	phase = "busy"
	if e.has("survive"):
		popup = "0"; popup_t = 1.0; main.sfx("strike")
		await _text("Calder kılıcını kıpırdatmadan savuşturdu.")
		return true
	var dmg := 0
	if off < 98:
		dmg = int(round(lerpf(14.0, 4.0, clampf(off / 90.0, 0, 1))))
	if dmg <= 0:
		popup = "ISKA"
	else:
		enemy_hp = maxi(0, enemy_hp - dmg)
		popup = str(dmg); shake = 0.35; main.sfx("strike"); main.buzz(30)
	popup_t = 1.0
	await get_tree().create_timer(0.8).timeout
	return true

func _listen() -> bool:
	var opts := ["Dinle"]
	var can_answer: bool = not freed and not e.has("survive") and echo >= e.listen.size()
	if can_answer:
		opts.append("Cevap ver")
	var whistle: bool = id == "hunter" and main.state.flags.get("whistle", false) and echo >= 2 and not freed
	if whistle:
		opts.append("Tahta düdüğü çal")
	var i := await _list(opts)
	if i < 0:
		return false
	if i == 0:
		main.sfx("echo"); flash = 0.6
		var stage: int = mini(echo, e.listen.size() - 1)
		for line in e.listen[stage]:
			await _text(line)
		echo = mini(echo + 1, e.listen.size())
		return true
	if opts[i] == "Tahta düdüğü çal":
		main.state.flags["used_whistle"] = true
		await _set_free(["İnce, çatlak bir ses ormana yayıldı.", "\"...Rowan? O ses... Duydum. Sonunda duydum.\""])
		return true
	var a := await _list(e.answers)
	if a < 0:
		return false
	if a == e.right:
		await _set_free(e.freed)
	else:
		shake = 0.3
		await _text(e.wrong)
	return true

func _set_free(lines: Array) -> void:
	freed = true; main.sfx("spare"); flash = 1.0
	for line in lines:
		await _text(line)
	await _text("%s artık bağışlanabilir. SPARE!" % e.name)

func _item() -> bool:
	var names: Array = []
	var keys: Array = []
	for k in Data.ITEMS:
		var n: int = main.state.items.get(k, 0)
		if n > 0:
			names.append("%s x%d +%d" % [Data.ITEMS[k].name, n, Data.ITEMS[k].heal]); keys.append(k)
	if names.is_empty():
		await _text("Çantan boş.")
		return false
	var i := await _list(names)
	if i < 0:
		return false
	var key: String = keys[i]
	main.state.items[key] -= 1
	main.state.hp = mini(MAX_HP, main.state.hp + Data.ITEMS[key].heal)
	main.sfx("heal")
	await _text(Data.ITEMS[key].text)
	return true

func _spare() -> bool:
	if e.has("survive"):
		await _text("Calder güldü. \"Beni mi bağışlayacaksın?\"")
		return true
	if not freed:
		await _text("Elini uzattın ama seni henüz duymuyor. Önce onu dinle.")
		return true
	main.sfx("spare"); flash = 1.0
	phase = "done"
	await _text(e.spare)
	await _fade_enemy()
	_finish("spared")
	return true

func _kill() -> void:
	phase = "busy"
	main.music("")
	await _fade_enemy()
	await _text(e.kill)
	_finish("killed")

func _rescue() -> void:
	phase = "busy"
	await _text("Calder fenerini havaya kaldırdı. Gözlerin kamaşıyor...")
	flash = 1.5; main.sfx("spare")
	await _text("Moth: \"WREN, GÖZLERİNİ KAPAT!\"")
	_finish("rescued")

func _fade_enemy() -> void:
	var tw := create_tween(); tw.tween_property(self, "enemy_alpha", 0.0, 1.2); await tw.finished

# ---------- düşman sırası ----------
func _enemy_turn() -> void:
	main.touch.mode("dodge")
	bullets.clear(); hazards.clear()
	dodge_t = e.time; spawn_t = 0.35; inv = 0
	var boss: bool = e.has("boss")
	box = Rect2(100, 80, 120, 64) if boss else Rect2(110, 82, 100, 60)
	heart = box.get_center()
	pattern = e.patterns[turn % e.patterns.size()]
	turn += 1
	phase = "dodge"
	while dodge_t > 0 and main.state.hp > (1 if e.has("survive") else 0):
		await get_tree().process_frame
	bullets.clear(); hazards.clear()
	main.touch.mode("menu")
	phase = "busy"

func _rage() -> float:
	if e.has("boss") and enemy_hp < e.hp * 0.5:
		return 1.25
	return 0.7 if freed else 1.0

func _bullet(k: String, p: Vector2, v: Vector2, extra := {}) -> void:
	var b := {"p": p, "v": v, "k": k, "a": 0.0}
	b.merge(extra, true)
	bullets.append(b)

func _hazard(r: Rect2, warn: float, live: float) -> void:
	hazards.append({"r": r.intersection(box), "warn": warn, "live": live})

func _spawn() -> void:
	var s := _rage()
	var B := box
	var rx := rng.randf_range(B.position.x + 6, B.end.x - 6)
	var ry := rng.randf_range(B.position.y + 6, B.end.y - 6)
	var left := rng.randf() < 0.5
	var sx := B.position.x - 8 if left else B.end.x + 8
	var dir := 1.0 if left else -1.0
	match pattern:
		"bells":
			spawn_t = 0.42 / s
			_bullet("b_bell", Vector2(rx, B.position.y - 8), Vector2(0, 46 * s), {"a": 26.0 * s})
		"rings", "burst":
			spawn_t = 1.25 / s
			var c := B.get_center()
			var gap := rng.randi_range(0, 11)
			for i in 12:
				if posmod(i - gap, 12) < 3:
					continue
				var d := Vector2.from_angle(TAU * i / 12.0)
				_bullet("b_orb", c + d * 70, -d * 36 * s, {"life": 1.9 / s})
		"notes":
			spawn_t = 0.55 / s
			_bullet("b_note", Vector2(sx, rng.randf_range(B.position.y + 10, B.end.y - 10)), Vector2(52 * dir * s, 0), {"wave": rng.randf() * TAU})
		"needles":
			spawn_t = 0.7 / s
			var y := clampf(heart.y + rng.randf_range(-6, 6), B.position.y + 4, B.end.y - 4)
			_hazard(Rect2(B.position.x, y - 1, B.size.x, 2), 0.45, 0.0)
			_bullet("b_needle", Vector2(sx - 30 * dir, y), Vector2(115 * dir * s, 0), {"delay": 0.45, "flip": not left})
		"threads":
			spawn_t = 0.38 / s
			var corner := Vector2(sx, B.position.y - 8 if rng.randf() < 0.5 else B.end.y + 8)
			_bullet("b_orb", corner, (heart - corner).normalized() * 48 * s, {"life": 2.6})
		"buttons":
			spawn_t = 1.1 / s
			_bullet("b_button", Vector2(rx, B.position.y + 4), Vector2(36 * dir, 42) * s, {"bounce": true, "life": 3.2, "delay": 0.4})
		"acorns":
			spawn_t = 0.6 / s
			_bullet("b_acorn", Vector2(rx, B.position.y + 3), Vector2(rng.randf_range(-30, 30), 10), {"a": 110.0, "bounce": true, "life": 2.6, "delay": 0.35})
		"peek":
			spawn_t = 1.2 / s
			var c := Vector2(rx, ry) if rng.randf() < 0.4 else heart
			_hazard(Rect2(c - Vector2(5, 5), Vector2(10, 10)), 0.6, 0.15)
			for i in 6:
				_bullet("b_acorn", c, Vector2.from_angle(TAU * i / 6.0 + t) * 40 * s, {"delay": 0.6, "life": 1.4})
		"eyes":
			spawn_t = 1.3 / s
			_bullet("b_eye", Vector2(sx, ry), Vector2(dir * 20, 0), {"home": 26.0 * s, "life": 3.0})
		"arrows":
			spawn_t = 0.55 / s
			var x := clampf(heart.x + rng.randf_range(-12, 12), B.position.x + 4, B.end.x - 4)
			_hazard(Rect2(x - 2, B.position.y, 4, B.size.y), 0.45, 0.0)
			_bullet("b_arrow", Vector2(x, B.position.y - 26), Vector2(0, 150 * s), {"delay": 0.45})
		"traps":
			spawn_t = 0.65 / s
			var c := heart + Vector2(rng.randf_range(-6, 6), rng.randf_range(-6, 6))
			_hazard(Rect2(c - Vector2(11, 11), Vector2(22, 22)), 0.6, 0.35)
			if rng.randf() < 0.6:
				_hazard(Rect2(Vector2(rx, ry) - Vector2(11, 11), Vector2(22, 22)), 0.6, 0.35)
		"hounds":
			spawn_t = 1.0 / s
			_bullet("b_hound", Vector2(sx, ry), Vector2(dir * 36, 0), {"home": 55.0 * s, "life": 2.4})
		"slash":
			spawn_t = 0.8 / s
			if rng.randf() < 0.5:
				var y := clampf(heart.y - 9, B.position.y, B.end.y - 18)
				_hazard(Rect2(B.position.x, y, B.size.x, 18), 0.55, 0.2)
			else:
				var x := clampf(heart.x - 12, B.position.x, B.end.x - 24)
				_hazard(Rect2(x, B.position.y, 24, B.size.y), 0.55, 0.2)

func _hurt() -> void:
	var floor_hp := 1 if e.has("survive") else 0
	main.state.hp = maxi(floor_hp, main.state.hp - e.dmg)
	inv = 1.1; shake = 0.25; main.sfx("hurt"); main.buzz(60)

func _dodge(delta: float) -> void:
	dodge_t -= delta
	inv = maxf(0, inv - delta)
	var dir := Input.get_vector("left", "right", "up", "down")
	heart += dir.limit_length(1.0) * 64.0 * delta
	heart.x = clampf(heart.x, box.position.x + 4, box.end.x - 4)
	heart.y = clampf(heart.y, box.position.y + 4, box.end.y - 4)
	spawn_t -= delta
	if spawn_t <= 0 and dodge_t > 1.0:
		_spawn()
	for h in hazards:
		if h.warn > 0:
			h.warn -= delta
		else:
			h.live -= delta
			if h.live > 0 and inv <= 0 and h.r.grow(1).has_point(heart):
				_hurt()
	for b in bullets:
		if b.get("delay", 0.0) > 0:
			b.delay -= delta
			continue
		b.v.y += b.a * delta
		if b.has("home"):
			b.v = b.v.move_toward((heart - b.p).normalized() * 40.0, b.home * delta)
		b.p += b.v * delta
		if b.has("wave"):
			b.wave += delta * 5.0
			b.p.y += sin(b.wave) * 26.0 * delta
		if b.has("bounce"):
			if b.p.x < box.position.x + 3 or b.p.x > box.end.x - 3:
				b.v.x = -b.v.x; b.p.x = clampf(b.p.x, box.position.x + 3, box.end.x - 3)
			if b.p.y > box.end.y - 3:
				b.v.y = -absf(b.v.y) * (0.85 if b.a > 0 else 1.0); b.p.y = box.end.y - 3
			elif b.p.y < box.position.y + 3:
				b.v.y = absf(b.v.y); b.p.y = box.position.y + 3
		if b.has("life"):
			b.life -= delta
		var reach := 6.0 if b.k == "b_hound" else 5.0
		if inv <= 0 and b.p.distance_to(heart) < reach:
			_hurt()
	hazards = hazards.filter(func(h): return h.warn > 0 or h.live > 0)
	bullets = bullets.filter(func(b): return b.get("life", 1.0) > 0 and Rect2(30, 20, 260, 180).has_point(b.p))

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
		"aim":
			aim_x += delta * (175.0 if e.has("boss") else 150.0)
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
	return Rect2(52 + i * 54, 159, 52, 18)

func _list_rect(i: int) -> Rect2:
	var step := minf(13.0, 56.0 / list.size())
	return Rect2(16, 84 + i * step, 288, step)

func _input(ev: InputEvent) -> void:
	if not (ev is InputEventMouseButton and ev.pressed):
		return
	var p: Vector2 = ev.position - main.off()
	match phase:
		"menu":
			for i in 4:
				if _menu_rect(i).grow(1).has_point(p):
					sel = i; main.sfx("select"); _picked.emit(i)
					return
		"list":
			for i in list.size():
				if _list_rect(i).has_point(p):
					main.sfx("select"); _picked.emit(i)
					return
		"text":
			if p.y < 150:
				_advance_text()
		"aim":
			if p.y < 150:
				_confirmed.emit()

func _draw() -> void:
	var f: Font = main.FONT
	var W := Color("#f4f0e8")
	var Y := Color("#ffd35a")
	var off: Vector2 = main.off()
	draw_rect(Rect2(-off, get_viewport_rect().size), Color("#0b0912"))
	for i in 9:
		var y := 8 + i * 8
		draw_rect(Rect2(fmod(t * (6 + i) + i * 70, 420) - 100, y, 100, 2), Color(0.4, 0.42, 0.7, 0.10))
	var sh := Vector2(rng.randf_range(-3, 3), rng.randf_range(-1, 1)) if shake > 0 and phase != "dodge" else Vector2.ZERO
	var bob := Vector2(0, round(sin(t * 1.8) * 2))
	if enemy_alpha > 0:
		draw_texture(tex["free" if freed else "enemy"], Vector2(124, 7) + sh + bob, Color(1, 1, 1, enemy_alpha))
	draw_string(f, Vector2(8, 14), e.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y if freed else W)
	if e.has("survive"):
		draw_string(f, Vector2(8, 28), "Dayan: %d/%d" % [mini(turn, e.survive), e.survive], HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7a70"))
	else:
		draw_rect(Rect2(8, 18, 60, 4), Color("#742c30"))
		draw_rect(Rect2(8, 18, 60.0 * enemy_hp / e.hp, 4), Color("#6fcf6a"))
		var label: String = "???" if echo == 0 else "Echo: " + str(e.echo[echo - 1])
		draw_string(f, Vector2(8, 34), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#8b86a8"))
	if popup_t > 0:
		draw_string(f, Vector2(198, 30 + popup_t * 8), popup, HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Color("#ff7a70"))

	if phase == "dodge":
		var r := box
		draw_rect(r, Color.BLACK)
		draw_rect(r.grow(1), W, false, 2)
		for h in hazards:
			if h.warn > 0:
				if int(t * 12) % 2 == 0:
					draw_rect(h.r, Color(1, 0.35, 0.3, 1.0), false, 1)
				draw_rect(h.r, Color(1, 0.3, 0.3, 0.38))
			else:
				draw_rect(h.r, Color("#f4f0e8"))
		if inv <= 0 or int(t * 14) % 2 == 0:
			draw_texture(tex["heart"], (heart - Vector2(3.5, 3.5)).round())
		for b in bullets:
			if (b.get("delay", 0.0) > 0 and not b.has("bounce")) or not box.grow(12).has_point(b.p):
				continue
			var tx: Texture2D = tex[b.k]
			var at: Vector2 = (b.p - tx.get_size() / 2).round()
			if b.get("flip", false):
				draw_texture_rect(tx, Rect2(at, Vector2(-tx.get_width(), tx.get_height())), false)
			else:
				draw_texture(tx, at)
	else:
		var panel := Rect2(8, 82, 304, 60)
		draw_rect(panel, Color.BLACK)
		draw_rect(panel.grow(-1), W, false, 2)
		if phase == "list":
			for i in list.size():
				draw_string(f, _list_rect(i).position + Vector2(0, 10), ("> " if i == sel else "  ") + str(list[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, 8, Y if i == sel else W)
		elif phase == "aim":
			draw_rect(Rect2(62, 100, 196, 24), Color("#1a1630"))
			draw_rect(Rect2(130, 100, 60, 24), Color("#3a3560"))
			draw_rect(Rect2(150, 100, 20, 24), Color("#d9902b"))
			draw_rect(Rect2(aim_x - 1, 96, 3, 32), W)
			draw_string(f, Vector2(0, 137), "A / dokun: vur!", HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Color("#8b86a8"))
		else:
			draw_multiline_string(f, Vector2(16, 97), msg.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, 290, 8, 4)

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
		draw_string(f, r.position + Vector2(0, 13), MENU[i], HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 8, c)
	if flash > 0:
		draw_rect(Rect2(-off, get_viewport_rect().size), Color(1, 0.95, 0.8, minf(flash, 1.0) * 0.5))
