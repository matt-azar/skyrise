class_name KinemaSpinner
extends RefCounted
## Something heavy turning on a good bearing, with slots or pictures around it.
##
## Pictures seen through passing slots seem to stand still and move at once. A
## screen that draws 60 times a second can't show that by itself, so `shown`
## steps from slot to slot, and `alive` says how well the eye joins the steps up.

const SLOWEST := 5.0 # Slots a second.
const JOINED := 9.0
const TOO_FAST := 27.0
const LOST := 42.0

var turns := 0.0
## Turns a second.
var speed := 0.0
var top := 6.0
var drag := 0.13
var rub := 0.045


func push(amount: float) -> void:
	speed = clampf(speed + amount, -top, top)


## A hand that keeps pushing, up to a speed.
func drive(wanted: float, strength: float, delta: float) -> void:
	if speed < wanted:
		speed = move_toward(speed, wanted, strength * delta)


func run(delta: float) -> void:
	speed = move_toward(speed * exp(-drag * delta), 0.0, rub * delta)
	turns = fposmod(turns + speed * delta, 1.0)


func rate(slots: int) -> float:
	return absf(speed) * slots


func alive(slots: int) -> float:
	var passing := rate(slots)
	return smoothstep(SLOWEST, JOINED, passing) * (1.0 - smoothstep(TOO_FAST, LOST, passing))


## The slots have run together into a gray veil.
func veil(slots: int) -> float:
	return smoothstep(SLOWEST, JOINED, rate(slots))


func shown(slots: int) -> float:
	return floorf(turns * slots) / slots


## How far it moves while one picture is on the screen.
func smear() -> float:
	return clampf(absf(speed) / 60.0, 0.0, 1.0)


## Hands everything to a shader that includes kinema_spin.gdshaderinc.
func tell(paint: ShaderMaterial, slots: int) -> void:
	paint.set_shader_parameter(&"turn", turns)
	paint.set_shader_parameter(&"shown", shown(slots))
	paint.set_shader_parameter(&"smear", smear())
	paint.set_shader_parameter(&"alive", alive(slots))
	paint.set_shader_parameter(&"veil", veil(slots))


## A loop that rises and falls with the wheel. One second of it is one turn.
func sing(speaker: AudioStreamPlayer3D, loudest: float) -> void:
	var fast := absf(speed)
	if fast < 0.02:
		speaker.stop()
		return
	if not speaker.playing:
		speaker.play()
	speaker.pitch_scale = clampf(fast, 0.35, 3.0)
	speaker.volume_db = loudest + linear_to_db(clampf(fast / 1.6, 0.02, 1.0))


static func paint(shader: String, sheet := "") -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = load("res://game/theater/%s.gdshader" % shader) as Shader
	if not sheet.is_empty():
		made.set_shader_parameter(&"sheet", picture(sheet))
	return made


static func picture(id: String) -> Texture2D:
	return load("res://art/kinema/" + id) as Texture2D


## An upright ring of wall, with UV going once round it and up it.
static func wall(radius: float, height: float, material: Material, segments := 72) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(material)
	for i: int in segments + 1:
		var angle := TAU * i / segments
		for up: float in [0.0, 1.0]:
			tool.set_normal(Vector3(sin(angle), 0, cos(angle)))
			tool.set_uv(Vector2(-float(i) / segments, 1.0 - up))
			tool.add_vertex(Vector3(sin(angle) * radius, up * height, cos(angle) * radius))
	for i: int in segments:
		for index: int in [0, 1, 2, 2, 1, 3]:
			tool.add_index(i * 2 + index)
	return tool.commit()


static func quad(size: Vector2, material: Material) -> QuadMesh:
	var made := QuadMesh.new()
	made.size = size
	made.material = material
	return made
