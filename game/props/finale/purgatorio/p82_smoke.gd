class_name P82Smoke
extends Prop
## The smoke of the third terrace. It is one bank with folds in it, painted by p82_smoke.gdshaderinc:
## once behind everything, on the far sides of a box, and once more over each thing that stands in it
## (`cover`). Each rope drawn out of the knot clears one part of it (`clear`), and it darkens the
## light of the level while the player is inside.

const VEIL := preload("res://game/props/finale/purgatorio/p82_veil.gdshader")
const STONE := preload("res://game/props/finale/purgatorio/p82_stone.gdshader")
const BANK := preload("res://game/props/finale/purgatorio/p82_bank.gdshader")
const THICK := AABB(Vector3(-30, -0.5, -50), Vector3(35.4, 6.8, 63)) ## Within it the smoke is whole until the first rope is out.
const SHUTS := 10.0 ## Meters of whole smoke that hide all behind them on Low. The shader shuts at 8.
const NOISE := preload("res://art/textures/p82_smoke/noise.png")
const SLICES := 64
const PARTS := 7
const LOW := Vector3(-34, -46, -56)
const HIGH := Vector3(22, 15, 17)
const LAMP := Color(1.0, 0.62, 0.30)
const DIM: Array[float] = [0.025, 0.10, 0.22, 0.42, 0.58, 0.74, 0.88, 1.0] ## Of the sun, by how many parts are clear.

var cleared := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0]) ## Each part, from 0 to 1.
var ember := 1.0
var is_gone := false

var _veil := ShaderMaterial.new()
var _bank: MeshInstance3D
var _hides := false ## On Low, while the smoke is whole.
var _bell: Tween
var _hideable: Array[MeshInstance3D] = [] ## On Low: what stands in the smoke.
var _turn := 0 # Which quarter of them comes next.
var _materials: Array[ShaderMaterial] = []
var _covered: Array[GeometryInstance3D] = []
var _inside := -1.0
var _ground: FinaleGround
var _haze := Color.WHITE
var _sun := 1.0
var _above := 1.0
var _below := 1.0

static var _noise: ImageTexture3D


static func of(node: Node) -> P82Smoke:
	return node.get_tree().get_first_node_in_group(&"p82_smoke") as P82Smoke


## Runs on the thread that reads the floor.
func prepare() -> void:
	noise()


## The block of noise, for any shader of this level.
static func noise() -> ImageTexture3D:
	if _noise == null:
		var sheet := NOISE.get_image()
		if sheet.is_compressed():
			sheet.decompress()
		sheet.clear_mipmaps()
		sheet.convert(Image.FORMAT_RGBA8)
		var slices: Array[Image] = []
		for i: int in SLICES:
			slices.append(sheet.get_region(Rect2i(i % 8 * SLICES, i / 8 * SLICES, SLICES, SLICES)))
		var made := ImageTexture3D.new()
		made.create(Image.FORMAT_RGBA8, SLICES, SLICES, SLICES, false, slices)
		_noise = made
	return _noise


func _ready() -> void:
	add_to_group(&"p82_smoke")
	_ground = FinaleGround.of(self)
	_sun = (_ground.look.key_a as Dictionary).energy
	_above = _ground.look.above[1]
	_below = _ground.look.below[1]
	_haze = Color(String((_ground.look.fog as Dictionary).color)).srgb_to_linear()
	_veil.shader = VEIL
	share(_veil)
	for model: String in ["p82", "p82_floor", "p82_far"]:
		share(_ground.material_of(model))
	_ground.material_of("p82_floor").set_shader_parameter(&"slabs", 1.0)
	# The beds of the far mountain are thick ones, or they would only be a grain from here.
	_ground.material_of("p82_far").set_shader_parameter(&"bed", 13.0)
	for model: String in ["p82", "p82_floor"]:
		_ground.material_of(model).set_shader_parameter(&"warm", Color("#f8efe0"))
	var box_ := BoxMesh.new()
	box_.size = HIGH - LOW
	_bank = part(box_, (HIGH + LOW) / 2.0)
	var behind := ShaderMaterial.new()
	behind.shader = BANK
	share(behind)
	behind.render_priority = 1 # After the sky and the clouds, and before the visions.
	_bank.material_override = behind
	_bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Settings.graphics_changed.connect(_set_steps)
	_set_steps()


