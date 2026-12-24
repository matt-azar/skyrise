class_name MutoscopeStation
extends ActivityStation
## Looking into the hood while turning the crank. Every card falls forward off a
## wheel and shows the next one. The lamp only burns while the wheel turns.
##
## The origin is the eyepiece, facing whoever looks in.

signal cranked(angle: float)

const CARDS := 192
const SHEET := Vector2i(16, 12)
const CARDS_A_TURN := 13.0
const SIZE := Vector2(0.2, 0.15)
const DEEP := 0.24

var reel := "supper"
var crank := MutoscopeCrank.new()

var _shown := -1
var _lamp := 0.0
var _faces: Array[ShaderMaterial] = []
var _falling: Node3D
var _stack: ShaderMaterial


func _init() -> void:
	super()
	prompt = "Look inside"
	field_of_view = 52.0
	hint = "[W] [S] or circle the mouse to turn the handle"


func _ready() -> void:
	view = Marker3D.new()
	view.position = Vector3(0, 0, 0.0)
	add_child(view)
	Blocks.add_shape(self, "Shape", Vector3(0.34, 0.26, 0.12), Vector3(0, 0, 0.03))
	var sheet := load("res://art/theater/flipbooks/%s.jpg" % reel) as Texture2D
	var shader := load("res://game/theater/mutoscope_card.gdshader") as Shader
	for i: int in 3:
		var paint := ShaderMaterial.new()
		paint.shader = shader
		paint.set_shader_parameter(&"sheet", sheet)
		paint.set_shader_parameter(&"grid", Vector2(SHEET))
		_faces.append(paint)
	var foot := Vector3(0, -SIZE.y / 2.0, -DEEP)
	_card(_faces[0], self, foot)
	_falling = Node3D.new()
	_falling.position = foot + Vector3(0, 0, 0.0015)
	add_child(_falling)
	_card(_faces[1], _falling, Vector3.ZERO)
	# The edges of the cards still to come, curving away over the top.
	_stack = _faces[2]
	_stack.set_shader_parameter(&"edges", 1.0)
	for side: float in [-1.0, 1.0]:
		var strip := QuadMesh.new()
		strip.size = Vector2(SIZE.x, 0.05)
		strip.material = _stack
		var edge := Blocks.add_mesh(self, "Edges", strip, foot + Vector3(0, SIZE.y / 2.0 + side * (SIZE.y / 2.0 + 0.02), 0.012))
		edge.rotation.x = side * deg_to_rad(38)
	# The inside of the hood.
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	black.albedo_color = Color(0.004, 0.003, 0.002)
	var back := Blocks.add_mesh(self, "Back", Blocks.box_mesh(Vector3(0.252, 0.236, 0.002), "metal_dark"), Vector3(0, 0, -DEEP - 0.012))
	back.material_override = black
	for side: float in [-1.0, 1.0]:
		var wall := Blocks.add_mesh(self, "Wall", Blocks.box_mesh(Vector3(0.004, 0.24, DEEP + 0.02), "metal_dark"), Vector3(side * 0.125, 0, -DEEP / 2.0 - 0.012))
		wall.material_override = black
		var lid := Blocks.add_mesh(self, "Lid", Blocks.box_mesh(Vector3(0.25, 0.004, DEEP + 0.02), "metal_dark"), Vector3(0, side * 0.115, -DEEP / 2.0 - 0.012))
		lid.material_override = black
	_show()
	set_process(false)


func _card(paint: Material, parent: Node3D, foot: Vector3) -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	quad.center_offset = Vector3(0, SIZE.y / 2.0, 0)
	quad.material = paint
	Blocks.add_mesh(parent, "Card", quad, foot)


func _begin() -> void:
	set_process(true)


func _finish() -> void:
	crank.let_go()


func _station_input(event: InputEvent) -> void:
	crank.feel(event)


func _process(delta: float) -> void:
	if player != null:
		crank.turn(delta)
		cranked.emit(crank.angle)
	var wanted := clampf(absf(crank.speed) / 2.0, 0.0, 1.0) if player != null else 0.0
	_lamp = lerpf(_lamp, wanted, 1.0 - exp(-7.0 * delta))
	_show()
	if player == null and _lamp < 0.004:
		_lamp = 0.0
		_show()
		set_process(false)


## How far through the wheel, in cards.
func place() -> float:
	return fposmod(crank.angle / TAU * CARDS_A_TURN, CARDS)


func go_to(card: float) -> void:
	crank.angle = card / CARDS_A_TURN * TAU
	cranked.emit(crank.angle)
	_show()


func _show() -> void:
	var at := place()
	var card := int(at)
	var part := at - card
	if card != _shown:
		if _shown >= 0 and is_processing():
			Sounds.play(self, "page", Vector3(0, 0, -DEEP), -23.0, randf_range(2.2, 2.7))
			if card % 6 == 0:
				Sounds.play(self, "foley_ratchet", Vector3(0.2, -0.3, -0.1), -34.0, 1.8)
		_shown = card
		_faces[0].set_shader_parameter(&"card", (card + 1) % CARDS)
		_faces[1].set_shader_parameter(&"card", card)
	# Held back by a brass stop, then let go all at once.
	_falling.rotation.x = smoothstep(0.55, 1.0, part) * deg_to_rad(96)
	var flicker := _lamp * (0.94 + 0.06 * sin(at * 9.0))
	for face: ShaderMaterial in _faces:
		face.set_shader_parameter(&"lamp", flicker)
	_stack.set_shader_parameter(&"shift", part)
