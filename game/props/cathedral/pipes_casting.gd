class_name CathedralPipesCasting
extends Prop
## The casting bench. Choose how much tin goes in the pot, ladle the metal into the box, and walk the box down the
## bench. An even pace leaves an even sheet. As it sets, lead and tin part company and the spots come up.

enum { EMPTY, FULL, RUNNING, SETTING, COLD }

const LONG := 2.6
const WIDE := 0.62
const TOP := 0.86
const SETS := 7.0
const RUSH := 0.62 # Meters a second. Faster than this and the sheet tears into waves.
const SHEET := preload("res://game/props/cathedral/pipes_cast.gdshader")

var stage := EMPTY
var tin := 0.5
var along := 0.0 # How far the box has gone, 0 to 1
var waves := 0.0
var cast := 0 # Sheets so far

var _station: PropStation
var _box: Node3D
var _melt: MeshInstance3D
var _look: ShaderMaterial
var _cold := 0.0
var _speed := 0.0
var _slide: AudioStreamPlayer3D
var _fire: AudioStreamPlayer3D
var _mirror: MeshInstance3D
var _near: Timer


func _ready() -> void:
	remember()
	_look = ShaderMaterial.new()
	_look.shader = SHEET
	_look.set_shader_parameter("length_", LONG)
	var plane := PlaneMesh.new()
	plane.size = Vector2(LONG, WIDE)
	plane.subdivide_width = 90
	plane.material = _look
	_melt = part(plane, Vector3(0, TOP + 0.006, 0))
	_box = pivot(Vector3(-LONG / 2.0, TOP, 0))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.24, 0.13, 0.025), Vector3(0.02, 0.07, side * (WIDE / 2.0 + 0.012)), "#6f5335 r0.7", _box)
		box(Vector3(0.022, 0.13 if side > 0.0 else 0.12, WIDE), Vector3(0.02 + side * 0.11, 0.07 if side > 0.0 else 0.075, 0), "#6f5335 r0.7", _box)
		cylinder(0.016, 0.14, Vector3(0.02, 0.15, side * (WIDE / 2.0 + 0.012)), "#8a6a45 r0.5", _box).rotation.z = PI / 2.0
	_mirror = box(Vector3(0.2, 0.004, WIDE - 0.01), Vector3(0.02, 0.09, 0), "#dfe2e6 r0.06 m0.9", _box)
	_slide = loop("loop_cathedral_pipes_cast", Vector3(0, TOP, 0), -8.0, 8.0)
	_fire = loop("loop_cathedral_pipes_fire", Vector3(-LONG / 2.0 - 0.9, 0.6, 0), -12.0, 7.0)
	_station = station("Cast a sheet", "", Vector3(LONG, 0.5, WIDE + 0.2), Vector3(0, TOP + 0.1, 0), Vector3(0.1, TOP + 1.0, 1.25), Vector3(-0.05, TOP, 0))
	_station.field_of_view = 74.0
	_station.began.connect(_tell)
	_station.finished.connect(func() -> void:
		_slide.stop()
		_speed = 0.0
		if stage == RUNNING: # Left standing, the rest runs out in a lump.
			waves = 1.0
			_end_run())
	_station.pressed.connect(_on_pressed)
	_near = Timer.new()
	_near.wait_time = 1.0
	_near.timeout.connect(func() -> void:
		var near := CathedralPipesKit.is_near(self, 7.5)
		if near != _fire.playing:
			_fire.playing = near)
	add_child(_near)
	_near.start()
	set_process(false)
	_show()


func capture() -> Variant:
	return {"cold": stage == COLD or stage == SETTING, "tin": tin, "waves": waves, "cast": cast}


func restore(state: Variant) -> void:
	tin = float(state.get("tin", 0.5))
	waves = float(state.get("waves", 0.0))
	cast = int(state.get("cast", 0))
	if bool(state.get("cold", false)):
		stage = COLD
		along = 1.0
		_cold = 1.0
	_show()


