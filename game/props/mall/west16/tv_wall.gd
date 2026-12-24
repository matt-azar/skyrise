extends Prop
## Nine sets that show the same thing, or a ninth of it each. The remote works
## from anywhere, which is not a feature they advertise.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const GROUP := &"mall_tv_wall"
const Channels := preload("res://game/props/mall/west16/channels.gd")
const GLASS := Vector2(0.6, 0.45)
const STEP := Vector2(0.78, 0.66)
const LOWEST := 0.82
const NEAR := 11.0
const EVERY := 0.14

var channel := 0
var joined := false

var _sheet: SubViewport
var _show: Channels
var _look: ShaderMaterial
var _next := 0.0
var _remote: Interactable
var _lying: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	_sheet = SubViewport.new()
	_sheet.size = Vector2i(Channels.SCREEN)
	_sheet.disable_3d = true
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_sheet)
	_show = Channels.new()
	_show.size = Channels.SCREEN
	_sheet.add_child(_show)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/mall/west16/tubes.gdshader")
	_look.set_shader_parameter(&"show", _sheet.get_texture())
	part(_glasses(), Vector3.ZERO)
	handle("Change the channel", Vector3(2.3, 1.2, 0.1), Vector3(0, 1.75, 0.3), func(_by: Player) -> void: turn(1))
	handle("Join or split the picture", Vector3(2.3, 0.6, 0.1), Vector3(0, 0.83, 0.3), func(_by: Player) -> void:
		joined = not joined
		sound("switch", Vector3(0, 0.9, 0.3), -8.0)
		_apply())
	_lying = _model(self)
	_lying.position = Vector3(1.32, 0.756, 0.36)
	_lying.rotation.y = 0.5
	_remote = handle("Take the remote", Vector3(0.2, 0.1, 0.22), Vector3(1.32, 0.78, 0.36), _on_remote)
	_apply()


func capture() -> Variant:
	return [channel, joined]


func restore(state: Variant) -> void:
	channel = int(state[0]) % Channels.NAMES.size()
	joined = bool(state[1])
	_apply()


func turn(step: int) -> void:
	channel = posmod(channel + step, Channels.NAMES.size())
	sound("mall_channel", Vector3(0, 1.4, 0.3), -5.0)
	_apply()


func _apply() -> void:
	_show.channel = channel
	_show.clock = 0.0
	_look.set_shader_parameter(&"joined", 1.0 if joined else 0.0)
	_next = 0.0
	_show.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	_next -= delta
	if _next > 0.0:
		return
	_next = EVERY
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return
	var away := player.global_position - global_position
	if absf(away.y) > 2.0 or away.length() > NEAR:
		return
	_show.clock += EVERY
	_show.queue_redraw()
	_sheet.render_target_update_mode = SubViewport.UPDATE_ONCE


## All nine glasses, each with a whole picture and with its share of one.
func _glasses() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_look)
	tool.set_normal(Vector3.BACK)
	for i: int in 9:
		var middle := Vector3((i % 3 - 1) * STEP.x, LOWEST + 0.3 + (i / 3) * STEP.y, 0.262)
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_uv(corner)
			tool.set_uv2((Vector2(i % 3, 2 - i / 3) + corner) / 3.0)
			tool.add_vertex(middle + Vector3((corner.x - 0.5) * GLASS.x, (0.5 - corner.y) * GLASS.y, 0))
	return tool.commit()


func _model(parent: Node3D) -> Node3D:
	var remote := pivot(Vector3.ZERO, parent)
	rounded(Vector3(0.055, 0.02, 0.17), 0.006, Vector3(0, 0.01, 0), "#26282e r0.4", remote)
	for i: int in 9:
		box(Vector3(0.01, 0.003, 0.01), Vector3((i % 3 - 1) * 0.015, 0.0212, -0.02 + i / 3 * 0.018), "#d8d4c8 r0.6", remote)
	box(Vector3(0.014, 0.003, 0.012), Vector3(0, 0.0212, -0.06), "#d04030 r0.5", remote)
	Squash.parts(remote)
	return remote


func _on_remote(player: Player) -> void:
	if Hands.has(self, "tv_remote"):
		Hands.of(player).discard()
		_lying.show()
	elif _lying.visible:
		_lying.hide()
		Hands.of(player).take(_held())
	else: # It was left somewhere. There is always another.
		Hands.of(player).take(_held())


func _held() -> Held:
	var item := Held.new(&"tv_remote", "Remote control", Vector3(0.06, 0.02, 0.17))
	_model(item)
	item.pose = Transform3D(Basis.from_euler(Vector3(0.35, 0.12, 0)), Vector3(0.17, -0.18, -0.36))
	item.verb = "Next channel"
	item.on_use = func(by: Player) -> void:
		Sounds.play(by, "mall_key", Vector3(0, 1.4, 0), -16.0)
		var wall := by.get_tree().get_first_node_in_group(GROUP) as Node3D
		if wall == null:
			Captions.say(by, "Somewhere, nine televisions do not change channel.")
			return
		wall.call(&"turn", 1)
		if wall.global_position.distance_to(by.global_position) > 14.0:
			Captions.say(by, "Somewhere, nine televisions change channel.")
		else:
			Captions.say(by, Channels.NAMES[int(wall.get(&"channel"))], 2.0)
	return item
