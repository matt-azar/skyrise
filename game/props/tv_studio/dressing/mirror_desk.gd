extends Prop
## A mirror with bulbs round it. The desk below is the prop's still boxes. The
## player can switch the bulbs and draw on the glass with lipstick.

const SHADE_NAMES: Array[String] = ["Curtain red", "Evening orange", "Rose", "Plum", "Bare"]

@export var glass := Vector2(1.05, 0.95)
@export var middle := Vector3(0, 1.42, -0.2)
@export var arch := false
@export var lit := false
## The bulbs light the room with this much energy.
@export var glow := 1.5

var mirror: TvMirror
var station_node: PropStation

var _bulbs := StandardMaterial3D.new()
var _light: OmniLight3D
var _switch: Node3D
var _switches: Array[Interactable] = []
var _tip: Node3D
var _tip_paint := StandardMaterial3D.new()
var _shade := 0
var _drawing := false
var _by_mouse := true
var _at := Vector2.ZERO


func _ready() -> void:
	remember()
	mirror = _make_mirror()
	mirror.position = middle
	add_child(mirror)
	_place_bulbs()
	_light = lamp(middle + Vector3(0, glass.y * 0.32, 0.38), Color("#ffd9a6"), glow, 3.4)
	var side := middle + Vector3(glass.x / 2.0 + 0.19, -glass.y / 2.0 + 0.08, 0)
	rounded(Vector3(0.07, 0.11, 0.012), 0.005, side, "#b08a45 r0.3 m1")
	_switch = pivot(side + Vector3(0, 0, 0.006))
	rounded(Vector3(0.016, 0.034, 0.026), 0.005, Vector3(0, 0, 0.01), "#e2d8c2 r0.3", _switch)
	_switches.append(handle("", Vector3(0.14, 0.2, 0.09), side, _toggle))
	_switches.append(handle("", Vector3(glass.x, 0.13, 0.09), middle + Vector3(0, glass.y / 2.0 + 0.08, 0), _toggle))
	station_node = station("Draw on the mirror", "", Vector3(glass.x * 0.94, glass.y * 0.9, 0.04), middle,
			middle + Vector3(0, 0.04, 0.8), middle)
	station_node.wants_mouse = true
	station_node.began.connect(_begin)
	station_node.finished.connect(func() -> void:
		_drawing = false
		_tip.hide())
	station_node.pressed.connect(_on_pressed)
	_tip = pivot(middle)
	var stick := cylinder(0.009, 0.03, Vector3.ZERO, "#b3202c", _tip)
	stick.mesh = stick.mesh.duplicate()
	(stick.mesh as CylinderMesh).material = _tip_paint
	cylinder(0.011, 0.05, Vector3(0, -0.04, 0), "#b08a45 r0.3 m1", _tip)
	for each: Node in _tip.get_children(): # The tip touches the glass, the case leans toward the hand.
		(each as Node3D).position.y -= 0.017
	_tip.rotation = Vector3(-0.9, 0, 0.5)
	_tip_paint.roughness = 0.4
	_tip.hide()
	_show()


## Another floor's desk can have another glass.
func _make_mirror() -> TvMirror:
	return TvMirror.make(glass, arch)


func capture() -> Variant:
	return {"lit": lit, "strokes": mirror.strokes.duplicate(true)}


func restore(state: Variant) -> void:
	lit = bool(state.lit)
	mirror.strokes = (state.strokes as Array).duplicate(true)
	mirror.redraw()
	_show()


