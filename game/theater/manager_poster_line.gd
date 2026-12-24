extends Prop
## Three pulls of one poster drying on a wire. A fan nearby stirs them.

const FILM := "midnight"
const WIRE := Vector3(0, 2.142, 0.2)
const SHEET := Vector2(0.56, 0.84)
const INKS: Array[Color] = [Color(0.95, 0.82, 0.42), Color(0.9, 0.42, 0.33), Color(0.95, 0.92, 0.86)]
const SAID: Array[String] = ["First pull. Yellow only.", "Second pull. The red came out darker than the ink in the can.", "The final proof. Somebody has penciled on it: lights on the wrong floor. Do not fix."]

var _sheets: Array[Node3D] = []
var _papers: Array[StandardMaterial3D] = []
var _time := 0.0
var _wind := 0.0


func _ready() -> void:
	var wire: Array[Vector3] = []
	for i: int in 13:
		var part_way := i / 12.0
		wire.append(Vector3(lerpf(-1.2, 1.2, part_way), WIRE.y - sin(part_way * PI) * 0.045, WIRE.z))
	tube(wire, 0.0022, "metal_dark")
	var pegs := pivot(Vector3.ZERO)
	for i: int in 3:
		var x := (i - 1) * 0.72
		var sheet := pivot(Vector3(x, WIRE.y - (0.047 if i == 1 else 0.034), WIRE.z))
		sheet.rotation.z = [0.012, 0.0, -0.014][i]
		var paper := StandardMaterial3D.new()
		paper.albedo_color = INKS[i]
		paper.roughness = 0.35 if i == 2 else 0.6
		paper.cull_mode = BaseMaterial3D.CULL_DISABLED
		_papers.append(paper)
		var quad := QuadMesh.new()
		quad.size = SHEET
		quad.material = paper
		part(quad, Vector3(0, -SHEET.y / 2.0, 0.004), sheet)
		handle("Look at the proof", Vector3(SHEET.x, SHEET.y, 0.04), Vector3(0, -SHEET.y / 2.0, 0), func(_by: Player) -> void: Captions.say(self, SAID[i]), sheet)
		_sheets.append(sheet)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.012, 0.06, 0.018), sheet.position + Vector3(side * 0.2, 0.004, 0.002), "wood", pegs)
	ManagerParts.merge(pegs)
	PosterArt.picture(FILM, self, func(picture: Texture2D) -> void:
		for paper: StandardMaterial3D in _papers:
			paper.albedo_texture = picture)
	Blocks.light_from_probes(self)


func _process(delta: float) -> void:
	var blowing := 0.12
	for fan: Node in get_tree().get_nodes_in_group(ManagerFan.GROUP):
		if (fan as Node3D).global_position.distance_to(global_position) < 6.0:
			blowing += (fan as ManagerFan).speed * 0.6
	_wind = lerpf(_wind, blowing, 1.0 - exp(-1.2 * delta))
	_time += delta * (0.8 + _wind)
	for i: int in 3:
		_sheets[i].rotation.x = -_wind * (0.05 + 0.05 * sin(_time * 1.9 + i * 1.3) + 0.02 * sin(_time * 4.7 + i))
