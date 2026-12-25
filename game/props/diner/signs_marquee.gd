class_name DinerSignsMarquee
extends Prop
## The lit board on the sign tower with tonight's films in black letters. When a
## different film goes up on the screen, somebody has changed the letters by the time
## you look again. The origin is the middle of its lower edge, on the wall.

const SIZE := Vector2(4.3, 1.16)
const ROWS := 3

@export var lines: Array = ["TONIGHT AT DUSK", "TWO BIG FEATURES", "KIDS IN PAJAMAS FREE"]
@export var circuit := "tower"

var _letters: MeshInstance3D
var _paper: StandardMaterial3D
var _next := ""
var _waiting := false


func _ready() -> void:
	add_to_group(DinerSignsNeon.GROUP)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(SIZE.x + 0.24, SIZE.y + 0.24, 0.24), 0.05, Vector3(0, SIZE.y / 2.0 + 0.12, 0.12), "#c4202b r0.3")
	for side: float in [0.0, 1.0]:
		made.rounded(Vector3(SIZE.x + 0.3, 0.05, 0.3), 0.02, Vector3(0, side * (SIZE.y + 0.24), 0.15), "#c3c8cb r0.28 m0.9")
	for row: int in ROWS + 1:
		made.box(Vector3(SIZE.x, 0.014, 0.012), Vector3(0, 0.12 + SIZE.y * row / ROWS, 0.25), "#8e9296 r0.35 m0.7")
	part(made.build(), Vector3.ZERO)
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = Color("d9cfb8")
	_paper.roughness = 0.5
	_paper.emission_enabled = true
	_paper.emission = Color("ffe9bd")
	_paper.emission_energy_multiplier = 0.95
	var face := QuadMesh.new()
	face.size = SIZE
	face.material = _paper
	part(face, Vector3(0, SIZE.y / 2.0 + 0.12, 0.244))
	_letters = part(null, Vector3.ZERO)
	_set_letters()
	FloorManager.when_complete(func() -> void:
		var diner := Diner.of(self)
		if diner != null:
			diner.news.connect(_on_news))


## Called for a whole circuit by the box behind the tower.
func switch(which: String, now: bool, _at_once := false) -> void:
	if which == circuit:
		_paper.emission_energy_multiplier = 0.95 if now else 0.0


func _set_letters() -> void:
	var made := BowlingAssembly.new()
	for row: int in mini(lines.size(), ROWS):
		var text := String(lines[row]).to_upper()
		var high := SIZE.y / ROWS
		var wide := Lettering.font("bold").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x / 64.0
		made.text(text, minf(high * 1.12, (SIZE.x - 0.2) / wide), Vector3(0, 0.12 + SIZE.y - high * (row + 0.5), 0.25), "#a8141f r0.5" if row == 0 else "#15161a r0.5", "bold")
	_letters.mesh = made.build()


func _on_news(what: StringName, about: Dictionary) -> void:
	if what != &"show" or not about.get("playing", false) or String(about.get("title", "")).is_empty():
		return
	_next = String(about.title)
	if not _waiting:
		_waiting = true
		Diner.when_unseen(self, Vector3(0, SIZE.y / 2.0, 0.3), func() -> void:
			_waiting = false
			lines = ["Now showing", _next, String(lines[2])]
			_set_letters())
