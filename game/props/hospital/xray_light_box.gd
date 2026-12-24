extends HospitalXrayProp
## Light boxes for X-rays: one panel, or a bank of them in rows. Each has its own
## switch, and takes any film. The origin is the middle of the back, on the wall.

@export var columns := 1
@export var rows := 1
## Films that hang here at first, with commas between: "quill,,renner".
@export var shows := ""
## Panels that are on at first, as "1" and "0" with commas between.
@export var on := ""
## Whether a script lamp throws some of the light into the room.
@export var throws := false

const STEP := Vector2(0.44, 0.58)
const FILM := 0.34
const DEEP := 0.09

var films: Array[Dictionary] = []
var is_on: Array[bool] = []

var _sheets: Array[MeshInstance3D] = []
var _glass: Array[MeshInstance3D] = []
var _hangers: Array[Interactable] = []
var _switches: Array[Interactable] = []
var _levers: Array[Node3D] = []
var _bright: Array[float] = []
var _lamp: OmniLight3D
var _glow: StandardMaterial3D = null


func _ready() -> void:
	var first := shows.split(",")
	var lit := on.split(",")
	for i: int in columns * rows:
		var at := Vector3((i % columns - (columns - 1) / 2.0) * STEP.x, ((rows - 1) / 2.0 - i / columns) * STEP.y + 0.03, DEEP)
		var pane := QuadMesh.new()
		pane.size = Vector2(0.38, 0.47)
		var glass := StandardMaterial3D.new()
		glass.albedo_color = Color("9aa09c")
		glass.roughness = 0.35
		glass.emission_enabled = true
		glass.emission = Color("dfeaff")
		glass.emission_energy_multiplier = 0.0
		pane.material = glass
		_glass.append(part(pane, at + Vector3(0, 0, 0.002)))
		_sheets.append(null)
		films.append({})
		is_on.append(false)
		_bright.append(0.0)
		_hangers.append(handle("", Vector3(0.36, 0.44, 0.06), at + Vector3(0, 0.01, 0.02), _touch.bind(i)))
		# A chrome lever under each panel.
		var lever := pivot(at + Vector3(0.14, -0.262, 0.006))
		cylinder(0.011, 0.01, Vector3.ZERO, "#b9bcbc r0.28 m0.85", lever).rotation.x = PI / 2.0
		cylinder(0.0035, 0.026, Vector3(0, 0.012, 0.01), "#b9bcbc r0.28 m0.85", lever)
		ball(0.006, Vector3(0, 0.026, 0.01), "#17307f r0.22", lever)
		_levers.append(lever)
		_switches.append(handle("", Vector3(0.12, 0.06, 0.06), at + Vector3(0.14, -0.262, 0.02), func(_player: Player) -> void: turn(i, not is_on[i])))
		if i < first.size() and not first[i].is_empty():
			_hang(i, first[i], {})
	if throws:
		_lamp = lamp(Vector3(0, 0, 0.75), Color("dfeaff"), 0.0, 4.5)
	for i: int in is_on.size():
		_set_on(i, i < lit.size() and lit[i] == "1", true)
	remember()
	watch_hands()


func hands_changed() -> void:
	for i: int in films.size():
		_describe(i)


func turn(i: int, now: bool) -> void:
	sound("hospital_xray_switch", _levers[i].position, -6.0)
	_set_on(i, now, false)
	_describe(i)


func _set_on(i: int, now: bool, at_once: bool) -> void:
	is_on[i] = now
	_levers[i].rotation.x = -0.5 if now else 0.7
	if at_once:
		_shine(1.0 if now else 0.0, i)
		return
	var tween := create_tween()
	if now: # Old tubes think about it first.
		sound("hospital_xray_flicker", _levers[i].position, -10.0, randf_range(0.93, 1.07))
		for step: Array in [[0.5, 0.03], [0.08, 0.10], [0.75, 0.04], [0.15, 0.16 + 0.1 * randf()], [0.6, 0.03], [0.35, 0.09], [1.0, 0.25]]:
			tween.tween_method(_shine.bind(i), _bright[i], float(step[0]), float(step[1]))
	else:
		tween.tween_method(_shine.bind(i), _bright[i], 0.0, 0.09)


