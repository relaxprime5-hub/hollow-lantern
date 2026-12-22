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
var hazards: Array = []    # {r, warn, live, v} veya {c, rad, grow, warn, live, col}
var shards: Array = []
var parity := 0
var shield := Vector2.ZERO   # Calder'ın kalkanı (yoldaşlı savaşta)
var ally_t := 0.0
const SHIELD_R := 13.0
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
	if id == "aldric" and main.kills() <= 1:   # Calder yanında
		e = e.duplicate(); e["ally"] = 8
	enemy_hp = e.hp
	for n in ["heart", "b_bell", "b_note", "b_orb", "b_needle", "b_button", "b_acorn", "b_eye", "b_arrow", "b_hound",
			"b_ember", "b_feather", "b_pick", "b_rock", "b_drop", "b_skull", "b_sword", "minecart", "b_lance", "b_page", "b_moth", "b_spark", "b_void"]:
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
		if e.has("ally") and main.state.hp > 0 and not freed and enemy_hp > 1:
			# Calder öldürmez: son darbeyi oyuncuya bırakır
			enemy_hp = maxi(1, enemy_hp - int(e.ally))
			main.sfx("strike"); shake = 0.3
			await _text("Calder'ın kılıcı parladı. %s sarsıldı." % e.name)
		if e.has("survive"):
			if turn >= e.survive or main.state.hp <= 1:
				await _rescue()
				return
		elif main.state.hp <= 0:
			_finish("dead")
			return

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
	if e.has("nostrike"):
		await _text("Fener karanlığa vuramaz. Dinle.")
		return true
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

func _hazard(r: Rect2, warn: float, live: float, v := Vector2.ZERO) -> void:
	# v: hareketli tehlike (kürek, vagon); hareketliler kutuya kırpılmaz
	hazards.append({"r": r.intersection(box) if v == Vector2.ZERO else r, "warn": warn, "live": live, "v": v})

