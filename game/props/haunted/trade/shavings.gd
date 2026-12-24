class_name HauntedShavings
extends Prop
## Curls of pine on the floor, to be swept up with the broom. Planing makes more.

const MOST := 28
const EACH := 4

var amount := 16

var _curls: MultiMeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var path := PackedVector3Array()
	for i: int in 15:
		var turn := i * 0.75
		var wide := 0.012 + i * 0.0011
		path.append(Vector3(cos(turn) * wide, sin(turn) * wide, i * 0.0022))
	var curl := HauntedShapes.tube(path, 0.0028, Blocks.material("#d6b27c r0.85"), 4)
	_curls = MultiMeshInstance3D.new()
	_curls.multimesh = MultiMesh.new()
	_curls.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_curls.multimesh.mesh = curl
	_curls.multimesh.instance_count = MOST
	_curls.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	_curls.visibility_range_end = 10.0
	var dice := RandomNumberGenerator.new()
	dice.seed = 6
	for i: int in MOST:
		var at := Vector3(dice.randf_range(-0.35, 0.35), 0.024, dice.randf_range(-0.8, 0.8))
		_curls.multimesh.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(0, dice.randf() * TAU, dice.randf() * TAU)).scaled(Vector3.ONE * dice.randf_range(0.8, 1.5)), at))
	add_child(_curls)
	_handle = handle("Sweep up", Vector3(0.9, 0.08, 1.8), Vector3(0, 0.03, 0), func(_by: Player) -> void: sweep())
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"shavings":
				amount = mini(amount + 2, MOST)
				_show())
	_show()


func sweep() -> void:
	if not Hands.has(self, "broom"):
		Captions.say(self, "There is a broom on the wall.")
		return
	sound("haunted_trade_sweep", Vector3.ZERO, -8.0, randf_range(0.9, 1.1))
	amount = maxi(amount - EACH, 0)
	_show()
	if amount == 0:
		Captions.say(self, "Clean. Behind the wall, somebody says thank you.")


func _show() -> void:
	_curls.multimesh.visible_instance_count = amount
	_handle.enabled = amount > 0
	_handle.collision_layer = Interactable.LAYER if amount > 0 else 0


func capture() -> Variant:
	return amount


func restore(state: Variant) -> void:
	amount = int(state)
	_show()
