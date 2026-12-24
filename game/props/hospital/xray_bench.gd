extends HospitalXrayProp
## The dry bench in the darkroom: a mat to open cassettes on, a box of new film to load
## them with, and a rack where Walter Pike's own cassettes wait to be developed.

const MAT := Vector3(0, 0.915, 0.04)
const RACK := Vector3(0.98, 0.925, -0.08)
const WAITING := ["quill", "renner", "tull", "lindgren", "ivy"]

## True while an emptied cassette lies open on the mat.
var is_open := false

var _gone: Array[String] = []
var _mat: Interactable
var _box: Interactable
var _slots: Dictionary[String, Interactable] = {}
var _shown: Dictionary[String, Node3D] = {}
var _base: Node3D
var _lid: Node3D


func _ready() -> void:
	_base = pivot(MAT)
	rounded(Vector3(0.39, 0.010, 0.32), 0.005, Vector3(0, 0.005, 0), CHROME, _base)
	box(Vector3(0.355, 0.002, 0.285), Vector3(0, 0.0105, 0), "#e6e2d0 r0.7", _base)
	_lid = pivot(Vector3(0, 0.012, -0.16), _base)
	rounded(Vector3(0.39, 0.008, 0.32), 0.004, Vector3(0, 0, 0.16), CHROME, _lid)
	box(Vector3(0.355, 0.002, 0.285), Vector3(0, -0.005, 0.16), "#e6e2d0 r0.7", _lid)
	_mat = handle("", Vector3(0.60, 0.20, 0.44), MAT + Vector3(0, 0.08, 0), _use_mat)
	_box = handle("", Vector3(0.38, 0.12, 0.30), Vector3(-0.62, 0.96, -0.02), _load)
	for i: int in WAITING.size():
		var id: String = WAITING[i]
		var at := RACK + Vector3((i - 2) * 0.19, 0, 0)
		var one := HospitalXrayThings.cassette_model({"id": id, "look": {}})
		one.position = at + Vector3(-0.015, 0, 0.02)
		one.rotation.y = 1.18
		add_child(one)
		_shown[id] = one
		_slots[id] = handle("", Vector3(0.18, 0.40, 0.2), at + Vector3(0, 0.18, 0.02), _take_waiting.bind(id))
		words(String(HospitalXrayFilm.title(id)).get_slice(",", 0).trim_prefix("Mr. ").trim_prefix("Mrs. ").to_upper(), 0.019, Vector3(at.x, 0.975, 0.0512), Color("2a2420"), "typed")
	words("WAITING FOR THEIR PICTURES", 0.016, Vector3(0.98, 0.945, 0.0512), Color("6a4a30"), "sign")
	words("NEW FILM\nRED LIGHT ONLY", 0.024, Vector3(-0.62, 0.9695, -0.02), Color("2a2420"), "sign").rotation.x = -PI / 2.0
	for column: int in 2: # Drawers that open
		for row: int in 3:
			_drawer(Vector3(-1.12 if column == 0 else 1.12, 0.2 + row * 0.25, 0.26), column * 3 + row)
	remember()
	_show(0.0)
	watch_hands()
	FloorManager.when_complete(func() -> void:
		var dark := get_tree().get_first_node_in_group(&"hospital_xray_dark")
		if dark != null:
			dark.connect(&"switched", _light_changed))


const DRAWERS := ["Black paper. Black envelopes. Black gloves, one.", "String, and a note: no longer string, now bait.", "A sandwich, developed.", "Gray films. A hundred at least. Each says WHITE LIGHT, and a date.", "Red bulbs, spare. One is a tomato.", "Clips. All the clips in the building."]


func _drawer(at: Vector3, which: int) -> void:
	handle("Open the drawer", Vector3(0.80, 0.22, 0.05), at, func(_player: Player) -> void:
		sound("hospital_xray_drawer", at, -8.0)
		Captions.say(self, DRAWERS[which]))


