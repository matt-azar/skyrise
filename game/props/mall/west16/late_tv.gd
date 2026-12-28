extends Prop
## The big set that shows the camcorder's picture a few seconds late.
##
## Live pictures are small and few. Each is copied to the next place on one
## sheet, and the screen shows the oldest. Whoever is in them was there then.

const Figure := preload("res://game/props/mall/west16/figure.gd")
const PICTURE := Vector2i(256, 192)
const COLUMNS := 5
const FRAMES := 20
const EVERY := 0.22
const NEAR := 8.5

var _live: SubViewport
var _lens: Camera3D
var _sheet: SubViewport
var _stamp: TextureRect
var _screen: ShaderMaterial
var _figure: Node3D
var _player: Player
var _next := 0.0
var _frame := 0
var _taken := 0
var _on := true
var _switch: Interactable


func _ready() -> void:
	_live = SubViewport.new()
	SecondView.like_the_screen(_live)
	_live.size = PICTURE
	_live.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_live)
	_lens = Camera3D.new()
	_lens.fov = 58
	_lens.near = 0.1
	_lens.far = 14.0
	_live.add_child(_lens)
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(PICTURE.x * COLUMNS, PICTURE.y * (FRAMES / COLUMNS))
	_sheet.disable_3d = true
	_sheet.render_target_clear_mode = SubViewport.CLEAR_MODE_NEVER
	_sheet.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_sheet)
	_stamp = TextureRect.new()
	_stamp.texture = _live.get_texture()
	_stamp.size = PICTURE
	_sheet.add_child(_stamp)
	_screen = ShaderMaterial.new()
	_screen.shader = load("res://game/props/mall/west16/late.gdshader")
	_screen.set_shader_parameter(&"sheet", _sheet.get_texture())
	var glass := QuadMesh.new()
	glass.size = Vector2(1.36, 1.02)
	glass.material = _screen
	part(glass, Vector3(0, 1.22, 0.255))
	words("LIVE", 0.05, Vector3(-0.56, 1.66, 0.258), Color(2.0, 0.4, 0.35), "sign")
	_switch = handle("Switch it off", Vector3(1.4, 0.16, 0.08), Vector3(0, 0.6, 0.27), func(_by: Player) -> void:
		_on = not _on
		sound("mall_channel", Vector3(0, 1.2, 0.26), -8.0)
		_switch.prompt = "Switch it off" if _on else "Switch it on"
		_screen.set_shader_parameter(&"on", 1.0 if _on and _taken > 0 else 0.0))
	_screen.set_shader_parameter(&"on", 0.0)


func _process(delta: float) -> void:
	if _player == null:
		_player = get_tree().get_first_node_in_group(&"player") as Player
		return
	var away := _player.global_position - global_position
	if not _on or absf(away.y) > 2.0 or Vector2(away.x, away.z).length() > NEAR:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	_take()


func _take() -> void:
	var camcorder := get_tree().get_first_node_in_group(&"mall_camcorder") as Node3D
	if camcorder == null:
		return
	if _figure == null:
		_figure = Figure.build(_player)
		add_child(_figure)
		camcorder.call(&"show_picture", _live.get_texture())
	_lens.global_transform = camcorder.call(&"lens")
	_stand()
	_stamp.position = Vector2(_frame % COLUMNS, _frame / COLUMNS) * Vector2(PICTURE)
	_live.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	_frame = (_frame + 1) % FRAMES
	_taken += 1
	_screen.set_shader_parameter(&"on", 1.0)
	_screen.set_shader_parameter(&"cell", Vector2(_frame % COLUMNS, _frame / COLUMNS) if _taken >= FRAMES else Vector2.ZERO)


## The figure is where the player is, whenever the lens can see them.
func _stand() -> void:
	var middle := _player.global_position + Vector3.UP * 1.1
	var seen := _lens.is_position_in_frustum(middle) and _lens.global_position.distance_to(middle) > 0.8
	if seen:
		Figure.follow(_figure, _player)
	_figure.visible = seen
