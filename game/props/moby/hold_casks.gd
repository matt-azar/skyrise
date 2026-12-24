class_name MobyHoldCasks
extends Prop
## A tier of casks, stowed "bung up and bilge free" with each row in the hollows of the one
## below. They lie along Z, all drawn at once. Bodies are made here too, one box a row.

const LONG := 1.16
const BELLY := 0.4
const STEP := 0.82
const RISE := 0.7
const DUNNAGE := 0.09
const BRANDS := ["sperm", "water", "beef", "bread", "whale", "staves"]

@export var rows: Array = [3, 2, 1] ## How many in each row, from the bottom.
@export var brand := "sperm"
@export var solid := true
@export var luck := 1


func _ready() -> void:
	var places: Array[Transform3D] = []
	for row: int in rows.size():
		var many := int(rows[row])
		for i: int in many:
			places.append(Transform3D(Basis.IDENTITY, spot(i, many, row)))
		if solid:
			var high := BELLY * 2.0 if row == 0 else RISE
			Blocks.add_shape(self, "Row%d" % row, Vector3(many * STEP, high, LONG), Vector3(0, DUNNAGE + (BELLY if row == 0 else BELLY * 2.0 + RISE * (row - 0.5)), 0))
	add_child(draw(places, luck))
	add_child(draw_brands(places, brand))
	add_child(MobyHoldKit.show(dunnage(int(rows[0]))))


static func spot(i: int, many: int, row: int) -> Vector3:
	return Vector3((i - (many - 1) / 2.0) * STEP, DUNNAGE + BELLY + row * RISE, 0)


## Casks at these places, each a little different.
static func draw(places: Array[Transform3D], luck_now: int) -> MultiMeshInstance3D:
	var dice := RandomNumberGenerator.new()
	dice.seed = luck_now
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_colors = true
	many.mesh = MobyHoldKit.shared("cask", _cask)
	many.instance_count = places.size()
	for i: int in places.size():
		var lean := Basis(Vector3.BACK, dice.randf_range(-0.09, 0.09))
		if dice.randf() < 0.5:
			lean = lean * Basis(Vector3.UP, PI)
		many.set_instance_transform(i, places[i] * Transform3D(lean, Vector3(0, 0, dice.randf_range(-0.02, 0.02))))
		var light := dice.randf_range(0.72, 1.1)
		many.set_instance_color(i, Color(light, light * dice.randf_range(0.94, 1.0), light * dice.randf_range(0.86, 1.0)))
	var node := MultiMeshInstance3D.new()
	node.name = "Casks"
	node.multimesh = many
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


static var _ink: StandardMaterial3D


static func draw_brands(places: Array[Transform3D], brand_now: String) -> MultiMeshInstance3D:
	if _ink == null:
		_ink = StandardMaterial3D.new()
		_ink.albedo_texture = load("res://art/textures/moby_hold/brands.png")
		_ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		_ink.alpha_scissor_threshold = 0.4
		_ink.albedo_color = Color(0.05, 0.035, 0.025)
		_ink.roughness = 0.9
	var cell := maxi(BRANDS.find(brand_now), 0)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_ink)
	for side: float in [1.0, -1.0]:
		for corner: Vector2 in [Vector2(-1, 1), Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			tool.set_normal(Vector3(0, 0, side))
			tool.set_uv(Vector2((cell % 3 + 0.5 + corner.x * 0.49) / 3.0, (cell / 3 + 0.5 - corner.y * 0.49) / 2.0))
			tool.add_vertex(Vector3(corner.x * 0.25 * side, corner.y * 0.25, side * (LONG / 2.0 - 0.033)))
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = tool.commit()
	many.instance_count = places.size()
	for i: int in places.size():
		many.set_instance_transform(i, places[i] * Transform3D(Basis(Vector3.BACK, sin(i * 2.7) * 0.05), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.name = "Brands"
	node.multimesh = many
	node.visibility_range_end = 12.0
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	return node


## Beds and quoins under the lowest row, so the bilges hang free.
static func dunnage(many: int) -> ArrayMesh:
	return MobyHoldKit.shared("dunnage %d" % many, func(kit: MobyHoldKit) -> void:
		for z: float in [-0.36, 0.36]:
			kit.box(Vector3(many * STEP + 0.1, 0.085, 0.1), Vector3(0, 0.0425, z), "pine")
			for i: int in many:
				var middle := (i - (many - 1) / 2.0) * STEP
				for side: float in [-1.0, 1.0]:
					kit.plate([Vector2(0, 0), Vector2(0.15, 0), Vector2(0.15, 0.07)], 0.09, Vector3(middle + side * 0.2 - (0.0 if side > 0.0 else 0.0), 0.085, z), "pine", Vector3(0, 0.0 if side > 0.0 else 180.0, 0)))


## One cask lying along Z, its middle at the origin and its bung on top.
static func _cask(kit: MobyHoldKit) -> void:
	var half := LONG / 2.0
	var outline: Array[Vector2] = []
	for i: int in 9:
		var y := lerpf(-half, half, i / 8.0)
		outline.append(Vector2(bilge(y), y + half))
	kit.turned(outline, Vector3(0, 0, -half), "stave", Vector3.BACK, 20)
	for side: float in [-1.0, 1.0]:
		var way := Vector3(0, 0, side)
		# The chime stands proud of the head.
		kit.turned([Vector2(bilge(half), 0), Vector2(bilge(half) - 0.02, 0.0), Vector2(bilge(half) - 0.03, -0.04)], way * half, "stave", way, 20)
		kit.turned([Vector2(bilge(half) - 0.026, 0), Vector2(0, 0.0)], way * (half - 0.035), "head", way, 20)
		for hoop: Array in [[half - 0.028, 0.055], [half - 0.13, 0.045], [half - 0.31, 0.045]]:
			var at := float(hoop[0])
			var wide := float(hoop[1])
			var low := at - wide / 2.0
			var high := at + wide / 2.0
			kit.turned([Vector2(bilge(low), 0), Vector2(bilge(low) + 0.006, 0.0), Vector2(bilge(high) + 0.006, wide), Vector2(bilge(high), wide)], way * low, "rust" if wide < 0.05 else "iron", way, 20)
	kit.turned([Vector2(0.036, 0), Vector2(0.036, 0.006), Vector2(0.03, 0.016), Vector2(0, 0.018)], Vector3(0, BELLY - 0.004, 0), "oak", Vector3.UP, 10)


static func bilge(y: float) -> float:
	var out := y / (LONG / 2.0)
	return BELLY - 0.068 * out * out
