class_name RomeHeavensTrap
extends Prop
## A trap with a grating, and the Forum under it, very small. It is only a model. The people
## are pegs, all cut from one stick, and they have never been seen to move.

const EYE := Vector3(0, 1.62, 0.5)
## How the pegs can stand, one after another: about their business, round the rostra to
## listen, round Cinna's door, and gone home.
const CROWDS: Array[StringName] = [&"about", &"rostra", &"door", &"home"]
const PEGS := 46
const ROSTRA := Vector2(-0.02, -0.3)

var crowd := 0

var _pegs: MultiMesh
var _station: PropStation
var _light: OmniLight3D
var _looked := false
var _rome: Rome


func _ready() -> void:
	_pegs = MultiMesh.new()
	_pegs.transform_format = MultiMesh.TRANSFORM_3D
	_pegs.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.0055, 0), Vector2(0.004, 0.012), Vector2(0.0022, 0.0145), Vector2(0.0036, 0.018), Vector2(0.0025, 0.0215), Vector2(0, 0.022)]), Blocks.material("#c9a06a r0.7"), 6)
	_pegs.instance_count = PEGS
	var node := MultiMeshInstance3D.new()
	node.multimesh = _pegs
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(node)
	_light = lamp(Vector3(0, 0.34, 0.1), Color("ffb873"), 0.32, 1.5)
	_station = station("Look down on Rome", "Esc looks away", Vector3(1.2, 0.3, 1.2), Vector3(0, 0.42, 0), EYE, Vector3(0, 0.05, -0.06))
	_station.field_of_view = 48.0
	_station.finished.connect(func() -> void: _looked = true)
	_rome = Rome.of(self)
	if _rome != null:
		_rome.lightning.connect(_flash)
		_rome.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"speech":
				_gather(1))
	remember()
	_stand()
	var timer := Timer.new()
	timer.wait_time = 6.0
	timer.timeout.connect(func() -> void:
		if _looked and not _station.in_use():
			_looked = false
			_gather((crowd + 1) % CROWDS.size()))
	add_child(timer)
	timer.start()


func _gather(which: int) -> void:
	if _rome != null:
		_rome.when_unseen(self, Vector3(0, 0.3, 0), func() -> void:
			crowd = which
			_stand())


func _flash(strength: float) -> void:
	if RomeHeavensKit.is_near(self, 20.0):
		var tween := create_tween()
		tween.tween_property(_light, "light_energy", 0.32 + strength * 1.4, 0.08)
		tween.tween_property(_light, "light_energy", 0.32, 0.8)


func _stand() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 44 + crowd
	for i: int in PEGS:
		var at := Vector2.ZERO
		match CROWDS[crowd]:
			&"about":
				at = Vector2(dice.randf_range(-0.2, 0.2), dice.randf_range(-0.24, 0.42))
			&"rostra":
				at = ROSTRA + Vector2.from_angle(dice.randf_range(0.35, PI - 0.35)) * dice.randf_range(0.09, 0.26)
			&"door":
				at = Vector2(0.27, 0.3) + Vector2.from_angle(dice.randf_range(PI * 0.6, PI * 1.4)) * dice.randf_range(0.035, 0.14)
			&"home":
				at = Vector2(0.0, 0.08) if i == 0 else Vector2(9, 9)
		_pegs.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), Vector3(at.x, 0.052 if at.x < 5.0 else -5.0, at.y)))


func capture() -> Dictionary:
	return {"crowd": crowd}


func restore(state: Dictionary) -> void:
	crowd = int(state.get("crowd", crowd)) % CROWDS.size()
	_stand()
