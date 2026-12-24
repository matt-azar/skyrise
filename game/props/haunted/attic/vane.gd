class_name HauntedVane
extends HauntedAtticProp
## The weathervane's rod comes down through the roof to a dial on a table. It
## does not care for the wind. It points at whoever nearby is not at rest.

const PLACES: Dictionary[String, Array] = { # On the plan, and how many floors down.
	"josiah": [0.0, -10.0, 2], "adelaide": [-8.0, 11.0, 1], "ambrose": [-16.0, 8.0, 3], "tansy": [16.0, 0.0, 2],
	"pip": [-16.0, 10.0, 1], "odile": [-16.0, 10.0, 2], "finch": [-16.0, 8.0, 0],
}
const DOWN: Array[String] = ["on this floor", "one floor down", "two floors down", "three floors down"]

var points_at := ""

var _moth: Node3D
var _rod: Node3D
var _name: Label3D
var _under: Label3D
var _clock := 0.0
var _wait := 0.0
var _angle := 0.0


func _ready() -> void:
	_rod = pivot(Vector3(0, 0.83, 0))
	cylinder(0.012, 2.8, Vector3(0, 1.4, 0), "haunted_iron", _rod)
	_moth = pivot(Vector3(0, 0.03, 0), _rod)
	part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.014, -0.3), Vector2(0.014, -0.3), Vector2(0.012, 0.2), Vector2(0.05, 0.2), Vector2(0, 0.34), Vector2(-0.05, 0.2), Vector2(-0.012, 0.2)]), 0.008, Blocks.material("haunted_brass")), Vector3.ZERO, _moth).rotation.x = -PI / 2.0
	var wings := paint(Color("d8c49a"))
	wings.albedo_texture = load(ART + "moth.png") as Texture2D
	wings.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	wings.cull_mode = BaseMaterial3D.CULL_DISABLED
	sheet(Vector2(0.2, 0.2), wings, Vector3(0, 0.012, 0.03), _moth).rotation.x = -PI / 2.0
	_name = words("", 0.05, Vector3(0, 0.62, 0.437), Color("e6cf9a"), "serif_bold")
	_under = words("", 0.032, Vector3(0, 0.565, 0.437), Color("c8b48a"), "serif")
	handle("Spin the weathervane", Vector3(0.7, 0.26, 0.7), Vector3(0, 0.94, 0), func(_by: Player) -> void:
		_angle += TAU * 2.0 + 1.0
		sound("hotel_lib_globe", Vector3(0, 0.9, 0), -8.0, 1.3)
		_wait = 0.0
		if points_at == "you":
			Captions.say(self, "It comes round to you every time.")
		else:
			Captions.say(self, "It goes round twice, and back to %s." % _name.text.replace("The ", "the ")))


func _process(delta: float) -> void:
	if not is_near(12.0):
		return
	_clock += delta
	_wait -= delta
	if _wait <= 0.0:
		_wait = 1.0
		_find()
	var wanted := _bearing()
	_angle = lerpf(_angle, wrapf(wanted - _angle, -PI, PI) + _angle, 1.0 - exp(-delta * 1.3))
	_rod.rotation.y = _angle + sin(_clock * 0.9) * 0.05 + sin(_clock * 2.3) * 0.02


func _find() -> void:
	var at_home := house()
	var here := position
	var best := INF
	points_at = "you"
	if at_home != null:
		for id: String in PLACES:
			var place: Array = PLACES[id]
			var away := Vector3(float(place[0]) - here.x, float(place[2]) * 6.0, float(place[1]) - here.z).length()
			if not at_home.is_rested(id) and away < best:
				best = away
				points_at = id
	if points_at == "you":
		_name.text = "You"
		_under.text = "there is nobody else left"
	else:
		_name.text = String(HauntedHouse.spirit(points_at).get("room", ""))
		_under.text = DOWN[int(PLACES[points_at][2])]


## Which way to turn the rod so that its -Z end points there.
func _bearing() -> float:
	var way := Vector2.ZERO
	if points_at == "you":
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player == null:
			return 0.0
		var from := player.global_position - global_position
		way = Vector2(from.x, from.z)
	elif not points_at.is_empty():
		way = Vector2(float(PLACES[points_at][0]) - position.x, float(PLACES[points_at][1]) - position.z)
	return atan2(-way.x, -way.y) - rotation.y
