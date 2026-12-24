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
	rounded(Vector3(1.7, 0.86, 0.12), 0.015, Vector3(0, 1.3, 0.06), "#5d6a63 r0.45 m0.2")
	box(Vector3(1.6, 0.09, 0.006), Vector3(0, 1.64, 0.123), "#e8e2cc r0.7")
	words("SKY     LARKSPUR COURT", 0.055, Vector3(0, 1.64, 0.128), Color("#2b2d33"), "sign")
	for i: int in NAMES.size():
		var x := (i - 2) * 0.3
		box(Vector3(0.11, 0.2, 0.012), Vector3(x, 1.26, 0.124), "#22242a r0.5")
		var arm := pivot(Vector3(x, 1.26, 0.13))
		box(Vector3(0.022, 0.026, 0.1), Vector3(0, 0, 0.05), "#c8a45c r0.3 m0.9", arm)
		rounded(Vector3(0.07, 0.036, 0.036), 0.015, Vector3(0, 0, 0.115), "#8c2f2b r0.35", arm)
		_handles.append(arm)
		var glow := StandardMaterial3D.new()
		glow.albedo_color = Color(LAMPS[i]).darkened(0.6)
		glow.emission_enabled = true
		glow.emission = Color(LAMPS[i])
		var jewel := ball(0.018, Vector3(x, 1.45, 0.122), "light_panel")
		jewel.material_override = glow
		_jewels.append(glow)
		box(Vector3(0.23, 0.06, 0.004), Vector3(x, 1.09, 0.122), "#e8e2cc r0.7")
		if NAMES[i].is_empty(): # Somebody has picked at it.
			box(Vector3(0.12, 0.026, 0.004), Vector3(x - 0.02, 1.095, 0.124), "#b9b09a r0.9")
			box(Vector3(0.05, 0.018, 0.004), Vector3(x + 0.06, 1.08, 0.124), "#a49a84 r0.9")
		else:
			words(NAMES[i], 0.036, Vector3(x, 1.09, 0.126), Color("#2b2d33"), "sign")
		var prompt := "Turn the sky to %s" % NAMES[i].to_lower() if not NAMES[i].is_empty() else "Throw the switch with no label"
		handle(prompt, Vector3(0.2, 0.44, 0.2), Vector3(x, 1.27, 0.16), func(_player: Player) -> void: throw(i)).name = "Hour%d" % i
	box(Vector3(0.06, 0.09, 0.01), Vector3(0.68, 0.95, 0.124), "#22242a r0.5")
	_cricket = pivot(Vector3(0.68, 0.95, 0.13))
	box(Vector3(0.014, 0.035, 0.02), Vector3(0, 0, 0.008), "#e8e2cc r0.4", _cricket)
	words("CRICKETS", 0.024, Vector3(0.5, 0.95, 0.123), Color("#e8e2cc"), "sign")
	_cricket_handle = handle("", Vector3(0.24, 0.14, 0.12), Vector3(0.6, 0.95, 0.15), func(_player: Player) -> void:
		var town := SuburbTown.of(self)
		town.memory["no_crickets"] = not town.memory.get("no_crickets", false)
		sound("switch", Vector3(0.68, 0.95, 0.1), -10.0)
		(town.get_parent().get_node(^"Sky") as SuburbSky).hear_crickets()
		_show())
	_cricket_handle.name = "Crickets"
	for x: float in [-0.6, 0.0, 0.6]: # Pipes for the wires.
		tube([Vector3(x, 1.7, 0.05), Vector3(x, 4.5, 0.05)], 0.018, "#8a8f92 r0.4 m0.7")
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
