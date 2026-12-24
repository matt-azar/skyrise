extends Prop
## Five sheep in the shop window and a fence for them to jump. The board counts.
## When someone naps for the third time they come over to see.

const Bed := preload("res://game/props/mall/beds/bed.gd")

var count := 4812
## Where the sheep are: 0 is home, 1 is around a bed, 2 is home but for one.
var away := 0

var _sheep: Array[Node3D] = []
var _order: Array[int] = [0, 1, 2, 3, 4]
var _board: Label3D
var _busy := false
var _bed := -1


func _ready() -> void:
	remember()
	add_to_group(&"mall_sheep")
	var wool := SurfaceTool.new()
	wool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = 2
	var puff := Shapes.sphere(Vector3.ONE, null, 9)
	for i: int in 34:
		var way := Vector3(random.randfn(), random.randfn(), random.randfn()).normalized()
		var size := random.randf_range(0.11, 0.16)
		wool.append_from(puff, 0, Transform3D(Basis.from_scale(Vector3.ONE * size), Vector3(0, 0.29, 0) + way * Vector3(0.1, 0.09, 0.19)))
	for i: int in 5:
		wool.append_from(puff, 0, Transform3D(Basis.from_scale(Vector3.ONE * 0.075), Vector3(sin(i * 1.3) * 0.03, 0.455, 0.235 + cos(i * 1.3) * 0.03)))
	wool.set_material(Blocks.material("#f6eee4 r1.0"))
	var fleece := wool.commit()
	var dark := SurfaceTool.new()
	dark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leg := Shapes.lathe(PackedVector2Array([Vector2(0.018, -0.1), Vector2(0.018, 0.1)]), null, 8)
	for spot: Vector2 in [Vector2(-0.06, -0.12), Vector2(0.06, -0.12), Vector2(-0.06, 0.12), Vector2(0.06, 0.12)]:
		dark.append_from(leg, 0, Transform3D(Basis.IDENTITY, Vector3(spot.x, 0.1, spot.y)))
	dark.append_from(Shapes.sphere(Vector3(0.115, 0.14, 0.17), null, 14), 0, Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0, 0.39, 0.27)))
	for side: float in [-1.0, 1.0]:
		dark.append_from(Shapes.sphere(Vector3(0.09, 0.028, 0.045), null, 8), 0, Transform3D(Basis(Vector3.BACK, side * -0.35), Vector3(side * 0.085, 0.425, 0.24)))
	dark.set_material(Blocks.material("#2a2228 r0.8"))
	fleece = dark.commit(fleece)
	var eyes := SurfaceTool.new()
	eyes.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		eyes.append_from(Shapes.sphere(Vector3.ONE * 0.022, null, 8), 0, Transform3D(Basis.IDENTITY, Vector3(side * 0.04, 0.425, 0.325)))
	eyes.set_material(Blocks.material("#fff6d8 r0.3 g0.6"))
	fleece = eyes.commit(fleece)
	for i: int in 5:
		var one := pivot(_home(i))
		one.rotation.y = PI / 2.0
		part(fleece, Vector3.ZERO, one).visibility_range_end = 0.0
		_sheep.append(one)
	_board = words("", 0.13, Vector3(0.62, 1.98, -0.035), Color("ffd890"), "terminal")
	_board.double_sided = false
	var back := words("", 0.13, Vector3(0.62, 1.98, 0.035), Color("ffd890"), "terminal")
	back.name = "Back"
	back.rotation.y = 0.0
	_board.rotation.y = PI
	handle("Count a sheep", Vector3(0.16, 0.16, 0.14), Vector3(-1.75, 1.06, -0.27), func(_player: Player) -> void: _jump())
	_count()


func capture() -> Variant:
	return {"count": count, "away": away, "bed": _bed, "order": _order}


func restore(state: Variant) -> void:
	count = int(state.count)
	_order.assign((state.order as Array).map(func(n: Variant) -> int: return int(n)))
	away = int(state.away)
	_bed = int(state.bed)
	_count()
	FloorManager.when_complete(_settle)


