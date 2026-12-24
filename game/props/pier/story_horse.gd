extends Prop
## A carousel horse that Wendell never finished painting. With a wet brush, the
## player can. Colors are kept, and every part can be painted again.

const HEIGHT := 1.12
const BARE := "9c7a52"
## Part: where to point, how big, and the color it has at first.
const PARTS: Dictionary[String, Array] = {
	"coat": [Vector3(-0.42, 0.1, 0), Vector3(0.36, 0.42, 0.52), BARE],
	"mane": [Vector3(0.42, 0.45, 0), Vector3(0.34, 0.5, 0.44), "3f7f78"],
	"tail": [Vector3(-0.74, 0.0, 0), Vector3(0.3, 0.52, 0.44), BARE],
	"blanket": [Vector3(0.0, -0.07, 0), Vector3(0.44, 0.2, 0.5), BARE],
	"saddle": [Vector3(-0.03, 0.2, 0), Vector3(0.4, 0.18, 0.4), BARE],
	"straps": [Vector3(0.68, 0.4, 0), Vector3(0.2, 0.44, 0.46), "b5524a"],
	"hooves": [Vector3(-0.05, -0.42, 0), Vector3(1.4, 0.36, 0.6), BARE],
}
const CALLED: Dictionary[String, String] = {"coat": "the coat", "mane": "the mane", "tail": "the tail", "blanket": "the blanket", "saddle": "the saddle", "straps": "the bridle", "hooves": "the hooves"}

var colors: Dictionary = {}

var _paints: Dictionary[String, StandardMaterial3D] = {}
var _busy := false


func _ready() -> void:
	remember()
	var horse := pivot(Vector3(0, HEIGHT, 0))
	for id: String in PARTS:
		var paint := PierStoryModels.paint(Color(String(PARTS[id][2])), 0.55)
		_paints[id] = paint
		part(PierStoryModels.mesh("horse_" + id), Vector3.ZERO, horse).material_override = paint
		handle("Paint " + CALLED[id], PARTS[id][1], PARTS[id][0], _use.bind(id), horse).name = id.capitalize()
	part(PierStoryModels.mesh("horse_eyes"), Vector3.ZERO, horse).material_override = PierStoryModels.paint(Color.WHITE, 0.15)
	PierStoryModels.fade(self, 14.0)


func capture() -> Variant:
	return colors


func restore(state: Variant) -> void:
	colors = (state as Dictionary).duplicate()
	for id: String in colors:
		_paints[id].albedo_color = Color(String(colors[id]))


## True once no bare wood shows.
func is_done() -> bool:
	for id: String in PARTS:
		if String(PARTS[id][2]) == BARE and not colors.has(id):
			return false
	return true


func _use(player: Player, id: String) -> void:
	if _busy:
		return
	var brush := Hands.carried(self)
	if brush == null or brush.id != &"pier_brush":
		Captions.say(self, "It needs a brush. There are pots on the bench.")
		return
	_busy = true
	var was_done := is_done()
	var color := String(brush.data["color"])
	colors[id] = color
	var home := brush.transform
	var strokes := brush.create_tween()
	for i: int in 4:
		strokes.tween_property(brush, "position:x", home.origin.x + (0.05 if i % 2 == 0 else -0.05), 0.16).set_trans(Tween.TRANS_SINE)
	strokes.tween_property(brush, "transform", home, 0.12)
	sound("pier_story_brush", (PARTS[id][0] as Vector3) + Vector3(0, HEIGHT, 0), -8.0, randf_range(0.93, 1.07))
	var spread := create_tween()
	spread.tween_property(_paints[id], "albedo_color", Color(color), 0.8)
	spread.parallel().tween_property(_paints[id], "roughness", 0.22, 0.3)
	spread.tween_property(_paints[id], "roughness", 0.5, 4.0)
	spread.parallel().tween_callback(func() -> void: _busy = false)
	if is_done() and not was_done:
		var pier := Pier.of(self)
		if pier != null:
			pier.memory["painted"] = true
		fact("pier_horse_painted")
		sound("pier_story_far_0", Vector3(0, HEIGHT, 0), -14.0)
		if is_instance_valid(player):
			Captions.say(self, "It looks ready to go round.")
