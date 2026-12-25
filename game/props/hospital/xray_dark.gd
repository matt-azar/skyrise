extends HospitalXrayProp
## The darkroom's light switch, and its lamps: red ones that film cannot see, and a white
## one that it can. Whatever is lying open is fogged when the white one comes on.

signal switched(white: bool)

var is_white := false

var _handle: Interactable
var _lever: Node3D
var _white: OmniLight3D
var _red: OmniLight3D
var _bulb: StandardMaterial3D
var _reds: Array[StandardMaterial3D] = []


static func is_light(node: Node) -> bool:
	var dark := node.get_tree().get_first_node_in_group(&"hospital_xray_dark")
	return dark != null and bool(dark.get(&"is_white"))


func _ready() -> void:
	add_to_group(&"hospital_xray_dark")
	words("WHITE LIGHT", 0.019, Vector3(0, 0.082, 0.0135), Color("17307f"), "sign")
	words("FOGS FILM", 0.015, Vector3(0, -0.112, 0.0135), Color("a02014"), "sign")
	rounded(Vector3(0.05, 0.09, 0.02), 0.008, Vector3(0, 0, 0.018), DARK)
	_lever = pivot(Vector3(0, 0, 0.026))
	rounded(Vector3(0.014, 0.014, 0.05), 0.006, Vector3(0, 0, 0.022), CHROME, _lever)
	for side: float in [-1.0, 1.0]: # A guard, for elbows
		tube([Vector3(side * 0.05, -0.06, 0.01), Vector3(side * 0.05, -0.05, 0.07), Vector3(side * 0.05, 0.05, 0.07), Vector3(side * 0.05, 0.06, 0.01)], 0.004, CHROME)
	_handle = handle("", Vector3(0.18, 0.26, 0.1), Vector3(0, 0, 0.05), func(_player: Player) -> void: turn(not is_white))
	_build_lamps()
	remember()
	_show()
	FloorManager.when_complete(func() -> void: switched.emit(is_white))


## This prop hangs on the west wall and faces east, so its +X is north and +Z is east.
func _build_lamps() -> void:
	var over := pivot(Vector3(1.15, 1.28, 2.55)) # Above the middle of the room
	cylinder(0.008, 0.62, Vector3(0, 0.60, 0), CHROME, over)
	cylinder(0.05, 0.03, Vector3(0, 0.90, 0), CHROME, over)
	lathe([Vector2(0.17, 0), Vector2(0.165, 0.01), Vector2(0.10, 0.09), Vector2(0.045, 0.13), Vector2(0.04, 0.17), Vector2(0, 0.17)], Vector3(0, 0.14, 0), MILK, over)
	_bulb = _glass("fff0d0")
	ball(0.05, Vector3(0, 0.14, 0), MILK, over).material_override = _bulb
	_white = lamp(Vector3(1.15, 1.36, 2.55), Color("ffeccc"), 2.0, 6.5)
	_red = lamp(Vector3(1.15, 0.85, 2.60), Color("ff0802"), 0.42, 6.0)
	for z: float in [-0.88, 3.20]: # Beehive lamps, over the trays and over the bench
		for along: float in [1.75, 3.65]:
			var place := pivot(Vector3(z, 0.80, along))
			place.rotation.y = PI / 2.0 if z < 0.0 else -PI / 2.0
			rounded(Vector3(0.12, 0.12, 0.05), 0.01, Vector3(0, 0, 0.0), DARK, place)
			var hive := lathe([Vector2(0.052, 0), Vector2(0.055, 0.012), Vector2(0.050, 0.022), Vector2(0.052, 0.034), Vector2(0.046, 0.046), Vector2(0.046, 0.058), Vector2(0.036, 0.070), Vector2(0.030, 0.082), Vector2(0, 0.090)], Vector3(0, 0, 0.024), "#ff2410 r0.2", place)
			hive.rotation.x = PI / 2.0
			var paint := _glass("ff1204")
			hive.material_override = paint
			_reds.append(paint)


static func _glass(color: String) -> StandardMaterial3D:
	var made := StandardMaterial3D.new()
	made.albedo_color = Color(color)
	made.emission_enabled = true
	made.emission = Color(color)
	return made


func turn(now: bool) -> void:
	is_white = now
	sound("hospital_xray_switch", Vector3.ZERO, -2.0, 0.9)
	_show()
	switched.emit(now)


func _show() -> void:
	_lever.rotation.x = -0.6 if is_white else 0.6
	_white.visible = is_white
	_red.visible = not is_white
	_bulb.emission_energy_multiplier = 2.4 if is_white else 0.0
	for paint: StandardMaterial3D in _reds:
		paint.emission_energy_multiplier = 0.25 if is_white else 1.3
	_handle.prompt = "Switch off the white light" if is_white else "Switch on the white light"


func capture() -> Dictionary:
	return {"white": is_white}


func restore(state: Dictionary) -> void:
	is_white = bool(state.get("white", false))
	_show()
	switched.emit(is_white)
