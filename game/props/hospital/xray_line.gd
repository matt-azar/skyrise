extends HospitalXrayProp
## A line with clips where films hang to dry.

const CLIPS := 7

var films: Array = []

var _sheets: Array[MeshInstance3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in CLIPS:
		films.append({})
		_sheets.append(null)
		var x := (i - (CLIPS - 1) / 2.0) * 0.34
		for side: float in [-0.08, 0.08]:
			rounded(Vector3(0.018, 0.05, 0.012), 0.003, Vector3(x + side, 1.925, 0.14), "#b98f58 r0.6")
			ball(0.005, Vector3(x + side, 1.932, 0.147), CHROME)
		_handles.append(handle("", Vector3(0.30, 0.42, 0.10), Vector3(x, 1.72, 0.14), _touch.bind(i)))
	films[1] = {"id": "umbrella", "look": {"stops": -0.6}}
	films[4] = {"id": "", "look": {"fog": 0.95}}
	for i: int in CLIPS:
		_hang(i)
	remember()
	watch_hands()


func hands_changed() -> void:
	var carries := held_id().begins_with("hospital_film:")
	for i: int in CLIPS:
		var here: bool = not (films[i] as Dictionary).is_empty()
		_handles[i].prompt = "Take down the film" if here else "Clip the film up to dry"
		offer(_handles[i], here or carries)


func _hang(i: int) -> void:
	if _sheets[i] != null:
		_sheets[i].queue_free()
		_sheets[i] = null
	if (films[i] as Dictionary).is_empty():
		return
	var sheet := HospitalXrayFilm.sheet(String(films[i].id), 0.27, films[i].look, 0.6)
	(sheet.material_override as ShaderMaterial).set_shader_parameter(&"tint", Color(1.0, 0.45, 0.38))
	sheet.position = Vector3((i - (CLIPS - 1) / 2.0) * 0.34, 1.74, 0.142)
	sheet.rotation.x = 0.03
	add_child(sheet)
	_sheets[i] = sheet


func _touch(player: Player, i: int) -> void:
	var item := Hands.carried(self)
	var before: Dictionary = films[i]
	films[i] = {}
	if item != null and String(item.id).begins_with("hospital_film:"):
		films[i] = HospitalXrayFilm.write(item)
		Hands.of(player).discard()
		sound("hospital_xray_clip", _handles[i].position, -5.0)
	if not before.is_empty():
		Hands.of(player).take(HospitalXrayFilm.held(before.id, before.look))
		sound("hospital_xray_film", _handles[i].position, -7.0)
	_hang(i)
	if _sheets[i] != null:
		var tween := create_tween()
		for angle: float in [0.22, -0.12, 0.07, 0.03]:
			tween.tween_property(_sheets[i], "rotation:x", angle, 0.28).set_trans(Tween.TRANS_SINE)
	hands_changed()


func capture() -> Dictionary:
	return {"films": films}


func restore(state: Dictionary) -> void:
	var saved: Array = state.get("films", films)
	for i: int in CLIPS:
		films[i] = saved[i] if i < saved.size() else {}
		_hang(i)
	hands_changed()
