extends Prop
## The dish outside. It turns to where the east console points it, and there is a
## crank on its foot for anyone who is out here anyway. A beacon stands on top.

const HUB := Vector3(0, 3.1, 0)
const CRANK := 5.0 # Degrees a turn.

var _yoke: Node3D
var _bowl: Node3D
var _crank: Node3D
var _beam: MeshInstance3D
var _motor: AudioStreamPlayer3D
var _on := StandardMaterial3D.new()
var net: MoonControl


func _ready() -> void:
	_yoke = pivot(HUB)
	MoonControlParts.add(self, "yoke", Vector3.ZERO, _yoke, 1.0, "dish")
	_bowl = pivot(Vector3(0, 0.42, 0), _yoke)
	MoonControlParts.add(self, "bowl", Vector3.ZERO, _bowl, 1.0, "dish")
	var bulb := SphereMesh.new()
	bulb.radius = 0.09
	bulb.height = 0.2
	_on.albedo_color = Color("ff6a20")
	_on.emission_enabled = true
	_on.emission = Color("ff5a18")
	bulb.material = _on
	_beam = part(bulb, Vector3(0, 2.75, -0.55), _yoke)
	_crank = pivot(Vector3(0, 0.98, 0.545))
	MoonControlParts.add(self, "crank", Vector3.ZERO, _crank, 1.0, "dish")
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
