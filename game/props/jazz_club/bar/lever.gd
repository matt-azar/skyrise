class_name LullBarLever
extends Prop
## The coat hook behind the bar that is not for coats. Pull it and the shelves empty themselves, the lights go, and the
## club is a reading room. Somebody comes to the door, looks in, and goes. Pull it again and the bar comes back.

const DOOR := Vector3(-9.5, 1.7, 4.4) # Where the voices are, on the floor.
const DOWN := 1.05

var _hook: Node3D
var _handle: Interactable
var _bulb: MeshInstance3D
var _glow: OmniLight3D
var _paint: StandardMaterial3D
var _voice: Voice
var _busy := false
var _visit := 0


func _ready() -> void:
	_hook = pivot(Vector3(0, 0, 0.018))
	tube([Vector3(0, 0, 0), Vector3(0, 0.0, 0.05), Vector3(0, 0.02, 0.09), Vector3(0, 0.07, 0.11), Vector3(0, 0.12, 0.105)], 0.011, "#b8924e r0.32 m0.9", _hook)
	ball(0.019, Vector3(0, 0.125, 0.104), "#b8924e r0.32 m0.9", _hook)
	tube([Vector3(0, -0.005, 0.02), Vector3(0, -0.045, 0.04), Vector3(0, -0.05, 0.065), Vector3(0, -0.03, 0.078)], 0.008, "#b8924e r0.32 m0.9", _hook)
	ball(0.013, Vector3(0, -0.026, 0.08), "#b8924e r0.32 m0.9", _hook)
	BarMesh.merge(_hook)
	_paint = StandardMaterial3D.new()
	_paint.albedo_color = Color("5a1210")
	_paint.roughness = 0.2
	_paint.emission_enabled = true
	_paint.emission = Color("ff3018")
	_paint.emission_energy_multiplier = 0.0
	_bulb = part(Shapes.sphere(Vector3(0.05, 0.062, 0.05), null, 16), Vector3(0, 0.36, 0.055))
	_bulb.material_override = _paint
	for i: int in 4: # The cage around it.
		var way := Vector3(cos(i * TAU / 4.0 + 0.4), 0, sin(i * TAU / 4.0 + 0.4)) * 0.037
		tube([Vector3(0, 0.318, 0.055) + way * 0.9, Vector3(0, 0.36, 0.055) + way, Vector3(0, 0.395, 0.055) + way * 0.7, Vector3(0, 0.408, 0.055)], 0.0018, "#2b2a2b r0.55 m0.6")
	_glow = lamp(Vector3(0, 0.36, 0.16), Color("ff3a20"), 1.2, 3.5)
	_glow.visible = false
	_handle = handle("Pull the coat hook", Vector3(0.16, 0.26, 0.2), Vector3(0, 0.05, 0.08), func(_player: Player) -> void: pull())
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_raid)
		_raid(club.hiding)


func _raid(hiding: bool) -> void:
	_visit += 1
	_handle.prompt = "Put the coat hook back" if hiding else "Pull the coat hook"
	_light(false)
	if not _busy:
		_hook.rotation.x = DOWN if hiding else 0.0


func _light(on: bool) -> void:
	_glow.visible = on
	_paint.emission_energy_multiplier = 3.0 if on else 0.0


func pull() -> void:
	if _busy:
		return
	var club := Lull.of(self)
	_busy = true
	sound("jazz_bar_lever", Vector3.ZERO, -4.0)
	var down := club != null and not club.hiding
	var tween := create_tween()
	tween.tween_property(_hook, "rotation:x", DOWN if down else 0.0, 0.35).set_trans(Tween.TRANS_BACK)
	if club == null:
		tween.tween_callback(func() -> void: _busy = false)
		return
	if not down:
		await get_tree().create_timer(0.5, false).timeout
		club.throw_lever()
		await get_tree().create_timer(1.5, false).timeout
		_busy = false
		return
	sound("jazz_bar_buzzer", Vector3(0, 0.36, 0.05), -6.0)
	for i: int in 3:
		_light(true)
		await get_tree().create_timer(0.24, false).timeout
		_light(false)
		await get_tree().create_timer(0.16, false).timeout
	_light(true)
	_say("buzzer")
	await get_tree().create_timer(0.9, false).timeout
	club.tell(&"raid_warning")
	await get_tree().create_timer(LullBarBack.TIP_SECONDS + 0.5, false).timeout
	if not club.hiding:
		club.throw_lever()
	await get_tree().create_timer(1.0, false).timeout # The hook only means this once the club is hidden.
	_busy = false
	if club.hiding:
		_visitor(club)


## The Sergeant looks in. Putting the hook back sends him off early.
func _visitor(club: Lull) -> void:
	var mine := _visit
	var still := func() -> bool: return mine == _visit and is_inside_tree() and club.hiding
	await get_tree().create_timer(Lull.DARK + 0.8, false).timeout
	if not still.call():
		return
	_at_door("jazz_bar_knock", -2.0)
	await get_tree().create_timer(1.6, false).timeout
	for step: Array in [["greet", 0.5], ["smell", 0.6], ["music", 0.5], ["hour", 0.6], ["book", 0.4], ["", 3.4], ["tea", 1.8], ["evening", 0.4], ["", 3.0], ["clear", 0.0]]:
		if not still.call():
			return
		if String(step[0]).is_empty():
			_at_door("jazz_bar_steps", -3.0)
		else:
			_say(step[0])
			while is_inside_tree() and _voice.is_speaking():
				await get_tree().create_timer(0.1, false).timeout
		if not is_inside_tree():
			return
		await get_tree().create_timer(maxf(float(step[1]), 0.05), false).timeout
	if still.call():
		Lull.mark(self, "raid")


func _say(line: String) -> void:
	if _voice == null:
		_voice = Voice.add_to(self, _door_from_here(), 4.0)
		_voice.earshot = 40.0
		_voice.unit_size = 7.0
	_voice.speak("jazz_bar/" + line)


func _at_door(id: String, volume_db: float) -> void:
	sound(id, _door_from_here(), volume_db)


func _door_from_here() -> Vector3:
	var club := Lull.of(self)
	return to_local((club.get_parent() as Node3D).to_global(DOOR)) if club != null else Vector3(0, 0.4, 0.5)
