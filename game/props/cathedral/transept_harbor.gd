class_name CathedralTranseptHarbor
extends Prop
## A stone trough of water with a toy harbor lamp at its end. The player folds paper boats
## and floats them. There is room for twelve, but only eleven are ever found there later.

const WIDE := 1.3
const DEEP := 0.4
const LEVEL := 0.935 ## The water's height.
const MOST := 12

var afloat := 3

var _boats: MultiMesh
var _fold: Interactable
var _time := 0.0
var _new := 1.0 # How far the newest has come down onto the water.


func _ready() -> void:
	remember()
	_boats = CathedralTransept.many(_paper_boat(), MOST, self)
	_fold = handle("Fold a paper boat", Vector3(WIDE, 0.2, DEEP), Vector3(0, LEVEL + 0.05, 0), func(_player: Player) -> void: float_one())
	CathedralTransept.watch(self, 7.0, func(near: bool) -> void: set_process(near))
	set_process(false)
	_process(0.0)


## Two sides that meet at the ends, and the point in the middle.
func _paper_boat() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var bow := Vector3(0.062, 0.036, 0)
	var stern := Vector3(-0.062, 0.036, 0)
	var peak := Vector3(0, 0.062, 0)
	for side: float in [-1.0, 1.0]:
		var keel := [Vector3(0.03, 0, side * 0.006), Vector3(-0.03, 0, side * 0.006)]
		var rim := Vector3(0, 0.021, side * 0.024)
		for corners: Array in [[bow, keel[0], rim], [keel[0], keel[1], rim], [keel[1], stern, rim], [Vector3(0.036, 0.02, 0), peak, Vector3(-0.036, 0.02, 0)]]:
			var normal: Vector3 = (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
			if normal.z * side < 0.0:
				normal = -normal
			for corner: Vector3 in corners:
				tool.set_normal(normal)
				tool.add_vertex(corner)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color("d8d0bb")
	paper.roughness = 0.95
	paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(paper)
	return tool.commit()


func float_one() -> void:
	if afloat >= MOST:
		return
	afloat += 1
	_new = 0.0
	sound("cathedral_transept_float", Vector3(0, LEVEL, 0), -4.0)
	if afloat == MOST:
		Captions.say(self, "Twelve.", 2.5)
		_lose_one()
	_show_fold()


func _lose_one() -> void:
	await get_tree().create_timer(5.0, false).timeout
	var here := Cathedral.of(self) if is_inside_tree() else null
	if here != null:
		here.when_unseen(self, Vector3(0, LEVEL, 0), func() -> void:
			afloat = mini(afloat, MOST - 1)
			_process(0.0)
			_show_fold())


func _show_fold() -> void:
	_fold.enabled = afloat < MOST
	_fold.collision_layer = Interactable.LAYER if afloat < MOST else 0


func _process(delta: float) -> void:
	_time += delta
	_new = minf(_new + delta * 1.6, 1.0)
	for i: int in MOST:
		var at := CathedralTransept.gone()
		if i < afloat:
			var slot := Vector2((i % 6 - 2.5) * 0.19, (i / 6 - 0.5) * 0.17) if i < 12 else Vector2.ZERO
			var drift := Vector2(sin(_time * 0.23 + i * 1.9), cos(_time * 0.19 + i * 2.7)) * Vector2(0.03, 0.022)
			var high := LEVEL - 0.004 + 0.0015 * sin(_time * 1.7 + i) + (0.25 * (1.0 - _new) * (1.0 - _new) if i == afloat - 1 else 0.0)
			at = Transform3D(Basis.from_euler(Vector3(0.05 * sin(_time * 1.3 + i), i * 2.4 + 0.4 * sin(_time * 0.17 + i * 0.7), 0.04 * cos(_time * 1.1 + i))), Vector3(slot.x + drift.x, high, slot.y + drift.y))
		_boats.set_instance_transform(i, at)


func capture() -> Dictionary:
	return {"afloat": mini(afloat, MOST - 1)}


func restore(state: Dictionary) -> void:
	afloat = clampi(int(state.get("afloat", afloat)), 0, MOST - 1)
	_show_fold()
	_process(0.0)
