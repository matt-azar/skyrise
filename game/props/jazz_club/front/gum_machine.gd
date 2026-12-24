class_name LullFrontGumMachine
extends Prop
## A machine with five brass knobs: gum, mints and matches, all under the club's own names.
## The still parts are the prop's boxes. The origin is on the floor, and it faces +Z.

const GOODS: Array[Array] = [
	["Downbeat Gum", "#d9694f r0.5", "Chew", "It lasts four bars."],
	["Violet Mints", "#7a5c8e r0.5", "Have one", "Violets. Then soap. Then violets."],
	["Blue Note Gum", "#2f4a86 r0.5", "Chew", "Peppermint, a little flat."],
	["Lull Matches", "#18203f r0.5", "Look inside", "Eleven left. A telephone number, with a letter missing."],
	["Hush Drops", "#c7a052 r0.5", "Have one", "For talkers. Honey and something stern."],
]
const KNOB_Y := 0.86

var sold := 0

var _knobs: Array[Node3D] = []
var _drop: Node3D
var _tray: Interactable
var _waiting := -1
var _busy := false


func _ready() -> void:
	remember()
	for i: int in GOODS.size():
		var x := -0.24 + i * 0.12
		for n: int in 6: # What shows in the windows.
			_pack(self, i, Vector3(x, 1.12 + n * 0.056, 0.085), 1.0)
		var knob := pivot(Vector3(x, KNOB_Y, 0.15))
		cylinder(0.008, 0.05, Vector3(0, 0, -0.01), LullFront.BRASS, knob).rotation.x = PI / 2.0
		cylinder(0.022, 0.016, Vector3(0, 0, 0.02), LullFront.BRASS, knob).rotation.x = PI / 2.0
		_knobs.append(knob)
		handle("Pull for " + String(GOODS[i][0]), Vector3(0.1, 0.62, 0.1), Vector3(x, 1.09, 0.17), func(_player: Player) -> void: _vend(i))
		var label := words(String(GOODS[i][0]).replace(" ", "\n").to_upper(), 0.0125, Vector3(x, 1.025, 0.1545), Color("e6dabd"), "deco")
		label.line_spacing = -8.0
		label.visibility_range_end = 6.0
	LullFront.merge(self)
	_drop = pivot(Vector3(0, 0.665, 0.13))
	_tray = handle("Take it", Vector3(0.5, 0.14, 0.14), Vector3(0, 0.68, 0.14), _take)
	_tray.collision_layer = 0


func _pack(root: Node3D, i: int, at: Vector3, size: float) -> void:
	box(Vector3(0.075, 0.046, 0.022) * size, at, GOODS[i][1], root)
	box(Vector3(0.076, 0.012, 0.0225) * size, at, "#e6dabd r0.6", root)


func _vend(i: int) -> void:
	if _busy:
		return
	if _waiting >= 0:
		Captions.say(self, "There is something in the tray already.")
		return
	_busy = true
	sound("jazz_front_knob", Vector3(0, 0.9, 0.15), -4.0)
	var tween := create_tween()
	tween.tween_property(_knobs[i], "position:z", 0.21, 0.2)
	tween.tween_property(_knobs[i], "position:z", 0.15, 0.16)
	await get_tree().create_timer(0.7, false).timeout
	if not is_inside_tree():
		return
	_busy = false
	_waiting = i
	sold += 1
	for old: Node in _drop.get_children():
		old.queue_free()
	_pack(_drop, i, Vector3(-0.12 + 0.06 * i, 0, 0), 1.0)
	_tray.collision_layer = Interactable.LAYER
	_tray.prompt = "Take the " + String(GOODS[i][0])


func _take(player: Player) -> void:
	var goods: Array = GOODS[_waiting]
	var held := Held.new(&"jazz_sweets", goods[0], Vector3(0.09, 0.03, 0.055))
	var body := pivot(Vector3(0, 0.013, 0), held)
	_pack(body, _waiting, Vector3.ZERO, 1.15)
	body.rotation.x = -PI / 2.0
	words(String(goods[0]).to_upper(), 0.009, Vector3(0, 0.0272, 0.0), Color("1e2136"), "deco", held).rotation.x = -PI / 2.0
	held.verb = goods[2]
	held.mass = 0.02
	held.pose = Transform3D(Basis.from_euler(Vector3(0.9, 0.2, 0)), Vector3(0.12, -0.12, -0.3))
	var said: String = goods[3]
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "page", Vector3(0, 1.4, 0), -12.0, 1.7)
		Captions.say(by, said)
	Hands.of(player).take(held)
	_waiting = -1
	_tray.collision_layer = 0
	for old: Node in _drop.get_children():
		old.queue_free()


func capture() -> int:
	return sold


func restore(state: Variant) -> void:
	sold = int(state)
