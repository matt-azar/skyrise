class_name HauntedTrain
extends HauntedNursery
## A clockwork train on an oval of tin track. It goes into the tunnel with three
## cars. It does not always come out with three.

const HALF := Vector2(1.0, 0.66) # The oval, to the middle of the track.
const SPEED := 0.55 # Meters a second, freshly wound.
const GAP := 0.155
const TUNNEL := 0.75 # Where along the way it goes in, of 1.
const CARS: Array[String] = ["#7a2622 r0.4 m0.3", "#28503a r0.4 m0.3", "#a07a2a r0.4 m0.3", "#100e10 r0.25 m0.3"]

var spring := 0.0

var _way := 0.0 # Meters along the track.
var _long := 0.0
var _cars: Array[Node3D] = []
var _extra := false
var _laps := 0
var _table: PackedFloat32Array = []
var _run: AudioStreamPlayer3D


func _ready() -> void:
	var steps := 160
	_table.append(0.0)
	for i: int in steps:
		_long += _oval(float(i) / steps).distance_to(_oval(float(i + 1) / steps))
		_table.append(_long)
	_lay_track()
	_cars.append(_engine())
	for i: int in 4:
		_cars.append(_car(i))
	_run = loop("loop_" + N + "train", Vector3(0, 0.05, 0), -12.0, 10.0)
	handle("Wind up the train", Vector3(0.36, 0.24, 0.3), Vector3(0, 0.12, HALF.y), func(_by: Player) -> void: wind())
	_place()
	set_process(false)


func wind() -> void:
	sound("hotel_crank", Vector3(0, 0.05, HALF.y), -10.0, 1.4)
	spring = 1.0
	set_process(true)
	if await pause(0.5):
		sound(N + "whistle", Vector3(0, 0.1, 0), -10.0)
		if not _run.playing:
			_run.play()


func _process(delta: float) -> void:
	spring = maxf(spring - delta / 55.0, 0.0)
	var speed := SPEED * minf(spring * 4.0, 1.0)
	_run.pitch_scale = maxf(0.5 + 0.5 * speed / SPEED, 0.1)
	var before := fposmod(_way / _long, 1.0)
	_way += speed * delta
	var now := fposmod(_way / _long, 1.0)
	if before < TUNNEL and now >= TUNNEL:
		_laps += 1
	# Swapped while the last car's place is in the dark.
	var last := fposmod((_way - GAP * 4.0) / _long, 1.0)
	if absf(last - TUNNEL) < 0.012:
		_extra = _laps % 3 == 2
		_cars[4].visible = _extra
	_place()
	if spring <= 0.0:
		_run.stop()
		set_process(false)


func _place() -> void:
	for i: int in _cars.size():
		var along := fposmod(_way - i * GAP, _long)
		var at := _at(along)
		var ahead := _at(fposmod(along + 0.03, _long))
		_cars[i].position = Vector3(at.x, 0.016, at.y)
		_cars[i].rotation.y = atan2(ahead.x - at.x, ahead.y - at.y)
	_cars[4].visible = _extra


func _at(meters: float) -> Vector2:
	var i := clampi(_table.bsearch(meters), 1, _table.size() - 1)
	var t := (i - 1 + inverse_lerp(_table[i - 1], _table[i], meters)) / (_table.size() - 1)
	return _oval(t)


## A rounded oblong. 0 is the middle of the near side.
static func _oval(t: float) -> Vector2:
	var angle := t * TAU
	var way := Vector2(sin(angle), cos(angle))
	return Vector2(signf(way.x) * pow(absf(way.x), 0.72) * HALF.x, signf(way.y) * pow(absf(way.y), 0.72) * HALF.y)


