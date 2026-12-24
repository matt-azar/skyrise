class_name RomeCapitolDoor
extends Prop
## The bronze door behind the Senate. It stands ajar, and it leads to every petition
## that was ever handed to Caesar. The front faces +Z.

const LEAF := Vector2(0.835, 2.9)
const AJAR := 0.22
const WIDE := 1.75
const FALLEN := 7
const PETITIONS: Array[String] = [
	"A baker asks that Caesar try the bread. It is dated eleven years ago. The bread is attached.",
	"Forty citizens ask for a bridge. Forty more ask that it not be built by the first forty.",
	"A boy of nine asks how one becomes Caesar. Somebody has written in the margin: “Don’t answer this.”",
	"A widow asks for her husband back from Gaul. It has been stamped “Noted.”",
	"The geese of the Capitol, by their keeper, ask to be thanked again.",
	"A citizen asks Caesar to beware. No reason is given. There are thirty of these, all in one hand.",
	"The owner of a street asks that lions be kept off it.",
	"A petition asking that petitions be read. The seal has not been broken.",
]

var is_open := false
var pulled := 0

var _leaves: Array[Node3D] = []
var _push: Interactable
var _pull: Interactable
var _rolls: Array[MeshInstance3D] = []
var _homes: Array[Transform3D] = []
var _tween: Tween
var _have_fallen := false


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var hinge := pivot(Vector3(0.845 * side, 0.05, 0.5))
		part(_leaf(-side), Vector3.ZERO, hinge)
		_leaves.append(hinge)
	_push = handle("Push the bronze door", Vector3(1.66, 1.5, 0.2), Vector3(0, 1.3, 0.56), func(_player: Player) -> void: _swing(true))
	_pull = handle("Pull one out", Vector3(1.4, 1.5, 0.3), Vector3(0, 1.35, 0.32), func(_player: Player) -> void:
		sound("page", Vector3(0, 1.4, 0.4), -6.0)
		Captions.say(self, PETITIONS[pulled % PETITIONS.size()], 5.5)
		pulled += 1)
	for side: float in [-1.0, 1.0]:
		handle("Close the door", Vector3(0.2, 1.5, 0.8), Vector3(0.98 * side, 1.3, 0.9), func(_player: Player) -> void: _swing(false)).name = "Shut%d" % int(side)
	for i: int in FALLEN:
		var roll := cylinder(0.026, 0.27, Vector3.ZERO, ["#d9c79c r0.95", "#cdb888 r0.95"][i % 2])
		roll.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.42 + i * 0.14, 0.55 + 0.29 * (i % 4), 0.36))
		_homes.append(roll.transform)
		_rolls.append(roll)
	remember()
	_show()


func _swing(open: bool) -> void:
	is_open = open
	sound("rome_capitol_door", Vector3(0, 1.5, 0.5), -4.0, 1.0 if open else 1.12)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for i: int in 2:
		_tween.tween_property(_leaves[i], ^"rotation:y", _angle(i), 1.5)
	_enable()
	if open and not _have_fallen:
		_have_fallen = true
		_spill()


func _spill() -> void:
	Captions.say(self, "Petitions to Caesar. All of them.", 3.5)
	for i: int in FALLEN:
		var land := Vector3(-0.75 + i * 0.25 + 0.06 * sin(i * 4.0), 0.026, 0.95 + 0.42 * absf(sin(i * 2.3)))
		var fall := create_tween()
		fall.tween_interval(0.7 + 0.16 * i)
		var from := _homes[i]
		var to := Transform3D(Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, PI / 2.0), land)
		fall.tween_method(func(done: float) -> void:
			var now := from.interpolate_with(to, done)
			now.origin.y = maxf(0.026, lerpf(from.origin.y, to.origin.y, done * done))
			_rolls[i].transform = now, 0.0, 1.0, 0.55)
		fall.tween_callback(func() -> void: sound("page", land, -12.0, 1.3))


func _angle(leaf: int) -> float:
	var wide := WIDE if is_open else (AJAR if leaf == 0 else 0.0)
	return -wide if leaf == 0 else wide


func _enable() -> void:
	RomeCapitol.allow(_push, not is_open)
	RomeCapitol.allow(_pull, is_open)
	RomeCapitol.allow(get_node(^"Shut-1") as Interactable, is_open)
	RomeCapitol.allow(get_node(^"Shut1") as Interactable, is_open)


func _show() -> void:
	for i: int in 2:
		_leaves[i].rotation.y = _angle(i)
	_enable()


## One leaf from its hinge at the origin, reaching along x.
func _leaf(way: float) -> Mesh:
	var bronze := "#5f4526 r0.48 m0.8"
	var parts: Array = [[Blocks.rounded_mesh(Vector3(LEAF.x, LEAF.y, 0.05), 0.008, bronze), Transform3D(Basis.IDENTITY, Vector3(LEAF.x / 2.0 * way, LEAF.y / 2.0, 0))]]
	for face: float in [-1.0, 1.0]:
		var y := 0.12
		for tall: float in [0.55, 0.95, 0.95]:
			for edge: Array in [[LEAF.x - 0.16, 0.035, 0.0, 0.0], [LEAF.x - 0.16, 0.035, 0.0, tall], [0.035, tall, -(LEAF.x - 0.2) / 2.0, tall / 2.0], [0.035, tall, (LEAF.x - 0.2) / 2.0, tall / 2.0]]:
				parts.append([Blocks.rounded_mesh(Vector3(edge[0], edge[1], 0.022), 0.008, RomeCapitol.BRONZE), Transform3D(Basis.IDENTITY, Vector3(LEAF.x / 2.0 * way + float(edge[2]), y + float(edge[3]), 0.032 * face))])
			y += tall + 0.09
		for i: int in 6:
			for x: float in [0.045, LEAF.x - 0.045]:
				parts.append([Shapes.sphere(Vector3(0.034, 0.034, 0.03), Blocks.material(RomeCapitol.GOLD), 8), Transform3D(Basis.IDENTITY, Vector3(x * way, 0.2 + i * 0.5, 0.028 * face))])
		var ring := PackedVector3Array()
		for i: int in 21:
			ring.append(Vector3((LEAF.x - 0.2) * way + cos(TAU * i / 20.0) * 0.075, 1.2 + sin(TAU * i / 20.0) * 0.075, 0.05 * face))
		parts.append([Shapes.tube(ring, 0.011, Blocks.material(RomeCapitol.GOLD), 7), Transform3D.IDENTITY])
		parts.append([Shapes.sphere(Vector3(0.06, 0.06, 0.06), Blocks.material(RomeCapitol.GOLD), 10), Transform3D(Basis.IDENTITY, Vector3((LEAF.x - 0.2) * way, 1.275, 0.034 * face))])
	return RomeCapitol.joined(parts)


func capture() -> Dictionary:
	return {"open": is_open, "pulled": pulled}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	pulled = int(state.get("pulled", 0))
	_show()
