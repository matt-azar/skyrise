class_name LabFilesScreen
extends Prop
## The briefing room's screen and its lights. The two projectors throw their pictures
## through here, and the dimmers ask it to turn the room down.
##
## The room's light is baked, so turning it down narrows the eye instead, while the
## player is in the room.

const GROUP := &"lab_files_screen"
const PICTURE := Vector2(3.05, 2.29)
const MIDDLE := Vector3(0, 2.005, 0.097)
const DARK := 0.1
const LAMP := Color("fff0d2")

signal dimmed(on: bool)

var is_dim := false
## "film", "slides" or "" for neither.
var showing := ""
var film: LabFilesFilm
var slide: LabFilesSlide
var voice: Voice
var paint: ShaderMaterial

var _view: SubViewport
var _quad: MeshInstance3D
var _beam: MeshInstance3D
var _beam_paint: ShaderMaterial
var _throw: OmniLight3D
var _air: Environment
var _usual := 1.0
var _eye := 1.0


static func of(node: Node) -> LabFilesScreen:
	return node.get_tree().get_first_node_in_group(GROUP) as LabFilesScreen if node.is_inside_tree() else null


func _init() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	_view = SubViewport.new()
	_view.size = Vector2i(LabFilesFilm.SIZE)
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	SecondView.start_dark(_view)
	add_child(_view)
	film = LabFilesFilm.new()
	slide = LabFilesSlide.new()
	for page: Control in [film, slide]:
		page.hide()
		_view.add_child(page)
	paint = ShaderMaterial.new()
	paint.shader = load("res://game/props/secret_lab/files_screen.gdshader") as Shader
	paint.set_shader_parameter("picture", _view.get_texture())
	var mesh := QuadMesh.new()
	mesh.size = PICTURE
	mesh.material = paint
	_quad = part(mesh, MIDDLE + Vector3(0, 0, 0.004))
	_quad.hide()
	_beam_paint = ShaderMaterial.new()
	_beam_paint.shader = load("res://game/theater/beam.gdshader") as Shader
	paint.set_shader_parameter("wash", lerpf(0.012 / _eye, 0.45, clampf((_eye - DARK) / (1.0 - DARK), 0.0, 1.0)))
	_beam_paint.set_shader_parameter("strength", 0.0)
	_throw = lamp(MIDDLE + Vector3(0, -0.3, 1.1), LAMP, 0.0, 5.0)
	_throw.hide()
	voice = Voice.add_to(self, MIDDLE + Vector3(-1.9, -0.4, 0.1), 2.0)
	voice.earshot = 8.5
	set_process(false)


func _exit_tree() -> void:
	_open_eye()


## Starts or stops throwing one of the pictures. `lens` is where from, in the world.
func throw(what: String, lens := Vector3.ZERO) -> void:
	showing = what
	film.visible = what == "film"
	slide.visible = what == "slides"
	_quad.visible = not what.is_empty()
	paint.set_shader_parameter("wear", 1.0 if what == "film" else 0.0)
	_throw.visible = not what.is_empty()
	if _beam != null:
		_beam.queue_free()
		_beam = null
	if not what.is_empty():
		_beam = part(_cone(to_local(lens)), Vector3.ZERO)
		_beam_paint.set_shader_parameter("along", (to_global(MIDDLE) - lens).normalized())
		_beam.material_override = _beam_paint
		refresh()
	set_process(is_dim or not what.is_empty())
	_look()


## Draws the picture again, after a change.
func refresh() -> void:
	(film if showing == "film" else slide).queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func dim(on: bool) -> void:
	if is_dim == on:
		return
	is_dim = on
	sound("lab_files_dimmer", Vector3(3.0, 1.0, 2.0), -8.0)
	set_process(true)
	dimmed.emit(on)


func _process(delta: float) -> void:
	var there := LabFilesKit.in_briefing(self)
	var wanted := DARK if is_dim and there else 1.0
	_eye = move_toward(_eye, wanted, delta * (0.9 if there else 2.4))
	if _air == null and wanted < 1.0:
		_air = get_world_3d().environment
		_usual = _air.tonemap_exposure if _air != null else 1.0
	if _air != null:
		_air.tonemap_exposure = _usual * _eye
		if _eye >= 1.0 and wanted >= 1.0:
			_open_eye()
	_look()
	if is_dim and not LabFilesKit.in_briefing(self, 3.0) and showing.is_empty():
		is_dim = false
		dimmed.emit(false)
	if not is_dim and _eye >= 1.0 and showing.is_empty():
		set_process(false)


func _look() -> void:
	paint.set_shader_parameter("gain", (0.95 if is_dim else 0.5) / _eye)
	_beam_paint.set_shader_parameter("strength", clampf(1.4 / _eye - 1.0, 0.0, 4.0) if not showing.is_empty() else 0.0)
	_throw.light_energy = 0.0 if showing.is_empty() else 0.35 / _eye * randf_range(0.93, 1.0)


func _open_eye() -> void:
	if _air != null:
		_air.tonemap_exposure = _usual
	_air = null
	_eye = 1.0


## Four thin sides from the lens to the edges of the picture.
func _cone(lens: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var corners: Array[Vector3] = []
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		corners.append(MIDDLE + Vector3(way.x * PICTURE.x, way.y * PICTURE.y, 0) / 2.0)
	for i: int in 4:
		for corner: Array in [[lens, 0.0], [corners[i], 1.0], [corners[(i + 1) % 4], 1.0]]:
			tool.set_uv(Vector2(corner[1], 0))
			tool.set_normal(Vector3.UP)
			tool.add_vertex(corner[0])
	return tool.commit()
