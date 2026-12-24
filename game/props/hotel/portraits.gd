class_name HotelPortraits
extends HotelStory
## Six cut-paper portraits of the family that owned the hotel. They act out one
## evening, but only while nobody is looking at the wall.

enum { MAN, WOMAN, GIRL, BOY, GRAN, DOG, CHAIR, NOBODY }

const NAMES: Array[String] = ["Mr. Evenholm", "Mrs. Evenholm", "Miss Evenholm", "Master Evenholm", "The elder Mrs. Evenholm", "Duke"]
## Who is in each frame, and which way they face: 1 is right, -1 is left.
const SCENES: Array[Array] = [
	[[MAN, 1], [WOMAN, -1], [GIRL, 1], [BOY, -1], [GRAN, 1], [DOG, -1]], # A proper family.
	[[MAN, 1], [WOMAN, 1], [GIRL, -1], [BOY, -1], [GRAN, -1], [DOG, -1]], # They all look at the girl.
	[[MAN, 1], [WOMAN, 1], [CHAIR, 1], [BOY, 1], [GRAN, -1], [DOG, 1]], # She has gone.
	[[MAN, -1], [CHAIR, 1], [CHAIR, 1], [BOY, 1], [GRAN, 1], [NOBODY, 1]], # They go to look.
	[[CHAIR, 1], [CHAIR, 1], [CHAIR, 1], [CHAIR, 1], [GRAN, 1], [CHAIR, 1]], # One stays, in case.
	[[CHAIR, 1], [CHAIR, 1], [GIRL, 1], [CHAIR, 1], [NOBODY, 1], [CHAIR, 1]], # She was here all along.
	[[NOBODY, 1], [NOBODY, 1], [GIRL, -1], [DOG, 1], [NOBODY, 1], [NOBODY, 1]], # And the dog.
]
const SPOTS: Array[Vector2] = [Vector2(-0.5, 0.27), Vector2(0, 0.31), Vector2(0.5, 0.27), Vector2(-0.5, -0.27), Vector2(0, -0.23), Vector2(0.5, -0.27)]

var scene := 0

var _faces: Array[MeshInstance3D] = []
var _seen := false


func _ready() -> void:
	for i: int in SPOTS.size():
		var at := Vector3(SPOTS[i].x, SPOTS[i].y, 0.03)
		var face := sheet(Vector2(0.312, 0.402), null, at)
		_faces.append(face)
		handle("Look at " + NAMES[i], Vector3(0.36, 0.46, 0.05), at + Vector3(0, 0, 0.0), func(_by: Player) -> void: _say(i))
	begin_story()
	_show_scene()


func _show_kept() -> void:
	scene = count("scene") % SCENES.size()
	_show_scene()


func _show_scene() -> void:
	for i: int in _faces.size():
		var who: int = SCENES[scene][i][0]
		var paper := picture("silhouettes.png", Vector2i(4, 2), Vector2i(who % 4, who / 4), 0.0)
		paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paper.texture_repeat = false
		(_faces[i].mesh as QuadMesh).material = paper
		_faces[i].scale.x = float(SCENES[scene][i][1])
		paper.cull_mode = BaseMaterial3D.CULL_DISABLED


func _look() -> void:
	super()
	if not inside:
		return
	var now := false
	for spot: Vector2 in SPOTS:
		now = now or watched(Vector3(spot.x, spot.y, 0.06))
	if _seen and not now:
		_next_scene()
	if now and player().global_position.distance_to(global_position) < 6.0:
		_seen = true


func _next_scene() -> void:
	_seen = false
	scene = (scene + 1) % SCENES.size()
	kept["scene"] = scene
	_show_scene()


func _say(i: int) -> void:
	var who: int = SCENES[scene][i][0]
	if who == i:
		Captions.say(self, NAMES[i] + ".")
	elif who == CHAIR:
		Captions.say(self, NAMES[i] + " has stepped out.")
	elif who == NOBODY:
		Captions.say(self, "Only the paper.")
	else:
		Captions.say(self, "The plate says %s." % NAMES[i])