func _place_bulbs() -> void:
	var spots: Array[Vector3] = []
	var out := Vector2(glass.x / 2.0 + 0.075, glass.y / 2.0 + 0.075)
	if arch:
		var top := glass.y / 2.0 - glass.x / 2.0
		for i: int in 9:
			var angle := PI * i / 8.0
			spots.append(Vector3(cos(angle) * out.x, top + sin(angle) * out.x, 0))
		for i: int in range(1, 4):
			for side: float in [-1.0, 1.0]:
				spots.append(Vector3(side * out.x, top - i * 0.19, 0))
	else:
		for i: int in 5:
			for side: float in [-1.0, 1.0]:
				spots.append(Vector3(side * out.x, lerpf(-out.y + 0.16, out.y, i / 4.0), 0))
		for i: int in range(1, 6):
			spots.append(Vector3(lerpf(-out.x, out.x, i / 6.0), out.y, 0))
	_bulbs.albedo_color = Color("#f6ead0")
	_bulbs.roughness = 0.25
	_bulbs.emission = Color("#ffd9a0")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = Shapes.sphere(Vector3.ONE * 0.058, _bulbs, 14)
	many.instance_count = spots.size()
	var cups := MultiMesh.new()
	cups.transform_format = MultiMesh.TRANSFORM_3D
	cups.mesh = Blocks.cylinder_mesh(Vector3(0.036, 0.03, 0.036), "#b08a45 r0.3 m1")
	cups.instance_count = spots.size()
	for i: int in spots.size():
		many.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i] + Vector3(0, 0, 0.045)))
		cups.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), spots[i] + Vector3(0, 0, 0.012)))
	for each: MultiMesh in [many, cups]:
		var node := MultiMeshInstance3D.new()
		node.multimesh = each
		node.position = middle
		node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


func _toggle(_player: Player) -> void:
	lit = not lit
	sound("switch", _switch.position, -8.0)
	_show()


func _show() -> void:
	_light.visible = lit
	_bulbs.emission_enabled = lit
	_bulbs.emission_energy_multiplier = 2.6
	_switch.rotation.x = -0.5 if lit else 0.5
	for each: Interactable in _switches:
		each.prompt = "Switch off the bulbs" if lit else "Switch on the bulbs"


func _begin() -> void:
	var held := Hands.carried(self)
	if held != null and held.data.has("shade"):
		_shade = held.data.shade
	_at = glass * TvMirror.INK_DOTS / 2.0
	_tip.show()
	_describe()


func _describe() -> void:
	_tip_paint.albedo_color = TvMirror.SHADES[_shade]
	station_node.say_hint("%s      [Mouse]  Draw      [1]-[5]  Shade      [Q]  Wipe clean      [Esc]  Step away" % SHADE_NAMES[_shade])


func _on_pressed(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	var picked := Captions.picked(event)
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		_by_mouse = true
		_move_to(mirror.dot_under(get_viewport().get_camera_3d(), button.position))
		_press(button.pressed)
	elif event is InputEventMouseMotion:
		_by_mouse = true
		_move_to(mirror.dot_under(get_viewport().get_camera_3d(), (event as InputEventMouseMotion).position))
	elif picked >= 0 and picked < SHADE_NAMES.size():
		_shade = picked
		_describe()
	elif event.is_action_pressed(&"extra"):
		_drawing = false
		if not mirror.strokes.is_empty():
			mirror.wipe()
			sound("tv_makeup_wipe", middle, -8.0)


func _press(down: bool) -> void:
	if down and not _drawing:
		mirror.start_stroke(_shade, _at)
		sound("tv_makeup_brush", middle, -24.0, 0.7)
	_drawing = down


func _move_to(dot: Vector2) -> void:
	if not dot.is_finite():
		return
	_at = dot.clamp(Vector2.ZERO, glass * TvMirror.INK_DOTS)
	_tip.position = middle + mirror.from_dot(_at) + Vector3(0, 0, 0.004)
	if _drawing:
		mirror.add_to_stroke(_at)


func _process(delta: float) -> void:
	if not station_node.in_use():
		return
	var stick := station_node.stick()
	if stick != Vector2.ZERO: # A gamepad or the walking keys draw too.
		_by_mouse = false
		_move_to(_at + stick * delta * 130.0)
	if not _by_mouse and station_node.is_held() != _drawing:
		_press(station_node.is_held())
