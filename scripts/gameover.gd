extends Node2D
## Ölüm ekranı: kalp çatlar, dağılır ve karanlıktan biri Wren'le konuşur.

signal done

const VOICE := "???"
var main: Node
var from := Vector2(160, 110)
var killer := "ringer"
var t := 0.0
var shards: Array = []
var msg := ""
var shown := 0.0
var waiting := false
var cracked := false
var broken := false
var heart: Texture2D = preload("res://art/heart.png")

func _ready() -> void:
	_run()

func _lines() -> Array:
	var n: int = main.deaths
	var out: Array = []
	if main.state.flags.get("lyra_met", false):
		out = [["Wren... canım. Gözlerini aç.", "Seni bir kere bıraktım. Bir daha bırakmıyorum."],
			["Buradayım. Acele yok. Nefes al."],
			["Annen senden güçlüsünü görmedi. Kalk."]][(n - 1) % 3].duplicate()
	elif main.state.flags.get("ch2done", false):
		out = [["Wren. Ben buradayım. Bu sefer adımı biliyorsun.", "Kalk. Ben kalkamadım, sen kalkabilirsin."],
			["Düşmek ayıp değil. Orada kalmak beni bitirdi."],
			["Kanatlarım yanık ama seni taşırım. Hadi."]][(n - 1) % 3].duplicate()
	elif n <= 1:
		out = ["Wren... Wren, beni duyuyor musun?", "Fener henüz sönmedi. Sen de sönme."]
	elif n == 2:
		out = ["Yine mi buradasın? Korkma. Karanlık sandığın kadar derin değil."]
	elif n == 3:
		out = ["Ben de düşmüştüm, biliyor musun? Defalarca.", "Bir keresinde kalkmadım. O hatayı sen yapma."]
	else:
		out = ["Hâlâ pes etmedin. Annen gibisin."]
	var hints := {
		"ringer": "Çancı... Saldırma, önce dinle. Birinin eve dönmesini bekliyor.",
		"seamstress": "İğne uyarmadan vurmaz. Kırmızı çizgiyi izle.",
		"seeker": "O kız oyun oynadığını sanıyor. Oyunu kazanmasına izin ver.",
		"hunter": "Avcının oğlunun bir düdüğü vardı. Ormanda gizli bir patika ara.",
		"bellows": "Alev altından gelir. Yukarıda kal.",
		"canary": "Gaz büyümeden önce yer değiştir.",
		"ghorin": "Vagonun şeridini terk et. Kazma geri döner, unutma.",
		"ferryman": "Dalgada hep bir boşluk vardır.",
		"marrow": "Aynadaki mermiyi de say. Ortada bekleme.",
		"calder": "Onu yenmek zorunda değilsin. Yalnızca dayan.",
		"calder2": "Onu yenmek zorunda değilsin. Yalnızca dayan.",
		"squire": "Halkanın boşluğu nerede? Ona doğru yürü.",
		"chronicler": "Mürekkep bir uçtan yazılır. Öbür uca kaç.",
		"mothe": "O benim parçam. Güveleri peşinde döndür, düz kaçma.",
		"orsic": "Calder'ın ışığından ayrılma.",
		"calder3": "Kılıç sarkaç gibi döner. Ucunun altından geç.",
		"herald": "Koridor akıyor. Boşlukla birlikte süzül.",
		"headsman": "Balta inmeden kenara çekil, sonra kıvılcımın üstünden geç.",
		"aldric": "Dikenlerin kısa olanlarının üstünde bekle.",
		"hollow": "Onlar seni öldürmek istemiyor. Sadece hatırlanmak istiyorlar.",
	}
	out.append(hints.get(killer, "Bir dahaki sefere biraz daha dikkat."))
	out.append("Kalk, fenerci.")
	return out

func _run() -> void:
	main.music("")
	await _wait(0.8)
	cracked = true; main.sfx("hurt"); queue_redraw()
	await _wait(0.9)
	broken = true; main.sfx("strike")
	for i in 7:
		shards.append({"p": from, "v": Vector2.from_angle(TAU * i / 7.0 + 0.3) * randf_range(25, 55) + Vector2(0, -30)})
	await _wait(1.4)
	main.music("gameover")
	for line in _lines():
		msg = line; shown = 0.0; waiting = true
		while waiting:
			await get_tree().process_frame
	msg = ""
	done.emit()

func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func _process(delta: float) -> void:
	t += delta
	position = main.off()
	for s in shards:
		s.v.y += 90 * delta
		s.p += s.v * delta
	if shown < msg.length():
		var before := int(shown)
		shown = minf(shown + delta * 28.0, msg.length())
		if int(shown) / 2 != before / 2:
			main.sfx("text")
	if Input.is_action_just_pressed("ok"):
		_next()
	queue_redraw()

func _next() -> void:
	if not waiting:
		return
	if shown < msg.length():
		shown = msg.length()
	else:
		waiting = false

func _input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed:
		_next()

func _draw() -> void:
	var f: Font = main.FONT
	draw_rect(Rect2(-main.off(), get_viewport_rect().size), Color.BLACK)
	if not broken:
		draw_set_transform(from, 0, Vector2(2, 2))
		if cracked:
			draw_texture_rect_region(heart, Rect2(-5, -3.5, 3.5, 7), Rect2(0, 0, 3.5, 7))
			draw_texture_rect_region(heart, Rect2(1.5, -3.5, 3.5, 7), Rect2(3.5, 0, 3.5, 7))
		else:
			draw_texture(heart, Vector2(-3.5, -3.5))
		draw_set_transform(Vector2.ZERO)
	for s in shards:
		draw_rect(Rect2(s.p, Vector2(3, 3)), Color("#ffd35a"))
	if msg != "":
		var a := 0.5 + sin(t * 2.0) * 0.1
		draw_string(f, Vector2(0, 62), "Lyra" if main.state.flags.get("lyra_met", false) else "Moth" if main.state.flags.get("ch2done", false) else VOICE, HORIZONTAL_ALIGNMENT_CENTER, 320, 8, Color(1, 0.91, 0.66, a))
		draw_multiline_string(f, Vector2(30, 82), msg.substr(0, int(shown)), HORIZONTAL_ALIGNMENT_LEFT, 260, 8, 4, Color("#f4f0e8"))
		if shown >= msg.length() and int(t * 2) % 2 == 0:
			draw_rect(Rect2(157, 140, 6, 3), Color("#ffd35a"))
