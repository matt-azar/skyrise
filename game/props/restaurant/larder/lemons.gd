extends Prop
## A bowl of lemons, for the oysters.

const COUNT := 7

var left := COUNT

var _bowl: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	_bowl = pivot(Vector3.ZERO)
	_handle = handle("Take a lemon", Vector3(0.24, 0.16, 0.24), Vector3(0, 0.08, 0), func(player: Player) -> void: _take(player))
	_show()
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"lemon": # Put it back.
		hands.discard()
		left = mini(left + 1, COUNT)
		_show()
		return
	if left <= 0:
		left = COUNT
		Captions.say(self, "You look away, and look back. There are seven again.")
		_show()
		return
	left -= 1
	_show()
	var lemon := Held.new("lemon", "Lemon", Vector3(0.09, 0.07, 0.07))
	lemon.mass = 0.18
	var shape := MeshInstance3D.new()
	shape.mesh = _lemon()
	shape.position.y = 0.032
	lemon.add_child(shape)
	lemon.verb = "Smell"
	lemon.on_use = func(_by: Player) -> void: Captions.say(lemon, "Somewhere south of here, in the morning.")
	hands.take(lemon)


func _lemon() -> ArrayMesh:
	return Shapes.lathe(PackedVector2Array([Vector2(0, -0.046), Vector2(0.006, -0.043), Vector2(0.018, -0.032), Vector2(0.03, -0.012), Vector2(0.031, 0.008), Vector2(0.022, 0.027), Vector2(0.01, 0.037), Vector2(0.007, 0.044), Vector2(0, 0.047)]), Blocks.material("#e9c630 r0.45"), 14)


func _show() -> void:
	for old: Node in _bowl.get_children():
		old.queue_free()
	for i: int in left:
		var at := Vector3(0, 0.082, 0) if i == 6 else Vector3(cos(i * 1.047) * 0.058, 0.052, sin(i * 1.047) * 0.058)
		part(_lemon(), at, _bowl).rotation = Vector3(1.45, i * 1.9, 0.2)


func capture() -> Dictionary:
	return {"left": left}


func restore(state: Dictionary) -> void:
	left = clampi(int(state.get("left", COUNT)), 0, COUNT)
	_show()
