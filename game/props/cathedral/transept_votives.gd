class_name CathedralTranseptVotives
extends Prop
## Twelve small lights on an iron tree, which visitors light as they pray.

const GLASS: Array[String] = ["#7d1d2a r0.25", "#b07a28 r0.25", "#20408f r0.25"]

var lit: Array = [0, 1, 3, 4, 6, 8]

var _flames: MultiMesh
var _light: OmniLight3D
var _handles: Array[Interactable] = []


## Where each light stands: three rings on the tree, wide ones low.
static func spots() -> Array[Vector3]:
	var made: Array[Vector3] = []
	for ring: Array in [[5, 0.4, 0.98, 0.0], [4, 0.29, 1.3, 0.5], [2, 0.18, 1.58, 0.25], [1, 0.0, 1.84, 0.0]]:
		for i: int in int(ring[0]):
			var angle := PI * 0.5 + TAU * (i + float(ring[3])) / float(ring[0])
			made.append(Vector3(cos(angle) * float(ring[1]), ring[2], sin(angle) * float(ring[1])))
	return made


func _ready() -> void:
	remember()
	var places := spots()
	for color: int in 3:
		var cup := Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.022, 0), Vector2(0.034, 0.02), Vector2(0.038, 0.06), Vector2(0.036, 0.062), Vector2(0.031, 0.024), Vector2(0, 0.02)]), Blocks.material(GLASS[color]), 14)
		var cups := CathedralTransept.many(cup, 4, self)
		for k: int in 4:
			cups.set_instance_transform(k, Transform3D(Basis.IDENTITY, places[color + k * 3]))
	_flames = CathedralTransept.many(Shapes.sphere(Vector3(0.018, 0.05, 0.018), Blocks.material(CathedralTransept.FLAME), 10), places.size(), self)
	_light = lamp(Vector3(0, 1.45, 0.25), Color("ffb56b"), 1.0, 4.5)
	for i: int in places.size():
		_handles.append(handle("", Vector3(0.13, 0.16, 0.13), places[i] + Vector3(0, 0.05, 0), func(_player: Player) -> void: use_light(i)))
	_show()


func use_light(i: int) -> void:
	if i in lit:
		lit.erase(i)
		sound("cathedral_transept_puff", spots()[i], -10.0)
	else:
		lit.append(i)
		sound("cathedral_transept_match", spots()[i], -8.0)
	_show()


func _show() -> void:
	for i: int in _handles.size():
		var burning := i in lit
		_flames.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots()[i] + Vector3(0, 0.062, 0)) if burning else CathedralTransept.gone())
		_handles[i].prompt = "Put out the candle" if burning else "Light a candle"
	_light.visible = not lit.is_empty()
	_light.light_energy = 0.25 + 0.07 * lit.size()


func capture() -> Dictionary:
	return {"lit": lit}


func restore(state: Dictionary) -> void:
	lit = (state.get("lit", lit) as Array).map(func(i: Variant) -> int: return int(i))
	_show()
