extends Prop
## An umbrella stand. Take one, and F opens it.

const Pieces := preload("res://game/props/mall/pieces.gd")
const COLORS: Array[Array] = [[GymClub.COBALT, GymClub.WHITE], [GymClub.ORANGE, GymClub.YELLOW], [GymClub.INK, GymClub.INK]]

var gone: Array = []

var _shapes: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in COLORS.size():
		var one := pivot(Vector3(cos(TAU * i / 3.0) * 0.05, 0.03, sin(TAU * i / 3.0) * 0.05))
		one.rotation = Vector3(sin(TAU * i / 3.0) * 0.12, i * 1.3, -cos(TAU * i / 3.0) * 0.12)
		_shut(i, one)
		_shapes.append(one)
	handle("Take an umbrella", Vector3(0.36, 1.0, 0.36), Vector3(0, 0.5, 0), _use)


func capture() -> Variant:
	return gone


func restore(state: Variant) -> void:
	gone = (state as Array).map(func(i: Variant) -> int: return int(i))
	for i: int in _shapes.size():
		_shapes[i].visible = i not in gone


func _use(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and String(held.id).begins_with("gym_umbrella:"):
		gone.erase(int(String(held.id).get_slice(":", 1)))
		Hands.of(player).discard()
	else:
		var left := range(COLORS.size()).filter(func(i: int) -> bool: return i not in gone)
		if left.is_empty():
			gone.clear() # Somebody always brings them back.
			left = [0]
		gone.append(left[0])
		Hands.of(player).take(_umbrella(left[0]))
	sound("rustle", Vector3(0, 0.6, 0), -12.0, 0.8)
	restore(gone)


func _umbrella(i: int) -> Held:
	var held := Held.new(StringName("gym_umbrella:%d" % i), "Umbrella", Vector3(0.1, 0.1, 0.8))
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 0.0, -0.25)), Vector3(0.24, -0.55, -0.55))
	var shut := pivot(Vector3(0, 0.86, 0), held)
	_shut(i, shut)
	shut.rotation.x = PI # Handle down
	var open := pivot(Vector3.ZERO, held)
	_open(i, open)
	open.hide()
	held.verb = "Open"
	held.on_use = func(by: Player) -> void:
		open.visible = not open.visible
		shut.visible = not open.visible
		held.verb = "Close" if open.visible else "Open"
		held.pose = Transform3D(Basis.from_euler(Vector3(0.12, 0, -0.1)), Vector3(0.2, -0.42, -0.42)) if open.visible else Transform3D(Basis.from_euler(Vector3(-0.35, 0, -0.25)), Vector3(0.24, -0.55, -0.55))
		held.transform = held.pose
		Sounds.play(by, "gym_reception_umbrella", Vector3(0, 1.6, 0), -5.0, 1.0 if open.visible else 1.25)
		Hands.of(by).describe()
	return held


## Point down, handle up.
func _shut(i: int, to: Node3D) -> void:
	part(Pieces.of("gym_things", "UmbrellaShut"), Vector3.ZERO, to).material_override = _cloth(COLORS[i][0])
	part(Pieces.of("gym_things", "UmbrellaRod"), Vector3.ZERO, to)


## Handle down, canopy over the player's head.
func _open(i: int, to: Node3D) -> void:
	part(Pieces.of("gym_things", "CanopyA"), Vector3.ZERO, to).material_override = _cloth(COLORS[i][0])
	part(Pieces.of("gym_things", "CanopyB"), Vector3.ZERO, to).material_override = _cloth(COLORS[i][1])
	part(Pieces.of("gym_things", "UmbrellaFrame"), Vector3.ZERO, to)


static func _cloth(paint: String) -> StandardMaterial3D:
	return Pieces.paint(Color(paint.get_slice(" ", 0)), 0.8)
