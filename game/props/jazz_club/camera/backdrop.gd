class_name LullCameraBackdrop
extends Prop
## Three painted cloths on rollers for portraits. A chain brings down the next one. The origin
## is on the ground under the cloth, which faces +Z.

const GROUP := &"lull_camera_backdrop"
const NAMES: Array[String] = ["Moon and clouds", "Manhattan, from nowhere in particular", "A terrace with palms"]
const PICTURES: Array[String] = ["moon", "skyline", "palms"]
const WIDE := 3.1
const TOP := 2.98
const LOW := 0.16

var scene := 0

var _cloths: Array[Node3D] = []
var _sheets: Array[MeshInstance3D] = []
var _bars: Array[Node3D] = []
var _down: Array[float] = [1.0, 0.0, 0.0]
var _busy := false


static func of(node: Node) -> LullCameraBackdrop:
	return node.get_tree().get_first_node_in_group(GROUP) as LullCameraBackdrop if node.is_inside_tree() else null


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	remember()
	for i: int in 3:
		var z := 0.1 - i * 0.09
		var y := TOP + 0.08 + i * 0.07
		cylinder(0.034, WIDE + 0.16, Vector3(0, y, z), "#cbbd9c r0.85").rotation.z = PI / 2.0
		for side: float in [-1.0, 1.0]:
			cylinder(0.05, 0.018, Vector3(side * (WIDE / 2.0 + 0.09), y, z), LullCameraKit.CHERRY).rotation.z = PI / 2.0
		var cloth := pivot(Vector3(0, y, z + 0.034))
		var look := StandardMaterial3D.new()
		look.albedo_texture = load("res://art/textures/jazz_camera/backdrop_%s.jpg" % PICTURES[i]) as Texture2D
		look.roughness = 0.92
		look.metallic_specular = 0.1
		look.cull_mode = BaseMaterial3D.CULL_DISABLED
		look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		var quad := QuadMesh.new()
		quad.size = Vector2(WIDE, 1.0)
		quad.material = look
		var sheet := part(quad, Vector3.ZERO, cloth)
		_sheets.append(sheet)
		var bar := pivot(Vector3.ZERO, cloth)
		cylinder(0.014, WIDE + 0.04, Vector3.ZERO, LullCameraKit.OAK, bar).rotation.z = PI / 2.0
		_bars.append(bar)
		_cloths.append(cloth)
	var chain := pivot(Vector3(WIDE / 2.0 + 0.2, 0, 0.12))
	for x: float in [-0.012, 0.012]:
		for i: int in 32:
			ball(0.006, Vector3(x, TOP + 0.1 - i * 0.062, 0), LullCameraKit.STEEL, chain)
	LullCameraKit.merge(chain)
	handle("Bring down another scene", Vector3(0.16, 0.9, 0.16), Vector3(WIDE / 2.0 + 0.2, 1.35, 0.12), func(_by: Player) -> void: next())
	for side: float in [-1.0, 1.0]:
		cylinder(0.022, TOP + 0.3, Vector3(side * (WIDE / 2.0 + 0.13), (TOP + 0.3) / 2.0, 0.0), LullCameraKit.STEEL)
		cylinder(0.14, 0.03, Vector3(side * (WIDE / 2.0 + 0.13), 0.015, 0.0), "#1b1a1d r0.45")
	_lay()


func next(way := 1) -> void:
	if _busy:
		return
	_busy = true
	var old := scene
	scene = posmod(scene + way, 3)
	sound("tv_attic_backdrop_roll", Vector3(0, 2.4, 0.2), -8.0)
	var tween := create_tween()
	tween.tween_method(_roll.bind(old), 1.0, 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_method(_roll.bind(scene), 0.0, 1.0, 1.1).set_delay(0.35).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_busy = false
	Captions.say(self, NAMES[scene] + ".", 2.0)


func capture() -> Variant:
	return scene


func restore(state: Variant) -> void:
	scene = int(state) % 3
	for i: int in 3:
		_down[i] = 1.0 if i == scene else 0.0
	_lay()


func _roll(amount: float, which: int) -> void:
	_down[which] = amount
	_lay()


func _lay() -> void:
	for i: int in 3:
		var long := lerpf(0.05, _cloths[i].position.y - LOW, _down[i])
		_sheets[i].scale.y = long
		_sheets[i].position.y = -long / 2.0
		_bars[i].position.y = -long
		# Only as much of the picture as hangs down.
		var look := (_sheets[i].mesh as QuadMesh).material as StandardMaterial3D
		var share := clampf(long / (_cloths[i].position.y - LOW), 0.0, 1.0)
		look.uv1_scale = Vector3(1, share, 1)
		look.uv1_offset = Vector3(0, 1.0 - share, 0)
