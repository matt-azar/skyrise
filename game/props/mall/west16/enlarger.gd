extends Prop
## The darkroom bench. Pick a negative, let light through it for as long as
## seems right, then rock the paper in the tray and take it out in time.

const Squash := preload("res://game/props/mall/west16/squash.gd")
const Photos := preload("res://game/props/mall/west16/photos.gd")

enum Step { FOCUS, TRAY, DONE }

const EASEL := Vector3(-0.35, 0.925, 0.05)
const TRAY := Vector3(0.42, 0.955, 0.05)
const RIGHT_LIGHT := 3.0 # Seconds.
const RED := Color(1.0, 0.16, 0.08)

var step := Step.FOCUS
var which := 0
var light := 0.0 # Seconds the paper has had.
var developed := 0.0 # 1 is right. More goes black.

var _station: PropStation
var _projected: MeshInstance3D
var _image: ShaderMaterial
var _paper: MeshInstance3D
var _sheet: ShaderMaterial
var _bulb: OmniLight3D
var _safelight: OmniLight3D
var _dial: Label3D
var _tray: Node3D
var _tick := 0.0


func _ready() -> void:
	_image = Photos.paper()
	_image.set_shader_parameter(&"border", 0.0)
	_image.set_shader_parameter(&"negative", 1.0)
	_image.set_shader_parameter(&"grey", 1.0)
	_image.set_shader_parameter(&"glow", 0.0)
	_image.set_shader_parameter(&"safelight", Color(0.5, 0.06, 0.03))
	_projected = _quad(_image, EASEL + Vector3(0, 0.006, 0))
	_sheet = Photos.paper()
	_sheet.set_shader_parameter(&"grey", 1.0)
	_sheet.set_shader_parameter(&"glow", 0.05)
	_sheet.set_shader_parameter(&"safelight", RED)
	_tray = pivot(TRAY)
	rounded(Vector3(0.44, 0.012, 0.36), 0.004, Vector3(0, -0.02, 0), "#f2f0ea r0.4", _tray)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, 0.05, 0.36), Vector3(side * 0.22, 0, 0), "#f2f0ea r0.4", _tray)
		box(Vector3(0.44, 0.05, 0.012), Vector3(0, 0, side * 0.18), "#f2f0ea r0.4", _tray)
	box(Vector3(0.43, 0.002, 0.35), Vector3(0, 0.012, 0), "#c06050 r0.05 a0.3", _tray)
	Squash.parts(_tray)
	_paper = _quad(_sheet, TRAY + Vector3(0, 0.0, 0))
	_paper.hide()
	_bulb = lamp(EASEL + Vector3(0, 0.45, 0), Color("fff0d0"), 0.0, 1.6)
	_safelight = lamp(Vector3(0.1, 1.95, 0.3), RED, 1.6, 4.2)
	_safelight.light_specular = 0.4
	_dial = words("", 0.05, Vector3(-0.02, 1.36, -0.22), Color(1.6, 0.25, 0.12), "terminal")
	_station = station("Make an enlargement", "", Vector3(1.4, 0.4, 0.5), Vector3(0, 1.05, 0.05), Vector3(0.0, 1.66, 0.55), Vector3(0.0, 0.92, -0.02))
	_station.pressed.connect(_on_key)
	_station.began.connect(func() -> void: _start())
	_start()


func choices() -> int:
	return maxi(Photos.last_roll().size(), 1)


func _start() -> void:
	step = Step.FOCUS
	light = 0.0
	developed = 0.0
	_paper.hide()
	_show()


func _on_key(event: InputEvent) -> void:
	if step == Step.FOCUS and light == 0.0:
		if event.is_action_pressed(&"right"):
			which = (which + 1) % choices()
			sound("mall_flip", EASEL, -12.0, 1.4)
			_show()
		elif event.is_action_pressed(&"left"):
			which = posmod(which - 1, choices())
			sound("mall_flip", EASEL, -12.0, 1.4)
			_show()
	elif step == Step.TRAY and event.is_action_pressed(&"fire") and developed > 0.05:
		finish()


func expose(seconds: float) -> void:
	light += seconds


func to_tray() -> void:
	step = Step.TRAY
	developed = 0.0
	sound("mall_slosh", TRAY, -6.0)
	_paper.show()
	_show()


func finish() -> void:
	step = Step.DONE
	var strength := clampf(light / RIGHT_LIGHT, 0.1, 3.0) * developed
	var player := _station.player
	sound("mall_slosh", TRAY, -8.0, 1.2)
	var dark := clampf(strength - 1.0, -0.9, 1.0) # More light, blacker paper.
	var words_for := "The print came out well."
	if dark < -0.35:
		words_for = "The print is too pale. Give it more light or more time in the tray."
	elif dark > 0.4:
		words_for = "The print is too dark. Give it less light or take it out sooner."
	if player != null:
		_station.leave()
		Hands.of(player).take(Photos.held(Photos.with_look(_source(), {"grey": 1.0, "dark": dark, "warm": 0.0}), "Enlargement"))
		Captions.say(self, words_for)
	_start()


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	if step == Step.FOCUS:
		var shining := _station.is_held()
		_bulb.light_energy = 1.2 if shining else 0.0
		_image.set_shader_parameter(&"safelight", Color(0.95, 0.9, 0.8) if shining else Color(0.5, 0.06, 0.03))
		if shining:
			light += delta
			_tick -= delta
			if _tick <= 0.0:
				_tick = 0.5
				sound("museum_tick", EASEL, -10.0)
			_dial.text = "%.1f" % light
		elif light > 0.15:
			to_tray()
	elif step == Step.TRAY:
		developed += delta * 0.16
		var rock := sin(Time.get_ticks_msec() * 0.0028)
		_tray.rotation.z = rock * 0.035
		_paper.rotation.y = rock * 0.02
		var strength := clampf(light / RIGHT_LIGHT, 0.1, 3.0) * developed
		_sheet.set_shader_parameter(&"come_up", smoothstep(0.02, 0.8, strength))
		_sheet.set_shader_parameter(&"dark", clampf(strength - 1.0, -0.9, 1.0))


func _source() -> Image:
	var roll := Photos.last_roll()
	if not roll.is_empty():
		return roll[which % roll.size()].image
	var sheet := Photos.Prints.picture("prints").get_image()
	if sheet.is_compressed():
		sheet.decompress()
	var cut := sheet.get_region(Rect2i(512, 192, 256, 192))
	cut.convert(Image.FORMAT_RGB8)
	return cut


func _show() -> void:
	var roll := Photos.last_roll()
	for sheet: ShaderMaterial in [_image, _sheet]:
		if roll.is_empty():
			Photos.put_stock(sheet, 6)
		else:
			which = which % roll.size()
			Photos.put_on(sheet, roll[which])
			sheet.set_shader_parameter(&"warm", 0.0)
			sheet.set_shader_parameter(&"dark", 0.0)
		sheet.set_shader_parameter(&"grey", 1.0)
	_sheet.set_shader_parameter(&"come_up", 0.0)
	_projected.visible = step == Step.FOCUS
	_dial.text = "0.0"
	_station.say_hint("[A] [D]  Negative      [Space]  Hold for light, about 3 seconds      [Esc]  Leave" if step == Step.FOCUS else "[Space]  Take it out before it goes too dark")


func _quad(sheet: ShaderMaterial, at: Vector3) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.36, 0.27)
	quad.material = sheet
	var node := part(quad, at)
	node.rotation.x = -PI / 2.0
	return node
