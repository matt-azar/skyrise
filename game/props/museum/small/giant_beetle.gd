extends Prop
## The hall's centerpiece: one real beetle, enlarged twenty-five times, on a
## plinth that turns.

const MODEL := "res://art/models/museum_small_beetle/museum_small_beetle.gltf"
const TOP := 0.62

var _table: Node3D
var _goal := 0.0
var _tween: Tween


func _ready() -> void:
	remember()
	_table = pivot(Vector3(0, TOP, 0))
	cylinder(0.86, 0.03, Vector3(0, 0.015, 0), "#14241f r0.9", _table)
	var beetle := (load(MODEL) as PackedScene).instantiate() as Node3D
	beetle.position.y = 0.03
	beetle.rotation_degrees.y = -63.0
	_table.add_child(beetle)
	Blocks.light_from_probes(_table)
	handle("Turn the plinth", Vector3(1.8, 0.75, 1.8), Vector3(0, 0.55, 0), turn)


func turn(_player: Player = null) -> void:
	_goal += PI / 4.0
	sound("museum_small_drawer", Vector3(0, TOP, 0), -10.0, 0.55)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_table, "rotation:y", _goal, 1.6)


func capture() -> float:
	return fposmod(_goal, TAU)


func restore(state: float) -> void:
	_goal = state
	_table.rotation.y = state
