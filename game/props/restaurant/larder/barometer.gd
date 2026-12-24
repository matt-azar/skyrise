extends Prop
## A ship's barometer, with a thermometer under it. A tap on the glass moves the needle.
## What it says has less to do with the weather than it should.

const WORDS: Array[String] = ["STORM", "RAIN", "CHANGE", "FAIR", "VERY DRY"]
const SAYS: Array[String] = [
	"Storm. There is not a sound outside.", "Rain. Take a coat, if one of them is yours.", "Change. It has said that since the opening.",
	"Fair. Gaspard never trusted it when it was fair.", "Very dry. It may mean the cellar."]
const ORDER: Array[int] = [2, 3, 1, 2, 4, 0]

var taps := 0

var _needle: Node3D
var _mercury: MeshInstance3D


func _ready() -> void:
	remember()
	for i: int in WORDS.size():
		var a := (i - 2) * 0.66
		var word := words(WORDS[i], 0.0125, Vector3(sin(a) * 0.076, cos(a) * 0.076, 0.047), Color("1d1a18"), "deco")
		word.rotation.z = -a
	words("Holds at sea", 0.012, Vector3(0, -0.055, 0.047), Color("14565c"), "script")
	for i: int in 33:
		var a := (i - 16) * 0.09
		box(Vector3(0.0012, 0.008 if i % 4 == 0 else 0.005, 0.0008), Vector3(sin(a) * 0.096, cos(a) * 0.096, 0.0465), "#1d1a18 r0.8").rotation.z = -a
	_needle = pivot(Vector3(0, 0, 0.05))
	box(Vector3(0.003, 0.1, 0.0012), Vector3(0, 0.03, 0), "#1d1a18 r0.4", _needle)
	box(Vector3(0.012, 0.012, 0.0012), Vector3(0, -0.02, 0), "#1d1a18 r0.4", _needle).rotation.z = PI / 4.0
	cylinder(0.007, 0.004, Vector3.ZERO, "#b08a45 r0.3 m0.85", _needle).rotation.x = PI / 2.0
	_mercury = cylinder(0.0028, 0.05, Vector3(0, -0.3, 0.036), "#8c1f1c r0.3")
	handle("Tap the glass", Vector3(0.26, 0.26, 0.08), Vector3(0, 0, 0.04), func(_player: Player) -> void:
		taps += 1
		sound("restaurant_larder_tap_glass", Vector3(0, 0, 0.05), -6.0)
		Captions.say(self, SAYS[ORDER[taps % ORDER.size()]])
		_show(false))
	handle("Read the thermometer", Vector3(0.1, 0.24, 0.06), Vector3(0, -0.26, 0.03), func(_player: Player) -> void:
		var degrees := _degrees()
		Captions.say(self, "%d degrees. %s" % [degrees, "Somebody left the ice door open." if degrees < 34 else "Right for oysters, and for Gaspard."]))
	_show(true)
	Blocks.light_from_probes(self)


## Fahrenheit. An open ice door brings it down.
func _degrees() -> int:
	var chest := get_tree().get_first_node_in_group(RestLarderChest.GROUP) as RestLarderChest
	var now := 29 if chest != null and chest.open[0] else 36
	_mercury.scale.y = 1.0 if now > 30 else 0.7
	_mercury.position.y = -0.3 if now > 30 else -0.3075
	return now


func _show(instant: bool) -> void:
	var angle := -(ORDER[taps % ORDER.size()] - 2) * 0.66
	if instant:
		_needle.rotation.z = angle
		return
	var tween := create_tween()
	tween.tween_property(_needle, "rotation:z", angle + 0.12, 0.25).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_needle, "rotation:z", angle - 0.05, 0.2)
	tween.tween_property(_needle, "rotation:z", angle, 0.2)


func capture() -> Dictionary:
	return {"taps": taps}


func restore(state: Dictionary) -> void:
	taps = int(state.get("taps", 0))
	_show(true)