## Büyüyebilen daire tehlike (gaz bulutu, zehir birikintisi).
func _cloud(c: Vector2, rad: float, grow: float, warn: float, live: float, col: Color) -> void:
	hazards.append({"c": c, "rad": rad, "grow": grow, "warn": warn, "live": live, "col": col})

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
		"rings":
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
		"beams":
			spawn_t = 0.3 / s
			var c := B.get_center()
			for side in [0.0, PI]:
				_bullet("b_orb", c, Vector2.from_angle(turn * 1.3 + float(e.time - dodge_t) * 1.7 + side) * 46 * s, {"life": 1.6})
		"flames":
			spawn_t = 0.55 / s
			var col := clampf(heart.x + rng.randf_range(-20, 20), B.position.x + 7, B.end.x - 7)
			_hazard(Rect2(col - 6, B.position.y + B.size.y * 0.3, 12, B.size.y * 0.7), 0.5, 0.45)
		"embers":
			spawn_t = 0.22 / s
			_bullet("b_ember", Vector2(rx, B.end.y + 4), Vector2(0, -34 * s), {"wave": rng.randf() * TAU, "wx": 34.0, "life": 2.4})
		"feathers":
			spawn_t = 0.3 / s
			_bullet("b_feather", Vector2(rx, B.position.y - 6), Vector2(0, 30 * s), {"wave": rng.randf() * TAU, "wx": 70.0})
		"gas":
			spawn_t = 0.85 / s
			var c := heart if rng.randf() < 0.45 else Vector2(rx, ry)
			_cloud(c, 5.0, 9.0 * s, 0.7, 1.3, Color("#7fcf5a"))
		"picks":
			spawn_t = 0.9 / s
			var y := clampf(heart.y + rng.randf_range(-10, 10), B.position.y + 6, B.end.y - 6)
			# gider, yavaşlar ve geri döner
			_bullet("b_pick", Vector2(sx, y), Vector2(dir * 120, 0) * s, {"ax": -dir * 110.0 * s, "spin": 12.0 * dir, "life": 2.3 / s, "reach": 7.0})
		"rockfall":
			spawn_t = 0.95 / s
			var col := clampf(heart.x + rng.randf_range(-8, 8), B.position.x + 8, B.end.x - 8)
			_hazard(Rect2(col - 7, B.position.y, 14, B.size.y), 0.5, 0.0)
			_bullet("b_rock", Vector2(col, B.position.y - 30), Vector2(0, 100 * s), {"delay": 0.5, "reach": 7.5, "shatter": true})
		"carts":
			spawn_t = 1.1 / s
			var lane := clampi(int((heart.y - B.position.y) / (B.size.y / 3.0)), 0, 2)
			if rng.randf() < 0.25:
				lane = rng.randi_range(0, 2)
			var lh := B.size.y / 3.0
			var y := B.position.y + lane * lh
			_hazard(Rect2(B.position.x, y + 2, B.size.x, lh - 4), 0.6, 0.0)
			_hazard(Rect2(sx - 12 - 70 * dir, y + 4, 24, lh - 8), 0.6, 2.2, Vector2(150 * dir * s, 0))
		"tide":
			spawn_t = 1.0 / s
			var gap := rng.randf_range(B.position.y + 14, B.end.y - 14)
			var y := B.position.y + 3
			while y < B.end.y:
				if absf(y - gap) > 12:
					_bullet("b_drop", Vector2(sx, y), Vector2(dir * 46 * s, 0))
				y += 7.0
		"oars":
			spawn_t = 1.4 / s
			var down := rng.randf() < 0.5
			var w := B.size.x * 0.62
			var x := B.position.x if heart.x < B.get_center().x else B.end.x - w
			_hazard(Rect2(x, B.position.y, w, B.size.y), 0.45, 0.0)   # uyarı
			_hazard(Rect2(x, B.position.y if down else B.end.y - 4, w, 4), 0.45, B.size.y / (52.0 * s), Vector2(0, (52.0 if down else -52.0) * s))
		"whirl":
			spawn_t = 0.16 / s
			var a := float(e.time - dodge_t) * 3.4
			_bullet("b_drop", B.get_center(), Vector2.from_angle(a) * 42 * s, {"life": 1.8, "delay": 0.0})
		"skulls":
			spawn_t = 1.5 / s
			var c := heart
			for i in 5:
				var a := TAU * i / 5.0 + t
				_bullet("b_skull", c + Vector2.from_angle(a) * 34, Vector2.ZERO, {"orbit": c, "ang": a, "rad": 34.0, "shrink": 17.0 * s, "life": 1.9, "reach": 5.5})
		"mirror":
			spawn_t = 0.55 / s
			var y := clampf(heart.y + rng.randf_range(-16, 16), B.position.y + 4, B.end.y - 4)
			var my := B.get_center().y * 2 - y
			_bullet("b_orb", Vector2(B.position.x - 8, y), Vector2(44 * s, 0))
			_bullet("b_orb", Vector2(B.end.x + 8, my), Vector2(-44 * s, 0))
		"puddles":
			spawn_t = 0.7 / s
			var c := heart if rng.randf() < 0.55 else Vector2(rx, ry)
			_cloud(c, 4.0, 14.0 * s, 0.65, 0.9, Color("#b060d0"))
			if rng.randf() < 0.5:
				_bullet("b_skull", Vector2(sx, ry), Vector2(dir * 30 * s, 0))
		"cross":
			spawn_t = 1.0 / s
			var x := clampf(heart.x, B.position.x + 7, B.end.x - 7)
			var y := clampf(heart.y, B.position.y + 7, B.end.y - 7)
			_hazard(Rect2(x - 6, B.position.y, 12, B.size.y), 0.55, 0.2)
			_hazard(Rect2(B.position.x, y - 6, B.size.x, 12), 0.55, 0.2)
		"rain":
			spawn_t = 0.24 / s
			var slant := sin(float(e.time - dodge_t) * 1.4) * 40.0
			_bullet("b_sword", Vector2(rng.randf_range(B.position.x - 20, B.end.x + 20), B.position.y - 10), Vector2(slant, 92 * s))
		"lances":
			spawn_t = 0.75 / s
			var y := clampf(heart.y + rng.randf_range(-8, 8), B.position.y + 5, B.end.y - 5)
			_hazard(Rect2(B.position.x, y - 3, B.size.x, 6), 0.5, 0.0)
			_bullet("b_lance", Vector2(sx - dir * 6, y), Vector2(dir * 210 * s, 0), {"delay": 0.5, "reach": 5.0})
		"march":
			spawn_t = 1.8 / s
			var gap := rng.randi_range(0, 15)
			for i in 16:
				if posmod(i - gap, 16) < 3:
					continue
				var a := TAU * i / 16.0
				var c := B.get_center()
				_bullet("b_spark", c + Vector2.from_angle(a) * 52, Vector2.ZERO, {"orbit": c, "ang": a, "rad": 52.0, "shrink": 24.0 * s, "life": 2.0 / s, "reach": 4.5})
		"ink":
			spawn_t = 0.8 / s
			var y := clampf(heart.y + rng.randf_range(-12, 12), B.position.y + 5, B.end.y - 5)
			var w := B.size.x / 10.0
			var from_left := rng.randf() < 0.5
			for i in 10:
				var k := i if from_left else 9 - i
				if i % 5 != 4:   # kelime arası boşluk
					_hazard(Rect2(B.position.x + k * w, y - 4, w - 1, 8), 0.35 + i * 0.07, 0.45)
		"pages":
			spawn_t = 0.6 / s
			var from := Vector2(sx, B.position.y if rng.randf() < 0.5 else B.end.y)
			_bullet("b_page", from, (heart - from).normalized() * 55 * s, {"bounce": true, "life": 2.2, "spin": 6.0})
		"swarm":
			spawn_t = 0.42 / s
			var from := Vector2(rx, B.position.y - 6 if rng.randf() < 0.5 else B.end.y + 6)
			_bullet("b_moth", from, (heart - from).normalized() * 30 * s, {"home": 55.0, "life": 2.8, "reach": 4.5})
		"flare":
			spawn_t = 1.2 / s
			var c := Vector2(rx, ry)
			if c.distance_to(heart) < 22:
				c = B.get_center() * 2 - heart
			var skip := rng.randi_range(0, 11)
			for i in 12:
				if i != skip:
					_bullet("b_spark", c, Vector2.from_angle(TAU * i / 12.0) * 40 * s, {"delay": 0.45, "show": true, "life": 2.6, "reach": 4.5})
		"pyre":
			spawn_t = 1.15 / s
			parity = 1 - parity
			var w := B.size.x / 6.0
			for i in 6:
				if i % 2 == parity:
					_hazard(Rect2(B.position.x + i * w + 1, B.position.y, w - 2, B.size.y), 0.65, 0.3)
		"souls":
			spawn_t = 1.3 / s
			var to := heart
			var base := rng.randf() * TAU
			for i in 7:
				var from := to + Vector2.from_angle(base + TAU * i / 7.0) * 46
				_bullet("b_skull", from, (to - from).normalized() * 48 * s, {"delay": 0.4 + i * 0.07, "show": true, "life": 2.6})
		"chains":
			spawn_t = 0.95 / s
			var slope := 0.55 if rng.randf() < 0.5 else -0.55
			for i in 15:
				var x := B.position.x + i * B.size.x / 15.0
				var y := heart.y + (x - heart.x) * slope
				if y > B.position.y and y < B.end.y - 4:
					_hazard(Rect2(x, y - 3, B.size.x / 15.0 + 1, 6), 0.55, 0.3)
		"oath":
			spawn_t = 0.8 / s
			var pivot := Vector2(B.get_center().x, B.position.y - 6)
			if not bullets.any(func(b): return b.has("pend")):
				for i in range(2, 8):
					_bullet("b_sword", pivot, Vector2.ZERO, {"pend": pivot, "ph": 0.0, "rad": i * 9.0, "reach": 5.0})
			elif turn > 0:
				_bullet("b_spark", Vector2(sx, clampf(heart.y, B.position.y + 5, B.end.y - 5)), Vector2(dir * 40 * s, 0))
		"trumpet":
			spawn_t = 1.1 / s
			var from := Vector2(sx, ry)
			var aim := (heart - from).angle()
			for i in 5:
				_bullet("b_note", from, Vector2.from_angle(aim + (i - 2) * 0.3) * 50 * s)
		"corridor":
			spawn_t = 0.42 / s
			var gap := B.get_center().x + sin(float(e.time - dodge_t) * 1.7) * B.size.x * 0.28
			var x := B.position.x + 4
			while x < B.end.x:
				if absf(x - gap) > 14:
					_bullet("b_drop", Vector2(x, B.position.y - 6), Vector2(0, 40 * s), {"clip": true})
				x += 8.0
		"chop":
			spawn_t = 1.1 / s
			var x := clampf(heart.x, B.position.x + 10, B.end.x - 10)
			_hazard(Rect2(x - 9, B.position.y, 18, B.size.y), 0.55, 0.2)
			for d in [-1, 1]:
				_bullet("b_spark", Vector2(x + d * 9, B.end.y - 4), Vector2(d * 62 * s, 0), {"delay": 0.6})
		"vise":
			spawn_t = 1.7 / s
			var gap := clampf(heart.y + rng.randf_range(-12, 12), B.position.y + 13, B.end.y - 13)
			for side in [-1, 1]:
				var x := B.position.x - 5 if side < 0 else B.end.x - 1
				var v := Vector2(-side * 38 * s, 0)
				_hazard(Rect2(B.position.x if side < 0 else B.end.x - 4, B.position.y, 4, B.size.y), 0.45, 0.0)
				for r in [Rect2(x, B.position.y, 6, gap - 11 - B.position.y), Rect2(x, gap + 11, 6, B.end.y - gap - 11)]:
					if r.size.y > 0:
						_hazard(r, 0.45, B.size.x * 0.5 / (38 * s), v)
						hazards[-1]["wall"] = true
		"crownfall":
			spawn_t = 1.1 / s
			parity = 1 - parity
			var w := B.size.x / 8.0
			for i in 8:
				var h := B.size.y * (0.75 if i % 2 == parity else 0.3)
				_hazard(Rect2(B.position.x + i * w + 1, B.end.y - h, w - 2, h), 0.6, 0.3)
		"judgement":
			spawn_t = 1.2 / s
			var c := heart
			for i in 15:
				var x := B.position.x + i * B.size.x / 15.0
				for slope in [-0.7, 0.7]:
					var y: float = c.y + (x - c.x) * slope
					if y > B.position.y and y < B.end.y - 4:
						_hazard(Rect2(x, y - 3, B.size.x / 15.0 + 1, 6), 0.6, 0.25)
		"scepter":
			spawn_t = 0.9 / s
			var c := B.get_center()
			if not bullets.any(func(b): return b.has("breathe")):
				for i in 5:
					_bullet("b_orb", c + Vector2(50, 0).rotated(TAU * i / 5.0), Vector2.ZERO, {"orbit": c, "ang": TAU * i / 5.0, "rad": 50.0, "shrink": 0.0, "breathe": 0.0})
			else:
				_bullet("b_spark", Vector2(sx, ry), (heart - Vector2(sx, ry)).normalized() * 36 * s)
		"void":
			spawn_t = 0.38 / s
			var from := Vector2(rx, B.position.y - 8 if rng.randf() < 0.5 else B.end.y + 8) if rng.randf() < 0.6 else Vector2(sx, ry)
			var dv := (heart - from).normalized()
			_bullet("b_void", from, dv * 14 * s, {"ax": dv.x * 40.0, "a": dv.y * 40.0, "life": 2.6})
		"whisper":
			spawn_t = 0.55 / s
			parity = 1 - parity
			var x := B.position.x - 8 if parity == 0 else B.end.x + 8
			_bullet("b_page", Vector2(x, ry), Vector2((44 if parity == 0 else -44) * s, 0), {"wave": rng.randf() * TAU})
		"eclipse":
			spawn_t = 1.5 / s
			parity = 1 - parity
			if parity == 0:
				_cloud(B.get_center(), 5.0, 26.0 * s, 0.6, 0.9, Color("#6a4ab0"))
			else:
				for c in [B.position, B.end, Vector2(B.end.x, B.position.y), Vector2(B.position.x, B.end.y)]:
					_cloud(c, 8.0, 34.0 * s, 0.6, 0.9, Color("#6a4ab0"))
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
			var hit := false
			if h.has("c"):
				h.rad += h.grow * delta
				hit = heart.distance_to(h.c) < h.rad
			else:
				h.r.position += h.v * delta
				hit = h.r.grow(1).has_point(heart) and box.has_point(heart)
			if h.live > 0 and inv <= 0 and hit:
				_hurt()
	bullets.append_array(shards)
	shards.clear()
	for b in bullets:
		if b.get("delay", 0.0) > 0:
			b.delay -= delta
			continue
		b.v.y += b.a * delta
		if b.has("ax"):
			b.v.x += b.ax * delta
		if b.has("breathe"):
			b.breathe += delta
			b.rad = 28.0 + cos(b.breathe * 2.2) * 22.0
		if b.has("orbit"):
			b.ang += 1.6 * delta
			b.rad = maxf(0.0, b.rad - b.shrink * delta)
			b.p = b.orbit + Vector2.from_angle(b.ang) * b.rad
		if b.has("pend"):
			b.ph += 2.2 * delta
			var a: float = sin(b.ph) * 1.25
			b.p = b.pend + Vector2(sin(a), cos(a)) * b.rad
		if b.has("home"):
			b.v = b.v.move_toward((heart - b.p).normalized() * 40.0, b.home * delta)
		b.p += b.v * delta
		if b.has("wave"):
			b.wave += delta * 5.0
			if b.has("wx"):
				b.p.x += sin(b.wave) * b.wx * delta
			else:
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
		var reach: float = b.get("reach", 6.0 if b.k == "b_hound" else 5.0)
		if inv <= 0 and b.p.distance_to(heart) < reach:
			_hurt()
		if b.has("shatter") and b.p.y > box.end.y - 6:
			b["life"] = 0.0
			for i in [-1, 1]:
				shards.append({"p": b.p, "v": Vector2(i * 42, -30), "k": "b_drop", "a": 90.0, "life": 0.8})
	if e.has("ally"):
		ally_t += delta
		shield = box.get_center() + Vector2(cos(ally_t * 1.3) * box.size.x * 0.28, sin(ally_t * 2.1) * box.size.y * 0.25)
		bullets = bullets.filter(func(b): return b.p.distance_to(shield) > SHIELD_R)
	hazards = hazards.filter(func(h): return h.warn > 0 or h.live > 0)
	bullets = bullets.filter(func(b): return b.get("life", 1.0) > 0)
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
		if not e.has("nostrike"):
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
			if h.has("c"):
				if h.warn > 0:
					draw_arc(h.c, h.rad + 3, 0, TAU, 20, Color(h.col, 1.0 if int(t * 12) % 2 == 0 else 0.4), 1.0)
				else:
					draw_circle(h.c, h.rad, Color(h.col, 0.75))
			elif h.v != Vector2.ZERO:
				if h.warn <= 0:
					var vis: Rect2 = h.r.intersection(box)
					if vis.has_area():
						if h.v.x != 0 and not h.has("wall"):
							draw_texture_rect(tex["minecart"], h.r.grow(2), false)
						else:
							draw_rect(vis, Color("#c8a070"))
			elif h.warn > 0:
				if int(t * 12) % 2 == 0:
					draw_rect(h.r, Color(1, 0.35, 0.3, 1.0), false, 1)
				draw_rect(h.r, Color(1, 0.3, 0.3, 0.38))
			else:
				draw_rect(h.r, Color("#f4f0e8"))
		if e.has("ally"):
			draw_circle(shield, SHIELD_R, Color(1, 0.83, 0.35, 0.22))
			draw_arc(shield, SHIELD_R, 0, TAU, 24, Color("#ffd35a"), 1.0)
		if inv <= 0 or int(t * 14) % 2 == 0:
			draw_texture(tex["heart"], (heart - Vector2(3.5, 3.5)).round())
		for b in bullets:
			if (b.get("delay", 0.0) > 0 and not b.has("show")) or not box.grow(2.0 if b.has("orbit") or b.has("pend") or b.has("clip") else 12.0).has_point(b.p):
				continue
			var tx: Texture2D = tex[b.k]
			var at: Vector2 = (b.p - tx.get_size() / 2).round()
			if b.has("spin"):
				draw_set_transform(b.p, t * b.spin)
				draw_texture(tx, -tx.get_size() / 2)
				draw_set_transform(Vector2.ZERO)
			elif b.get("flip", false):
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
