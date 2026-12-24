class_name TrickCamera
extends Prop
## The hand-cranked film camera in front of the miniature street. Looking
## through it, the player moves the puppets a little and turns the crank for one
## frame, over and over.
##
## The operator stands at +Z and the lens looks toward -Z. The body and tripod
## come from the prop's boxes.

const GROUP := &"trick_camera"
const LENS := Vector3(0, 1.3, -0.36)
const FOCUS := 0.41 # How far above the street it looks, at the middle of the table.
const TALL := 0.86 # How much of the screen's height the picture takes.
const WALK := 0.3 # Meters a second.
const SPIN := 1.1 # Radians a second.
const PER_FOOT := 16
const POSE_KEYS: Array[Key] = [KEY_R, KEY_F, KEY_C, KEY_V]

var picked := 0
var playing := false

var _view: PropStation
var _crank: Node3D
var _feet: Label3D
var _finder: MeshInstance3D
var _glass: ShaderMaterial
var _said: Label3D
var _tally: Label3D
var _ring: MeshInstance3D
var _at := 0.0
var _shown := 0.0
var _blink := 0.0
var _sure := false # N was pressed once.
var _dirty := false
var _turned := 0.0
var _last_shown := -1


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_view = station("Make a film", "", Vector3(0.36, 0.6, 0.5), Vector3(0, 1.4, 0.0), LENS, LENS + Vector3.FORWARD)
	_view.field_of_view = rad_to_deg(2.0 * atan(tan(deg_to_rad(TrickFilm.FIELD / 2.0)) / TALL))
	_view.pressed.connect(_on_pressed)
	_view.began.connect(_on_began)
	_view.finished.connect(_on_finished)
	_crank = pivot(Vector3(0.112, 1.29, 0.02))
	var brass := TrickModel.new()
	brass.rod(0.034, 0.03, Vector3(0.012, 0, 0), "#b78a48", Vector3(0, 0, PI / 2.0), TrickModel.METAL)
	brass.rounded(Vector3(0.009, 0.1, 0.018), 0.004, Vector3(0.026, -0.04, 0), "#b78a48", Vector3.ZERO, TrickModel.METAL)
	brass.rod(0.022, 0.06, Vector3(0.06, -0.083, 0), "#4a2a1a", Vector3(0, 0, PI / 2.0))
	brass.put(_crank)
	# The footage counter, on the back.
	box(Vector3(0.084, 0.03, 0.004), Vector3(0, 1.385, 0.147), "#e6dcc0 r0.6")
	_feet = words("0  00", 0.022, Vector3(0, 1.3835, 0.1496), Color(0.1, 0.07, 0.05), "typed")
	words("FEET   FRAMES", 0.0085, Vector3(0, 1.408, 0.1466), Color(0.88, 0.74, 0.45), "deco")
	_build_finder()
	set_process(false)
	FloorManager.when_complete(_count)
	Blocks.light_from_probes(self)


func in_use() -> bool:
	return _view != null and _view.in_use()


## Where the lens is and which way it looks, in the world.
func lens_place() -> Transform3D:
	var eye := global_transform * LENS
	var stage := TrickSet.of(self)
	var focus := stage.global_transform * Vector3(0, TrickSet.TOP + FOCUS, 0) if stage != null else eye - global_basis.z
	# It stays level and only looks up a little.
	focus.y = maxf(focus.y, eye.y) + eye.distance_to(focus) * 0.045
	return Transform3D(Basis.looking_at(focus - eye), eye)


func _build_finder() -> void:
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/theater/trick_finder.gdshader")
	_glass.set_shader_parameter(&"tall", TALL)
	_glass.render_priority = 20
	var quad := QuadMesh.new()
	quad.material = _glass
	_finder = Blocks.add_mesh(_view.view, "Finder", quad, Vector3(0, 0, -0.3))
	_finder.extra_cull_margin = 50.0
	_finder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Scratched beside the gate, where the finder is black.
	_said = _note(Vector3(-0.088, 0.05, -0.2), HORIZONTAL_ALIGNMENT_RIGHT)
	_tally = _note(Vector3(0.088, 0.05, -0.2), HORIZONTAL_ALIGNMENT_LEFT)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.485
	hoop.outer_radius = 0.5
	hoop.rings = 40
	hoop.ring_segments = 4
	hoop.material = Blocks.material("#ffd48a r1 g1.2")
	_ring = Blocks.add_mesh(self, "Ring", hoop, Vector3.ZERO)
	_ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for shape: VisualInstance3D in [_finder, _said, _tally, _ring]:
		shape.layers = 1 << (TrickSet.FINDER - 1)
		shape.hide()


func _note(at: Vector3, side: HorizontalAlignment) -> Label3D:
	var label := words("", 0.0036, at, Color(0.92, 0.84, 0.66, 0.85), "typed", _view.view)
	label.horizontal_alignment = side
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	label.no_depth_test = true
	label.render_priority = 30
	label.line_spacing = 18.0
	return label


func _on_began() -> void:
	var stage := TrickSet.of(self)
	if stage == null:
		return
	_view.aim(lens_place())
	stage.show_now()
	_shown = -0.35 # The view has to get there first.
	_dirty = true
	_sure = false
	set_process(true)
	_view.say_hint("[W] [A] [S] [D]  Move      [Z] [X]  Turn      [Space]  Take a frame      [P]  Play it back")
	_label()


func _on_finished() -> void:
	set_process(false)
	playing = false
	for shape: Node3D in [_finder, _said, _tally, _ring]:
		shape.hide()
	var stage := TrickSet.of(self)
	if stage != null:
		stage.show_ghosts(false)
		stage.show_now()


