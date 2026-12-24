class_name MoonSuitsPole
extends MoonSuitsProp
## A pole to hop beside. The orange ring stays at the best anybody's feet have done.
## From the ground two meters is all there is. The porch is right there, though.

const REACH := 2.1
const TOP := 4.45
const FOOT := 0.3048
const MARKS: Array[Array] = [["LIONEL", 0.55], ["SAM", 1.32], ["PEG", 1.66], ["IRIS", 1.98], ["THEO (OFF THE RAIL)", 2.62], ["IVY", 4.18]]

var best := 0.0

var _ring: Node3D
var _label: Label3D
var _said := 0.0
var _player: Player


func _ready() -> void:
	for i: int in MARKS.size():
		var y: float = MARKS[i][1]
		box(Vector3(0.12, 0.008, 0.12), Vector3(0, y, 0), BLACK)
		var label := tape(MARKS[i][0], 0.035, Vector3(0, y + 0.032, 0.049))
		label.visibility_range_end = 14.0
	for i: int in range(1, 15):
		sign_words(str(i), 0.05, Vector3(0.0, i * FOOT - 0.04, 0.048) + Vector3(0, 0, 0), INK if i % 2 else PALE).visible = i % 2 == 0
	_ring = pivot(Vector3(0, 0.12, 0))
	lathe([Vector2(0.075, 0), Vector2(0.10, 0), Vector2(0.10, 0.045), Vector2(0.075, 0.045), Vector2(0.075, 0)], Vector3.ZERO, "#f0c040 r0.4", _ring)
	_label = sign_words("", 0.06, Vector3(0.2, 0.02, 0.06), Color("f0c040"), "sign", _ring)
	_label.outline_size = 14
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var around := Area3D.new()
	around.collision_layer = 0
	around.collision_mask = 4
	around.position.y = 2.5
	add_child(around)
	Blocks.add_shape(around, "Shape", Vector3(REACH * 2.0, 7.0, REACH * 2.0), Vector3.ZERO)
	around.body_entered.connect(func(body: Node3D) -> void:
		if body is Player:
			_player = body
			set_physics_process(true))
	around.body_exited.connect(func(body: Node3D) -> void:
		if body == _player:
			_player = null
			set_physics_process(false))
	remember()
	_show()
	set_physics_process(false)
	MoonBase.outdoors(self)


func _physics_process(_delta: float) -> void:
	if _player == null or _player.is_on_floor():
		if _said > 0.0:
			_told()
		return
	var high := clampf(_player.global_position.y - global_position.y, 0.0, TOP)
	if high > best + 0.01:
		best = high
		_said = best
		_show()


func _told() -> void:
	_said = 0.0
	sound("moon_suits_bell", Vector3(0, best, 0), -8.0)
	Captions.say(self, "%d feet %d inches." % [floori(best / FOOT), floori(fposmod(best / FOOT, 1.0) * 12.0)])
	if best > 2.2:
		MoonBase.enter(self, "suits_hop")


func _show() -> void:
	_ring.position.y = maxf(best, 0.12)
	_label.text = "YOU  %d'%d\"" % [floori(best / FOOT), floori(fposmod(best / FOOT, 1.0) * 12.0)] if best > 0.0 else "HOP"


func capture() -> float:
	return best


func restore(state: Variant) -> void:
	best = clampf(float(state), 0.0, TOP)
	_show()
