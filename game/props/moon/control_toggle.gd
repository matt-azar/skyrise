class_name MoonControlToggle
extends Node3D
## A bat switch on a panel, with its label above and a lamp. It faces +Z.

signal flipped(on: bool)

const SIZE := 1.5 # Beside a real one, for a finger in a glove.

var on := false
var prompt := ""

var _bat: Node3D
var _bulb: MeshInstance3D
var _use: Interactable


static func add(to: Prop, panel: Node3D, label: String, at: Vector3, now: bool, tell: Callable) -> MoonControlToggle:
	var made := MoonControlToggle.new()
	made.name = label.to_pascal_case()
	made.prompt = label.capitalize()
	made.position = at
	panel.add_child(made)
	MoonControlParts.add(to, "nut", Vector3.ZERO, made, SIZE)
	made._bat = to.pivot(Vector3(0, 0, 0.007), made)
	MoonControlParts.add(to, "bat", Vector3.ZERO, made._bat, SIZE)
	made._bulb = MoonControlParts.add(to, "jewel_off", Vector3(0, 0.043, 0), made)
	to.words(label, 0.0165, Vector3(0, 0.066, 0.004), Color("eef0ea"), "sign", made)
	made._use = to.handle("", Vector3(0.085, 0.13, 0.08), Vector3(0, 0.012, 0.03), func(_who: Player) -> void:
		to.sound("moon_control_toggle", to.to_local(made.global_position), -5.0, randf_range(0.95, 1.06))
		made.flip(not made.on)
		made.flipped.emit(made.on), made)
	made.flipped.connect(tell)
	made.flip(now)
	return made


## Moves it without telling anyone.
func flip(now: bool) -> void:
	on = now
	_bat.rotation.x = -0.45 if on else 0.45
	_bulb.mesh = MoonControlParts.mesh("jewel_on" if on else "jewel_off")
	_use.prompt = "%s: turn %s" % [prompt, "off" if on else "on"]
