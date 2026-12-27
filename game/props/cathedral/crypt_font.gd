class_name CathedralCryptFont
extends Prop
## The font. Its oak cover hangs from the ceiling on a chain and comes down over the water. Filling the font
## from the ewer is one of the verger's duties.

const COVER := "res://art/models/cathedral_crypt/font_cover.glb"
const WATER := "res://game/props/cathedral/crypt_water.gdshader"
const EWER := "cathedral_crypt_ewer"
const RIM := 1.002
const RAISED := 1.12 ## How far the cover goes up
const CEILING := 3.7
const EMPTY := 0.735
const FULL := 0.915

## Candles that show in the water: [x, y above it, z, how bright].
@export var flames: Array = []

var filled := false
var covered := false

var _cover: Node3D
var _chain: MeshInstance3D
var _water: MeshInstance3D
var _paint: ShaderMaterial
var _stream: MeshInstance3D
var _pool: Interactable
var _lid: Interactable
var _pouring := false
var _stir := 0.12 # How much the water moves


func _ready() -> void:
	remember()
	_cover = pivot(Vector3(0, RIM + RAISED, 0))
	_cover.add_child((load(COVER) as PackedScene).instantiate())
	_chain = cylinder(0.007, 1.0, Vector3.ZERO, "#25272a r0.55 m0.7")
	cylinder(0.07, 0.03, Vector3(0, CEILING - 0.015, 0), "#25272a r0.55 m0.7")
	_paint = ShaderMaterial.new()
	_paint.shader = load(WATER) as Shader
	var lights := PackedVector4Array()
	for each: Array in flames:
		lights.append(Vector4(each[0], each[1], each[2], each[3]))
	while lights.size() < 4:
		lights.append(Vector4.ZERO)
	_paint.set_shader_parameter("flames", lights)
	var sheet := CylinderMesh.new()
	sheet.top_radius = 0.352
	sheet.bottom_radius = 0.352
	sheet.height = 0.002
	sheet.radial_segments = 40
	sheet.rings = 1
	sheet.cap_bottom = false
	sheet.material = _paint
	_water = part(sheet, Vector3(0, EMPTY, 0))
	_water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stream = cylinder(0.009, 0.34, Vector3(0.05, 1.08, 0), "#d8ecf4 r0.05 a0.5")
	_stream.hide()
	_pool = handle("", Vector3(0.8, 0.16, 0.8), Vector3(0, 0.98, 0), func(player: Player) -> void: _use(player))
	_lid = handle("", Vector3(0.95, 0.5, 0.95), Vector3(0, 0.25, 0), func(_player: Player) -> void: move_cover(not covered), _cover)
	_show()


func _process(delta: float) -> void:
	_stir = move_toward(_stir, 1.0 if _pouring else 0.12, delta * 0.8)
	_paint.set_shader_parameter("stir", _stir)
	_name()


func _name() -> void:
	var held := Hands.carried(self)
	if held != null and held.id == EWER and float(held.data["water"]) > 0.0 and not filled:
		_pool.prompt = "Pour the water"
	else:
		_pool.prompt = "Look into the font"


func _use(_player: Player) -> void:
	var held := Hands.carried(self)
	if filled:
		Captions.say(self, "The font is full of clean water.")
	elif _pouring:
		return
	elif held == null or held.id != EWER:
		Captions.say(self, "The font is empty. The ewer is on the table by the basin.")
	elif float(held.data["water"]) <= 0.0:
		Captions.say(self, "The ewer is empty. Fill it at the basin.")
	else:
		held.data["water"] = 0.0
		pour()


## Water comes up in the bowl, and the font is ready.
func pour() -> void:
	filled = true
	_pouring = true
	_stream.show()
	_water.show()
	sound("cathedral_crypt_pour", Vector3(0, 0.95, 0), -4.0)
	var rise := create_tween()
	rise.tween_property(_water, "position:y", FULL, 2.6).set_trans(Tween.TRANS_SINE)
	rise.tween_callback(func() -> void:
		_pouring = false
		_stream.hide()
		Captions.say(self, "The font is ready.")
		Cathedral.keep(self, "spring"))


## The cover comes down over the water, or goes up out of the way.
func move_cover(down: bool, instant := false) -> void:
	covered = down
	var to := RIM if down else RIM + RAISED
	if instant:
		_hang(to)
	else:
		_lid.enabled = false
		sound("cathedral_crypt_chain", Vector3(0, 2.2, 0), -8.0)
		var way := create_tween()
		way.tween_method(_hang, _cover.position.y, to, 2.4).set_trans(Tween.TRANS_SINE)
		way.tween_callback(func() -> void: _lid.enabled = true)
	_lid.prompt = "Raise the cover" if down else "Lower the cover"
	_pool.enabled = not down


func _hang(at: float) -> void:
	_cover.position.y = at
	var top := at + 1.24
	var long := CEILING - top
	_chain.position.y = top + long / 2.0
	_chain.scale.y = long


func _show() -> void:
	_water.visible = filled
	_water.position.y = FULL if filled else EMPTY
	move_cover(covered, true)
	_name()


func capture() -> Variant:
	return [filled, covered]


func restore(state: Variant) -> void:
	filled = bool((state as Array)[0])
	covered = bool((state as Array)[1])
	_show()
