extends HospitalXrayProp
## Walter Pike's files: twelve shallow drawers, a film in most of them.

## What each drawer says, and the film in it. Without one, `INSTEAD` says what is there.
const DRAWERS: Array[Array] = [
	["FEET", "lindgren"], ["SEAHORSES", "seahorse"], ["TULIPS", "tulips"], ["EGGS", "egg"],
	["TELEPHONES", "telephone"], ["SHOES", "slipper"], ["SUPPER", "fish"], ["WEATHER", "umbrella"],
	["LUNCH", ""], ["HANDS, 1938", "hand"], ["WINDOWS", "ivy"], ["NOTHING", "empty"],
]
const INSTEAD: Dictionary[String, String] = {"LUNCH": "Cheese and pickle, in wax paper. It has been X-rayed. It was cheese and pickle."}
const NOTES: Dictionary[String, String] = {
	"HANDS, 1938": "Taken in 1938. It is your left hand. It has the ring on.",
	"WINDOWS": "Eleven films, all the same window. The dates are all today.",
}

var _fronts: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in DRAWERS.size():
		var at := Vector3((i % 3 - 1) * 0.44, 1.15 - i / 3 * 0.295, 0.25)
		var front := pivot(at)
		rounded(Vector3(0.425, 0.275, 0.02), 0.008, Vector3(0, 0, 0.008), "#ebe7dc r0.2", front)
		box(Vector3(0.40, 0.012, 0.40), Vector3(0, -0.11, -0.2), "#cfcabd r0.4", front)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, 0.20, 0.40), Vector3(side * 0.196, -0.02, -0.2), "#cfcabd r0.4", front)
		rounded(Vector3(0.20, 0.055, 0.004), 0.002, Vector3(0, 0.055, 0.019), CHROME, front)
		box(Vector3(0.186, 0.042, 0.002), Vector3(0, 0.055, 0.0215), "#ece4cc r0.9", front)
		words(String(DRAWERS[i][0]), 0.021, Vector3(0, 0.055, 0.0232), Color("2a2420"), "typed", front)
		var grip: Array[Vector3] = [Vector3(-0.05, -0.045, 0.018), Vector3(-0.045, -0.05, 0.042), Vector3(0.045, -0.05, 0.042), Vector3(0.05, -0.045, 0.018)]
		tube(grip, 0.006, CHROME, front)
		for n: int in 5: # Brown envelopes
			box(Vector3(0.36, 0.20, 0.003), Vector3(0.004 * (n % 2), 0.0 + 0.006 * (n % 3), -0.06 - n * 0.03), ["#b08a54 r0.9", "#c09a64 r0.9"][n % 2], front)
		_fronts.append(front)
		_handles.append(handle("", Vector3(0.41, 0.26, 0.10), at + Vector3(0, 0, 0.05), _touch.bind(i)))
	watch_hands()


func hands_changed() -> void:
	var carried := held_id()
	for i: int in DRAWERS.size():
		var is_its := carried == "hospital_film:" + String(DRAWERS[i][1]) and not String(DRAWERS[i][1]).is_empty()
		_handles[i].prompt = ("File it under " if is_its else "Open the drawer, ") + String(DRAWERS[i][0]).to_lower()


func _touch(player: Player, i: int) -> void:
	var front := _fronts[i]
	var name: String = DRAWERS[i][0]
	var id: String = DRAWERS[i][1]
	sound("hospital_xray_drawer", front.position, -5.0, randf_range(0.95, 1.05))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(front, "position:z", 0.53, 0.28)
	tween.tween_property(front, "position:z", 0.25, 0.3).set_delay(0.55)
	if held_id() == "hospital_film:" + id and not id.is_empty():
		Hands.of(player).discard()
		sound("hospital_xray_film", front.position, -8.0)
	elif id.is_empty():
		Captions.say(self, INSTEAD[name])
	else:
		Hands.of(player).take(HospitalXrayFilm.held(id))
		sound("hospital_xray_film", front.position, -6.0)
		Captions.say(self, NOTES.get(name, HospitalXrayFilm.caption(id)), 5.0)
	hands_changed()