func _shine(bright: float, i: int) -> void:
	_bright[i] = bright
	((_glass[i].mesh as QuadMesh).material as StandardMaterial3D).emission_energy_multiplier = bright * 1.9
	if _sheets[i] != null:
		(_sheets[i].material_override as ShaderMaterial).set_shader_parameter(&"lit", 0.05 + bright * 1.75)
	if _lamp != null:
		var total := 0.0
		for one: float in _bright:
			total += one
		_lamp.light_energy = total / _bright.size() * 1.8
		_lamp.visible = total > 0.01


func _touch(player: Player, i: int) -> void:
	var item := Hands.carried(self)
	var is_film := item != null and String(item.id).begins_with("hospital_film:")
	if is_film and films[i].is_empty():
		var film := HospitalXrayFilm.write(item)
		Hands.of(player).discard()
		_hang(i, film.id, film.look)
		sound("hospital_xray_clip", _hangers[i].position, -6.0)
		if not is_on[i]:
			turn(i, true)
		Captions.say(self, HospitalXrayFilm.caption(film.id, film.look))
	elif not films[i].is_empty():
		var film := films[i]
		var other: Dictionary = {}
		if is_film: # Swap them.
			other = HospitalXrayFilm.write(item)
			Hands.of(player).discard()
		_clear(i)
		Hands.of(player).take(HospitalXrayFilm.held(film.id, film.look))
		if not other.is_empty():
			_hang(i, other.id, other.look)
		sound("hospital_xray_film", _hangers[i].position, -6.0)
	else:
		turn(i, not is_on[i])
	_describe(i)


## Hangs up a film without anybody's hands.
func hang(i: int, id: String, look: Dictionary = {}) -> void:
	_clear(i)
	_hang(i, id, look)
	_describe(i)


func _hang(i: int, id: String, look: Dictionary) -> void:
	films[i] = {"id": id, "look": look}
	var sheet := HospitalXrayFilm.sheet(id, FILM, look, 0.05 + _bright[i] * 1.75)
	add_child(sheet)
	sheet.position = _glass[i].position + Vector3(0, 0.01, 0.004)
	_sheets[i] = sheet
	if id == "tower":
		_wander(sheet)


## The window in the tower moves up a floor when nobody has their eye on it.
func _wander(sheet: MeshInstance3D) -> void:
	while is_instance_valid(sheet) and sheet.is_inside_tree():
		await get_tree().create_timer(6.0, false).timeout
		var hospital := Hospital.of(self) if is_inside_tree() else null
		if hospital == null or not is_instance_valid(sheet):
			return
		var moved := [false]
		await hospital.when_unseen(self, sheet.position, func() -> void: moved[0] = true)
		if not moved[0] or not is_instance_valid(sheet):
			return
		var storey := int(hospital.memory.get("xray_floor", 30)) + 1
		hospital.memory["xray_floor"] = storey
		HospitalXrayFilm.light_window(sheet.material_override as ShaderMaterial, storey)


func _clear(i: int) -> void:
	films[i] = {}
	if _sheets[i] != null:
		_sheets[i].queue_free()
		_sheets[i] = null


func _describe(i: int) -> void:
	_switches[i].prompt = "Switch it off" if is_on[i] else "Switch it on"
	if not films[i].is_empty():
		_hangers[i].prompt = "Take down the X-ray, " + HospitalXrayFilm.title(films[i].id)
	else:
		_hangers[i].prompt = "Hang a film here" if held_id().begins_with("hospital_film:") else _switches[i].prompt


func capture() -> Dictionary:
	return {"films": films, "on": is_on}


func restore(state: Dictionary) -> void:
	var hung: Array = state.get("films", [])
	var lit: Array = state.get("on", [])
	for i: int in films.size():
		if i < hung.size():
			_clear(i)
			if not (hung[i] as Dictionary).is_empty():
				_hang(i, String(hung[i].id), hung[i].get("look", {}))
		if i < lit.size():
			_set_on(i, bool(lit[i]), true)
		_describe(i)
