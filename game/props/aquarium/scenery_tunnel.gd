extends Prop
## The walk through the foot of the Ocean tank: a clear vault on brass ribs.
## The floor, curbs and lights are boxes in data, so that light bakes on them.

const LENGTH := 16.0
const RADIUS := 1.2
const SPRING := 1.1 # Where the straight sides begin to bend.
const CURB := 0.16
const RIB_GAP := 2.6
const BRASS := preload("res://game/props/aquarium/scenery_brass.gdshader")
const PANE := preload("res://game/props/aquarium/pane.gdshader")


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		Blocks.add_shape(self, "Side%d" % int(side), Vector3(LENGTH, 2.4, CURB), Vector3(0, 1.2, side * (RADIUS - CURB / 2.0)))
	Blocks.add_shape(self, "Crown", Vector3(LENGTH, 0.1, 2.0), Vector3(0, SPRING + RADIUS + 0.05, 0))
	_build_vault()
	FloorManager.when_complete(_build_ribs)


## The inside of the arch, from one curb over to the other. x is across, y is up.
static func arch(radius: float) -> PackedVector2Array:
	const STEPS := 28
	var result := PackedVector2Array([Vector2(-radius, CURB)])
	for i: int in STEPS + 1:
		var turn := PI * i / STEPS
		result.append(Vector2(-cos(turn) * radius, SPRING + sin(turn) * radius))
	result.append(Vector2(radius, CURB))
	return result


func _build_vault() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var line := arch(RADIUS - 0.012)
	for i: int in line.size():
		var way := _outward(line, i)
		for x: float in [-LENGTH / 2.0, LENGTH / 2.0]:
			tool.set_normal(Vector3(0, -way.y, -way.x))
			tool.add_vertex(Vector3(x, line[i].y, line[i].x))
	for i: int in line.size() - 1:
		for step: int in [0, 1, 3, 0, 3, 2]:
			tool.add_index(i * 2 + step)
	var pane := ShaderMaterial.new()
	pane.shader = PANE
	tool.set_material(pane)
	var node := part(tool.commit(), Vector3.ZERO)
	node.name = "Vault"
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Brass seen through water fades like everything else in the tank.
func _build_ribs() -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ribs := int(LENGTH / RIB_GAP / 2.0)
	for i: int in range(-ribs, ribs + 1):
		var last := absi(i) == ribs
		_rib(tool, i * RIB_GAP, 0.16 if last else 0.07, 0.075 if last else 0.05)
		for side: float in [-1.0, 1.0]: # A foot on the curb.
			_bar(tool, Vector3(i * RIB_GAP, CURB + 0.05, side * (RADIUS - 0.045)), Vector3(0.24 if last else 0.15, 0.1, 0.09))
	for side: float in [-1.0, 1.0]:
		_bar(tool, Vector3(0, CURB + 0.012, side * (RADIUS - CURB + 0.012)), Vector3(LENGTH, 0.024, 0.03))
	# A thin seam along the crown, where the two halves of the vault meet.
	_bar(tool, Vector3(0, SPRING + RADIUS - 0.018, 0), Vector3(LENGTH, 0.012, 0.022))
	var tank := Tank.find(self, "ocean")
	var brass: ShaderMaterial
	if tank != null:
		brass = tank.wet(BRASS)
		for id: String in ["aq_tunnel_floor", "aq_tunnel_tile"]:
			tank.adopt(Blocks.material(id) as ShaderMaterial)
	else:
		brass = ShaderMaterial.new()
		brass.shader = BRASS
	tool.set_material(brass)
	part(tool.commit(), Vector3.ZERO).name = "Ribs"


static func _outward(line: PackedVector2Array, i: int) -> Vector2:
	var along := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
	return Vector2(-along.y, along.x)


## An arch of brass, `wide` along the tunnel and `deep` into it.
func _rib(tool: SurfaceTool, x: float, wide: float, deep: float) -> void:
	var outer := arch(RADIUS)
	var inner := arch(RADIUS - deep)
	for i: int in outer.size() - 1:
		var a := _outward(outer, i)
		var b := _outward(outer, i + 1)
		for side: float in [-1.0, 1.0]:
			var at := x + side * wide / 2.0
			_face(tool, [Vector3(at, outer[i].y, outer[i].x), Vector3(at, outer[i + 1].y, outer[i + 1].x), Vector3(at, inner[i + 1].y, inner[i + 1].x), Vector3(at, inner[i].y, inner[i].x)],
					[Vector3(side, 0, 0), Vector3(side, 0, 0), Vector3(side, 0, 0), Vector3(side, 0, 0)])
		for shell: PackedVector2Array in [outer, inner]:
			var out := 1.0 if shell == outer else -1.0
			var from := Vector3(0, a.y, a.x) * out
			var to := Vector3(0, b.y, b.x) * out
			_face(tool, [Vector3(x - wide / 2.0, shell[i].y, shell[i].x), Vector3(x - wide / 2.0, shell[i + 1].y, shell[i + 1].x), Vector3(x + wide / 2.0, shell[i + 1].y, shell[i + 1].x), Vector3(x + wide / 2.0, shell[i].y, shell[i].x)],
					[from, to, to, from])


func _bar(tool: SurfaceTool, at: Vector3, size: Vector3) -> void:
	for axis: int in 3:
		for side: float in [-1.0, 1.0]:
			var way := Vector3.ZERO
			way[axis] = side
			var one := Vector3.ZERO
			one[(axis + 1) % 3] = size[(axis + 1) % 3] / 2.0
			var two := Vector3.ZERO
			two[(axis + 2) % 3] = size[(axis + 2) % 3] / 2.0
			var middle := at + way * size[axis] / 2.0
			_face(tool, [middle - one - two, middle + one - two, middle + one + two, middle - one + two], [way, way, way, way])


func _face(tool: SurfaceTool, corners: Array[Vector3], normals: Array[Vector3]) -> void:
	var flip := (corners[1] - corners[0]).cross(corners[2] - corners[0]).dot(normals[0]) >= 0.0
	for i: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		tool.set_normal(normals[i])
		tool.add_vertex(corners[i])
