extends HospitalXrayProp
## A box through the wall for passing cassettes between the machine and the darkroom.
## Only one door opens at a time, so no light gets by. Local +Z is the machine's side.

const ROOM := 3

var films: Array = []

var _doors: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _piles: Array[Node3D] = []


func _ready() -> void:
	for side: float in [1.0, -1.0]:
		var face := pivot(Vector3.ZERO)
		face.rotation.y = 0.0 if side > 0.0 else PI
		var pile := pivot(Vector3(0, 0.975, 0.165), face)
		_piles.append(pile)
		var door := pivot(Vector3(-0.21, 1.235, 0.215), face)
		rounded(Vector3(0.415, 0.52, 0.018), 0.006, Vector3(0.21, 0, 0), MILK, door)
		rounded(Vector3(0.30, 0.10, 0.004), 0.002, Vector3(0.21, 0.12, 0.010), BLUE, door)
		words("CASSETTES", 0.034, Vector3(0.21, 0.135, 0.0135), Color("ece9de"), "sign", door)
		words("EXPOSED ONES, PLEASE" if side > 0.0 else "FRESH ONES, PLEASE", 0.014, Vector3(0.21, 0.098, 0.0135), Color("ece9de"), "sign", door)
		rounded(Vector3(0.02, 0.11, 0.03), 0.008, Vector3(0.385, -0.06, 0.022), CHROME, door)
		_doors.append(door)
		_handles.append(handle("", Vector3(0.44, 0.54, 0.12), Vector3(0, 1.235, 0.24), _touch.bind(_doors.size() - 1), face))
		words("PIKE'S HATCH", 0.030, Vector3(0, 1.612, 0.2085), Color("ece9de"), "sign", face)
	remember()
	_draw_pile()
	watch_hands()


func hands_changed() -> void:
	var carries := held_id() == HospitalXrayThings.CASSETTE
	for one: Interactable in _handles:
		if carries:
			one.prompt = "Pass the cassette through"
		else:
			one.prompt = "Take a cassette from the hatch" if not films.is_empty() else "Open the hatch"


func _draw_pile() -> void:
	for pile: Node3D in _piles:
		for old: Node in pile.get_children():
			old.queue_free()
		for i: int in films.size():
			var shown := HospitalXrayThings.cassette_model(films[i])
			shown.position = Vector3(0.012 * i - 0.01, 0, -0.02 * i)
			pile.add_child(shown)


func _touch(player: Player, side: int) -> void:
	var item := Hands.carried(self)
	if item != null and String(item.id) == HospitalXrayThings.CASSETTE:
		if films.size() >= ROOM:
			Captions.say(self, "Three will do. Take one out first.")
			return
		films.append(HospitalXrayThings.film_of(item))
		Hands.of(player).discard()
	elif not films.is_empty():
		Hands.of(player).take(HospitalXrayThings.cassette(films.pop_back()))
	else:
		Captions.say(self, "Empty, and a little draft.")
	sound("hospital_xray_hatch", _handles[side].position, -4.0)
	_draw_pile()
	hands_changed()
	var tween := create_tween()
	tween.tween_property(_doors[side], "rotation:y", -1.5, 0.22).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_doors[side], "rotation:y", 0.0, 0.35).set_delay(0.5).set_trans(Tween.TRANS_SINE)


func capture() -> Dictionary:
	return {"films": films}


func restore(state: Dictionary) -> void:
	films = (state.get("films", []) as Array).duplicate(true)
	_draw_pile()
	hands_changed()