func _on_pressed(event: InputEvent) -> void:
	var stage := TrickSet.of(self)
	if stage == null or not event.is_pressed():
		return
	var key := event as InputEventKey
	var code := key.physical_keycode if key != null else KEY_NONE
	if playing:
		if not event.is_echo():
			stop()
		return
	if code != KEY_N:
		_sure = false
	if POSE_KEYS.has(code): # Holding one keeps it going.
		stage.change(picked, stage.puppets[picked].step(stage.values(picked), POSE_KEYS.find(code)))
		_dirty = true
	if event.is_echo():
		return
	var wheel := event as InputEventMouseButton
	var number := Captions.picked(event)
	if number >= 0 and number < stage.puppets.size():
		pick(number)
	elif code == KEY_TAB:
		pick((picked + 1) % stage.puppets.size())
	elif code == KEY_BACKSPACE:
		undo()
	elif code == KEY_P:
		play()
	elif code == KEY_N:
		_start_over()
	elif wheel != null and wheel.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var way := 1.0 if wheel.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0
		stage.change(picked, stage.puppets[picked].turn(stage.values(picked), way * 0.09))
		_dirty = true
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		expose()


func pick(which: int) -> void:
	picked = which
	sound("click", LENS, -14.0, 1.3)
	_dirty = true
	_label()


## One turn of the crank.
func expose() -> void:
	var stage := TrickSet.of(self)
	if not stage.film.add(stage.now):
		Captions.say(self, "That was the last of the film. Play it back, or start over.")
		sound("wrong", LENS, -16.0)
		return
	_blink = 1.0
	_turned += TAU
	create_tween().tween_property(_crank, "rotation:x", -_turned, 0.32)
	sound("foley_ratchet", LENS, -20.0, 2.0)
	sound("click", LENS, -8.0, 0.75)
	_dirty = true
	_count()


func undo() -> void:
	if TrickSet.of(self).film.undo():
		sound("splice", LENS, -10.0)
		_dirty = true
		_count()


func play() -> void:
	var stage := TrickSet.of(self)
	if not stage.film.has_film():
		Captions.say(self, "There is nothing on the film yet.")
		return
	playing = true
	_at = 0.0
	_last_shown = -1
	stage.show_ghosts(false)
	_ring.hide()


func stop() -> void:
	playing = false
	TrickSet.of(self).show_now()
	_dirty = true
	_count()


func _start_over() -> void:
	var stage := TrickSet.of(self)
	if not stage.film.has_film():
		return
	if not _sure:
		_sure = true
		Captions.say(self, "Press N again to throw this film away.")
		return
	_sure = false
	stage.film.clear()
	Captions.say(self, "Fresh film.")
	sound("film_can", LENS, -8.0)
	_dirty = true
	_count()


func _process(delta: float) -> void:
	var stage := TrickSet.of(self)
	if stage == null or not in_use():
		return
	_view.aim(lens_place())
	_shown = minf(_shown + delta * 3.0, 1.0)
	_blink = move_toward(_blink, 0.0, delta * 7.0)
	for shape: Node3D in [_finder, _said, _tally]:
		shape.visible = _shown > 0.0
	_glass.set_shader_parameter(&"shown", clampf(_shown, 0.0, 1.0))
	_glass.set_shader_parameter(&"blink", _blink)
	if playing:
		_play_on(delta)
		return
	var stick := _view.stick()
	var spin := float(Input.is_physical_key_pressed(KEY_X)) - float(Input.is_physical_key_pressed(KEY_Z))
	if stick != Vector2.ZERO or spin != 0.0:
		var puppet := stage.puppets[picked]
		stage.change(picked, puppet.turn(puppet.shift(stage.values(picked), stick * WALK * delta), spin * SPIN * delta))
		_dirty = true
	if _dirty:
		_dirty = false
		stage.show_ghosts(true)
		var puppet := stage.puppets[picked]
		_ring.global_position = puppet.global_position + Vector3.UP * 0.014
		_ring.scale = Vector3.ONE * puppet.wide
	_ring.visible = _shown > 0.0


func _play_on(delta: float) -> void:
	var stage := TrickSet.of(self)
	_at += delta
	var frame := int(_at * TrickFilm.RATE)
	if frame >= stage.film.frames.size():
		if _at > stage.film.seconds() + 0.6:
			stop()
		return
	if frame != _last_shown:
		_last_shown = frame
		stage.show_frame(stage.film.frames[frame])
		sound("click", LENS, -24.0, 1.7)
		_count(frame + 1)


func _count(frames := -1) -> void:
	var stage := TrickSet.of(self)
	if stage == null:
		return
	if frames < 0:
		frames = stage.film.frames.size()
	_feet.text = "%d  %02d" % [frames / PER_FOOT, frames % PER_FOOT]
	_tally.text = "%d / %d\nframes\n–\n[Backspace]\nUndo\n[N]\nStart over" % [frames, TrickFilm.MOST]


func _label() -> void:
	var stage := TrickSet.of(self)
	var lines := PackedStringArray()
	for i: int in stage.puppets.size():
		lines.append("%s  [%d]" % [stage.puppets[i].title.to_upper() if i == picked else stage.puppets[i].title, i + 1])
	lines.append("–")
	for i: int in POSE_KEYS.size():
		lines.append("%s  [%s]" % [stage.puppets[picked].moves[i].name, OS.get_keycode_string(POSE_KEYS[i])])
	_said.text = "\n".join(lines)
	_count()
