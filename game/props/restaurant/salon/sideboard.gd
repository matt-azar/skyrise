class_name RestSalonSideboard
extends Prop
## The salon's sideboard, whose body is in the data. It has three drawers: a letter that
## was never sent, the register of the fourteenth guest, and what the fourteenth guest eats.

const WIDE := 0.39
const FRONT := 0.215
const HIGH := 0.72
const PULL := 0.27
const TITLES: Array[String] = ["the left drawer", "the middle drawer", "the right drawer"]
const PAPERS: Array[String] = ["restaurant_salon/letter", "restaurant_salon/register", ""]

var open: Array[bool] = [false, false, false]

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _papers: Array[Document] = [null, null, null]
var _tin: Interactable


func _ready() -> void:
	remember()
	for i: int in 3:
		var drawer := pivot(Vector3((i - 1) * 0.42, HIGH, FRONT))
		rounded(Vector3(WIDE, 0.13, 0.02), 0.006, Vector3.ZERO, "rest_wood_loose", drawer)
		tube([Vector3(-0.075, 0.012, 0.012), Vector3(-0.045, -0.012, 0.026), Vector3(0, -0.004, 0.032), Vector3(0.045, -0.012, 0.026), Vector3(0.075, 0.012, 0.012)], 0.0055, "#b08a45 r0.34 m0.85", drawer)
		box(Vector3(WIDE - 0.04, 0.008, 0.32), Vector3(0, -0.055, -0.17), "#6a4a30 r0.7", drawer)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.01, 0.09, 0.32), Vector3(side * (WIDE / 2.0 - 0.025), -0.012, -0.17), "#6a4a30 r0.7", drawer)
		_drawers.append(drawer)
		_handles.append(handle("", Vector3(WIDE, 0.13, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: slide(i, not open[i]), drawer))
		if not PAPERS[i].is_empty():
			var paper := Document.new()
			paper.name = "Paper"
			paper.text = PAPERS[i]
			paper.position = Vector3(0, -0.046, -0.135)
			paper.rotation.y = 0.06 - i * 0.1
			drawer.add_child(paper)
			_papers[i] = paper
	_make_tin()
	for i: int in 3:
		_place(i, false)


func _make_tin() -> void:
	var tin := pivot(Vector3(0, -0.05, -0.13), _drawers[2])
	rounded(Vector3(0.13, 0.024, 0.09), 0.01, Vector3(0, 0.012, 0), "#c9c8c2 r0.22 m0.95", tin)
	box(Vector3(0.118, 0.002, 0.078), Vector3(0, 0.0245, 0), "#7a5a2a r0.3", tin)
	for i: int in 5:
		part(Shapes.sphere(Vector3(0.105, 0.01, 0.016), Blocks.material(RestSalonFourteenth.FISH), 10), Vector3(0, 0.026, -0.03 + i * 0.015), tin)
	_tin = handle("Take a sardine", Vector3(0.15, 0.06, 0.11), Vector3(0, 0.03, 0), func(player: Player) -> void:
		var held := Held.new(&"sardine", "Sardine", Vector3(0.13, 0.03, 0.05))
		var fish := MeshInstance3D.new()
		fish.mesh = Shapes.sphere(Vector3(0.12, 0.022, 0.034), Blocks.material(RestSalonFourteenth.FISH), 14)
		fish.position.y = 0.012
		held.add_child(fish)
		held.verb = "Think about it"
		held.on_use = func(_player: Player) -> void: Captions.say(held, "It isn't for you. It is for the fourteenth.")
		sound("hotel_china", _drawers[2].position, -20.0, 1.5)
		Hands.of(player).take(held), tin)


func slide(i: int, now: bool) -> void:
	sound("drawer_open" if now else "drawer_close", _drawers[i].position, -12.0)
	open[i] = now
	_reach(i)
	create_tween().tween_property(_drawers[i], ^"position:z", FRONT + (PULL if now else 0.0), 0.4).set_trans(Tween.TRANS_SINE)


func _place(i: int, now: bool) -> void:
	open[i] = now
	_drawers[i].position.z = FRONT + (PULL if now else 0.0)
	_reach(i)


## What is in a shut drawer can't be used.
func _reach(i: int) -> void:
	_handles[i].prompt = ("Close " if open[i] else "Open ") + TITLES[i]
	var inside: Interactable = _papers[i] if _papers[i] != null else _tin
	inside.collision_layer = Interactable.LAYER if open[i] else 0


func capture() -> Variant:
	return {"open": open}


func restore(state: Variant) -> void:
	var kept: Array = (state as Dictionary).get("open", [])
	for i: int in mini(kept.size(), 3):
		_place(i, bool(kept[i]))
