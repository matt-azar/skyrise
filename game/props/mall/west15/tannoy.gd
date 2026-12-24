extends Prop
## The store's microphone. Whoever does the announcements has them ready.

const LINES: Array[String] = ["welcome", "hats", "fitting", "gift", "level", "mannequin", "closing"]

var _next := 0
var _voice: Voice
var _busy := false
var _light: MeshInstance3D


func _ready() -> void:
	tube([Vector3(0, 0.03, -0.02), Vector3(0, 0.14, -0.03), Vector3(0, 0.2, 0), Vector3(0, 0.225, 0.04)], 0.006, "chrome")
	ball(0.022, Vector3(0, 0.232, 0.055), "#1d1f24 r0.8")
	_light = cylinder(0.008, 0.006, Vector3(0.05, 0.05, 0.05), "#4a1414 r0.3")
	_voice = Voice.add_to(self, Vector3(1.5, 2.4, 0), 2.0)
	_voice.earshot = 22.0
	handle("Make an announcement", Vector3(0.24, 0.3, 0.22), Vector3(0, 0.13, 0.02), _speak)


func _speak(_player: Player) -> void:
	if _busy:
		return
	_busy = true
	(_light.mesh as CylinderMesh).material = Blocks.material("#ff4030 g2")
	sound("mall_w15_chime", Vector3(1.5, 2.4, 0), -8.0)
	await get_tree().create_timer(1.9, false).timeout
	if not is_inside_tree():
		return
	_voice.speak("mall_west15/" + LINES[_next % LINES.size()])
	_next += 1
	await _voice.said
	if not is_inside_tree():
		return
	sound("mall_w15_chime_end", Vector3(1.5, 2.4, 0), -10.0)
	(_light.mesh as CylinderMesh).material = Blocks.material("#4a1414 r0.3")
	_busy = false
