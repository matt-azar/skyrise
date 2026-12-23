class_name PosterCase
extends Prop
## A lit case with one poster in it. Reading it says what the film is about.

## A film from data/theater/posters.json.
@export var film := "last_audience"

const PAPER := Vector2(0.8, 1.2)
const MIDDLE := 1.62

var _paper: StandardMaterial3D
var _next := 0


func _ready() -> void:
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = Color(0.03, 0.03, 0.03)
	_paper.roughness = 0.5
	_paper.emission_enabled = true
	_paper.emission = Color.BLACK
	_paper.emission_energy_multiplier = 0.85
	var quad := QuadMesh.new()
	quad.size = PAPER
	quad.material = _paper
	part(quad, Vector3(0, MIDDLE, 0.068))
	handle("Read the poster", Vector3(PAPER.x, PAPER.y, 0.06), Vector3(0, MIDDLE, 0.08), _read)
	PosterArt.picture(film, self, _show)


func _show(picture: Texture2D) -> void:
	_paper.emission = Color.BLACK
	_paper.emission_texture = picture
	_paper.emission_operator = BaseMaterial3D.EMISSION_OP_ADD


func _read(_player: Player) -> void:
	var lines: Array = PosterArt.about(film).get("lines", [])
	if lines.is_empty():
		return
	Captions.say(self, lines[_next % lines.size()])
	_next += 1
	fact("poster_" + film)
