extends Node2D
## Vertical slice kamar Chapter 1 (aset pixel baru, skala terkunci 480x270).
## Jalan A/D atau panah, E interaksi terdekat: pintu, kasur, meja teh, HP.

const A := "res://assets/kamar_baru/"
const FLOOR_Y := 248.0
const X_MIN := 56.0
const X_MAX := 400.0
const SPEED := 62.0

var player: AnimatedSprite2D
var shadow: Sprite2D
var door: Sprite2D
var rain: AnimatedSprite2D
var sitting: AnimatedSprite2D
var bed_front: Sprite2D
var bed_dip: Sprite2D
var hint: Label
var state := "idle"
var door_open := false
var door_t := 0.0
var busy_until := 0.0

const DOOR_FRAMES := [
	"pintu-tertutup.png", "pintu-seperempat-terbuka.png",
	"pintu-setengah-terbuka.png", "pintu-tiga-perempat-terbuka.png",
	"pintu-terbuka-penuh.png",
]

func _tex(name: String) -> Texture2D:
	return load(A + name)

func _frames(names: Array, fps: float) -> SpriteFrames:
	var sf := SpriteFrames.new()
	sf.add_animation("play")
	sf.set_animation_speed("play", fps)
	sf.set_animation_loop("play", true)
	for n in names:
		sf.add_frame("play", _tex(n))
	return sf

func _ready() -> void:
	DisplayServer.window_set_size(Vector2i(1280, 720))
	scale = Vector2(640.0 / 480.0, 360.0 / 270.0)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var bg := Sprite2D.new()
	bg.texture = _tex("kamar.png")
	bg.centered = false
	add_child(bg)

	door = Sprite2D.new()
	door.centered = false
	door.position = Vector2(0, 20)
	door.texture = _tex(DOOR_FRAMES[0])
	add_child(door)

	var rain_names: Array = []
	for i in 12:
		rain_names.append("hujan_%02d.png" % i)
	rain = AnimatedSprite2D.new()
	rain.centered = false
	rain.position = Vector2(388, 18)
	rain.sprite_frames = _frames(rain_names, 11.0)
	add_child(rain)
	rain.play("play")

	shadow = Sprite2D.new()
	shadow.texture = _tex("bayangan-sedang.png")
	shadow.centered = false
	add_child(shadow)

	player = AnimatedSprite2D.new()
	player.centered = false
	player.position = Vector2(285, FLOOR_Y - 176)
	var idle_names: Array = []
	for i in 8:
		idle_names.append("idle_%02d.png" % i)
	player.sprite_frames = _frames(idle_names, 5.5)
	add_child(player)
	player.play("play")

	sitting = AnimatedSprite2D.new()
	sitting.centered = false
	sitting.position = Vector2(140, FLOOR_Y - 176)
	sitting.sprite_frames = _frames(["duduk_02.png", "duduk_03.png"], 0.45)
	sitting.visible = false
	add_child(sitting)

	bed_dip = Sprite2D.new()
	bed_dip.centered = false
	bed_dip.position = Vector2(158, 192)
	bed_dip.texture = _tex("lekukan-kasur.png")
	bed_dip.visible = false
	add_child(bed_dip)

	bed_front = Sprite2D.new()
	bed_front.centered = false
	bed_front.texture = _tex("kasur-depan.png")
	bed_front.visible = false
	add_child(bed_front)

	hint = Label.new()
	hint.position = Vector2(10, 252)
	hint.add_theme_font_size_override("font_size", 11)
	hint.text = "A/D jalan · E interaksi"
	add_child(hint)

func _set_anim(names: Array, fps: float, loop := true) -> void:
	var sf := _frames(names, fps)
	sf.set_animation_loop("play", loop)
	player.sprite_frames = sf
	player.play("play")

func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	# pintu berayun lewat keyframe gambar
	var target := 1.0 if door_open else 0.0
	if door_t != target:
		door_t = move_toward(door_t, target, delta * 1.8)
		var idx := clampi(roundi(door_t * 4.0), 0, 4)
		door.texture = _tex(DOOR_FRAMES[idx])

	if state == "sitting":
		hint.text = "E berdiri"
		return
	if now < busy_until:
		return

	var dir := 0.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		dir -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		dir += 1.0

	if dir != 0.0:
		if state != "walk":
			state = "walk"
			_set_anim(["walk_00.png", "walk_01.png", "walk_02.png", "walk_03.png"], 6.25)
		player.flip_h = dir < 0.0
		player.position.x = clampf(player.position.x + dir * SPEED * delta, X_MIN, X_MAX)
	elif state != "idle":
		state = "idle"
		var idle_names: Array = []
		for i in 8:
			idle_names.append("idle_%02d.png" % i)
		_set_anim(idle_names, 5.5)

	shadow.position = Vector2(player.position.x + 8, FLOOR_Y - 4)
	_update_hint()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_E:
		var now := Time.get_ticks_msec() / 1000.0
		if state == "sitting":
			state = "idle"
			sitting.visible = false
			sitting.stop()
			bed_front.visible = false
			bed_dip.visible = false
			player.visible = true
			shadow.visible = true
			player.position.x = 150.0
			busy_until = now + 0.4
		elif now >= busy_until:
			_interact(now)

func _zone() -> String:
	var x := player.position.x
	if x < 110.0:
		return "pintu"
	if x < 190.0:
		return "kasur"
	if x > 240.0 and x < 330.0:
		return "teh"
	if x >= 330.0:
		return "hp"
	return ""

func _update_hint() -> void:
	match _zone():
		"pintu": hint.text = "E " + ("tutup pintu" if door_open else "buka pintu")
		"kasur": hint.text = "E duduk di kasur"
		"teh": hint.text = "E minum teh"
		"hp": hint.text = "E cek HP"
		_: hint.text = "A/D jalan · E interaksi"

func _interact(now: float) -> void:
	match _zone():
		"pintu":
			door_open = not door_open
			busy_until = now + 0.6
		"kasur":
			state = "sitting"
			player.visible = false
			shadow.visible = false
			sitting.visible = true
			sitting.play("play")
			bed_front.visible = true
			bed_dip.visible = true
			busy_until = now + 0.6
		"teh":
			_set_anim(["teh_00.png", "teh_01.png", "teh_02.png", "teh_03.png"], 2.2, false)
			state = "busy"
			busy_until = now + 1.9
		"hp":
			_set_anim(["hp_00.png", "hp_01.png", "hp_02.png", "hp_03.png"], 2.2, false)
			state = "busy"
			busy_until = now + 1.9