func _settle() -> void:
	if away == 1:
		for bed: Node in get_tree().get_nodes_in_group(&"mall_bed"):
			if bed.get(&"kind") == _bed:
				gather(bed)
				return
	go_home(away == 2)


## Everyone round a bed, looking at whoever is in it.
func gather(bed: Node3D) -> void:
	away = 1
	_bed = bed.get(&"kind")
	var top: float = Bed.KINDS[_bed][1]
	var spots: Array[Vector3] = [Vector3(-0.42, top, 0.72), Vector3(0.0, top, 0.78), Vector3(0.42, top, 0.7), Vector3(-0.95, 0, 0.1), Vector3(0.98, 0, 0.35)]
	if _bed == 4:
		spots = [Vector3(-0.2, top, 0.7), Vector3(0.2, top, 0.74), Vector3(-0.9, 0, 0.5), Vector3(-1.0, 0, -0.1), Vector3(-0.95, 0, 1.1)]
	for i: int in 5:
		_sheep[i].global_position = bed.to_global(spots[i] + Vector3.UP * (0.03 if i < 3 else 0.0))
		var way := bed.to_global(Vector3(0, 0, -0.7)) - _sheep[i].global_position
		_sheep[i].global_rotation = Vector3(0, atan2(way.x, way.z), 0)
	count += 5
	_count()


## Back to the window. With `nearly`, one stops at the sales desk.
func go_home(nearly: bool) -> void:
	away = 2 if nearly else 0
	for i: int in 5:
		_sheep[_order[i]].position = _home(i)
		_sheep[_order[i]].rotation = Vector3(0, PI / 2.0, 0)
	if nearly:
		var desk := get_tree().get_first_node_in_group(&"mall_beds_phone") as Node3D
		if desk != null:
			var stray := _sheep[_order[4]]
			stray.global_position = desk.to_global(Vector3(-0.1, 0.56, -0.66))
			stray.global_rotation = Vector3(0, desk.global_rotation.y, 0)
	if nearly:
		count += 311
	_count()


## Three wait on the left and two have been over.
func _home(place: int) -> Vector3:
	return Vector3([-0.42, -0.95, -1.48, 1.55, 0.95][place], 0.36, 0.0)


func _jump() -> void:
	sound("button", Vector3(-1.75, 1.0, -0.2), -6.0)
	if _busy:
		return
	if away == 1:
		Captions.say(self, "There is nobody left to count.")
		return
	_busy = true
	var jumper := _sheep[_order[0]]
	var from := jumper.position
	var leap := create_tween()
	leap.tween_method(func(t: float) -> void:
		jumper.position = Vector3(lerpf(from.x, 0.5, t), from.y + sin(t * PI) * 0.62, from.z)
		jumper.rotation = Vector3(lerpf(-0.5, 0.45, t), PI / 2.0, 0), 0.0, 1.0, 0.75)
	sound("mall_beds_baa", Vector3(-0.3, 0.8, 0), -6.0, randf_range(0.85, 1.2))
	await leap.finished
	jumper.rotation = Vector3(0, PI / 2.0, 0)
	sound("mall_beds_counter", Vector3(0.6, 2, 0), -4.0)
	count += 1
	_count()
	# The queue closes up, and the first one over goes round the back.
	var last := _sheep[_order[3]]
	last.position = Vector3(-2.0, 0.36, 0)
	var next := [_order[1], _order[2], _order[3], _order[4], _order[0]]
	_order.assign(next)
	var walk := create_tween().set_parallel()
	for i: int in 5:
		if i == 4 and away == 2: # The stray stays where it is.
			pass
		walk.tween_property(_sheep[_order[i]], "position", _home(i), 0.7).set_trans(Tween.TRANS_SINE)
	away = 0
	await walk.finished
	_busy = false
	if count % 100 == 57:
		Captions.say(self, "You could stop now. You could stop any time.")


func _count() -> void:
	_board.text = str(count)
	(get_node(^"Back") as Label3D).text = str(count)
