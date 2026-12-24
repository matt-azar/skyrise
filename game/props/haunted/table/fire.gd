extends HauntedProp
## The dining room's fire.

var lit := true

var _flames: Array[HauntedFlame] = []
var _embers: MeshInstance3D
var _glow: OmniLight3D
var _handle: Interactable
var _crackle: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for i: int in 7:
		var at := Vector3(-0.21 + 0.07 * i, 0.2 + 0.03 * (i % 2), 0.02 + 0.03 * (i * 3 % 4 - 1.5))
		_flames.append(HauntedFlame.add_to(self, at, 5.0 + 2.6 * sin(i * 1.05) + (i % 3), 0.0))
		if i != 3: # Seven halos on top of each other would be white.
			for part: Node in _flames[i].find_children("*", "MeshInstance3D", true, false):
				if (part as MeshInstance3D).material_override is StandardMaterial3D:
					(part as MeshInstance3D).hide()
	_glow = lamp(Vector3(0, 0.6, 1.0), Color(1.0, 0.55, 0.25), 0.9, 4.8)
	_embers = rounded(Vector3(0.44, 0.03, 0.16), 0.02, Vector3(0, 0.09, 0.02), "#5a1404 r1 g1.1")
	_crackle = loop("loop_hotel_hearth", Vector3(0, 0.3, 0.1), -14.0, 10.0)
	_handle = handle("", Vector3(0.8, 0.7, 0.4), Vector3(0, 0.42, 0.1), func(_by: Player) -> void: set_lit(not lit, true))
	set_lit(true)


func set_lit(now: bool, heard := false) -> void:
	lit = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_embers.visible = now
	_glow.visible = now
	set_process(now)
	_handle.prompt = "Bank the fire" if now else "Light the fire"
	if now:
		_crackle.play()
	else:
		_crackle.stop()
	if heard:
		sound("hotel_match" if now else "hotel_snuff", Vector3(0, 0.3, 0.1), -10.0, 0.7)


func _process(_delta: float) -> void:
	var beat := Time.get_ticks_msec() / 1000.0
	_glow.light_energy = 0.9 + 0.09 * sin(beat * 8.1) + 0.07 * sin(beat * 3.3)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	set_lit(bool(state))
