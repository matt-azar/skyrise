extends HospitalXrayProp
## The rack of cassettes. Walter Pike fills it up again when nobody is looking.

const SLOTS := 4

var _films: Array = [{}, {}, {}, {}] # null where one is missing.
var _shown: Array[Node3D] = [null, null, null, null]
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in SLOTS:
		_handles.append(handle("", Vector3(0.21, 0.40, 0.2), Vector3((i - 1.5) * 0.226, 1.16, -0.03), _touch.bind(i)))
		_draw_slot(i)
	remember()
	watch_hands()


func _draw_slot(i: int) -> void:
	if _shown[i] != null:
		_shown[i].queue_free()
		_shown[i] = null
	if _films[i] != null:
		_shown[i] = HospitalXrayThings.cassette_model(_films[i])
		_shown[i].position = Vector3((i - 1.5) * 0.226 - 0.02, 1.0, -0.05)
		_shown[i].rotation.y = 1.15
		_shown[i].rotation.z = 0.04 * sin(i * 2.3)
		add_child(_shown[i])


func hands_changed() -> void:
	var carries := held_id() == HospitalXrayThings.CASSETTE
	for i: int in SLOTS:
		var here: bool = _films[i] != null
		_handles[i].prompt = "Take a cassette" if here and (_films[i] as Dictionary).is_empty() else ("Take the exposed cassette" if here else "Put the cassette here")
		offer(_handles[i], here or carries)


func _touch(player: Player, i: int) -> void:
	var item := Hands.carried(self)
	var before: Variant = _films[i]
	_films[i] = null
	if item != null and String(item.id) == HospitalXrayThings.CASSETTE:
		_films[i] = HospitalXrayThings.film_of(item)
		Hands.of(player).discard()
	if before != null:
		Hands.of(player).take(HospitalXrayThings.cassette(before))
	sound("hospital_xray_cassette", _handles[i].position, -8.0)
	_draw_slot(i)
	hands_changed()
	var hospital := Hospital.of(self)
	if _films[i] == null and hospital != null:
		hospital.when_unseen(self, _handles[i].position, func() -> void:
			if _films[i] == null:
				_films[i] = {}
				_draw_slot(i)
				hands_changed(), 3.0)


func capture() -> Dictionary:
	return {"films": _films}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("films", _films)
	for i: int in SLOTS:
		_films[i] = saved[i] if i < saved.size() and saved[i] != null else {}
		_draw_slot(i)
	hands_changed()
