class_name Office80MailCart
extends Prop
## The mailroom cart. Walk into it or give it a push and it rolls, squeaking,
## until it runs down or meets something.

const STEEL := "#6f7a66 r0.45"
const TUBING := "chrome"
const RUBBER := "#1c1a18 r0.8"
const PUSH := 1.1
const DRAG := 0.55
const FASTEST := 1.6
const WHEEL := 0.055

var speed := Vector3.ZERO

var _wheels: Array[Node3D] = [] # Each fork, with its wheel as the first child.
var _squeak: AudioStreamPlayer3D
var _near: Player


func _ready() -> void:
	remember()
	_build()
	_squeak = loop("loop_office80_mail_cart", Vector3(0, 0.1, 0), -8.0, 14.0)
	for end: float in [-1.0, 1.0]:
		handle("Push the cart", Vector3(0.5, 0.28, 0.1), Vector3(0, 0.95, 0.44 * end), _push)
		handle("Push the cart", Vector3(0.08, 0.5, 0.7), Vector3(0.27 * end, 0.4, 0), _push)
	var bumper := Area3D.new()
	bumper.collision_layer = 0
	bumper.collision_mask = 0xffff
	add_child(bumper)
	Blocks.add_shape(bumper, "Shape", Vector3(0.62, 1.0, 0.94), Vector3(0, 0.55, 0))
	bumper.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_near = body as Player
			set_physics_process(true))
	bumper.body_exited.connect(func(body: Node3D) -> void:
		if body == _near:
			_near = null)
	set_physics_process(false)


func _push(player: Player) -> void:
	var way := -player.camera.global_basis.z
	way.y = 0.0
	roll(way.normalized() * PUSH)
	sound("office80_tube_key", Vector3(0, 0.9, 0), -8.0, 0.6)


func roll(push: Vector3) -> void:
	speed = (speed + push).limit_length(FASTEST)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if _near != null: # Walking into it.
		var away := global_position - _near.global_position
		away.y = 0.0
		var wish := Input.get_vector(&"left", &"right", &"forward", &"back")
		var walk := Vector3(wish.x, 0, wish.y).rotated(Vector3.UP, _near.yaw)
		if walk.dot(away.normalized()) > 0.3 and _near.station == null and _near.seat == null and not _near.frozen:
			speed = speed.move_toward(walk * 1.3, delta * 5.0)
	speed = speed.move_toward(Vector3.ZERO, DRAG * delta)
	if speed.length() < 0.01:
		speed = Vector3.ZERO
		_squeak.stop()
		if _near == null:
			set_physics_process(false)
		return
	if not _squeak.playing:
		_squeak.play(randf() * 2.0)
	_squeak.volume_db = lerpf(-26.0, -8.0, clampf(speed.length() / 1.2, 0.0, 1.0))
	_squeak.pitch_scale = clampf(0.7 + speed.length() * 0.3, 0.7, 1.2)
	var hit := move_and_collide(speed * delta)
	if hit != null:
		var into := speed.dot(-hit.get_normal())
		speed = speed.bounce(hit.get_normal()) * 0.25 if into > 0.3 else speed.slide(hit.get_normal()) * 0.8
		speed.y = 0.0
		if into > 0.3:
			sound("office80_tube_thud", Vector3(0, 0.3, 0), -8.0, 0.75)
	var heading := global_basis.inverse() * speed
	for i: int in _wheels.size():
		if i < 2: # The front pair swivels to follow.
			_wheels[i].rotation.y = lerp_angle(_wheels[i].rotation.y, atan2(heading.x, heading.z), minf(delta * 5.0, 1.0))
		(_wheels[i].get_child(0) as Node3D).rotate_x(speed.length() * delta / WHEEL)


