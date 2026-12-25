extends LabFilesInside
## A tin saucer, taken from a boy in Ohio. Wound up, it flies round the aisle and comes home.

const HOME := Vector3(0.0, 0.085, 0.08)

var _toy: Node3D
var _key: Node3D
var _whirr: AudioStreamPlayer3D
var _flight := -1.0
var _wound := 0
var _toy_use: Interactable


func fill() -> void:
	straw(40, 0.05)
	_toy = crate.pivot(HOME, self)
	var art := LabFilesArt.new()
	art.lathe([Vector2(0.0, -0.025), Vector2(0.07, -0.022), Vector2(0.15, 0.0), Vector2(0.152, 0.004), Vector2(0.09, 0.028), Vector2(0.0, 0.036)], Vector3.ZERO, "#a02c22 r0.25 m0.4", Vector3.ZERO, 32)
	art.lathe([Vector2(0.154, -0.002), Vector2(0.157, 0.002), Vector2(0.154, 0.006)], Vector3.ZERO, "#e8dcb8 r0.3 m0.3", Vector3.ZERO, 32)
	art.lathe([Vector2(0.06, 0.03), Vector2(0.055, 0.052), Vector2(0.034, 0.07), Vector2(0.0, 0.077)], Vector3.ZERO, "#e8dcb8 r0.25 m0.3", Vector3.ZERO, 24)
	for i: int in 10:
		var a := TAU * i / 10
		art.ball(Vector3.ONE * 0.016, Vector3(cos(a) * 0.115, 0.0185, sin(a) * 0.115), "#f0c040 r0.3", Vector3.ZERO, 8)
	for i: int in 3:
		var a := TAU * i / 3
		art.cylinder(0.006, 0.03, Vector3(cos(a) * 0.06, -0.034, sin(a) * 0.06), "#a9adae r0.3 m0.85", Vector3.ZERO, 8)
	art.text("GARY", 0.013, Vector3(0, 0.0775, 0.001), "#26303a r0.5", "hand", Vector3(-90, 0, 0))
	crate.part(art.build(), Vector3.ZERO, _toy).visibility_range_end = 0
	_key = crate.pivot(Vector3(0, -0.012, 0.128), _toy)
	var key := LabFilesArt.new()
	key.cylinder(0.004, 0.03, Vector3(0, 0, 0.014), "#b08d4a r0.35 m0.85", Vector3(90, 0, 0), 8)
	key.lathe([Vector2(0.004, -0.002), Vector2(0.012, -0.002), Vector2(0.012, 0.002), Vector2(0.004, 0.002)], Vector3(-0.011, 0, 0.032), "#b08d4a r0.35 m0.85", Vector3(90, 0, 0), 12)
	key.lathe([Vector2(0.004, -0.002), Vector2(0.012, -0.002), Vector2(0.012, 0.002), Vector2(0.004, 0.002)], Vector3(0.011, 0, 0.032), "#b08d4a r0.35 m0.85", Vector3(90, 0, 0), 12)
	crate.part(key.build(), Vector3.ZERO, _key)
	_whirr = crate.loop("loop_lab_files_saucer", Vector3.ZERO, -8.0, 14.0, _toy)
	_toy_use = use("Wind the toy (1 of 3)", Vector3(0.34, 0.16, 0.32), HOME + Vector3(0, 0.02, 0), func(_player: Player) -> void:
		if _flight >= 0.0:
			return
		_wound += 1
		hear("lab_files_wind", -8.0, 0.9 + 0.1 * _wound)
		create_tween().tween_property(_key, "rotation:z", _key.rotation.z + TAU, 0.6)
		if _wound >= 3:
			_wound = 0
			_toy_use.prompt = "Wind the toy (1 of 3)"
			await get_tree().create_timer(0.8, false).timeout
			if crate.is_open:
				_flight = 0.0
				_whirr.play()
		else:
			_toy_use.prompt = "Wind the toy (%d of 3)" % (_wound + 1))
	_toy_use.name = "Toy"


func reach(on: bool) -> void:
	super(on)
	if not on and _toy != null:
		_land()


func _land() -> void:
	_flight = -1.0
	_toy.position = HOME
	_toy.rotation = Vector3.ZERO
	_whirr.stop()


## Out over the aisle, twice round, and back.
func _process(delta: float) -> void:
	if _flight < 0.0:
		return
	_flight += delta / 9.0
	if _flight >= 1.0:
		_land()
		hear("lab_files_tin", -8.0)
		return
	var out := smoothstep(0.0, 0.14, _flight) * (1.0 - smoothstep(0.86, 1.0, _flight))
	var turn := maxf(_flight - 0.1, 0.0) * TAU * 2.5
	var there := Vector3(sin(turn) * 0.9, 0.42 + sin(turn * 2.0) * 0.12, 0.72 + 0.12 * cos(turn))
	_toy.position = HOME.lerp(there, out) + Vector3(0, 0.12 * sin(PI * minf(out * 1.0, 1.0)), 0)
	_toy.rotation = Vector3(0.12 * sin(turn), _toy.rotation.y + delta * 7.0, 0.16 * cos(turn) * out)
	_whirr.pitch_scale = 0.85 + 0.25 * out
