class_name FinaleCanto
extends StaticBody3D
## The first lines of a canto, cut in stone. "Read" brings the eyes close to it. There the next
## lines come onto the stone, one page after the other, to the end of the canto.
## The Inferno has a slab of dark stone, Purgatorio a marble stele, Paradiso gold on lapis.
## The models come from tools/finale/land/cantos.py.

@export_enum("inferno", "purgatorio", "paradiso") var part := "inferno"
@export var canto := 1
## Only the letters, to lay on a wall of the level's own. Their lower edge is at the prop's height.
@export var bare := false
## How many lines it shows. Three make a tercet.
@export var lines := 9
## Other colors for the stone and the letters.
@export var stone := ""
@export var ink := ""
## How much of the level's two key lights reaches it, from 0 to 1. Lower them for one in shadow.
@export var key_a := 1.0
@export var key_b := 1.0
## What can be read of the letters without any light.
@export var faint := 0.03

const MODEL := "res://art/models/finale_rock/%s.glb"
const LETTERS := preload("res://game/finale/finale_letters.gdshader")
const LAPIS := preload("res://game/finale/finale_lapis.gdshader")
const ROCK := preload("res://game/finale/finale_rock.gdshader")
const ROCKS: Dictionary[String, String] = {"rock_color": "res://art/textures/moby_rock/color.jpg", "rock_normal": "res://art/textures/moby_rock/normal.jpg",
	"second_color": "res://art/textures/moby_rock/color.jpg"}
const GOLD := "#d99a34"
const HINT := "[A] [D]  Back and on      [Esc]  Step back"
const SEES := 58.0 ## Degrees that the eyes take in while reading.
const MARGIN := 0.12 ## Round the letters then, in meters.
const FADES := 0.45 ## Seconds for the lines to go, and again for the next to come.
const DOTS := 1100.0 ## For each meter of the letters.
## The middle of the place for the letters, its width and height, how much of that is for
## the heading, how far it leans back, and how deep the stone is behind it.
const FORMS := {
	"inferno": {"at": Vector3(0, 0.93, 0.0), "size": Vector2(0.99, 1.26), "head": 0.23, "lean": 9.0, "deep": 0.26, "stone": "#7a747b", "ink": "#d8d0c8"},
	"purgatorio": {"at": Vector3(0, 0.75, -0.009), "size": Vector2(0.83, 0.93), "head": 0.17, "lean": 0.0, "deep": 0.14, "stone": "#e4ddd0", "ink": "#59402f"},
	"paradiso": {"at": Vector3(0, 0.86, 0.003), "size": Vector2(0.91, 1.44), "head": 0.38, "lean": 0.0, "deep": 0.05, "stone": GOLD, "ink": GOLD},
}

var words: FinaleCantoWords
var page := 0 ## Of the lines on the stone, from 0.

var _size := Vector2.ONE
var _cut_in: ShaderMaterial # Of the letters.
var _turning: Tween


## Runs on the thread that reads the floor.
func prepare() -> void:
	FinalePoem.lines(part, canto)


func _ready() -> void:
	var form: Dictionary = FORMS[part]
	var size: Vector2 = form.size
	var at: Vector3 = Vector3(0, size.y / 2.0, 0.006) if bare else form.at
	var held := Node3D.new()
	held.rotation.x = 0.0 if bare else -deg_to_rad(form.lean)
	add_child(held)
	if not bare:
		_stand(Color(stone if not stone.is_empty() else String(form.stone)))
		var solid := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(1.2, 1.75, float(form.deep))
		solid.shape = shape
		add_child(solid)
		solid.transform = held.transform * Transform3D(Basis.IDENTITY, Vector3(0, 0.875, -float(form.deep) / 2.0))
	var read := PropStation.new()
	read.name = "Read"
	read.prompt = "Read"
	read.hint = HINT
	read.field_of_view = SEES
	read.position = at
	read.view = Marker3D.new()
	read.view.position.z = (size.y / 2.0 + MARGIN) / tan(deg_to_rad(SEES / 2.0))
	read.add_child(read.view)
	Blocks.add_shape(read, "Shape", Vector3(size.x + 0.15, size.y + 0.1, 0.08), Vector3.ZERO)
	read.pressed.connect(_on_pressed)
	read.finished.connect(func() -> void: turn_to(0))
	held.add_child(read)
	_size = size
	words = _lay_out()
	_cut(held, at, size, Color(ink if not ink.is_empty() else String(form.ink)))


