extends HospitalConsultingProp
## A light box on the wall. Any film can be clipped to it.

var is_on := false
var film := "" ## Whose film hangs here.
var look: Dictionary = {} ## How it was taken. See HospitalXrayFilm.

var _pane: MeshInstance3D
var _glow: OmniLight3D
var _hung: MeshInstance3D
var _switch: Interactable
var _clip: Interactable


func _ready() -> void:
	remember()
	_pane = box(Vector3(0.69, 0.43, 0.004), Vector3(0, 0.295, 0.105), "#5a5f63 r0.4")
	_glow = lamp(Vector3(0, 0.3, 0.4), Color("dfe9ff"), 0.45, 2.4)
	_switch = handle("Switch on the light box", Vector3(0.1, 0.09, 0.08), Vector3(0.33, 0.035, 0.12), func(_player: Player) -> void:
		sound("switch", Vector3(0.33, 0, 0.1), -8.0)
		light_up(not is_on))
	_clip = handle("Light box", Vector3(0.68, 0.42, 0.05), Vector3(0, 0.3, 0.11), _use)
	Hospital.listen_to(self, "loop_hospital_consulting_heard_xray", "One note, held since 1951.")
	light_up(false)
	set_process(false)
	var timer := Timer.new()
	timer.wait_time = 0.5
	timer.timeout.connect(_name_clip)
	add_child(timer)
	timer.start()


func _name_clip() -> void:
	var carried := HospitalThings.carried(self, "hospital_film")
	_clip.prompt = "Put up the film" if not carried.is_empty() else ("Take down the film" if not film.is_empty() else ("Switch off" if is_on else "Switch on"))


func light_up(now: bool) -> void:
	is_on = now
	_switch.prompt = "Switch off the light box" if now else "Switch on the light box"
	_glow.visible = now
	_pane.mesh.surface_set_material(0, Blocks.material("#eef4ff r0.4 g1.3" if now else "#5a5f63 r0.4"))
	if _hung != null:
		(_hung.material_override as ShaderMaterial).set_shader_parameter(&"lit", 1.0 if now else 0.12)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var old := film
	var old_look := look
	if not HospitalThings.carried(self, "hospital_film").is_empty():
		var kept := HospitalXrayFilm.write(hands.item)
		hands.discard()
		hang(String(kept.id), kept.look)
		sound("page", Vector3(0, 0.3, 0.1), -8.0)
		light_up(true)
		Captions.say(self, HospitalXrayFilm.caption(film, look))
	elif not film.is_empty():
		hang("")
		sound("page", Vector3(0, 0.3, 0.1), -8.0)
	else:
		sound("switch", Vector3(0.33, 0, 0.1), -8.0)
		light_up(not is_on)
	if not old.is_empty():
		hands.take(HospitalXrayFilm.held(old, old_look))
	_name_clip()


func hang(id: String, how: Dictionary = {}) -> void:
	film = id
	look = how
	if _hung != null:
		_hung.queue_free()
		_hung = null
	if not id.is_empty():
		_hung = HospitalXrayFilm.sheet(id, 0.32, look, 1.0 if is_on else 0.12)
		_hung.position = Vector3(0, 0.3, 0.114)
		add_child(_hung)


func capture() -> Variant:
	return {"on": is_on, "film": film, "look": look}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	hang(String(saved.get("film", "")), saved.get("look", {}))
	light_up(bool(saved.get("on", false)))