func hands_changed() -> void:
	if _box == null:
		return
	var carried := held_id()
	if carried == HospitalXrayThings.CASSETTE:
		_mat.prompt = "Open the cassette"
	elif is_open:
		_mat.prompt = "Load a new film"
	else:
		_mat.prompt = "The mat, for cassettes"
	_box.prompt = "Load a new film" if is_open else "New film"
	for id: String in WAITING:
		_slots[id].prompt = ("Take the cassette, " if id not in _gone else "Put it back, ") + HospitalXrayFilm.title(id)
		offer(_slots[id], id not in _gone)


func _use_mat(player: Player) -> void:
	var item := Hands.carried(self)
	if item == null or String(item.id) != HospitalXrayThings.CASSETTE:
		_load(player)
		return
	var film := HospitalXrayThings.film_of(item).duplicate(true)
	Hands.of(player).discard()
	is_open = true
	sound("hospital_xray_cassette_open", MAT, -3.0)
	_show(0.35)
	var out := HospitalXrayThings.sheet(film)
	Hands.of(player).take(out)
	if preload("xray_dark.gd").is_light(self):
		fog(out)
		Captions.say(self, "With the white light on. The film has now seen everything.")
	elif film.is_empty():
		Captions.say(self, "A new film, with nothing on it yet. It develops very clear.")
	else:
		Captions.say(self, "There is a picture on it. Nobody can see it yet. To the trays.")
	hands_changed()


## Closes the emptied cassette over a new film.
func _load(player: Player) -> void:
	if not is_open:
		Captions.say(self, "Open a cassette on the blue mat first.")
		return
	if Hands.carried(self) != null:
		Captions.say(self, "This takes two hands. Develop the film first, or put it down.")
		return
	is_open = false
	_show(0.0)
	sound("hospital_xray_film", MAT, -6.0)
	sound("hospital_xray_cassette", MAT, -3.0)
	Hands.of(player).take(HospitalXrayThings.cassette({}))
	if preload("xray_dark.gd").is_light(self):
		Hands.of(player).item.data["film"] = {"id": "", "look": {"fog": 0.8}}
	hands_changed()


func _take_waiting(player: Player, id: String) -> void:
	_gone.append(id)
	_shown[id].visible = false
	Hands.of(player).take(HospitalXrayThings.cassette({"id": id, "look": {}}))
	sound("hospital_xray_cassette", _slots[id].position, -7.0)
	hands_changed()
	_refill(id)


## Another cassette for the same patient turns up when nobody is looking.
func _refill(id: String) -> void:
	var hospital := Hospital.of(self)
	if hospital == null:
		return
	await get_tree().create_timer(60.0, false).timeout
	if is_inside_tree():
		hospital.when_unseen(self, _slots[id].position, func() -> void:
			_gone.erase(id)
			_shown[id].visible = true
			hands_changed(), 3.0)


static func fog(sheet: Held) -> void:
	var film: Dictionary = HospitalXrayThings.film_of(sheet).duplicate(true)
	if film.is_empty():
		film = {"id": "", "look": {}}
	film["look"] = (film.get("look", {}) as Dictionary).duplicate()
	film.look["fog"] = minf(float(film.look.get("fog", 0.0)) + 0.85, 1.4)
	sheet.data["film"] = film


func _light_changed(white: bool) -> void:
	var item := Hands.carried(self)
	if white and item != null and String(item.id) == HospitalXrayThings.SHEET and _is_in_here():
		fog(item)
		Captions.say(self, "The film in your hand turns gray with surprise.")


func _is_in_here() -> bool:
	var hospital := Hospital.of(self)
	return hospital == null or hospital.player_place() == "darkroom"


func _show(time: float) -> void:
	_base.visible = is_open
	_lid.rotation.x = 0.0
	if is_open:
		if time > 0.0:
			create_tween().tween_property(_lid, "rotation:x", -1.9, time).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		else:
			_lid.rotation.x = -1.9


func capture() -> Dictionary:
	return {"open": is_open}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	_show(0.0)
	hands_changed()
