class_name LibWallsBells
extends Prop
## Bell pushes for every room of the library, each with a small lamp. A push is
## heard in that room, and faintly here. Once, one of the rooms rings back.

## Id, name, and where its bell hangs on the plan.
const ROOMS: Array = [
	["hall", "Reading\nRoom", Vector3(0, 3.2, 8)], ["gallery", "Gallery", Vector3(0, 7.6, 2.8)], ["stairs", "Stairs", Vector3(14, 3, -1.5)],
	["stacks_low", "Stacks,\nlower", Vector3(-14, 3, -7)], ["stacks_high", "Stacks,\nupper", Vector3(-14, 7.2, -7)], ["bindery", "Bindery", Vector3(0, 3, -10)],
	["maps", "Maps", Vector3(0, 7.2, -10)], ["children", "Children", Vector3(14, 3, -10)], ["rare", "Rare\nBooks", Vector3(14, 7.2, -10)],
]
const ANSWERED := "walls_bell_answered"
const DARK := "#3a2a18 r0.25"
const LIT := "#ffc070 g3"

var _lamps: Array[MeshInstance3D] = []
var _buttons: Array[Node3D] = []
var _tweens: Array[Tween] = []


func _ready() -> void:
	words("RING FOR", 0.026, Vector3(0, 1.795, 0.042), Color("e8d9b0"), "serif_bold").visibility_range_end = 7.0
	for i: int in ROOMS.size():
		var at := Vector3((i % 3 - 1) * 0.185, 1.675 - (i / 3) * 0.2, 0.04)
		cylinder(0.024, 0.006, at + Vector3(0.024, 0.02, 0.003), "lib_brass_loose").rotation.x = PI / 2.0
		var button := pivot(at + Vector3(0.024, 0.02, 0.009))
		cylinder(0.013, 0.012, Vector3.ZERO, "#e6dfcb r0.3", button).rotation.x = PI / 2.0
		_buttons.append(button)
		var bulb := ball(0.011, at + Vector3(-0.038, 0.02, 0.006), DARK)
		_lamps.append(bulb)
		_tweens.append(null)
		var label := words(ROOMS[i][1], 0.0175, at + Vector3(0, -0.045, 0.0006), Color("f0e4c4"), "serif")
		label.line_spacing = -6
		label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		label.visibility_range_end = 6.0
		handle("Ring in " + _named(i), Vector3(0.17, 0.18, 0.05), at + Vector3(0, 0, 0.02), func(_player: Player) -> void: ring(i))


func _named(which: int) -> String:
	return ["the Reading Room", "the gallery", "the stair hall", "the lower stacks", "the upper stacks", "the bindery", "the map room", "the children's room", "the rare books"][which]


func ring(which: int) -> void:
	create_tween().tween_property(_buttons[which], ^"position:z", 0.049, 0.25).from(0.044)
	sound("lib_walls_push", _buttons[which].position, -14.0)
	var at: Vector3 = ROOMS[which][2]
	var library := Lanthorn.of(self)
	var ground := (library.get_parent() as Node3D).global_position.y if library != null else global_position.y - 4.4
	sound("lib_walls_bell", to_local(Vector3(at.x, ground + at.y, at.z)), 2.0, 0.84 + which * 0.045)
	_glow(which)
	if library == null:
		return
	library.tell(&"bell", {"room": ROOMS[which][0]})
	if which == 0 and not library.memory.get(ANSWERED, false):
		await get_tree().create_timer(6.0, false).timeout
		if is_inside_tree() and not library.memory.get(ANSWERED, false):
			library.memory[ANSWERED] = true
			_answer(which)


## The lamp comes on by itself, and the bell in here gives one small stroke.
func _answer(which: int) -> void:
	_glow(which, 9.0)
	sound("lib_walls_bell", Vector3(0, 1.9, 0.05), -10.0, 1.5)
	if LibWallsKit.player_near(self, 7.0):
		Captions.say(self, "The Reading Room is ringing for you.", 3.0)


func _glow(which: int, seconds := 3.5) -> void:
	if _tweens[which] != null:
		_tweens[which].kill()
	_lamps[which].material_override = Blocks.material(LIT)
	_tweens[which] = create_tween()
	_tweens[which].tween_interval(seconds)
	_tweens[which].tween_callback(func() -> void: _lamps[which].material_override = null)


func is_lit(which: int) -> bool:
	return _lamps[which].material_override != null