func _lay_track() -> void:
	var root := pivot(Vector3.ZERO)
	for side: float in [-0.022, 0.022]:
		var rail: Array[Vector3] = []
		for i: int in 81:
			var at := _oval(i / 80.0)
			var way := (_oval(i / 80.0 + 0.002) - at).normalized()
			rail.append(Vector3(at.x - way.y * side, 0.014, at.y + way.x * side))
		tube(rail, 0.0028, "haunted_silver", root)
	for i: int in 60:
		var at := _oval(i / 60.0)
		var way := _oval(i / 60.0 + 0.002) - at
		box(Vector3(0.075, 0.006, 0.014), Vector3(at.x, 0.006, at.y), "#3a2a20 r0.8", root).rotation.y = atan2(way.x, way.y)
	# The tunnel is a shoebox with a hill painted on it.
	var spot := _oval(TUNNEL)
	var arch := PackedVector2Array([Vector2(-0.12, 0), Vector2(-0.055, 0), Vector2(-0.055, 0.1), Vector2(-0.03, 0.13), Vector2(0.03, 0.13), Vector2(0.055, 0.1), Vector2(0.055, 0), Vector2(0.12, 0), Vector2(0.12, 0.15), Vector2(0.07, 0.19), Vector2(-0.05, 0.2), Vector2(-0.12, 0.14)])
	part(HauntedShapes.prism(arch, 0.44, Blocks.material("#4a5638 r0.95")), Vector3(spot.x, 0, spot.y), root)
	for i: int in 5:
		part(HauntedShapes.sphere(Vector3(0.09, 0.07, 0.1), Blocks.material("#3c4a2e r1"), 8), Vector3(spot.x + sin(i * 2.2) * 0.07, 0.185, spot.y + (i - 2) * 0.09), root)
	for z: float in [-0.221, 0.221]:
		words("PIP'S HILL", 0.018, Vector3(spot.x, 0.16, spot.y + z), Color("e8dcc0"), "hand").rotation.y = 0.0 if z > 0.0 else PI
	# A station, and one passenger.
	var stop := Vector3(-0.42, 0, HALF.y - 0.15)
	rounded(Vector3(0.3, 0.03, 0.1), 0.004, stop + Vector3(0, 0.015, 0), "#8a7a5c r0.8", root)
	rounded(Vector3(0.2, 0.09, 0.06), 0.004, stop + Vector3(0, 0.075, -0.01), "#8c3a2c r0.7", root)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.06, 0), Vector2(0.06, 0), Vector2(0, 0.045)]), 0.24, Blocks.material("#2c3038 r0.7")), stop + Vector3(0, 0.12, -0.005), root).rotation.y = PI / 2.0
	part(loft([stop + Vector3(0.12, 0.03, 0.02), stop + Vector3(0.12, 0.06, 0.02), stop + Vector3(0.12, 0.072, 0.02)], [Vector2(0.011, 0.011), Vector2(0.007, 0.007), Vector2(0.002, 0.002)], Blocks.material("#1a1614 r0.8"), 8), Vector3.ZERO, root)
	ball(0.007, stop + Vector3(0.12, 0.078, 0.02), "#d8b89a r0.6", root)
	words("LAST STOP", 0.02, stop + Vector3(0, 0.1, 0.022), Color("efe2c4"), "serif_bold")
	fuse(root)


func _wheels(car: Node3D, long: float) -> void:
	for z: float in [-long * 0.32, long * 0.32]:
		for side: float in [-1.0, 1.0]:
			cylinder(0.014, 0.006, Vector3(side * 0.026, 0.014, z), "haunted_iron", car).rotation.z = PI / 2.0
	rounded(Vector3(0.05, 0.01, long), 0.003, Vector3(0, 0.024, 0), "haunted_iron", car)


func _engine() -> Node3D:
	var car := pivot(Vector3.ZERO)
	_wheels(car, 0.13)
	part(loft([Vector3(0, 0.052, 0.068), Vector3(0, 0.052, 0.066), Vector3(0, 0.052, -0.02)], [Vector2(0.018, 0.018), Vector2(0.023, 0.023), Vector2(0.023, 0.023)], Blocks.material("#1c2a30 r0.3 m0.4")), Vector3.ZERO, car)
	rounded(Vector3(0.054, 0.062, 0.045), 0.004, Vector3(0, 0.058, -0.04), "#1c2a30 r0.3 m0.4", car)
	rounded(Vector3(0.062, 0.006, 0.056), 0.002, Vector3(0, 0.091, -0.04), "#7a2622 r0.4 m0.3", car)
	lathe([Vector2(0.007, 0), Vector2(0.007, 0.022), Vector2(0.012, 0.032), Vector2(0.0, 0.032)], Vector3(0, 0.072, 0.048), "haunted_brass", car)
	ball(0.009, Vector3(0, 0.077, 0.015), "haunted_brass", car)
	ball(0.007, Vector3(0, 0.056, 0.07), "#ffd890 g1.5", car)
	fuse(car)
	return car


func _car(i: int) -> Node3D:
	var car := pivot(Vector3.ZERO)
	_wheels(car, 0.12)
	rounded(Vector3(0.05, 0.05, 0.12), 0.004, Vector3(0, 0.055, 0), CARS[i], car)
	if i < 3:
		rounded(Vector3(0.056, 0.008, 0.128), 0.004, Vector3(0, 0.084, 0), "#2a2624 r0.6", car)
		for z: float in [-0.038, 0.0, 0.038]:
			box(Vector3(0.052, 0.018, 0.022), Vector3(0, 0.062, z), "#ffd890 g0.7", car)
	else: # Black, with glass sides, plumes and a long narrow box.
		box(Vector3(0.053, 0.028, 0.09), Vector3(0, 0.06, 0), "#5a6470 r0.1", car)
		rounded(Vector3(0.056, 0.008, 0.128), 0.004, Vector3(0, 0.084, 0), "#100e10 r0.25", car)
		for x: float in [-0.022, 0.022]:
			for z: float in [-0.054, 0.054]:
				part(HauntedShapes.sphere(Vector3(0.012, 0.026, 0.012), Blocks.material("#181418 r0.9"), 8), Vector3(x, 0.1, z), car)
	fuse(car)
	return car
