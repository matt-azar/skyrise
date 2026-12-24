class_name HauntedStudySpeaking
extends HauntedProp
## Three speaking tubes with whistles in them. Blow into one and somebody
## answers. The brass comes from data.

const NAMES: Array[String] = ["Upstairs", "Kitchen", "Cellar"]
const FROM: Array[String] = ["upstairs", "kitchen", "cellar"]

var _voice: Voice
var _stoppers: Array[Node3D] = []
var _calls: Array[int] = [0, 0, 0]
var _busy := false


func _ready() -> void:
	_voice = Voice.add_to(self, Vector3(0, 0, 0.15))
	for i: int in 3:
		var at := Vector3((i - 1) * 0.17, 0, 0.09)
		var stopper := pivot(at)
		var plug := lathe([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.022, 0.012), Vector2(0.012, 0.02), Vector2(0.014, 0.034), Vector2(0, 0.038)], Vector3.ZERO, "haunted_bone", stopper)
		plug.rotation.x = PI / 2.0
		_stoppers.append(stopper)
		rounded(Vector3(0.13, 0.034, 0.005), 0.002, Vector3(at.x, -0.12, 0.016), "haunted_bone")
		words(NAMES[i].to_upper(), 0.0165, Vector3(at.x, -0.12, 0.0195), Color("1c1612"), "serif_bold")
		handle("Call " + ["upstairs", "the kitchen", "the cellar"][i], Vector3(0.15, 0.24, 0.12), at + Vector3(0, -0.03, 0), func(_player: Player) -> void: blow(i))


## Which line the tube says next.
func line(which: int) -> String:
	var house := HauntedHouse.of(self)
	if which == 0 and house != null and house.is_rested("adelaide"):
		return "haunted_study/upstairs_3"
	return "haunted_study/%s_%d" % [FROM[which], _calls[which] % 2 + 1]


func blow(which: int) -> void:
	if _busy:
		return
	_busy = true
	var stopper := _stoppers[which]
	var out := create_tween()
	out.tween_property(stopper, ^"position", stopper.position + Vector3(0, -0.2, 0.02), 0.3)
	sound("hotel_odd_whistle", stopper.position, -9.0, [1.2, 1.0, 0.7][which])
	await get_tree().create_timer(2.0, false).timeout
	if not is_inside_tree():
		return
	_voice.position = stopper.position
	_voice.speak(line(which))
	_calls[which] += 1
	fact("haunted_study_tube")
	HauntedStudy.tell(self, &"tube", {"to": FROM[which]})
	while _voice.is_speaking():
		await get_tree().process_frame
		if not is_inside_tree():
			return
	create_tween().tween_property(stopper, ^"position", stopper.position + Vector3(0, 0.2, -0.02), 0.3)
	await get_tree().create_timer(0.35, false).timeout
	_busy = false
