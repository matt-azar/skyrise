extends Prop
## "Think him as a serpent's egg." It lies in the grass. Each time it has been looked at and
## left alone, it is somewhere nearer the study.

const SAID: Array[String] = [
	"An egg, long and soft-shelled. Not a hen’s.",
	"The same egg. It was in the grass before.",
	"It is warm. Nothing here is keeping it warm.",
	"Among the papers now. “Therefore think him as a serpent’s egg.” It hasn’t done anything yet.",
]

## Where it lies, from the prop's origin, nearest the study last.
@export var spots: Array = [[0, 0, 0]]

var at := 0

var _egg: Node3D
var _use: Interactable
var _is_moving := false


func _ready() -> void:
	_egg = pivot(Vector3.ZERO)
	var shell := ball(0.02, Vector3(0, 0.018, 0), "#cfc7ab r0.55", _egg)
	shell.scale = Vector3(0.88, 0.88, 1.6)
	_use = handle("Look at the egg", Vector3(0.12, 0.1, 0.12), Vector3(0, 0.03, 0), _look, _egg)
	remember()
	_show()


func capture() -> Dictionary:
	return {"at": at}


func restore(state: Dictionary) -> void:
	at = clampi(int(state.get("at", 0)), 0, spots.size() - 1)
	_show()


func _show() -> void:
	var spot: Array = spots[at]
	_egg.position = Vector3(spot[0], spot[1], spot[2])
	_egg.rotation.y = at * 1.9 + 0.6


func _look(_player: Player) -> void:
	Captions.say(self, SAID[mini(at, SAID.size() - 1)])
	var rome := Rome.of(self)
	if _is_moving or rome == null:
		return
	_is_moving = true
	await get_tree().create_timer(3.0, false).timeout
	rome.when_unseen(self, _egg.position, func() -> void:
		_is_moving = false
		at = (at + 1) % spots.size()
		_show())
