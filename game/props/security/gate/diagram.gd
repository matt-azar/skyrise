extends Prop
## The big cutaway. A switch and a lamp stand by each tier, and they work the
## real ones. The Eye lights up while anybody watches a screen, and so does the
## cell they watch.

const SIZE := Vector2(2.2, 1.76)
const MIDDLE := Vector3(0, 1.65, 0.058)
# These places come from tools/security/gate_art.py.
const PIXELS := Vector2(1200, 960)
const FLOORS: Array[int] = [790, 640, 490, 340]
const LEFT := 102
const RIGHT := 754
const STEP := 58

var _net: SecurityNet
var _lamps: Array[MeshInstance3D] = []
var _levers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _cells := MultiMesh.new()
var _eye: MeshInstance3D
var _watched := -1


func _ready() -> void:
	_net = SecurityNet.of(self)
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load("res://art/textures/security/gate_cutaway.webp") as Texture2D
	paint.roughness = 0.5
	paint.emission_enabled = true
	paint.emission_texture = paint.albedo_texture
	paint.emission_energy_multiplier = 0.12
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = paint
	part(sheet, MIDDLE)
	for tier: int in SecurityNet.TIERS:
		var at := _on_sheet(Vector2(1153, FLOORS[tier] - 52))
		var plate := box(Vector3(0.062, 0.17, 0.008), at + Vector3(0, 0, 0.004), "hotel_brass")
		plate.name = "Plate%d" % (tier + 1)
		_lamps.append(ball(0.02, at + Vector3(0, 0.045, 0.012), "#ffb040 r0.3"))
		var lever := pivot(at + Vector3(0, -0.035, 0.01))
		box(Vector3(0.014, 0.05, 0.016), Vector3(0, 0, 0.014), "#1c1a18 r0.3", lever)
		_levers.append(lever)
		var use_it := handle("", Vector3(0.13, 0.22, 0.09), at + Vector3(0, 0, 0.03), func(_player: Player) -> void: _net.switch_tier(tier, not _net.tiers_on[tier]))
		use_it.name = "Tier%d" % (tier + 1)
		_handles.append(use_it)
	_eye = box(Vector3(0.05, 0.032, 0.004), _on_sheet(Vector2(600, 440)) + Vector3(0, 0, 0.003), "#ffd070 r0.4")
	_cells.transform_format = MultiMesh.TRANSFORM_3D
	_cells.use_colors = true
	var dot := BoxMesh.new()
	dot.size = Vector3(0.022, 0.013, 0.006)
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.vertex_color_use_as_albedo = true
	dot.material = glow
	_cells.mesh = dot
	_cells.instance_count = 48
	for i: int in 48:
		var column := i % 12
		var x := (LEFT + column * STEP if column < 6 else RIGHT + (column - 6) * STEP) + 25
		_cells.set_instance_transform(i, Transform3D(Basis.IDENTITY, _on_sheet(Vector2(x, FLOORS[i / 12] - 116)) + Vector3(0, 0, 0.003)))
	var node := MultiMeshInstance3D.new()
	node.multimesh = _cells
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_net.tier_switched.connect(_on_switched)
	_net.watched.connect(func(index: int) -> void:
		_watched = index
		_show())
	_show()


func _on_sheet(pixel: Vector2) -> Vector3:
	var at := (pixel / PIXELS - Vector2(0.5, 0.5)) * SIZE
	return MIDDLE + Vector3(at.x, -at.y, 0)


## Where a cell is drawn. Two cells share each picture, one near and one far.
func _drawn(cell: Dictionary) -> int:
	var x := cos(TAU * int(cell.side) / SecurityNet.SIDES)
	return int(cell.tier) * 12 + clampi(floori((x + 1.0) * 6.0), 0, 11)


func _on_switched(tier: int, _on: bool) -> void:
	sound("security_gate_switch", _levers[tier].position, -8.0)
	_show()


func _show() -> void:
	for tier: int in SecurityNet.TIERS:
		var on := _net.tiers_on[tier]
		_lamps[tier].material_override = Blocks.material("#ffb040 r0.3 g3" if on else "#4a3a20 r0.3")
		_levers[tier].rotation.x = -0.6 if on else 0.6
		_handles[tier].prompt = "Switch tier %d %s" % [tier + 1, "off" if on else "on"]
	for i: int in 48:
		_cells.set_instance_color(i, Color("e8b050") if _net.tiers_on[i / 12] else Color("54605a"))
	if _watched >= 0 and not _net.cell_of(_watched).is_empty():
		_cells.set_instance_color(_drawn(_net.cell_of(_watched)), Color("ff5a30"))
	_eye.material_override = Blocks.material("#ffd070 r0.4 g3" if _watched >= 0 else "#5a5038 r0.5")
