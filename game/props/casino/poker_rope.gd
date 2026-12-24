class_name CasinoPokerRope
extends Prop
## A velvet rope between two brass posts. Unhooked, it hangs from the west one.

@export var width := 1.6
@export var color := "#7c1626 r0.9"

var open := false

var _shut: Node3D
var _hanging: Node3D
var _wall: CollisionShape3D
var _hook: Interactable


func _ready() -> void:
	var half := width / 2.0
	_shut = pivot(Vector3.ZERO)
	var path: Array[Vector3] = []
	for i: int in 11:
		var part := i / 10.0 * 2.0 - 1.0
		path.append(Vector3(part * (half - 0.04), 0.9 - 0.24 * (1.0 - part * part), 0))
	tube(path, 0.02, color, _shut)
	_hanging = pivot(Vector3.ZERO)
	var down: Array[Vector3] = [Vector3(-half + 0.04, 0.9, 0), Vector3(-half + 0.075, 0.82, 0.03), Vector3(-half + 0.085, 0.5, 0.045), Vector3(-half + 0.08, 0.12, 0.045)]
	tube(down, 0.02, color, _hanging)
	for x: float in [-half + 0.045, half - 0.045]:
		ball(0.024, Vector3(x, 0.9, 0), "pent_brass", _shut)
	ball(0.024, Vector3(-half + 0.08, 0.1, 0.045), "pent_brass", _hanging)
	_wall = CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.5, 0.06)
	_wall.shape = shape
	_wall.position = Vector3(0, 0.75, 0)
	add_child(_wall)
	_hook = handle("Unhook the rope", Vector3(width, 0.4, 0.16), Vector3(0, 0.78, 0), func(_player: Player) -> void:
		_show(not open)
		sound("casino_poker_hook", Vector3(half, 0.9, 0), -6.0)
		if open:
			Captions.say(self, "Nobody checks your name."))
	remember()
	_show(false)


func _show(now: bool) -> void:
	open = now
	_shut.visible = not now
	_hanging.visible = now
	_wall.disabled = now
	_hook.prompt = "Hook the rope up" if now else "Unhook the rope"
	(_hook.get_node(^"Shape") as CollisionShape3D).position.x = 0.0
	# Unhooked, only the post holding it can be used, so nothing is in the way.
	_hook.position.x = -width / 2.0 + 0.05 if now else 0.0
	((_hook.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D).size.x = 0.22 if now else width


func capture() -> Dictionary:
	return {"open": open}


func restore(state: Dictionary) -> void:
	_show(bool(state.get("open", false)))
