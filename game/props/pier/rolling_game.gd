class_name PierRollingGame
extends TableGame
## What the midway games in the rolling area share: pictures from one painted
## sheet, cards, a best score that is kept, and a voice on an old tape.

const SHEET := 2048.0
## Where each picture is on art/textures/pier_rolling/art.jpg, in dots.
const ART: Dictionary[String, Rect2] = {
	"regatta": Rect2(2, 2, 2044, 736),
	"gulls": Rect2(0, 750, 1024, 474),
	"billy": Rect2(1034, 750, 640, 407),
	"dredger": Rect2(0, 1234, 860, 240),
	"tide": Rect2(0, 1484, 860, 233),
	"moonlight": Rect2(870, 1234, 800, 420),
	"seabed": Rect2(870, 1664, 420, 368),
}
## The words on cells.png, in order.
const CELLS: Array[String] = ["", "0", "5", "8", "10", "12", "15", "20", "25", "30", "35", "40", "50", "60", "100", "YOURS"]

static var _art: StandardMaterial3D
static var _cards: ShaderMaterial

var best := 0
var voice: Voice


func capture() -> Dictionary:
	return {"best": best}


func restore(state: Dictionary) -> void:
	best = int(state.get("best", 0))


## True for the press that hits, drops or starts: a click, Space or E.
static func is_press(event: InputEvent) -> bool:
	var click := event as InputEventMouseButton
	if click != null:
		return click.pressed and click.button_index == MOUSE_BUTTON_LEFT
	return event.is_action_pressed(&"fire")


## Mouse movement in dots, whatever the window's size.
static func dots(event: InputEvent) -> Vector2:
	var motion := event as InputEventMouseMotion
	if motion == null:
		return Vector2.ZERO
	return (motion.screen_relative if motion.screen_relative != Vector2.ZERO else motion.relative) * Settings.mouse_sensitivity


## Pays for a round and keeps the best. Returns how it went, for the hint.
func pay_out(id: String, score: int, tickets: int) -> String:
	var record := score > best
	best = maxi(best, score)
	Pier.pay(self, id, tickets)
	return "%d, a new best" % score if record and score > 0 else "%d, best %d" % [score, best]


## A tin horn that Leo Pruitt's old tapes play through.
func add_voice(at: Vector3) -> void:
	voice = Voice.add_to(self, at, -5.0)
	voice.earshot = 6.0


func say(line: String) -> void:
	if voice != null:
		voice.speak("pier_rolling/" + line)


func picture(id: String, size: Vector2, at: Vector3, parent: Node3D = self) -> MeshInstance3D:
	if _art == null:
		_art = StandardMaterial3D.new()
		_art.albedo_texture = load("res://art/textures/pier_rolling/art.jpg")
		_art.roughness = 0.75
		_art.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var spot := Rect2(ART[id].position / SHEET, ART[id].size / SHEET)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_art)
	tool.set_normal(Vector3.BACK)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_uv(spot.position + spot.size * corner)
		tool.add_vertex(Vector3((corner.x - 0.5) * size.x, (0.5 - corner.y) * size.y, 0))
	return part(tool.commit(), at, parent)


## Cards from the sheet, all blank and out of sight until `set_card`.
func cards(count: int, size: Vector2, parent: Node3D = self) -> MultiMeshInstance3D:
	if _cards == null:
		_cards = ShaderMaterial.new()
		_cards.shader = preload("res://game/props/pier/rolling_cells.gdshader")
		_cards.set_shader_parameter(&"sheet", load("res://art/textures/pier_rolling/cells.png"))
	var face := QuadMesh.new()
	face.size = size
	face.material = _cards
	var made := PierRollingMold.crowd(face, count, false, true)
	made.visibility_range_end = 12.0
	parent.add_child(made)
	for i: int in count:
		made.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3.ZERO))
	return made


static func set_card(of: MultiMeshInstance3D, i: int, words: String, at: Transform3D) -> void:
	of.multimesh.set_instance_custom_data(i, Color(maxi(CELLS.find(words), 0), 0, 0))
	of.multimesh.set_instance_transform(i, at)
