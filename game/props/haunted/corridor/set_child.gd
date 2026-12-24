extends HauntedProp
## A child's room. Nobody has said whose.

const NOTES: Array[float] = [1.0, 1.122, 1.26, 1.335, 1.498, 1.682]
const PAINTS: Array[String] = ["#b8433a r0.4", "#d87a2a r0.4", "#d8a83a r0.4", "#4a8a5a r0.4", "#3f6aa0 r0.4", "#7a4a8a r0.4"]
const TUNE: Array[int] = [2, 1, 0, 1, 2, 2, 2]

var _light: OmniLight3D
var _stars: Array[Label3D] = []
var _switch: Interactable
var _bars: Array[MeshInstance3D] = []
var _played: Array[int] = []
var _line: Label3D


func _ready() -> void:
	var paper := QuadMesh.new()
	for wall: Array in [[Vector3(0, 1.31, -4.13), 4.36, 0.0], [Vector3(-2.195, 1.31, -2.14), 3.96, PI / 2.0], [Vector3(2.195, 1.31, -2.14), 3.96, -PI / 2.0]]:
		paper = QuadMesh.new()
		paper.size = Vector2(wall[1], 2.24)
		var paint := StandardMaterial3D.new()
		paint.albedo_texture = load("res://art/textures/haunted_corridor/stars.jpg") as Texture2D
		paint.uv1_scale = Vector3(paper.size.x / 0.9, paper.size.y / 0.9, 1)
		paint.roughness = 0.9
		paper.material = paint
		part(paper, wall[0]).rotation.y = wall[2]
	var drawing := QuadMesh.new()
	drawing.size = Vector2(0.32, 0.4)
	var crayon := StandardMaterial3D.new()
	crayon.albedo_texture = load("res://art/textures/haunted_corridor/crayon.jpg") as Texture2D
	drawing.material = crayon
	part(drawing, Vector3(1.0, 1.35, -4.125)).rotation.z = 0.04
	handle("Look at the drawing", Vector3(0.34, 0.42, 0.05), Vector3(1.0, 1.35, -4.1), func(_player: Player) -> void: Captions.say(self, "There is a house in the middle of the tower. Somebody is waving from it."))
	# A moon to sleep by.
	_light = lamp(Vector3(-0.6, 1.5, -3.6), Color("#ffd9a0"), 1.0, 5.5)
	lathe([Vector2(0, -0.13), Vector2(0.08, -0.1), Vector2(0.13, 0), Vector2(0.08, 0.1), Vector2(0, 0.13)], Vector3(-0.6, 1.5, -4.08), "#ffe6b0 g1.6")
	for i: int in 26:
		var star := words("*", 0.12, Vector3(sin(i * 2.4) * 1.9, 2.488, -2.2 + cos(i * 1.7) * 1.7), Color("#c8ffb8"), "serif_bold")
		star.rotation.x = PI / 2.0
		star.visible = false
		_stars.append(star)
	_switch = handle("Turn off the moon", Vector3(0.3, 0.3, 0.1), Vector3(-0.6, 1.5, -4.05), func(_player: Player) -> void: _moon(not _light.visible))
	for i: int in NOTES.size():
		var bar := rounded(Vector3(0.05, 0.012, 0.3 - i * 0.022), 0.004, Vector3(1.29 + i * 0.062, 0.51, -1.2), PAINTS[i])
		_bars.append(bar)
		handle("Play", Vector3(0.06, 0.06, 0.32), bar.position + Vector3(0, 0.02, 0), func(_player: Player) -> void: play(i))
	for z: float in [-1.28, -1.12]:
		box(Vector3(0.4, 0.02, 0.02), Vector3(1.445, 0.492, z), "wood")
	for mark: Array in [[0.98, "3"], [1.12, "5"], [1.26, "7"], [1.35, "9"]]:
		words("- %s" % mark[1], 0.05, Vector3(-1.08, mark[0], -0.225), Color("#3f5aa0"), "hand").rotation.y = PI
	_line = words("", 0.055, Vector3(-1.05, 1.75, -0.225), Color("#a03028"), "hand")
	_line.rotation.y = PI
	handle("Stand against the wall", Vector3(0.2, 1.9, 0.08), Vector3(-1.1, 1.0, -0.24), func(_player: Player) -> void:
		sound("hotel_scribble", Vector3(-1.1, 1.7, -0.3), -10.0)
		_line.text = "- today"
		Captions.say(self, "There is a mark at exactly your height already. It says today."))
	Blocks.light_from_probes(self)


func play(i: int) -> void:
	sound("greenhouse_plink", _bars[i].position, -4.0, NOTES[i])
	var tween := create_tween()
	tween.tween_property(_bars[i], "position:y", 0.504, 0.04)
	tween.tween_property(_bars[i], "position:y", 0.51, 0.08)
	_played.append(i)
	if _played.size() >= 3 and _played.slice(-3) == ([2, 1, 0] as Array[int]):
		_played.clear()
		_answer()


## Somebody under the bed knows the rest.
func _answer() -> void:
	await get_tree().create_timer(1.1, false).timeout
	for note: int in TUNE.slice(3):
		if not is_visible_in_tree():
			return
		sound("greenhouse_plink", Vector3(-1.7, 0.1, -3.0), -9.0, NOTES[note] / 2.0)
		await get_tree().create_timer(0.36, false).timeout


func _moon(on: bool) -> void:
	_light.visible = on
	_switch.prompt = "Turn off the moon" if on else "Turn on the moon"
	sound("switch", _switch.position, -10.0)
	for star: Label3D in _stars:
		star.visible = not on
