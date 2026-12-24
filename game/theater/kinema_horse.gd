class_name KinemaHorse
extends Prop
## Twelve photographs of a mare in 1878 and a crank. Turning it runs a light
## along them, and a ground glass shows her gallop as fast as the hand goes.

const PLATE := Vector2(0.2, 0.125)
const APART := 0.222
const ROW := 1.72
const GLASS := Vector3(0, 1.3, 0.17)
const GLASS_SIZE := Vector2(0.448, 0.28)
const STRIDE := 11 # Photographs in one stride. The last one is of her standing.
const A_TURN := 14.0 # Photographs passed by one turn of the crank.
const HOOVES: Array[int] = [3, 5, 7, 9] # Where a foot comes down.
const REST := 1.6 # Seconds until she stands.

var crank := MutoscopeCrank.new()

var _viewer: PropStation
var _arm: Node3D
var _row: ShaderMaterial
var _glass: ShaderMaterial
var _glow: OmniLight3D
var _shown := STRIDE
var _shine := 0.0
var _idle := REST


func _ready() -> void:
	remember()
	_row = KinemaSpinner.paint("kinema_plates", "horse.jpg")
	part(_plates(), Vector3(0, ROW, 0.052))
	_glass = KinemaSpinner.paint("kinema_plates", "horse.jpg")
	_glass.set_shader_parameter(&"glass", 1.0)
	part(KinemaSpinner.quad(GLASS_SIZE, _glass), GLASS)
	_arm = pivot(Vector3(0.36, 1.24, 0.19))
	cylinder(0.03, 0.03, Vector3.ZERO, "#d49445 r0.33 m0.6", _arm).rotation.x = PI / 2.0
	rounded(Vector3(0.022, 0.13, 0.012), 0.005, Vector3(0, 0.055, 0.018), "#d49445 r0.33 m0.6", _arm)
	cylinder(0.014, 0.075, Vector3(0, 0.112, 0.058), "#2c1a12 r0.45", _arm).rotation.x = PI / 2.0
	_viewer = station("Turn the crank", "[W] [S] or circle the mouse to turn the crank", Vector3(0.95, 0.5, 0.2), Vector3(0, 1.27, 0.14), Vector3(0, 1.52, 1.72), Vector3(0, 1.52, 0))
	_viewer.field_of_view = 51.0
	_viewer.pressed.connect(func(event: InputEvent) -> void: crank.feel(event))
	_viewer.finished.connect(crank.let_go)
	_glow = lamp(Vector3(0, ROW, 0.35), Color(1.0, 0.84, 0.6), 0.0, 1.1)
	_glow.hide()
	_tell()
	Blocks.light_from_probes(self)


## All twelve as one mesh. UV2 says which photograph each one is.
func _plates() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_row)
	for i: int in 12:
		var middle := (i - 5.5) * APART
		for corner: Vector2 in [Vector2(0, 1), Vector2(0, 0), Vector2(1, 1), Vector2(1, 0)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(corner)
			tool.set_uv2(Vector2(i, 0))
			tool.add_vertex(Vector3(middle + (corner.x - 0.5) * PLATE.x, (0.5 - corner.y) * PLATE.y, 0))
		for index: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 4 + index)
	return tool.commit()


## Which photograph is lit, counting from 0.
func plate() -> int:
	return _shown


func _process(delta: float) -> void:
	if not _viewer.in_use() and _shine == 0.0:
		return
	if _viewer.in_use():
		crank.turn(delta)
	var moving := absf(crank.speed) > 0.12
	_idle = 0.0 if moving else _idle + delta
	var before := _shown
	if _idle < REST:
		_shown = posmod(floori(crank.angle / TAU * A_TURN), STRIDE)
	else:
		_shown = STRIDE
	if _shown != before and moving:
		_step(absf(crank.speed) / TAU * A_TURN)
	_shine = move_toward(_shine, 1.0 if _viewer.in_use() else 0.0, delta * 2.2)
	_arm.rotation.z = -crank.angle
	_tell()


func _step(pace: float) -> void:
	sound("tile", Vector3(-0.2, 1.2, 0.1), -30.0, 1.9)
	if pace > 5.0 and _shown in HOOVES:
		sound("kinema_hoof", GLASS, -13.0, randf_range(0.92, 1.08))


func _tell() -> void:
	for paint: ShaderMaterial in [_row, _glass]:
		paint.set_shader_parameter(&"at", float(_shown))
		paint.set_shader_parameter(&"shine", _shine)
	_glow.visible = _shine > 0.0
	_glow.light_energy = _shine * 0.45
	_glow.position.x = (_shown - 5.5) * APART


func capture() -> float:
	return fposmod(crank.angle, TAU * STRIDE)


func restore(state: float) -> void:
	crank.angle = state
	_arm.rotation.z = -state
