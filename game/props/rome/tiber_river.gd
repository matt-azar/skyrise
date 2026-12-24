class_name RomeTiberRiver
extends Prop
## The river in the north room of level 31: its surface, how high it stands, rings on the
## water, and wet feet. Citizens' tears raise it (tiber_tears.gd).

const GROUP := &"rome_tiber_river"
const WATER := preload("res://game/props/rome/tiber_water.gdshader")
const LOW := -0.26 # Below the quay.
const TEAR := 0.032
const SIZE := Vector2(15.8, 4.9)

var level := LOW

var _surface: MeshInstance3D
var _material: ShaderMaterial
var _rings: Array[Vector4] = []
var _next := 0
var _now := 0.0
var _player: Player
var _tween: Tween


static func of(node: Node) -> RomeTiberRiver:
	return node.get_tree().get_first_node_in_group(GROUP) as RomeTiberRiver


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	var sheet := PlaneMesh.new()
	sheet.size = SIZE
	sheet.subdivide_width = 60
	sheet.subdivide_depth = 18
	_material = ShaderMaterial.new()
	_material.shader = WATER
	sheet.material = _material
	_surface = part(sheet, Vector3(0, LOW, 0))
	_surface.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i: int in 6:
		_rings.append(Vector4(0, 0, -99, 0))
	loop("loop_rome_tiber_river", Vector3(-4, 0, 1.5), -4.0, 13.0).play()
	loop("loop_rome_tiber_river", Vector3(4.5, 0, 0.5), -8.0, 11.0).play(5.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.lightning.connect(_on_lightning)
		rome.weather_changed.connect(func(storm: float) -> void: _material.set_shader_parameter(&"storm", storm))
	FloorManager.when_complete(_meet_player)


func _meet_player() -> void:
	_player = get_tree().get_first_node_in_group(&"player") as Player
	if _player != null:
		_player.stepped.connect(_on_stepped)


func _process(delta: float) -> void:
	_now += delta
	_material.set_shader_parameter(&"now", _now)


func _on_lightning(strength: float) -> void:
	_material.set_shader_parameter(&"flash_at", Vector2(global_position.x, global_position.z))
	var tween := create_tween()
	tween.tween_method(func(amount: float) -> void: _material.set_shader_parameter(&"flash", amount), strength, 0.0, 0.7)


func _on_stepped(speed: float) -> void:
	var feet := to_local(_player.global_position)
	if feet.y < level - 0.04 and feet.y > -1.5 and absf(feet.x) < 8.0 and absf(feet.z) < 2.6:
		ring(_player.global_position, 0.7)
		sound("rome_tiber_wade", feet, -8.0 + speed, randf_range(0.85, 1.15))


## Rings spread from a place on the water.
func ring(where: Vector3, big: float) -> void:
	_rings[_next] = Vector4(where.x, where.z, _now, big)
	_next = (_next + 1) % _rings.size()
	_material.set_shader_parameter(&"rings", PackedVector4Array(_rings))


## How high the water stands, in the building.
func surface() -> float:
	return global_position.y + level


func is_water(where: Vector3) -> bool:
	var at := to_local(where)
	return absf(at.x) < SIZE.x / 2.0 and absf(at.z) < SIZE.y / 2.0


## Raises it by so many citizens' tears.
func fill(tears: int, at_once := false) -> void:
	level = LOW + TEAR * tears
	if _tween != null:
		_tween.kill()
	if at_once:
		_surface.position.y = level
		return
	_tween = create_tween().set_trans(Tween.TRANS_SINE)
	_tween.tween_property(_surface, ^"position:y", level, 2.5)
