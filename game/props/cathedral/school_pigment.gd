class_name CathedralSchoolPigment
extends Prop
## The slab where colors are ground. The one ground last is the ground of the great
## letter on the scribe's page.

const SLAB := Vector3(-0.18, 0.9255, 0.36)
const REACH := Vector2(0.19, 0.15)
const COLORS: Array[String] = ["#23408f r0.75", "#2f6d4c r0.75", "#a92f24 r0.75"]
const LONG := 5.0 ## Meters of grinding until it is fine.
const HINT := "[1] Blue   [2] Green   [3] Red      Hold [Click] and move  Grind      [Esc]  Step away"

var color := 0
var ground := 0.0

var _station: PropStation
var _muller: Node3D
var _lumps: Array[MeshInstance3D] = []
var _paste: MeshInstance3D
var _shell: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _is_down := false
var _was := Vector3.INF
var _quiet := 0.0


func _ready() -> void:
	remember()
	_paste = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(1, 0), Vector2(0.94, 0.7), Vector2(0, 1)]), Blocks.material(COLORS[0]), 24), SLAB)
	for i: int in 7:
		var lump := part(Shapes.sphere(Vector3(0.022, 0.016, 0.02), Blocks.material(COLORS[0]), 6), SLAB + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.017 * sqrt(i) + Vector3(0, 0.005, 0))
		lump.rotation = Vector3(i, i * 2, 0)
		_lumps.append(lump)
	_muller = pivot(SLAB + Vector3(0.14, 0, 0.09))
	part(Ironwork.join([[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.038, 0.006), Vector2(0.03, 0.02), Vector2(0.014, 0.04), Vector2(0.013, 0.07), Vector2(0.021, 0.088), Vector2(0.018, 0.105), Vector2(0, 0.112)]), Blocks.material("#a9c0bd r0.08 m0.1"), 20), Vector3.ZERO]]), Vector3.ZERO, _muller)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.03, 0.002), Vector2(0.048, 0.014), Vector2(0.044, 0.014), Vector2(0.028, 0.006), Vector2(0, 0.005)]), Blocks.material("#e6ddcf r0.3"), 16), Vector3(0.3, 0.89, 0.42))
	_shell = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.0055), Vector2(0.034, 0.0085), Vector2(0, 0.012)]), Blocks.material(COLORS[0]), 14), Vector3(0.3, 0.89, 0.42))
	_noise = loop("loop_cathedral_school_grind", SLAB, -8.0, 7.0)
	_station = station("Grind a color", HINT, Vector3(0.5, 0.14, 0.42), SLAB + Vector3(0, 0.05, 0), Vector3(-0.1, 1.58, 0.86), Vector3(-0.08, 0.92, 0.36))
	_station.wants_mouse = true
	_station.field_of_view = 48.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void:
		Captions.say(self, CathedralSchoolKit.words().pigment.begin, 5.0)
		set_process(true))
	_station.finished.connect(func() -> void:
		_noise.stop()
		_is_down = false
		set_process(false))
	set_process(false)
	_show()


func choose(which: int) -> void:
	color = which
	ground = 0.0
	sound("cathedral_school_coal", SLAB, -18.0, 1.7)
	_show()


## Moves the muller to a place on the slab.
func push(to: Vector3, is_pressed: bool) -> void:
	var at := Vector3(clampf(to.x, SLAB.x - REACH.x, SLAB.x + REACH.x), SLAB.y + (0.003 if is_pressed else 0.02), clampf(to.z, SLAB.z - REACH.y, SLAB.z + REACH.y))
	if is_pressed and _was != Vector3.INF and ground < 1.0:
		ground = minf(ground + _was.distance_to(at) / LONG, 1.0)
		_quiet = 0.12
		if not _noise.playing:
			_noise.play()
		if ground >= 1.0:
			_keep()
		_show()
	_was = at if is_pressed else Vector3.INF
	_muller.position = at


func _keep() -> void:
	sound("cathedral_school_done", SLAB, -12.0)
	Captions.say(self, (CathedralSchoolKit.words().pigment.colors as Array)[color], 5.0)
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"school_pigment", {"color": color})


func _show() -> void:
	var wide := lerpf(0.03, 0.12, sqrt(ground))
	_paste.scale = Vector3(wide, 0.0035, wide * 0.8)
	_paste.visible = ground > 0.02
	for mesh: MeshInstance3D in [_paste, _shell] as Array[MeshInstance3D]:
		mesh.material_override = Blocks.material(COLORS[color])
	_shell.visible = ground >= 1.0
	for i: int in _lumps.size():
		_lumps[i].material_override = Blocks.material(COLORS[color])
		_lumps[i].visible = ground < (i + 1.0) / _lumps.size() * 0.8


func _process(delta: float) -> void:
	_quiet -= delta
	if _quiet <= 0.0:
		_noise.stop()
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		push(_muller.position + Vector3(stick.x, 0, stick.y) * delta * 0.5, _station.is_held())


func _on_pressed(event: InputEvent) -> void:
	var number := Captions.picked(event)
	if number >= 0 and number < 3:
		choose(number)
		return
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var click := event as InputEventMouseButton
	if click != null and click.button_index == MOUSE_BUTTON_LEFT:
		_is_down = click.pressed
	var camera := get_viewport().get_camera_3d()
	var hit: Variant = Plane(Vector3.UP, to_global(SLAB)).intersects_ray(camera.project_ray_origin(mouse.position), camera.project_ray_normal(mouse.position))
	if hit != null:
		push(to_local(hit), _is_down)


func capture() -> Dictionary:
	return {"color": color, "ground": ground}


func restore(state: Dictionary) -> void:
	color = clampi(int(state.get("color", 0)), 0, 2)
	ground = clampf(float(state.get("ground", 0.0)), 0.0, 1.0)
	_show()
