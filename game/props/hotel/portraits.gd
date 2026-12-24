class_name HotelPortraits
extends HotelStory
## Six cut-paper portraits of the family that owned the hotel.

const NAMES: Array[String] = ["Mr. Evenholm", "Mrs. Evenholm", "Miss Evenholm", "Master Evenholm", "The elder Mrs. Evenholm", "Duke"]
const SPOTS: Array[Vector2] = [Vector2(-0.5, 0.27), Vector2(0, 0.31), Vector2(0.5, 0.27), Vector2(-0.5, -0.27), Vector2(0, -0.23), Vector2(0.5, -0.27)]


func _ready() -> void:
	for i: int in SPOTS.size():
		var at := Vector3(SPOTS[i].x, SPOTS[i].y, 0.03)
		var paper := picture("silhouettes.png", Vector2i(4, 2), Vector2i(i % 4, i / 4), 0.0)
		paper.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		paper.texture_repeat = false
		paper.cull_mode = BaseMaterial3D.CULL_DISABLED
		var face := sheet(Vector2(0.312, 0.402), paper, at)
		face.scale.x = 1.0 if i % 2 == 0 else -1.0 # They face each other in pairs.
		handle("Look at " + NAMES[i], Vector3(0.36, 0.46, 0.05), at, func(_by: Player) -> void: Captions.say(self, NAMES[i] + "."))
	begin_story()
