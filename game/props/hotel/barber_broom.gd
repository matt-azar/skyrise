extends Prop
## The broom in the corner, to borrow and put back.

var _broom: Node3D
var _handle: Interactable


func _ready() -> void:
	_broom = pivot(Vector3.ZERO)
	_build(_broom)
	_broom.rotation.x = -0.12
	_handle = handle("Take the broom", Vector3(0.36, 1.35, 0.2), Vector3(0, 0.7, 0), func(player: Player) -> void:
		if Hands.has(self, "broom"):
			Hands.of(player).discard()
			_broom.show()
			_handle.prompt = "Take the broom"
		elif _broom.visible:
			_broom.hide()
			_handle.prompt = "Put the broom back"
			Hands.of(player).take(_make())
		else:
			_broom.show()
			_handle.prompt = "Take the broom"
		sound("hotel_lib_piece", Vector3(0, 0.5, 0), -8.0, 0.6))


func _make() -> Held:
	var held := Held.new(&"broom", "Broom", Vector3(0.34, 0.1, 0.1))
	var stick := Node3D.new()
	held.add_child(stick)
	_build(stick)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.1, 0.0)), Vector3(0.24, -1.0, -0.95))
	return held


func _build(on: Node3D) -> void:
	Blocks.add_mesh(on, "Stick", Blocks.cylinder_mesh(Vector3(0.026, 1.25, 0.026), "hotel_walnut"), Vector3(0, 0.76, 0))
	Blocks.add_mesh(on, "Head", Blocks.rounded_mesh(Vector3(0.34, 0.045, 0.07), 0.015, "hotel_walnut"), Vector3(0, 0.125, 0))
	Blocks.add_mesh(on, "Bristles", Blocks.box_mesh(Vector3(0.33, 0.1, 0.06), "#2a2018 r1"), Vector3(0, 0.055, 0))
