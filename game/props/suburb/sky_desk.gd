class_name SuburbSkyDesk
extends Prop
## The desk behind the sky: five big switches for the hour, one with its label
## gone, and a small one for the crickets.

const NAMES: Array[String] = ["DAWN", "NOON", "EVENING", "NIGHT", ""]
const LAMPS: Array[String] = ["#f0a48c", "#fff2c0", "#ff9a48", "#7f9cff", "#ffffff"]

var _handles: Array[Node3D] = []
var _jewels: Array[StandardMaterial3D] = []
var _cricket: Node3D
var _cricket_handle: Interactable


func _ready() -> void:
	part(SuburbKit.mesh("things/sky", "desk"), Vector3.ZERO)
	words("SKY     LARKSPUR COURT", 0.055, Vector3(0, 1.64, 0.1245), Color("#2b2d33"), "sign")
	for i: int in NAMES.size():
		var x := (i - 2) * 0.3
		var arm := pivot(Vector3(x, 1.26, 0.13))
		part(SuburbKit.mesh("things/sky", "lever"), Vector3.ZERO, arm)
		_handles.append(arm)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(LAMPS[i]).darkened(0.6)
		glow.emission_enabled = true
		glow.emission = Color(LAMPS[i])
		var jewel := ball(0.018, Vector3(x, 1.45, 0.122), "light_panel")
		jewel.material_override = glow
		_jewels.append(glow)
		if NAMES[i].is_empty(): # Somebody has picked at it.
			box(Vector3(0.12, 0.026, 0.004), Vector3(x - 0.02, 1.095, 0.1225), "#b9b09a r0.9")
			box(Vector3(0.05, 0.018, 0.004), Vector3(x + 0.06, 1.08, 0.1225), "#a49a84 r0.9")
		else:
			words(NAMES[i], 0.036, Vector3(x, 1.09, 0.126), Color("#2b2d33"), "sign")
		var prompt := "Turn the sky to %s" % NAMES[i].to_lower() if not NAMES[i].is_empty() else "Throw the switch with no label"
		handle(prompt, Vector3(0.2, 0.4, 0.16), Vector3(x, 1.28, 0.16), func(_player: Player) -> void: throw(i)).name = "Hour%d" % i
	_cricket = pivot(Vector3(0.68, 0.95, 0.13))
	box(Vector3(0.014, 0.035, 0.02), Vector3(0, 0, 0.008), "#e8e2cc r0.4", _cricket)
	words("CRICKETS", 0.024, Vector3(0.5, 0.95, 0.123), Color("#e8e2cc"), "sign")
	_cricket_handle = handle("", Vector3(0.26, 0.15, 0.14), Vector3(0.6, 0.94, 0.19), func(_player: Player) -> void:
		var town := SuburbTown.of(self)
		town.memory["no_crickets"] = not town.memory.get("no_crickets", false)
		sound("switch", Vector3(0.68, 0.95, 0.1), -10.0)
		(town.get_parent().get_node(^"Sky") as SuburbSky).hear_crickets()
		_show())
	_cricket_handle.name = "Crickets"
	lamp(Vector3(0, 1.9, 0.7), Color("#ffd9a4"), 0.5, 2.6)
	SuburbTown.of(self).hour_changed.connect(func(_hour: SuburbTown.Hour) -> void: _show())
	_show()


func throw(i: int) -> void:
	sound("suburb_lever", Vector3((i - 2) * 0.3, 1.3, 0.1), -4.0)
	SuburbTown.of(self).set_hour(i as SuburbTown.Hour)
	_show()


func _show() -> void:
	var town := SuburbTown.of(self)
	for i: int in _handles.size():
		var on := i == town.hour
		create_tween().tween_property(_handles[i], ^"rotation:x", deg_to_rad(38.0 if on else -38.0), 0.12)
		_jewels[i].emission_energy_multiplier = 3.0 if on else 0.0
	var quiet: bool = town.memory.get("no_crickets", false)
	_cricket.rotation.x = 0.4 if quiet else -0.4
	_cricket_handle.prompt = "Turn the crickets on" if quiet else "Turn the crickets off"
