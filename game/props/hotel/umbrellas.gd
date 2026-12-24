extends Prop
## Umbrellas to borrow and bring back. One of them is still wet.

const WAYS: Array[Vector2] = [Vector2(0.05, 0.3), Vector2(-0.06, 2.0), Vector2(0.02, 4.2)]

var left := 3

var _standing: Array[Node3D] = []


func _ready() -> void:
	remember()
	for way: Vector2 in WAYS:
		var one := pivot(Vector3(sin(way.y) * 0.05, 0.05, cos(way.y) * 0.05))
		one.rotation = Vector3(cos(way.y) * 0.12, way.y, -sin(way.y) * 0.12)
		_folded(one)
		_standing.append(one)
	cylinder(0.09, 0.002, Vector3(0.16, 0.001, 0.14), "#2a2622 r0.02 a0.6") # A little water.
	handle("Umbrellas", Vector3(0.34, 0.5, 0.34), Vector3(0, 0.78, 0), _on_used)
	_show()


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = int(state)
	_show()


func _on_used(player: Player) -> void:
	if Hands.has(self, "umbrella"):
		Hands.of(player).discard()
		left = mini(left + 1, 3)
	elif left > 0:
		left -= 1
		Hands.of(player).take(_make())
	sound("hotel_letter_land", Vector3(0, 0.5, 0), -14.0, 1.3)
	_show()


func _show() -> void:
	for i: int in 3:
		_standing[i].visible = i < left


func _make() -> Held:
	var held := Held.new(&"umbrella", "Umbrella", Vector3(0.09, 0.09, 0.86))
	held.data = {"open": false}
	var folded := Node3D.new()
	folded.rotation.x = -PI / 2.0
	folded.position = Vector3(0, 0.04, 0.42)
	held.add_child(folded)
	_folded(folded)
	var opened := Node3D.new()
	held.add_child(opened)
	cylinder(0.006, 0.95, Vector3(0, 0.2, 0), "hotel_walnut", opened)
	var canopy: Array[Vector2] = []
	for i: int in 9:
		var angle := i / 8.0 * 1.15
		canopy.append(Vector2(sin(angle) * 0.62, cos(angle) * 0.55 + 0.1))
	canopy.reverse()
	var cloth := part(Shapes.lathe(PackedVector2Array(canopy), Blocks.material("#141a1c r0.8"), 8), Vector3.ZERO, opened)
	var lining := part(cloth.mesh, Vector3.ZERO, opened)
	var inside := StandardMaterial3D.new()
	inside.albedo_color = Color("#1d2628")
	inside.cull_mode = BaseMaterial3D.CULL_FRONT
	lining.material_override = inside
	for i: int in 8:
		var way := Vector3(sin(TAU * i / 8.0), 0, cos(TAU * i / 8.0))
		tube([Vector3(0, 0.63, 0), way * 0.3 + Vector3(0, 0.55, 0), way * 0.55 + Vector3(0, 0.335, 0)], 0.003, "chrome", opened)
	opened.hide()
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0)), Vector3(0.27, -0.33, -0.6))
	held.verb = "Open"
	held.on_use = func(by: Player) -> void:
		held.data.open = not held.data.open
		opened.visible = held.data.open
		folded.visible = not held.data.open
		held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, -0.1)), Vector3(0.26, 0.02, -0.38)) if held.data.open \
				else Transform3D(Basis.from_euler(Vector3(0.5, 0.4, 0)), Vector3(0.27, -0.33, -0.6))
		held.transform = held.pose
		held.verb = "Close" if held.data.open else "Open"
		Sounds.play(by.camera, "hotel_curtain", Vector3(0.2, 0, -0.4), -10.0, 1.8)
		Hands.of(by).describe()
	return held


func _folded(parent: Node3D) -> void:
	lathe([Vector2(0, 0), Vector2(0.006, 0.02), Vector2(0.008, 0.1), Vector2(0.03, 0.14), Vector2(0.036, 0.3), Vector2(0.02, 0.62), Vector2(0.008, 0.66), Vector2(0.007, 0.76)], Vector3.ZERO, "#141a1c r0.8", parent)
	tube([Vector3(0, 0.74, 0), Vector3(0, 0.84, 0), Vector3(0.02, 0.88, 0), Vector3(0.05, 0.89, 0), Vector3(0.075, 0.87, 0), Vector3(0.08, 0.83, 0)], 0.009, "hotel_walnut", parent)