## Whether things are hidden behind the smoke. Nothing shows through it, so they can come and go at any moment.
func _set_hiding() -> void:
	var is_whole: bool = not is_gone and Array(cleared).max() <= 0.0 and (_bell == null or not _bell.is_running())
	var on: bool = is_whole and Settings.in_use().finale_detail < 0.25
	if _hides == on:
		return
	_hides = on
	for piece: MeshInstance3D in _hideable:
		piece.show()
	_hideable.clear()
	if on:
		_find_hideable()


## Stone people, trees, ground and gates, but nothing that another script shows and hides by itself.
func _find_hideable() -> void:
	var owners: Array[Node] = [P82People.of(self), P82View.of(self), _ground]
	owners.append_array(get_tree().get_nodes_in_group(&"finale_gates"))
	owners.append_array(get_parent().get_children().filter(func(node: Node) -> bool: return node is P82Angel))
	for owner_: Node in owners:
		for node: Node in owner_.find_children("*", "MeshInstance3D", true, false):
			var piece := node as MeshInstance3D
			if not P82View.of(self).is_far_off(piece):
				_hideable.append(piece)


## Takes away what stands wholly behind thick smoke, a quarter of it in each frame.
func _hide_behind(eye: Vector3) -> void:
	_turn += 1
	var from := global_transform.affine_inverse()
	for i: int in range(_turn % 4, _hideable.size(), 4):
		var piece := _hideable[i]
		var shown := not _is_behind(eye, from * piece.global_transform * piece.get_aabb())
		if piece.visible != shown:
			piece.visible = shown


static func _is_behind(eye: Vector3, box_: AABB) -> bool:
	if eye.distance_to(box_.get_center()) < SHUTS:
		return false
	for i: int in 8:
		if waded(eye, box_.get_endpoint(i)) < SHUTS:
			return false
	return true


## How many meters of the way from the eye to a place are within thick smoke.
static func waded(eye: Vector3, to: Vector3) -> float:
	var way := to - eye
	var from := 0.0
	var until := 1.0
	for axis: int in 3:
		if absf(way[axis]) < 0.0001:
			if eye[axis] < THICK.position[axis] or eye[axis] > THICK.end[axis]:
				return 0.0
			continue
		var one := (THICK.position[axis] - eye[axis]) / way[axis]
		var other := (THICK.end[axis] - eye[axis]) / way[axis]
		from = maxf(from, minf(one, other))
		until = minf(until, maxf(one, other))
	return maxf(until - from, 0.0) * way.length()


## A material with the smoke's shader code in it, which needs its values.
func share(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"smoke_base", global_position)
	material.set_shader_parameter(&"smoke_noise", noise())
	material.set_shader_parameter(&"smoke_air", Vector4(_haze.r, _haze.g, _haze.b, float((_ground.look.fog as Dictionary).density)))
	material.set_shader_parameter(&"smoke_cleared", cleared)
	material.set_shader_parameter(&"smoke_knot", P82Knot.MIDDLE)
	material.set_shader_parameter(&"smoke_low", LOW)
	material.set_shader_parameter(&"smoke_high", HIGH)
	material.set_shader_parameter(&"smoke_thick", 0.0 if is_gone else 1.0)
	material.set_shader_parameter(&"smoke_steps", _steps()) # As many everywhere, or what stands in it shows as a dark shape.
	_materials.append(material)


