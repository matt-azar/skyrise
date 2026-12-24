extends Prop
## Behind the scenes: one shaft and a wall of gears that move every figure on the
## ride, spare flats, and an oil can that is never empty.

const OILED := 240.0 # Seconds until it squeaks again.
const TRAIN: Array[Array] = [ # y, z, diameter and turns a second of each gear on the wall
	[0.56, -14.0, 0.6, 0.1], [1.061, -13.65, 0.7, -0.0857], [1.429, -13.21, 0.52, 0.1154], [0.954, -12.783, 0.84, -0.0714],
	[0.398, -12.487, 0.5, 0.12], [0.844, -12.112, 0.74, -0.0811], [0.35, -11.803, 0.5, 0.12],
]

var _gears: Array[Node3D] = []
var _hum: AudioStreamPlayer3D
var _near := false
var _speed := 0.0
var _running := false
var _oil_left := 0.0
var _can: Node3D


func _ready() -> void:
	for about: Array in TRAIN:
		var hub := pivot(Vector3(-6.30 - 0.03 * (_gears.size() % 2), about[0], about[1]))
		hub.rotation.y = -PI / 2.0
		var gear := part(PierMoonFlats.gear(roundi(float(about[2]) * 28.0)), Vector3.ZERO, hub)
		gear.scale = Vector3(about[2], about[2], 0.5)
		_gears.append(gear)
		var pin := cylinder(0.02, 0.2, hub.position + Vector3(0.06, 0, 0), "pier_car_iron")
		pin.rotation.z = PI / 2.0
	_stack_flats()
	_can = pivot(Vector3(-6.98, 0.87, -14.52))
	lathe([Vector2(0.0, 0.0), Vector2(0.055, 0.0), Vector2(0.055, 0.06), Vector2(0.02, 0.10), Vector2(0.009, 0.13)], Vector3.ZERO, "#5b6a5c r0.4 m0.6", _can)
	tube([Vector3(0, 0.12, 0), Vector3(0.05, 0.2, 0), Vector3(0.17, 0.25, 0)], 0.005, "#8d8d88 r0.3 m0.8", _can)
	var oil := handle("Oil the gears", Vector3(0.3, 0.3, 0.3), Vector3(0.05, 0.12, 0), _oil, _can)
	oil.name = "OilCan"
	_hum = loop("loop_pier_moon_gears", Vector3(-6.3, 1.3, -12.6), -12.0, 7.0)
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var ride := PierMoonRide.of(self)
	if ride == null:
		return
	ride.woken.connect(func(near: bool) -> void:
		_near = near
		set_process(near))
	ride.ran.connect(func(running: bool) -> void:
		_running = running
		set_process(_near))


## Spare scenery against the wall, painted sides mostly inward.
func _stack_flats() -> void:
	var tools: Dictionary[String, SurfaceTool] = {}
	var stack: Array[Array] = [["chimney", Vector3(-7.72, 0.0, -11.1), 90.0, 0.0, 1.25], ["mushroom_a", Vector3(-7.74, 0.0, -11.35), 90.0, 0.0, 1.0], ["star_boy", Vector3(-7.6, 0.42, -10.95), 80.0, 14.0, 0.9],
			["girl", Vector3(-7.77, 0.0, -13.05), 90.0, 0.0, 1.0], ["lighthouse", Vector3(-7.70, 0.0, -11.9), -90.0, 0.0, 1.05]]
	for flat: Array in stack:
		var sheet: String = PierMoonFlats.about(flat[0]).sheet
		if not tools.has(sheet):
			tools[sheet] = PierMoonFlats.start()
		var turned := Basis(Vector3.BACK, -0.07 if flat[2] > 0.0 else -0.07) * Basis(Vector3.UP, deg_to_rad(flat[2])) * Basis(Vector3.BACK, deg_to_rad(flat[3]))
		PierMoonFlats.cut(tools[sheet], flat[0], Transform3D(turned.scaled(Vector3.ONE * float(flat[4])), flat[1]))
	for sheet: String in tools:
		tools[sheet].set_material(PierMoonFlats.lit(sheet))
		part(tools[sheet].commit(), Vector3.ZERO)


func _oil(_player: Player) -> void:
	sound("pier_moon_oil", _can.position, -6.0)
	_oil_left = OILED
	_hum.volume_db = -20.0
	_hum.pitch_scale = 1.0
	var tip := create_tween().set_trans(Tween.TRANS_SINE)
	tip.tween_property(_can, "rotation:z", -0.6, 0.25)
	tip.tween_interval(0.5)
	tip.tween_property(_can, "rotation:z", 0.0, 0.3)


func is_oiled() -> bool:
	return _oil_left > 0.0


func _process(delta: float) -> void:
	_speed = move_toward(_speed, (1.25 if is_oiled() else 1.0) if _running else 0.0, delta * 0.6)
	if _oil_left > 0.0:
		_oil_left -= delta
		if _oil_left <= 0.0:
			_hum.volume_db = -12.0
	if _speed > 0.0 and not _hum.playing:
		_hum.play()
	elif _speed == 0.0 and _hum.playing:
		_hum.stop()
	if _speed == 0.0 and not _running:
		set_process(false)
	for i: int in _gears.size():
		_gears[i].rotation.z += _speed * delta * TAU * float(TRAIN[i][3])
