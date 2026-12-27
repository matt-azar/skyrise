extends Prop
## A polarizing microscope and its box of slides. The saw puts a slide in the box for every rock it cuts.
## One was there already.

const LENS := Vector3(0, 0.36, 0.09)
const AWAY := 0.34
const FIRST := "cut" # The slide that was already there.

var turned := 0.6
var is_crossed := true

var _at := 0
var _focus := 0.0
var _cross := 1.0
var _rocks: MoonLabRocks
var _look: ShaderMaterial
var _view: MeshInstance3D
var _station: PropStation
var _box: Node3D


func _ready() -> void:
	set_process(false)
	_look = ShaderMaterial.new()
	_look.shader = preload("lab_eyepiece.gdshader")
	_look.render_priority = 100
	_station = station("Look into the microscope", "", Vector3(0.24, 0.42, 0.3), Vector3(0, 0.21, 0), LENS + Vector3(0, 0.12, 0.12), LENS)
	_station.field_of_view = 60.0
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void:
		set_process(false)
		_view.queue_free())
	_station.pressed.connect(_on_pressed)
	_box = pivot(Vector3(0.42, 0.05, 0.02))
	words("SLIDES", 0.02, Vector3(0, -0.02, 0.102), Color("e8e2d0"), "typed")\
			.position = Vector3(0.42, 0.024, 0.124)
	FloorManager.when_complete(func() -> void:
		_rocks = MoonLabRocks.of(self)
		if _rocks != null:
			_rocks.changed.connect(_fill)
			_fill())
	MoonLabParts.print_nearby(self)


func slides() -> Array[String]:
	var all: Array[String] = [FIRST]
	if _rocks != null:
		for id: String in _rocks.slides:
			if id != FIRST:
				all.append(id)
	return all


func showing() -> String:
	return slides()[_at]


## Little glass slides standing in the box.
func _fill() -> void:
	var all := slides()
	if _box.get_child_count() == all.size() * 2:
		return
	for old: Node in _box.get_children():
		old.free()
	for i: int in all.size():
		var z := -0.075 + i * 0.0115
		var slide := box(Vector3(0.07, 0.024, 0.0015), Vector3(-0.05, 0.008, z), "#dfeae6 r0.05 a0.45", _box)
		slide.rotation.x = -0.15
		box(Vector3(0.018, 0.025, 0.002), Vector3(-0.076, 0.008, z), "#e8e2d0 r0.9", _box).rotation.x = -0.15


func _begin() -> void:
	_view = MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * AWAY * 1.36
	quad.material = _look
	_view.mesh = quad
	_view.position.z = -AWAY
	_station.view.add_child(_view)
	var black := MeshInstance3D.new()
	var wall := QuadMesh.new()
	wall.size = Vector2(3, 2)
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color.BLACK
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.no_depth_test = true
	dark.render_priority = 99
	wall.material = dark
	black.mesh = wall
	black.position.z = -0.01
	_view.add_child(black)
	set_process(true)
	put_in(slides().size() - 1)


func put_in(which: int) -> void:
	var all := slides()
	_at = posmod(which, all.size())
	_focus = 1.0
	sound("moon_lab_slide", LENS, -10.0)
	var id := all[_at]
	if _rocks == null:
		return
	var rock := _rocks.kinds[id]
	var thin: Dictionary = rock.thin
	_look.set_shader_parameter(&"plain", Color(String(thin.get("plain", "c0b090"))))
	for key: String in ["laths", "twins", "opaque", "beads", "holes", "broken", "colors"]:
		_look.set_shader_parameter(key, float(thin.get(key, 0.0)))
	_look.set_shader_parameter(&"grain", float(thin.grain))
	_look.set_shader_parameter(&"seed", Vector2(fmod(hash(id) % 1000 * 0.37, 40.0), fmod(hash(id) % 777 * 0.53, 40.0)))
	Captions.say(self, String(rock.slide), 6.0)
	_hint()


func _hint() -> void:
	var n := slides().size()
	_station.say_hint("%s[A] [D]  Turn the stage     [Space]  Crossed filters: %s     [Esc]  Step back" % ["Slide %d of %d     [W] [S]  Change the slide     " % [_at + 1, n] if n > 1 else "Slide 1 of 1     ", "in" if is_crossed else "out"])


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"forward"):
		put_in(_at + 1)
	elif event.is_action_pressed(&"back"):
		put_in(_at - 1)
	elif event.is_action_pressed(&"fire") and _station.is_held():
		is_crossed = not is_crossed
		sound("click", LENS, -12.0, 1.4)
		_hint()
	elif event is InputEventMouseMotion:
		turned += (event as InputEventMouseMotion).screen_relative.x * 0.002


## For pictures: some rocks in the case and on the table, or one slide under the lens.
func jump(to: String) -> void:
	if to != "stage":
		if to not in _rocks.slides:
			_rocks.cut(to)
		put_in(slides().find(to))
		_focus = 0.0
		return
	for i: int in _rocks.ids.size():
		var id := _rocks.ids[i]
		if i % 2 == 0:
			_rocks.cut(id)
		_rocks.put(id, MoonLabRocks.CASE if i % 7 < 4 else MoonLabRocks.TABLE)
	var receiver := get_parent().get_node_or_null(^"LabReceiver") as MoonLabReceiver
	if receiver != null:
		receiver.count = 2
		receiver.jump()


func _process(delta: float) -> void:
	turned += _station.stick().x * delta * 0.9
	_focus = move_toward(_focus, 0.0, delta * 1.6)
	_cross = move_toward(_cross, 1.0 if is_crossed else 0.0, delta * 5.0)
	_look.set_shader_parameter(&"stage", turned)
	_look.set_shader_parameter(&"crossed", _cross)
	_look.set_shader_parameter(&"blur", _focus)