func _stand(color: Color) -> void:
	match part:
		"inferno":
			var rock := ShaderMaterial.new()
			rock.shader = ROCK
			for id: String in ["rock_color", "rock_normal", "second_color"]:
				rock.set_shader_parameter(id, load(ROCKS[id]))
			rock.set_shader_parameter(&"tint", color)
			rock.set_shader_parameter(&"second_tint", Color(color * 2.4, 1.0))
			rock.set_shader_parameter(&"bright", 4.6)
			rock.set_shader_parameter(&"meters", 0.8)
			rock.set_shader_parameter(&"depth", 0.9)
			rock.set_shader_parameter(&"second_depth", 0.15)
			rock.set_shader_parameter(&"second_meters", 0.55)
			rock.set_shader_parameter(&"shine", 0.12)
			_show("canto_inferno", rock)
		"purgatorio":
			_show("canto_purgatorio", FinaleFigures.stone(color, 0.45, 0.0, 0.3))
		"paradiso":
			var lapis := ShaderMaterial.new()
			lapis.shader = LAPIS
			_show("canto_paradiso", lapis)
			var gold := FinaleFigures.stone(color, 0.35, 0.5, 0.0)
			gold.set_shader_parameter(&"shine", 1.2)
			_show("canto_paradiso_frame", gold)


func _show(model: String, material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"seen", Vector2(key_a, key_b))
	var scene := (load(MODEL % model) as PackedScene).instantiate()
	for piece: Node in scene.find_children("part_*", "MeshInstance3D", true, false):
		var copy := MeshInstance3D.new()
		copy.mesh = (piece as MeshInstance3D).mesh
		copy.material_override = material
		add_child(copy)
	scene.free()


## The first line of each page. One line that would be left alone at the end stays with those before it.
static func pages_of(of: String, number: int, count: int) -> Array[int]:
	var starts: Array[int] = [0]
	var many := FinalePoem.lines(of, number).size()
	while starts[-1] + count + 1 < many:
		starts.append(starts[-1] + count)
	return starts


func pages() -> Array[int]:
	return pages_of(part, canto, lines)


## Lets the lines of another page come onto the stone.
func turn_to(wanted: int) -> void:
	wanted = clampi(wanted, 0, pages().size() - 1)
	if wanted == page:
		return
	page = wanted
	if _cut_in == null:
		return
	if _turning != null:
		_turning.kill()
	_turning = create_tween()
	_turning.tween_method(_fade, float(_cut_in.get_shader_parameter(&"shown")), 0.0, FADES)
	_turning.tween_callback(_change)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right") or event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		turn_to(page + 1)
	elif event.is_action_pressed(&"left"):
		turn_to(page - 1)


func _change() -> void:
	var asked := page
	var picture := await _draw_words(_lay_out())
	if picture == null or asked != page: # Turned on already, which starts its own change.
		return
	_cut_in.set_shader_parameter(&"words", picture)
	_turning = create_tween()
	_turning.tween_method(_fade, 0.0, 1.0, FADES)


func _fade(shown: float) -> void:
	_cut_in.set_shader_parameter(&"shown", shown)


func _lay_out() -> FinaleCantoWords:
	var starts := pages()
	var made := FinaleCantoWords.new()
	var count := lines if page < starts.size() - 1 else FinalePoem.lines(part, canto).size() - starts[page]
	made.lay_out(part, canto, count, _size, float(FORMS[part].head), starts[page])
	return made


## Draws the words once and gives a picture of them, or null if the stone is gone by then.
func _draw_words(from: FinaleCantoWords) -> ImageTexture:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(_size * DOTS)
	viewport.disable_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	viewport.add_child(from)
	add_child(viewport)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(viewport):
		return null
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	image.convert(Image.FORMAT_R8)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


## Lays the words on the stone.
func _cut(under: Node3D, at: Vector3, size: Vector2, color: Color) -> void:
	if DisplayServer.get_name() == "headless":
		words.queue_free()
		return
	var picture := await _draw_words(words)
	if picture == null:
		return
	var material := ShaderMaterial.new()
	material.shader = LETTERS
	material.set_shader_parameter(&"words", picture)
	material.set_shader_parameter(&"size", size)
	material.set_shader_parameter(&"faint", faint)
	material.set_shader_parameter(&"color", color)
	material.set_shader_parameter(&"seen", Vector2(key_a, key_b))
	if part == "paradiso":
		material.set_shader_parameter(&"raised", 1.0)
		material.set_shader_parameter(&"metal", 0.5)
		material.set_shader_parameter(&"roughness", 0.3)
		material.set_shader_parameter(&"shine", 0.8)
	var quad := QuadMesh.new()
	quad.size = size
	var letters := MeshInstance3D.new()
	letters.name = "Letters"
	letters.mesh = quad
	letters.material_override = material
	letters.position = at
	letters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	under.add_child(letters)
	_cut_in = material
	if page > 0: # Turned on before the first lines were drawn.
		_change()