func _on_pressed(event: InputEvent) -> void:
	match stage:
		EMPTY:
			var step := float(event.is_action_pressed(&"right")) - float(event.is_action_pressed(&"left"))
			if step != 0.0:
				tin = clampf(tin + step * 0.1, 0.2, 0.9)
				_tell()
			elif event.is_action_pressed(&"fire"):
				ladle()
		COLD:
			if event.is_action_pressed(&"fire"):
				roll()


func ladle() -> void:
	stage = FULL
	along = 0.0
	waves = 0.0
	_cold = 0.0
	_speed = 0.0
	sound("cathedral_pipes_pour", _box.position, -4.0)
	_show()
	_tell()
	set_process(true)


## Takes the cold sheet off the bench, ready for planing.
func roll() -> void:
	var here := Cathedral.of(self)
	if here != null:
		here.memory["pipes_sheet"] = {"tin": tin, "waves": waves}
		here.tell(&"pipes_sheet", {"tin": tin, "waves": waves})
	sound("cathedral_pipes_slab", Vector3(0, TOP, 0), -5.0)
	Captions.say(self, "Off the cloth and over to the planing bench.", 3.0)
	stage = EMPTY
	along = 0.0
	_show()
	_tell()


func _process(delta: float) -> void:
	if stage == FULL or stage == RUNNING:
		var push := maxf(_station.stick().x, -_station.stick().y) if _station.in_use() else 0.0
		if _station.is_held():
			push = 1.0
		_speed = move_toward(_speed, 0.95 * push, delta * (0.42 if push > 0.0 else 1.3))
		if _speed > 0.01:
			stage = RUNNING
		if _speed > RUSH:
			waves = minf(waves + delta * (_speed - RUSH) * 3.5, 1.0)
		elif stage == RUNNING and _speed < 0.06: # Stopping leaves a step in it.
			waves = minf(waves + delta * 0.35, 1.0)
		along = minf(along + _speed * delta / LONG, 1.0)
		if (_speed > 0.02) != _slide.playing:
			_slide.playing = _speed > 0.02
		_slide.pitch_scale = 0.7 + 0.6 * _speed
		if along >= 1.0:
			_end_run()
		_show()
	elif stage == SETTING:
		_cold = minf(_cold + delta / SETS, 1.0)
		_look.set_shader_parameter("set_", _cold)
		if _cold >= 1.0:
			stage = COLD
			set_process(false)
			Captions.say(self, verdict(), 5.0)
			_tell()
	else:
		set_process(false)


func _end_run() -> void:
	along = 1.0
	_slide.stop()
	stage = SETTING
	cast += 1
	set_process(true)
	_show()
	_tell()


func verdict() -> String:
	var kind := "Mostly lead: soft and gray, good for flutes." if tin < 0.33 else "Spotted metal. Lead and tin can't agree, and it shows." if tin < 0.68 else "Nearly all tin: hard and bright, for the pipes people see."
	return kind + (" The box was rushed, so it's all waves. The plane will tell." if waves > 0.45 else " Even as a pond." if waves < 0.12 else " A ripple or two. It will plane out.")


func _tell() -> void:
	match stage:
		EMPTY:
			_station.say_hint("In the pot: %d parts tin, %d parts lead     [A] [D]  Change     [Space]  Ladle it in" % [roundi(tin * 10), 10 - roundi(tin * 10)])
		FULL, RUNNING:
			_station.say_hint("Hold [W] to walk the box along. Let go now and then: too fast and it waves, and stopping leaves a step")
		SETTING:
			_station.say_hint("Hands off. It is setting")
		COLD:
			_station.say_hint("[Space]  Roll it up and take it to be planed")


func _show() -> void:
	_box.position.x = -LONG / 2.0 + along * (LONG - 0.02) + (0.14 if along >= 1.0 else 0.0)
	_melt.visible = along > 0.0
	_mirror.visible = stage == FULL or stage == RUNNING
	_mirror.position.y = 0.09 - 0.07 * along
	_look.set_shader_parameter("poured", along)
	_look.set_shader_parameter("set_", _cold)
	_look.set_shader_parameter("tin", tin)
	_look.set_shader_parameter("waves", waves)
