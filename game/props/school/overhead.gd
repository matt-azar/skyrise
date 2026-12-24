extends Prop
## An overhead projector and its six transparencies, which stack. The origin is
## on top of its cart, and it throws its picture toward -Z.

const SHEETS: Array[String] = ["clear_hall", "clear_lockers", "clear_door", "clear_you", "clear_frog", "clear_times"]
const HINT := "[1] - [6]  Sheets      [A] [D]  Slide the top one      [W] [S]  Focus      [Space]  Lamp      [Esc]  Step back"
const GLASS := Vector3(0, 0.262, 0)

## The middle of the screen, from the projector.
@export var screen := Vector3(0, 0.9, -3.0)
@export var screen_size := 1.7

var lit := false
var focus := 0.3
var laid: Array[int] = [] # From the bottom up.
var slid: Array[float] = [0, 0, 0, 0, 0, 0]

var _on_screen: ShaderMaterial
var _on_glass: ShaderMaterial
var _picture: MeshInstance3D
var _lamp: OmniLight3D
var _fan: AudioStreamPlayer3D
var _station: PropStation


func _ready() -> void:
	remember()
	set_process(false)
	_on_screen = _material(1.0)
	_on_glass = _material(1.5)
	_picture = part(_quad(screen_size, _on_screen), screen)
	part(_quad(0.27, _on_glass), GLASS).rotation.x = -PI / 2.0
	_lamp = lamp(GLASS + Vector3(0, 0.12, 0), Color("ffe9bd"), 0.6, 2.4)
	_station = station("Use the overhead projector", HINT, Vector3(0.42, 0.6, 0.42), Vector3(0, 0.3, 0), Vector3(0.62, 0.95, 1.0), screen.lerp(GLASS, 0.32))
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	_station.pressed.connect(_on_pressed)
	_show()


func capture() -> Variant:
	return {"lit": lit, "focus": focus, "laid": laid, "slid": slid}


func restore(state: Variant) -> void:
	lit = state.lit
	focus = float(state.focus)
	laid.assign(state.laid)
	slid.assign(state.slid)
	_show()


func lay(which: int) -> void:
	if which in laid:
		laid.erase(which)
	else:
		laid.append(which)
		slid[which] = randf_range(-0.012, 0.012)
		Captions.say(self, SchoolKit.says(SHEETS[which]))
		if laid.size() == 6:
			Captions.say(self, "All six at once. It looks like out there.")
	sound("page", GLASS, -8.0, randf_range(1.1, 1.3))
	_show()


func switch(on: bool) -> void:
	lit = on
	sound("click", GLASS, -4.0, 0.7)
	_show()
	if on:
		fact("school_overhead")


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked >= 0 and picked < SHEETS.size():
		lay(picked)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		switch(not lit)


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick == Vector2.ZERO:
		return
	focus = clampf(focus - stick.y * delta * 0.6, -1.0, 1.0)
	if not laid.is_empty():
		slid[laid[-1]] = clampf(slid[laid[-1]] + stick.x * delta * 0.25, -0.6, 0.6)
	_show()


func _show() -> void:
	_picture.visible = lit
	_lamp.visible = lit
	for look: ShaderMaterial in [_on_screen, _on_glass]:
		var on: Array[float] = [0, 0, 0, 0, 0, 0]
		var where := PackedVector2Array()
		for i: int in SHEETS.size():
			on[i] = 1.0 if i in laid else 0.0
			where.append(Vector2(slid[i], 0))
		look.set_shader_parameter(&"laid", PackedFloat32Array(on))
		look.set_shader_parameter(&"slid", where)
	_on_screen.set_shader_parameter(&"blur", absf(focus) * 6.0)
	_on_glass.set_shader_parameter(&"power", 1.5 if lit else 0.35)
	if lit and _fan == null:
		_fan = loop("loop_school_projector", GLASS, -16.0, 10.0)
		_fan.pitch_scale = 0.7
	if _fan != null and _fan.playing != lit:
		_fan.playing = lit


func _material(power: float) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = preload("overhead.gdshader")
	made.set_shader_parameter(&"sheets", load(SchoolKit.FOLDER + "clears.webp"))
	made.set_shader_parameter(&"power", power)
	return made


func _quad(size: float, material: Material) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = material
	return quad
