class_name B15Farinata
extends Prop
## Farinata, who stands in his tomb from the waist upward, and Cavalcante beside him. Farinata turns
## to whoever comes to the foot of his tomb, as slowly as stone would. When Cavalcante has
## looked long enough he falls back, and is there again only when nobody is near.

const COMES := 4.6 ## Meters at which he notices.
const GOES := 9.0
const FAST := 0.32 ## Radians a second.
const LOOKS := 6.0 ## Seconds until the other falls back.
const FALLS := 0.95

var turned := 0.0 ## Away from where he looked before.

var _tall: Node3D
var _low: Node3D
var _looked := 0.0
var _down := 0.0
var _grinds: AudioStreamPlayer3D
var _rest_yaw := 0.0


func _ready() -> void:
	var field := B15Field.of(self)
	var tomb: Dictionary = field.places.tombs[0]
	var at := B15Field.tomb_at(tomb)
	var flesh := field.flesh(Color("#a8917f"), 0.55, Vector2(0.5, 0))
	flesh.set_shader_parameter(&"rim", 1.3)
	flesh.set_shader_parameter(&"soot", 0.25)
	flesh.set_shader_parameter(&"depth", 0.12)
	# A fire before him, low and to one side, that lights his breast and brow and leaves the folds dark.
	flesh.set_shader_parameter(&"own", B15Field.own(at * Vector3(-1.25, 1.25, 0.8), 0.0, 1.8))
	flesh.set_shader_parameter(&"wide", 1.5)
	_tall = pivot(at * Vector3(0.0, 0.17, -0.25))
	var who := FinaleFigures.one("b15_farinata", flesh)
	who.scale = Vector3.ONE * 1.42
	_tall.add_child(who)
	_rest_yaw = deg_to_rad(float(tomb.yaw) - 90.0) + 0.75
	_tall.rotation.y = _rest_yaw
	_low = pivot(Vector3.ZERO)
	_let_fall()
	var other := FinaleFigures.one("b15_cavalcante", flesh)
	other.scale = Vector3.ONE * 1.15
	_low.add_child(other)
	_grinds = loop("loop_b15_grind", _tall.position + Vector3.UP, -60.0, 14.0)


func _physics_process(delta: float) -> void:
	var who := get_tree().get_first_node_in_group(&"player") as Player
	if who == null:
		return
	var way := to_local(who.global_position) - _tall.position
	var far := Vector2(way.x, way.z).length()
	if far > 16.0 and turned == 0.0 and _down == 0.0:
		return
	var goal := 0.0
	if far < COMES or (far < GOES and turned != 0.0):
		goal = clampf(angle_difference(_rest_yaw, atan2(way.x, way.z)), -2.0, 2.0)
	var before := turned
	turned = move_toward(turned, goal, FAST * delta)
	_tall.rotation.y = _rest_yaw + turned
	var moves := absf(turned - before) > 0.0001
	if moves and not _grinds.playing:
		_grinds.play()
	_grinds.volume_db = move_toward(_grinds.volume_db, -8.0 if moves else -60.0, delta * 90.0)
	if _grinds.playing and _grinds.volume_db <= -59.0:
		_grinds.stop()
	if far < COMES and absf(goal - turned) < 0.2:
		_looked += delta
	elif far > GOES:
		_looked = 0.0
	_down = move_toward(_down, 1.0 if _looked > LOOKS else 0.0, delta / (1.6 if _looked > LOOKS else 4.0))
	_let_fall()


## He sinks behind the rim, and turns along the tomb as he does, since he is too long to lie across it.
func _let_fall() -> void:
	var tomb: Dictionary = B15Field.of(self).places.tombs[0]
	var turns := smoothstep(0.0, 0.7, _down)
	_low.position = B15Field.tomb_at(tomb) * Vector3(-0.17, 0.0, 0.52).lerp(Vector3(0.0, 0.0, 0.42), turns) + Vector3.DOWN * FALLS * _down * _down
	_low.rotation.y = deg_to_rad(float(tomb.yaw) - 90.0) - 0.2 + 1.77 * turns