func _build() -> void:
	var weld := Office80Weld.new()
	# Frame: a hoop at each end, joined by rails.
	for end: float in [-1.0, 1.0]:
		var z := 0.36 * end
		var hoop := PackedVector3Array([Vector3(-0.215, 0.17, z), Vector3(-0.215, 0.86, z), Vector3(-0.215, 0.97, z + 0.07 * end), Vector3(0.215, 0.97, z + 0.07 * end), Vector3(0.215, 0.86, z), Vector3(0.215, 0.17, z)])
		weld.tube(Office80Weld.rounded(hoop, 0.06, 5), 0.0125, TUBING, 10)
		weld.tube(PackedVector3Array([Vector3(-0.11, 0.97, z + 0.07 * end), Vector3(0.11, 0.97, z + 0.07 * end)]), 0.0175, RUBBER, 12)
	for x: float in [-0.215, 0.215]:
		for high: float in [0.2, 0.62]:
			weld.tube(PackedVector3Array([Vector3(x, high, -0.36), Vector3(x, high, 0.36)]), 0.009, TUBING, 8)
	# Two steel trays, the upper one with dividers for sorted mail.
	for tray: Array in [[0.2, 0.09], [0.62, 0.16]]:
		var low: float = tray[0]
		var tall: float = tray[1]
		weld.box(Vector3(0.41, 0.012, 0.7), Vector3(0, low, 0), STEEL, Vector3.ZERO, 0.004)
		for side: float in [-1.0, 1.0]:
			weld.box(Vector3(0.008, tall, 0.7), Vector3(0.203 * side, low + tall / 2.0, 0), STEEL, Vector3.ZERO, 0.003)
			weld.box(Vector3(0.41, tall, 0.008), Vector3(0, low + tall / 2.0, 0.348 * side), STEEL, Vector3.ZERO, 0.003)
			weld.box(Vector3(0.014, 0.01, 0.71), Vector3(0.203 * side, low + tall, 0), STEEL, Vector3.ZERO, 0.004)
	for i: int in 4:
		weld.box(Vector3(0.395, 0.14, 0.005), Vector3(0, 0.695, -0.21 + i * 0.14), STEEL)
	weld.box(Vector3(0.2, 0.05, 0.004), Vector3(0, 0.72, 0.3535), "#2f6a66 r0.7", Vector3.ZERO, 0.0015)
	for tint: Array in [["#b5562a r0.7", -0.018], ["#c79a34 r0.7", -0.006], ["#2f6a66 r0.7", 0.006]]:
		weld.box(Vector3(0.1, 0.008, 0.003), Vector3(-0.1, 0.715 + float(tint[1]), 0.3535 + 0.003), tint[0])
	for x: float in [-0.19, 0.19]:
		for z: float in [-0.33, 0.33]:
			weld.cylinder(0.014, 0.05, Vector3(x, 0.165, z), TUBING)
	_fill(weld)
	part(weld.done(), Vector3.ZERO)
	words("MAIL", 0.03, Vector3(0.045, 0.72, 0.3575), Color("ece6d4"), "deco").visibility_range_end = 10.0
	for z: float in [0.33, -0.33]:
		for x: float in [-0.19, 0.19]:
			var fork := pivot(Vector3(x, 0.14, z))
			var wheel := pivot(Vector3(0, WHEEL - 0.14, -0.018), fork)
			var disc := Office80Weld.new()
			disc.lathe([Vector2(0.02, -0.011), Vector2(0.046, -0.011), Vector2(WHEEL, -0.006), Vector2(WHEEL, 0.006), Vector2(0.046, 0.011), Vector2(0.02, 0.011)] as Array[Vector2],
					Vector3.ZERO, RUBBER, Vector3(0, 0, 90), 20)
			disc.cylinder(0.022, 0.026, Vector3.ZERO, "#a89c80 r0.6", Vector3(0, 0, 90))
			for i: int in 5:
				disc.box(Vector3(0.024, 0.006, 0.05), Vector3.ZERO, "#a89c80 r0.6", Vector3(i * 36, 0, 0))
			part(disc.done(), Vector3.ZERO, wheel)
			var legs := Office80Weld.new()
			for side: float in [-1.0, 1.0]:
				legs.box(Vector3(0.003, 0.095, 0.024), Vector3(0.017 * side, -0.042, -0.009), TUBING, Vector3(-10, 0, 0))
			legs.box(Vector3(0.037, 0.004, 0.03), Vector3(0, 0.004, 0), TUBING)
			part(legs.done(), Vector3.ZERO, fork)
			_wheels.append(fork)


## Envelopes standing in the dividers, parcels below, and three things to read.
func _fill(weld: Office80Weld) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 1986
	var papers: Array[String] = ["#ece6d4 r0.9", "#e2d3a6 r0.9", "#d9c08a r0.9", "#f3efe2 r0.9", "#d8dfe0 r0.9"]
	for slot: int in 5:
		var z := -0.28 + slot * 0.14
		for i: int in dice.randi_range(7, 10):
			var size := Vector3(dice.randf_range(0.2, 0.3), dice.randf_range(0.11, 0.165), dice.randf_range(0.002, 0.006))
			weld.box(size, Vector3(dice.randf_range(-0.035, 0.035), 0.63 + size.y / 2.0, z - 0.05 + i * 0.011), papers[dice.randi() % 5],
					Vector3(-9, dice.randf_range(-2, 2), dice.randf_range(-2.5, 2.5)))
	for parcel: Array in [[Vector3(0.26, 0.12, 0.2), Vector3(-0.05, 0.267, 0.2), 8.0], [Vector3(0.2, 0.08, 0.26), Vector3(0.06, 0.247, -0.14), -12.0], [Vector3(0.15, 0.06, 0.1), Vector3(0.05, 0.318, -0.15), 20.0]]:
		weld.box(parcel[0], parcel[1], "#b08a5a r0.9", Vector3(0, parcel[2], 0), 0.004)
		var size: Vector3 = parcel[0]
		for band: Vector3 in [Vector3(size.x + 0.002, size.y + 0.002, 0.003), Vector3(0.003, size.y + 0.002, size.z + 0.002)]:
			weld.box(band, parcel[1], "#ece6d4 r0.9", Vector3(0, parcel[2], 0))
	var lid := Vector3(0, 0.801, 0)
	weld.box(Vector3(0.3, 0.008, 0.2), lid + Vector3(0.0, 0, 0.06), "#3a2c22 r0.5", Vector3(0, 4, 0), 0.003) # Clipboard
	weld.box(Vector3(0.09, 0.012, 0.02), lid + Vector3(-0.03, 0.007, -0.028), TUBING, Vector3(0, 4, 0), 0.004)
	for paper: Array in [["cart_route", Vector3(-0.055, 0.0075, 0.075), 0.04, 0.62], ["cart_union", Vector3(0.09, 0.0075, 0.09), -0.12, 0.8], ["cart_returned", Vector3(0.0, 0.0, -0.19), 0.09, 1.0]]:
		var sheet := Document.new()
		sheet.text = "office80_tubes/" + String(paper[0])
		sheet.position = lid + (paper[1] as Vector3)
		sheet.rotation.y = paper[2]
		add_child(sheet)


func capture() -> Dictionary:
	return {"x": position.x, "z": position.z}


func restore(state: Dictionary) -> void:
	position.x = float(state.get("x", position.x))
	position.z = float(state.get("z", position.z))
