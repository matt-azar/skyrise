class_name CathedralRoofBeast
extends Prop
## One of the stone beasts on the roof walk. A caption may say what the carving shows, and one of
## them turns a little to one side once nobody is looking.

@export var beast := "gull"
@export var lines: Array[String] = []
@export var sulks := false

var turned := false

var _body: Node3D
var _said := 0
var _waiting := false


func _ready() -> void:
	_body = part(CathedralRoof.mesh(beast), Vector3.ZERO)
	if sulks:
		remember()
	if beast == "angler": # Somebody has put a real lamp in it.
		var lamp_ := part(Shapes.sphere(Vector3.ONE * 0.05, Blocks.material("#ffc477 g3"), 10), Vector3(0, 0.463, 0.172))
		lamp_.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		lamp_.visibility_range_end = 60.0
	handle("Pat the " + {"gull": "gull", "mason": "mason", "angler": "angler fish", "crab": "crab", "octopus": "octopus", "walrus": "walrus", "catfish": "catfish"}.get(beast, "beast") as String,
			Vector3(0.42, 0.55, 0.36), Vector3(0, 0.27, 0), func(_player: Player) -> void: _pat())


func capture() -> Variant:
	return turned


func restore(state: Variant) -> void:
	turned = bool(state)
	_body.rotation.y = 0.2 if turned else 0.0


func _pat() -> void:
	sound("cathedral_roof_pat", Vector3(0, 0.3, 0), -12.0, randf_range(0.9, 1.1))
	if not lines.is_empty():
		Captions.say(self, lines[_said % lines.size()], 4.0)
		_said += 1
	var here := Cathedral.of(self)
	if sulks and not _waiting and here != null:
		_waiting = true
		await here.when_unseen(self, Vector3(0, 0.3, 0), func() -> void: restore(not turned))
		_waiting = false
