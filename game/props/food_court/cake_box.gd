extends Prop
## The cake nobody collected, in the walk-in freezer.

var taken := false

var _handle: Interactable
var _boxed: Node3D


func _ready() -> void:
	remember()
	_boxed = pivot(Vector3.ZERO)
	rounded(Vector3(0.36, 0.2, 0.36), 0.01, Vector3(0, 0.1, 0), "#f4f0ea r0.8", _boxed)
	box(Vector3(0.365, 0.202, 0.008), Vector3(0, 0.1, 0), "#d05070 r0.6", _boxed)
	box(Vector3(0.008, 0.202, 0.365), Vector3(0, 0.1, 0), "#d05070 r0.6", _boxed)
	words("HAPPY BIRTHDAY\nIVY", 0.03, Vector3(0, 0.1, 0.184), Color("b03058"), "script", _boxed)
	_handle = handle("Take the birthday cake", Vector3(0.4, 0.26, 0.4), Vector3(0, 0.12, 0), func(player: Player) -> void:
		restore(true)
		Hands.of(player).take(_cake()))


func capture() -> Variant:
	return false # Back in the freezer every time the floor is visited.


func restore(state: Variant) -> void:
	taken = bool(state)
	_boxed.visible = not taken
	_handle.enabled = not taken


func _cake() -> Held:
	var cake := Held.new(&"birthday_cake", "Birthday cake", Vector3(0.28, 0.2, 0.28))
	cake.pose = Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0, -0.4, -0.55))
	cake.mass = 1.0
	cylinder(0.15, 0.008, Vector3(0, 0.004, 0), "#d8c890 r0.4", cake)
	# Eight slices and one that can go.
	for i: int in 9:
		var wedge := PackedVector2Array([Vector2.ZERO])
		for j: int in 5:
			var angle := TAU * (i + j / 4.0) / 9.0
			wedge.append(Vector2(cos(angle), -sin(angle)) * 0.12)
		var piece := pivot(Vector3.ZERO, cake)
		if i == 0:
			piece.name = "Slice"
		for layer: Array in [[0.05, 0.034, "#e8c890 r0.8"], [0.012, 0.065, "#d05070 r0.4"], [0.045, 0.094, "#e8c890 r0.8"], [0.018, 0.125, "#f8e8ec r0.5"]]:
			part(Shapes.prism(wedge, layer[0], Blocks.material(layer[2])), Vector3(0, layer[1], 0), piece).rotation.x = -PI / 2.0
		var way := TAU * i / 9.0
		cylinder(0.004, 0.06, Vector3(cos(way) * 0.085, 0.163, sin(way) * 0.085), ["#58b8d8 r0.5", "#f0b040 r0.5", "#d05070 r0.5"][i % 3], piece)
	words("Ivy", 0.07, Vector3(0, 0.136, 0), Color("b03058"), "script", cake).rotation.x = -PI / 2.0
	return cake
