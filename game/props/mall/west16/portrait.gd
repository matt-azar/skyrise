extends Prop
## The portrait corner. Choose a backdrop, squeeze the bulb, and be handed a
## picture of where you were sitting.
##
## The backdrop hangs at the back (-Z). The camera is in front, facing it.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Photos := preload("res://game/props/mall/west16/photos.gd")
const Prints := preload("res://game/props/mall/west16/prints.gd")
const Disposable := preload("res://game/props/mall/west16/disposable.gd")
const WIDE := 2.3
const TALL := 2.5
const CAMERA := Vector3(0, 1.32, 2.55)
const NAMES: Array[String] = ["Thoughtful", "Lasers", "Autumn, indoors", "Fun"]
const AFTER: Array[String] = ["A lovely likeness of the stool.", "You blinked.", "Very natural.", "They will want this one for the wallet."]

var backdrop := 0

var _station: PropStation
var _cloth: MeshInstance3D
var _look: ShaderMaterial
var _flashes: Array[OmniLight3D] = []
var _picture: SubViewport
var _lens: Camera3D
var _busy := false
var _taken := 0
var _moving := false


func _ready() -> void:
	remember()
	_look = Photos.paper()
	_look.set_shader_parameter(&"picture", Prints.picture("backdrops"))
	_look.set_shader_parameter(&"border", 0.0)
	_look.set_shader_parameter(&"glow", 0.1)
	var quad := QuadMesh.new()
	quad.size = Vector2(WIDE, TALL)
	quad.material = _look
	_cloth = part(quad, Vector3(0, TALL / 2.0 + 0.12, -0.9))
	for side: float in [-1.0, 1.0]:
		_flashes.append(lamp(Vector3(side * 1.2, 1.95, 0.9), Color("fff2e0"), 0.0, 5.0))
	handle("Pull down another backdrop", Vector3(0.12, 0.5, 0.12), Vector3(WIDE / 2.0 + 0.12, 1.2, -0.86), func(_player: Player) -> void: change_backdrop())
	tube([Vector3(WIDE / 2.0 + 0.12, 2.68, -0.86), Vector3(WIDE / 2.0 + 0.12, 1.02, -0.86)], 0.004, "#d8d4c8 r0.6")
	ball(0.03, Vector3(WIDE / 2.0 + 0.12, 1.0, -0.86), "#d86c9c r0.4")
	handle("Squeeze the bulb", Vector3(0.14, 0.2, 0.14), Vector3(0.5, 0.74, 0.12), func(player: Player) -> void: shoot(player))
	ball(0.035, Vector3(0.5, 0.74, 0.12), "#a83a30 r0.4")
	cylinder(0.012, 0.7, Vector3(0.5, 0.35, 0.12), "#3a3c44 r0.5")
	Squash.parts(self, [_cloth])
	_station = station("Take a portrait", "[A] [D]  Backdrop      [Space]  Take it      [Esc]  Leave", Vector3(0.36, 0.5, 0.4), CAMERA + Vector3(0, 0.0, 0.12), CAMERA + Vector3(0, 0.12, 0.42), Vector3(0, 1.1, -0.4))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"left") or event.is_action_pressed(&"right"):
			change_backdrop()
		elif event.is_action_pressed(&"fire") and _station.is_held():
			shoot(_station.player))
	_show()


func capture() -> Variant:
	return backdrop


func restore(state: Variant) -> void:
	backdrop = int(state) % NAMES.size()
	_show()


func change_backdrop() -> void:
	if _moving:
		return
	_moving = true
	sound("mall_blind", Vector3(0, 2.4, -0.9), -6.0)
	var roll := create_tween().set_trans(Tween.TRANS_SINE)
	roll.tween_method(_unroll, 1.0, 0.04, 0.5)
	roll.tween_callback(func() -> void:
		backdrop = (backdrop + 1) % NAMES.size()
		_show())
	roll.tween_method(_unroll, 0.04, 1.0, 0.6)
	roll.tween_callback(func() -> void:
		_moving = false
		Captions.say(self, NAMES[backdrop] + ".", 2.0))


func shoot(player: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("mall_timer", CAMERA, -10.0)
	await get_tree().create_timer(1.0, false).timeout
	if _picture == null:
		_picture = SubViewport.new()
		_picture.size = Photos.SIZE
		_picture.msaa_3d = Viewport.MSAA_4X
		add_child(_picture)
		_lens = Camera3D.new()
		_lens.fov = 33
		_lens.cull_mask = Disposable.ALL & ~(1 << (Disposable.OWN_LAYER - 1)) & ~(1 << (Disposable.Figure.LAYER - 1))
		_picture.add_child(_lens)
	_lens.global_transform = global_transform * Transform3D(Basis.looking_at(Vector3(0, -0.14, -1)), CAMERA + Vector3(0, 0, -0.35))
	sound("camera_flash", CAMERA, -4.0)
	for light: OmniLight3D in _flashes:
		light.light_energy = 1.6
	_picture.render_target_update_mode = SubViewport.UPDATE_ONCE
	await get_tree().process_frame
	await get_tree().process_frame
	var image := Photos.blank() if DisplayServer.get_name() == "headless" else _picture.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var fade := create_tween().set_parallel()
	for light: OmniLight3D in _flashes:
		fade.tween_property(light, "light_energy", 0.0, 0.3)
	await get_tree().create_timer(1.2, false).timeout
	_busy = false
	_taken += 1
	sound("printer", CAMERA, -12.0)
	if is_instance_valid(player):
		if _station.in_use():
			_station.leave()
		Hands.of(player).take(Photos.held(Photos.with_look(image, {}), "Portrait"))
		Captions.say(self, AFTER[_taken % AFTER.size()], 4.0)


func _unroll(part_down: float) -> void:
	_cloth.scale.y = part_down
	_cloth.position.y = 0.12 + TALL - TALL * part_down / 2.0


func _show() -> void:
	_look.set_shader_parameter(&"cut", Vector4(backdrop % 2 * 0.5, backdrop / 2 * 0.5, 0.5, 0.5))
