class_name PierWheelSlide
extends Prop
## The Lighthouse Slide: riders sit on a mat at the top, on level 38, and really end up at
## the bottom, on level 35. The lamp in the lantern turns by itself, and the ladder inside
## the tower can be climbed for a look at it.

const TOP := 12.0 # Level 38's floor.
const PULL := 9.8
const RUB := 0.15
const CLIMB := 1.5 # Metres a second.
const RUNG := 0.3
const HIGHEST := 14.05

## How far along the chute the rider is, and how fast.
var along := 0.0
var speed := 0.0
var chute := PierWheelChute.new()
var seat: PierSeat
var ladder: PierSeat
var door: Door

var _wait := 0.0
var _drift := 0.0
var _lean := 0.0
var _landed := false
var _height := 1.6

var _mat: Node3D
var _head: Node3D
var _climber: Node3D
var _lamp: Node3D
var _rush: AudioStreamPlayer3D
var _wind: AudioStreamPlayer3D
var _tick: AudioStreamPlayer3D


func _ready() -> void:
	process_priority = -2
	_build_ride()
	_build_lamp()
	_build_foot()
	set_process(false)


# --- Sliding


func _sit(_by: Player = null) -> void:
	along = 0.12
	speed = 0.0
	_wait = 1.5
	_drift = 0.0
	_lean = 0.0
	_landed = false
	_mat.visible = true
	_put(0.0)


func _get_up() -> void:
	_mat.visible = false
	_rush.stop()
	_wind.stop()
	if along > 6.0:
		Pier.punch(self, "slide")


