extends Prop
## Portia's loom. Each pass of the shuttle adds a line of crimson. Look away, and all that
## was added has been unpicked.

const LOW := 0.95
const FIRST := 0.42
const LINE := 0.022
const MOST := 0.9
const WIDE := 0.86

var added := 0
var unpicked := 0

var _cloth: MeshInstance3D
var _beater: Node3D
var _is_waiting := false


func _ready() -> void:
	_cloth = part(Blocks.box_mesh(Vector3(WIDE, 1.0, 0.012), "rome_crimson"), Vector3(0, 0, 0.0))
	_beater = pivot(Vector3.ZERO)
	rounded(Vector3(WIDE + 0.12, 0.03, 0.03), 0.01, Vector3(0, 0, 0.02), "rome_timber_moving", _beater)
	handle("Pass the shuttle", Vector3(1.0, 1.3, 0.24), Vector3(0, 1.2, 0.04), _weave)
	remember()
	_show()


func capture() -> Dictionary:
	return {"unpicked": unpicked}


func restore(state: Dictionary) -> void:
	unpicked = int(state.get("unpicked", 0))


## It grows down from the top beam, as cloth did on these looms.
func _show() -> void:
	var tall := minf(FIRST + added * LINE, MOST)
	_cloth.scale.y = tall
	_cloth.position.y = LOW + MOST - tall / 2.0
	_beater.position.y = LOW + MOST - tall - 0.03


func _weave(_player: Player) -> void:
	added += 1
	sound("rustle", Vector3(0, 1.2, 0), -10.0, 1.3)
	sound("click", Vector3(0, 1.2, 0), -16.0, 0.7)
	_show()
	if _is_waiting:
		return
	_is_waiting = true
	await get_tree().create_timer(4.0, false).timeout
	var rome := Rome.of(self)
	if rome != null:
		rome.when_unseen(self, Vector3(0, 1.2, 0), func() -> void:
			_is_waiting = false
			added = 0
			unpicked += 1
			_show())
