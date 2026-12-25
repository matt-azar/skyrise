extends Prop
## The dish outside. It turns to where the east console points it, and there is a
## crank on its foot for anyone who is out here anyway. A beacon stands on top.

const HUB := Vector3(0, 3.1, 0)
const REACH := 2.3
const CRANK := 5.0 # Degrees a turn.

var _yoke: Node3D
var _bowl: Node3D
var _crank: Node3D
var _beam: MeshInstance3D
var _motor: AudioStreamPlayer3D
var _on := StandardMaterial3D.new()
var net: MoonControl


func _ready() -> void:
	const WHITE := "#e4e6e0 r0.55"
	const METAL := "#b4b9bb r0.38 m0.75"
	_yoke = pivot(HUB)
	cylinder(0.42, 0.3, Vector3(0, -0.35, 0), "#8fa392 r0.5", _yoke)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.16, 1.0, 0.36), 0.05, Vector3(side * 0.42, 0.1, 0), WHITE, _yoke)
		cylinder(0.17, 0.08, Vector3(side * 0.53, 0.42, 0), "#d2571e r0.5", _yoke).rotation.z = PI / 2.0
	_bowl = pivot(Vector3(0, 0.42, 0), _yoke)
	var dish := pivot(Vector3(0, 0, 0.35), _bowl)
	dish.rotation.x = PI / 2.0
	var front: PackedVector2Array = []
	for i: int in 11: # Up the back and down the front, so both sides show.
		var r := REACH * i / 10.0
		front.append(Vector2(r, r * r * 0.155 - 0.05))
	front.append(Vector2(REACH + 0.03, REACH * REACH * 0.155 - 0.01))
	for i: int in range(10, -1, -1):
		var r := REACH * i / 10.0
		front.append(Vector2(r, r * r * 0.155 + 0.0))
	part(Shapes.lathe(front, Blocks.material(WHITE), 40), Vector3.ZERO, dish)
	for i: int in 12:
		var rib := pivot(Vector3.ZERO, dish)
		rib.rotation.y = TAU * i / 12.0
		var path: Array[Vector3] = []
		for k: int in 6:
			var r := 0.3 + (REACH - 0.32) * k / 5.0
			path.append(Vector3(0, r * r * 0.155 - 0.075, r))
		tube(path, 0.022, METAL, rib)
	cylinder(0.32, 0.4, Vector3(0, -0.16, 0), "#8fa392 r0.5", dish)
	for i: int in 3: # What holds the horn at the middle of things.
		var turn := TAU * i / 3.0 + 0.5
		tube([Vector3(sin(turn) * 1.7, 0.45, cos(turn) * 1.7), Vector3(sin(turn) * 0.09, 1.62, cos(turn) * 0.09)], 0.018, METAL, dish)
	lathe([Vector2(0, 1.5), Vector2(0.13, 1.5), Vector2(0.08, 1.66), Vector2(0.08, 1.8), Vector2(0, 1.8)], Vector3.ZERO, "#c98f2e r0.28 m0.9", dish)
	# The beacon, on a mast up from the hub, behind the bowl.
	cylinder(0.025, 2.5, Vector3(0, 1.4, -0.55), METAL, _yoke)
	var bulb := SphereMesh.new()
	bulb.radius = 0.11
	bulb.height = 0.2
	_on.albedo_color = Color("ff6a20")
	_on.emission_enabled = true
	_on.emission = Color("ff5a18")
	bulb.material = _on
	_beam = part(bulb, Vector3(0, 2.72, -0.55), _yoke)
	# The crank
	rounded(Vector3(0.34, 0.42, 0.24), 0.03, Vector3(0, 1.0, 0.52), WHITE)
	words("BY HAND", 0.05, Vector3(0, 1.15, 0.645), Color("2a2d2e"), "sign")
	_crank = pivot(Vector3(0, 0.98, 0.65))
	box(Vector3(0.03, 0.2, 0.02), Vector3(0, 0.08, 0.02), METAL, _crank)
	cylinder(0.022, 0.1, Vector3(0, 0.16, 0.07), "#d2571e r0.5", _crank).rotation.x = PI / 2.0
	handle("Turn the dish by hand", Vector3(0.4, 0.5, 0.4), Vector3(0, 1.0, 0.7), func(_who: Player) -> void:
		if net != null:
			net.steer(net.dish_goal + Vector2(CRANK, 0))
			create_tween().tween_property(_crank, "rotation:z", _crank.rotation.z - TAU, 0.9).set_trans(Tween.TRANS_SINE)).name = "Crank"
	_motor = loop("loop_moon_control_servo", HUB, 2.0, 26.0)
	MoonBase.outdoors(self)
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			net.changed.connect(_on_changed)
			_on_changed(&"dish"))


func _on_changed(what: StringName) -> void:
	if what != &"dish":
		return
	_yoke.rotation.y = PI - deg_to_rad(net.dish.x) - rotation.y
	_bowl.rotation.x = -deg_to_rad(net.dish.y)
	var moving := net.dish != net.dish_goal
	if moving != _motor.playing:
		_motor.playing = moving


func _process(_delta: float) -> void:
	if net == null:
		return
	var flash := net.beacon and fmod(Time.get_ticks_msec() / 1000.0, 2.0) < 0.16
	_on.emission_energy_multiplier = 5.0 if flash else 0.05
