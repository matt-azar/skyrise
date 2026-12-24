extends Prop
## A metal detector to walk through. It minds what the player carries, and it
## counts. Every fourth time it counts one too many.

const HALF := 0.5
const GREEN := "#7fe0a0 g1.8"
const RED := "#ff5030 g2.4"
const DARK := "#26302c r0.3"

var count := 311
var passes := 0

var _lights: Array[MeshInstance3D] = []
var _number: Label3D
var _reading: Label3D
var _side := 0.0
var _until := 0.0


func _ready() -> void:
	remember()
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_lights.append(box(Vector3(0.03, 1.5, 0.012), Vector3(x * 0.57, 1.05, z * 0.205), DARK))
	_reading = words("WALK THROUGH", 0.075, Vector3(0, 2.2, 0.215), Color("e0b060"), "terminal")
	words("PERSONS TODAY", 0.035, Vector3(-0.2, 2.09, 0.215), Color("dfe6dc"), "sign")
	_number = words("", 0.06, Vector3(0.3, 2.09, 0.215), Color("dfe6dc"), "terminal")
	_show(DARK)


func capture() -> Variant:
	return {"count": count, "passes": passes}


func restore(state: Variant) -> void:
	count = int(state.get("count", count))
	passes = int(state.get("passes", 0))
	_number.text = "%04d" % count


func _process(delta: float) -> void:
	if _until > 0.0:
		_until -= delta
		if _until <= 0.0:
			_reading.text = "WALK THROUGH"
			_show(DARK)
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var at := to_local(player.global_position)
	if absf(at.y) > 1.5 or absf(at.x) > HALF or absf(at.z) > 0.7:
		_side = 0.0
		return
	if _side == 0.0:
		_side = signf(at.z)
	elif at.z * _side < -0.05:
		_side = signf(at.z)
		walked()


## Somebody came through.
func walked() -> void:
	var held := Hands.carried(self)
	passes += 1
	count += 2 if passes % 4 == 0 else 1
	_until = 3.0
	SecurityIntake.of(self).finish(&"arch")
	if SecurityThings.is_metal(held):
		_reading.text = held.title.to_upper().left(22)
		_show(RED)
		sound("security_intake_alarm", Vector3(0, 2.1, 0), -8.0)
		Captions.say(self, "It minds the %s. It lets you through." % held.title.to_lower())
	else:
		_reading.text = "TWO PERSONS" if passes % 4 == 0 else ("NOTHING ON YOU" if held == null else "THAT IS ALLOWED")
		_show(GREEN)
		sound("security_intake_clear", Vector3(0, 2.1, 0), -10.0)


func _show(paint: String) -> void:
	_number.text = "%04d" % count
	for light: MeshInstance3D in _lights:
		(light.mesh as BoxMesh).material = Blocks.material(paint)