func tell(id: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(id, value)


## Puts whatever is under a node in the smoke. Stone made for it (`P82People.marble`) works it out itself,
## and the smoke is laid over anything else.
func cover(node: Node) -> void:
	var found := node.find_children("*", "GeometryInstance3D", true, false)
	found.append(node)
	for each: Node in found:
		if each is MeshInstance3D or each is MultiMeshInstance3D:
			var stone := (each as GeometryInstance3D).material_override as ShaderMaterial
			if stone != null and stone.shader == STONE:
				if stone not in _materials:
					share(stone)
				continue
			if not is_gone:
				(each as GeometryInstance3D).material_overlay = _veil
			_covered.append(each as GeometryInstance3D)


## Clears one part, from 0 to 1.
func clear(which: int, amount: float) -> void:
	cleared[which] = amount
	tell(&"smoke_cleared", cleared)
	_set_hiding()
	_inside = -1.0


func set_ember(amount: float) -> void:
	ember = amount
	tell(&"smoke_ember", amount)
	_shine()


## All of it gone for good.
func vanish() -> void:
	is_gone = true
	for i: int in PARTS:
		cleared[i] = 1.0
	tell(&"smoke_cleared", cleared)
	tell(&"smoke_thick", 0.0)
	set_ember(0.0)
	_bank.hide()
	_set_hiding()
	for each: GeometryInstance3D in _covered:
		if is_instance_valid(each):
			each.material_overlay = null
	_dim(1.0)
	if P82View.of(self) != null:
		P82View.of(self).show_far(true, true)
		P82People.of(self).set_reach(0.0)
	set_process(false)


## The bell pushes the smoke away for some seconds.
func ring(at: Vector3) -> void:
	if is_gone:
		return
	var there := at
	var tween := create_tween()
	_bell = tween
	_set_hiding()
	tween.tween_method(func(far: float) -> void: tell(&"smoke_ring", Vector4(there.x, there.y, there.z, far)), 0.0, 6.4, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(far: float) -> void: tell(&"smoke_ring", Vector4(there.x, there.y, there.z, far)), 6.4, 9.0, 5.0)


## How much smoke there is round a place, as the shader has it but without its folds.
static func body(p: Vector3) -> float:
	return clampf(minf((15.2 - p.z) * 0.35, (p.z + 54.0) * 0.2), 0.0, 1.0)


func _process(_delta: float) -> void:
	_set_hiding()
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var at := to_local(camera.global_position)
	if _hides:
		_hide_behind(at)
	var done_ := cleared[1] + cleared[2] + cleared[3] + cleared[4] + cleared[5] + cleared[6]
	var inside := smoothstep(0.05, 1.0, body(at))
	if absf(inside - _inside) > 0.004:
		_inside = inside
		_shine()
	var view := P82View.of(self)
	if view != null:
		view.show_far(inside < 0.6 or done_ > 0.0, done_ > 0.0)
		P82People.of(self).set_reach(0.0 if done_ > 0.0 else lerpf(18.0, 11.0, inside))


func _shine() -> void:
	var done := 0.0
	for amount: float in cleared:
		done += clampf(amount * 2.0, 0.0, 1.0)
	var low := floori(done)
	var dim := lerpf(DIM[low], DIM[mini(low + 1, PARTS)], done - low)
	_dim(lerpf(1.0, dim, maxf(_inside, 0.0)))


func _dim(light: float) -> void:
	var look := _ground.look
	_ground.shine("key_a", Color(String(look.key_a.color)), _sun * light)
	_ground.shine("key_b", Color(String(look.key_b.color)), float(look.key_b.energy) * ember)
	var dark := 1.0 - light
	_ground.shine("above", Color(String(look.above[0])).lerp(Color("#6a4a58"), dark), _above * lerpf(1.0, 0.11, dark))
	_ground.shine("below", Color(String(look.below[0])).lerp(Color("#7a3a24"), dark), _below * lerpf(1.0, 0.12, dark))
	_ground.air.ambient_light_energy = _above * lerpf(1.0, 0.1, dark)
	tell(&"smoke_lamp", Vector3(LAMP.r, LAMP.g, LAMP.b) * 0.11 * dark)


func _set_steps() -> void:
	tell(&"smoke_steps", _steps())


func _steps() -> int:
	return roundi(lerpf(10.0, 18.0, Settings.in_use().finale_detail))
