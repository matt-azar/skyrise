class_name WhiteRoomBathOddity
extends WhiteRoomBathFitting
## Things that were copied a little too literally. Each use says the next line
## about it, and the last one stays.

## prompt, sound, size and middle of the place to use, and the lines.
const SORTS: Dictionary[String, Array] = {
	"door_south": ["Open the door", "white_room_bath_knock", Vector3(0.96, 2.1, 0.1), Vector3(0, 1.05, 0.02), ["This one is only here to match the other one.", "It is painted very well."]],
	"door_north": ["Open the door", "white_room_bath_knock", Vector3(0.96, 2.1, 0.1), Vector3(0, 1.05, 0.02), ["The handle turns. Nothing else was asked of it.", "There is wall behind it. It sounds proud."]],
	"towel_rail": ["Take the towel", "white_room_sheets", Vector3(0.8, 0.7, 0.16), Vector3(0, 0.95, 0.08), ["It will not come off. The towel and the rail were woven in one piece.", "It still will not come off. It dries your hands where it is."]],
	"towels": ["Use a towel", "white_room_sheets", Vector3(0.4, 0.26, 0.34), Vector3(0, 0.72, 0), ["Warm, as if from a line in the sun.", "It folds itself back almost correctly.", "Warm again."]],
	"slippers": ["Try a slipper", "white_room_bath_robe", Vector3(2.4, 0.3, 0.32), Vector3(0, 0.15, 0.22), ["Left.", "Also left.", "Twelve slippers, all left. Somebody saw one very clearly."]],
	"suitcase": ["Open the suitcase", "white_room_bath_knock", Vector3(0.62, 0.42, 0.24), Vector3(0, 0.21, 0), ["The latches do not move. It is solid all the way through.", "It was only ever seen closed."]],
	"knits": ["Feel the sweaters", "white_room_sheets", Vector3(1.3, 0.36, 0.3), Vector3(0, 0.16, 0), ["One sweater in every size, folded by someone with a ruler.", "The smallest was knitted last."]],
	"tissue": ["Look under the tissue", "white_room_sheets", Vector3(0.44, 0.16, 0.3), Vector3(0, 0.07, 0), ["New shirts, folded around nothing.", "The collar size is written as a drawing."]],
	"scarf": ["Feel the scarf", "white_room_bath_robe", Vector3(0.44, 0.14, 0.3), Vector3(0, 0.06, 0), ["White silk. For dinner, if there is a dinner."]],
	"shawl": ["Feel the shawl", "white_room_bath_robe", Vector3(0.44, 0.18, 0.3), Vector3(0, 0.08, 0), ["Wool, for someone who sits by a window. There is no window.", "It has been mended by someone who had only seen mending."]],
}

@export var sort := "towels"

var uses := 0

var _soft: Node3D
var _busy := false


func _ready() -> void:
	var about := SORTS[sort]
	middle = about[3]
	match sort:
		"door_south", "door_north":
			_soft = pivot(Vector3(0.36, 1.02, 0.05))
			rounded(Vector3(0.13, 0.02, 0.022), 0.008, Vector3(-0.045, 0, 0.012), GOLD, _soft)
		"towel_rail":
			_soft = pivot(Vector3(0, 1.28, 0.09))
			var fall := PenthouseRoom.pleated(0.56, 0.62, 4, 0.006, PenthouseRoom.cloth(LINEN))
			part(fall, Vector3(-0.28, 0.012, 0.016), _soft)
			part(fall, Vector3(-0.28, 0.012, -0.016), _soft).scale.y = 0.8
			# The threads go on into the bar.
			part(Shapes.tube(PackedVector3Array([Vector3(-0.3, 0, 0), Vector3(0.3, 0, 0)]), 0.022, Blocks.material(LINEN), 14), Vector3.ZERO, _soft)
			for i: int in 14:
				var away := 0.3 + i * 0.006
				for side: float in [-1.0, 1.0]:
					part(Shapes.tube(PackedVector3Array([Vector3(side * away, 0, 0), Vector3(side * (away + 0.004), 0, 0)]), 0.0215 - i * 0.0006, Blocks.material(LINEN if i % 3 != 2 else GOLD), 10), Vector3.ZERO, _soft)
			merge_parts(_soft)
		"towels":
			_soft = pivot(Vector3(0, 0.62, 0))
			for i: int in 3:
				rounded(Vector3(0.36 - i * 0.012, 0.055, 0.28), 0.026, Vector3(0, 0.03 + i * 0.057, 0), LINEN, _soft).rotation.y = sin(i * 4.0) * 0.05
				rounded(Vector3(0.362 - i * 0.012, 0.02, 0.03), 0.008, Vector3(0, 0.03 + i * 0.057, 0.128), "#9fb0b8 r0.9", _soft)
			merge_parts(_soft)
	handle(about[0], about[2], about[3], _use)
	live()


func _use(_player: Player) -> void:
	if _busy:
		return
	var about := SORTS[sort]
	var lines: Array = about[4]
	sound(about[1], about[3], -6.0)
	Captions.say(self, String(lines[mini(uses, lines.size() - 1)]))
	uses += 1
	if _soft == null:
		return
	_busy = true
	var tug := create_tween().set_trans(Tween.TRANS_SINE)
	match sort:
		"door_south", "door_north":
			tug.tween_property(_soft, "rotation:z", 0.45 if sort == "door_north" else 0.0, 0.2)
			tug.tween_property(_soft, "rotation:z", 0.0, 0.3)
		"towel_rail":
			for angle: float in [-0.16, 0.06, -0.1, 0.0]:
				tug.tween_property(_soft, "rotation:x", angle, 0.22)
		_:
			tug.tween_property(_soft, "scale", Vector3(1.05, 0.8, 1.05), 0.2)
			tug.tween_property(_soft, "scale", Vector3.ONE, 0.4)
	tug.tween_callback(func() -> void: _busy = false)