func _slide(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0 and not _landed:
			sound("pier_wheel_push", _mat.position, -6.0)
			speed = 0.9
			_rush.play()
			_wind.play()
		elif _wait <= 0.0:
			seat.leave()
		return
	if _landed:
		return
	var way := chute.way(along)
	# W lies back and goes faster, S drags both shoes.
	var tuck := -seat.stick().y
	var gain := PULL * (-way.y - RUB) - speed * speed * lerpf(0.055, 0.03, maxf(tuck, 0.0)) - 1.6 * maxf(-tuck, 0.0)
	if along < 1.6:
		gain = 1.1 # Shuffling over the edge.
	elif along > chute.end:
		gain = -speed * speed / (2.0 * maxf(chute.length - along, 0.05))
	speed = maxf(speed + gain * delta, 0.75)
	var was := along
	along += speed * delta
	if was < chute.end and along >= chute.end:
		sound("pier_wheel_land", _mat.position, 0.0)
		_rush.stop()
	if along >= chute.length - 0.02:
		along = chute.length
		_landed = true
		_wait = 0.7
		_wind.stop()


func _put(delta: float) -> void:
	var here := chute.point(along)
	var side := chute.way(along).cross(Vector3.UP).normalized()
	var press := speed * speed / 2.0 if chute.bends(along) else 0.0
	# The bend throws the rider at the outer boards, and they lean in.
	_drift = lerpf(_drift, clampf(press * 0.009, 0.0, 0.13), 1.0 - exp(-3.0 * delta))
	_lean = lerpf(_lean, clampf(press * 0.014, 0.0, PierWheelChute.BANK), 1.0 - exp(-4.0 * delta))
	var joint := absf(sin(along * PI / 0.45)) ** 12 * minf(speed, 6.0) * 0.0025
	_mat.position = here + side * _drift + Vector3.UP * joint
	_mat.basis = Basis.looking_at(chute.way(along))
	var ahead := chute.way(along + 0.5 + speed * 0.12)
	ahead.y = maxf(ahead.y * 0.85, -0.5)
	var facing := Basis.looking_at(ahead.normalized()) * Basis(Vector3.BACK, _lean) * Basis(Vector3.RIGHT, -0.12)
	_head.basis = facing if delta == 0.0 else _head.basis.orthonormalized().slerp(facing, 1.0 - exp(-9.0 * delta))
	_head.position = _mat.position + Vector3.UP * 0.7 - chute.way(along) * 0.12
	var share := clampf(speed / 6.0, 0.0, 1.0)
	_rush.pitch_scale = 0.55 + share * 0.65
	_rush.volume_db = lerpf(-20.0, -2.0, share)
	_wind.volume_db = lerpf(-40.0, -10.0, share)


# --- Climbing


func _climb(delta: float) -> void:
	var was := floori(_height / RUNG)
	_height = clampf(_height - ladder.stick().y * CLIMB * delta, 1.6, HIGHEST)
	if floori(_height / RUNG) != was:
		sound("pier_wheel_rung", _climber.position + Vector3.DOWN * 0.4, -10.0, randf_range(0.85, 1.15))
	_place_climber()


func _place_climber() -> void:
	# The ladder leans in with the tower. Every rung is a small heave.
	var sway := sin(_height / RUNG * PI)
	var up := _height / HIGHEST # There is less room for elbows near the lamp.
	_climber.position = Vector3(sway * 0.02, _height, lerpf(-0.86, -0.5, up))


func _process(delta: float) -> void:
	delta = minf(delta, 0.05)
	if seat.in_use():
		_slide(delta)
		if seat.in_use(): # They may have just got up.
			_put(delta)
	elif ladder.in_use():
		_climb(delta)
	_lamp.rotate_y(delta * 0.55)


func _wake() -> void:
	set_process(seat.in_use() or ladder.in_use() or _is_seen)


# --- Making it


var _is_seen := false


func _build_ride() -> void:
	_mat = pivot(Vector3.ZERO)
	rounded(Vector3(0.5, 0.03, 0.95), 0.012, Vector3(0, 0.025, -0.12), "#7c5f3d r1", _mat)
	rounded(Vector3(0.52, 0.06, 0.1), 0.028, Vector3(0, 0.06, -0.62), "#6f5538 r1", _mat) # The nose is curled over the feet.
	for x: float in [-0.17, 0.17]:
		tube([Vector3(x, 0.06, -0.5), Vector3(x, 0.17, -0.42), Vector3(x, 0.13, -0.2)], 0.013, "#a8503f r0.95", _mat) # Straps to hold on to.
	_mat.visible = false
	_head = pivot(Vector3.ZERO)
	seat = PierSeat.add(self, "Slide down", "W  Lie back     S  Drag your feet     Esc  Get off at the bottom", Vector3(1.9, 1.1, 0.24), Vector3(0, TOP + 0.8, 3.36), _head, Vector3.ZERO)
	seat.turn_limit = Vector2(120, 60)
	var out := Marker3D.new()
	out.name = "WayOut"
	add_child(out)
	out.position = Vector3(chute.point(chute.length).x, 0, PierWheelChute.OUT + PierWheelChute.SKID)
	out.rotation.y = PI
	seat.way_out = out
	seat.began.connect(func() -> void:
		_sit()
		_wake())
	seat.finished.connect(func() -> void:
		_get_up()
		_wake())
	handle("Take a mat and slide", Vector3(0.62, 0.56, 0.95), Vector3(1.75, TOP + 0.28, 3.7), func(player: Player) -> void: seat.use(player))
	_rush = loop("loop_pier_wheel_rush", Vector3.ZERO, -20.0, 22.0, _mat)
	_wind = loop("loop_pier_wheel_wind", Vector3.ZERO, -40.0, 12.0, _mat)


func _build_foot() -> void:
	door = Door.new()
	door.name = "Door"
	door.width = 0.83
	door.height = 2.06
	door.position = Vector3(0, 0, 1.72)
	add_child(door)
	# A plank door instead of the office kind.
	var hinge := door.get_child(0) as Node3D
	for node: Node in hinge.find_children("Leaf*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).visible = false
	for i: int in 5:
		rounded(Vector3(0.156, 2.0 if i != 3 else 1.93, 0.03), 0.006, Vector3(0.09 + i * 0.162, 1.02, 0), "pier_car_teal" if i != 1 else "#8c7b66 r0.92", hinge)
	for y: float in [0.3, 1.7]:
		box(Vector3(0.78, 0.1, 0.022), Vector3(0.415, y, -0.024), "#8c7b66 r0.92", hinge)
	ladder = PierSeat.add(self, "Climb the ladder", "W S  Climb     Esc  Let go", Vector3(0.55, 1.7, 0.2), Vector3(0, 1.1, -1.26), pivot(Vector3.ZERO), Vector3.ZERO)
	ladder.name = "Ladder"
	_climber = ladder.view.get_parent() as Node3D
	_place_climber()
	ladder.turn_limit = Vector2(170, 80)
	ladder.began.connect(func() -> void:
		_height = 1.6
		_place_climber()
		_wake())
	ladder.finished.connect(_wake)
	handle("Take a mat", Vector3(0.7, 1.15, 0.36), Vector3(-1.32, 0.62, 3.48), _take_mat)
	# Beside the ladder, wherever he stopped to rest on his way up with the oil.
	var years: Array[String] = ["W. Oake\nMay '58", "May '61\nlast one", "May '62", "May '70\nknees", "May '79", "May '87"]
	for i: int in years.size():
		var y := 2.7 + i * 1.75
		var note := words(years[i], 0.075, Vector3(0.0, y, -(1.75 - 0.7 * y / 13.0) + 0.066), Color(0.2, 0.17, 0.16, 0.85), "hand")
		note.rotation = Vector3(0.054, 0, deg_to_rad(sin(i * 2.0) * 5.0))
		note.position.x = 0.0 if i % 2 == 0 else 0.04
		note.visibility_range_end = 5.0


func _take_mat(player: Player) -> void:
	var mat := Held.new(&"coir_mat", "Coir mat", Vector3(0.5, 0.05, 0.9))
	mat.pose = Transform3D(Basis(Vector3.RIGHT, 1.25), Vector3(0.12, -0.42, -0.75))
	mat.mass = 1.5
	rounded(Vector3(0.5, 0.032, 0.86), 0.012, Vector3(0, 0.02, 0), "#7c5f3d r1", mat)
	rounded(Vector3(0.515, 0.036, 0.05), 0.01, Vector3(0, 0.02, 0.4), "#a8503f r0.95", mat)
	Hands.of(player).take(mat)


func _build_lamp() -> void:
	var middle := Vector3(0, 14.25, 0)
	const BRASS := "#a8874a r0.45 m0.6"
	const GLASS := "#ffdfae r0.1 g1.1 a0.55"
	cylinder(0.11, 0.62, middle + Vector3(0, -0.55, 0), "#4a4642 r0.6 m0.5")
	_lamp = pivot(middle)
	_lamp.name = "Lamp"
	# Two bullseye lenses back to back, in a brass frame on a turntable.
	var mold := PierWheelMold.new()
	mold.add(Shapes.lathe(PackedVector2Array([Vector2(0.2, 0), Vector2(0.24, 0.02), Vector2(0.24, 0.08), Vector2(0.14, 0.12)]), null), Transform3D(Basis.IDENTITY, Vector3(0, -0.36, 0)), BRASS)
	mold.add(Shapes.sphere(Vector3.ONE * 0.14, null, 12), Transform3D.IDENTITY, "#ffd9a0 g5")
	for side: float in [-1.0, 1.0]:
		var lens := Transform3D(Basis(Vector3.RIGHT, side * PI / 2.0), Vector3(0, 0, side * 0.15))
		for ring: Array in [[0.0, 0.055, 0.05], [0.065, 0.1, 0.035], [0.11, 0.14, 0.03], [0.15, 0.175, 0.025]]:
			mold.add(Shapes.lathe(PackedVector2Array([Vector2(ring[0], 0), Vector2(ring[1], 0), Vector2(ring[1], 0.008), Vector2(ring[0], ring[2])]), null), lens, GLASS)
		mold.add(Shapes.tube(PackedVector3Array(_circle(0.185)), 0.012, null, 8), lens, BRASS)
		mold.box(Vector3(0.02, 0.44, 0.3), Vector3(side * 0.192, 0, 0), BRASS)
		_beam(side)
	part(mold.made(), Vector3.ZERO, _lamp)
	var light := SpotLight3D.new()
	light.light_color = Color("ffcf90")
	light.light_energy = 4.0
	light.spot_range = 15.0
	light.spot_angle = 11.0
	light.light_specular = 0.2
	light.light_bake_mode = Light3D.BAKE_DISABLED
	light.distance_fade_enabled = true
	light.distance_fade_begin = 26.0
	light.rotation.x = deg_to_rad(-3)
	_lamp.add_child(light)
	_tick = loop("loop_pier_wheel_clockwork", middle, -14.0, 7.0)
	_tick.autoplay = true
	_tick.play()
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(middle - Vector3(14, 1.5, 14), Vector3(28, 3, 28))
	add_child(seen)
	seen.screen_entered.connect(func() -> void:
		_is_seen = true
		_wake())
	seen.screen_exited.connect(func() -> void:
		_is_seen = false
		_wake())


## A shaft of light in the dusty air, which only adds to what is behind it.
func _beam(side: float) -> void:
	const FAR := 9.0
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for turn: int in 3: # Crossed sheets look round from anywhere.
		var across := Vector3(cos(PI * turn / 3.0), sin(PI * turn / 3.0), 0)
		var corners: Array[Vector3] = [across * -0.16, across * 0.16, across * 1.3 + Vector3(0, 0, FAR), across * -1.3 + Vector3(0, 0, FAR)]
		var places: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.set_normal(across.cross(Vector3.BACK))
			tool.set_uv(places[i])
			tool.add_vertex(corners[i])
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://game/props/pier/wheel_beam.gdshader")
	tool.set_material(paint)
	var shaft := part(tool.commit(), Vector3(0, 0, side * 0.2), _lamp)
	shaft.rotation.y = 0.0 if side > 0.0 else PI
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _circle(radius: float) -> Array[Vector3]:
	var path: Array[Vector3] = []
	for i: int in 25:
		path.append(Vector3(sin(TAU * i / 24.0), 0, cos(TAU * i / 24.0)) * radius)
	return path
