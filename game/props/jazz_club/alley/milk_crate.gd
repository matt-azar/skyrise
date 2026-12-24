class_name LullAlleyMilk
extends Prop
## Four bottles of milk at a kitchen door. One can be taken, for drinking or for giving away.

const SPOTS: Array[Vector3] = [Vector3(-0.09, 0.02, -0.06), Vector3(0.09, 0.02, -0.06), Vector3(-0.09, 0.02, 0.07), Vector3(0.09, 0.02, 0.07)]

var left := 4

var _bottles: Array[Node3D] = []
var _take: Interactable


func _ready() -> void:
	remember()
	for at: Vector3 in SPOTS:
		var bottle := pivot(at)
		add_bottle(bottle)
		_bottles.append(bottle)
	_take = handle("Take a bottle of milk", Vector3(0.42, 0.34, 0.32), Vector3(0, 0.17, 0), _on_take)
	_show()


static func add_bottle(parent: Node3D) -> void:
	var shape := PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.039, 0.01), Vector2(0.039, 0.12), Vector2(0.019, 0.17), Vector2(0.019, 0.2), Vector2(0.022, 0.205), Vector2(0.022, 0.22), Vector2(0, 0.22)])
	Blocks.add_mesh(parent, "Milk", Shapes.lathe(shape, Blocks.material("#f3eee0 r0.12"), 16), Vector3.ZERO)
	Blocks.add_mesh(parent, "Cap", Shapes.lathe(PackedVector2Array([Vector2(0.0, 0), Vector2(0.021, 0), Vector2(0.021, 0.004), Vector2(0, 0.005)]), Blocks.material("#3a5a8a r0.6"), 14), Vector3(0, 0.221, 0))


func _show() -> void:
	for i: int in _bottles.size():
		_bottles[i].visible = i < left
	LullAlley.allow(_take, left > 0)


func _on_take(player: Player) -> void:
	left -= 1
	_show()
	var bottle := Held.new(&"jazz_milk", "Bottle of milk", Vector3(0.08, 0.23, 0.08))
	add_bottle(bottle)
	bottle.verb = "Drink"
	bottle.on_use = func(by: Player) -> void:
		Sounds.play(by, "freight_sip", Vector3(0, 1.5, 0), -8.0)
		Captions.say(by, "Cold. Delivered this morning, whenever that was.")
		Hands.of(by).discard()
	Hands.of(player).take(bottle)
	sound("hotel_clink", Vector3(0, 0.2, 0), -14.0, 0.8)
	if left == 0: # The milkman has been, though nobody saw them.
		var club := Lull.of(self)
		if club != null:
			await get_tree().create_timer(40.0, false).timeout
			club.when_unseen(self, Vector3(0, 0.15, 0), func() -> void:
				left = 4
				_show())


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state) if int(state) > 0 else 4
	_show()
