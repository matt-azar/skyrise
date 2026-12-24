extends Prop
## A talking wheel for the very young. Pull the string and it lands on somebody.

const Kit := preload("res://game/props/mall/east15/kit.gd")
const Plush := preload("res://game/props/mall/east15/plush.gd")

const SAYS: Array[String] = ["COW", "DUCK", "SHEEP", "OWL", "GOAT", "HORSE", "FARMER", "PIG"]

var at := 0

var _arrow: Node3D
var _voice: Voice
var _pull: Node3D
var _spinning := false


func _ready() -> void:
	Kit.gather(self)
	var kit := Kit.new()
	var tints: Array[String] = ["#d8443c", "#f0b040", "#5aa860", "#6a3a8a", "#1f8a86", "#e07830", "#3a5fb0", "#d86c9c"]
	kit.rod(0.21, 0.05, Kit.turned(0, 0.23, 0, Vector3(90, 0, 0)), "#f0b040", -1.0, 28)
	for i: int in 8:
		var angle := TAU * i / 8.0
		var wedge: Array[Vector2] = [Vector2.ZERO]
		for n: int in 5:
			var a := angle + (n - 2) * TAU / 34.0
			wedge.append(Vector2(sin(a), cos(a)) * 0.19)
		kit.prism(wedge, 0.012, Kit.at(0, 0.23, 0.026), tints[i])
		kit.words(SAYS[i], "round", 0.021, 0.002, Kit.turned(sin(angle) * 0.13, 0.23 + cos(angle) * 0.13, 0.034, Vector3(0, 0, -rad_to_deg(angle))), "#fff8e8")
	part(kit.mesh(0.4), Vector3.ZERO)
	_arrow = pivot(Vector3(0, 0.23, 0.045))
	part(Shapes.prism(PackedVector2Array([Vector2(-0.012, -0.03), Vector2(0.012, -0.03), Vector2(0.012, 0.06), Vector2(0.028, 0.06), Vector2(0, 0.1), Vector2(-0.028, 0.06), Vector2(-0.012, 0.06)]), 0.01, Blocks.material("#fbf6ea r0.3")), Vector3.ZERO, _arrow)
	_pull = pivot(Vector3(0.225, 0.2, 0))
	cylinder(0.002, 0.06, Vector3(0, -0.03, 0), "#f4e3cc r0.8", _pull)
	ball(0.014, Vector3(0, -0.07, 0), "#d8443c r0.3", _pull)
	_voice = Voice.add_to(self, Vector3(0, 0.2, 0.05), -4.0)
	handle("Pull the string", Vector3(0.5, 0.46, 0.16), Vector3(0, 0.22, 0), func(_player: Player) -> void: _spin())


func _spin() -> void:
	if _spinning:
		return
	_spinning = true
	sound("mall_toys_wind", Vector3(0.2, 0.2, 0), -8.0, 0.8)
	var next := (at + 1 + randi() % 7) % 8
	var string := create_tween()
	string.tween_property(_pull, "scale:y", 4.0, 0.25)
	string.tween_property(_pull, "scale:y", 1.0, 1.6)
	var spin := create_tween()
	spin.tween_property(_arrow, "rotation:z", -TAU * (3 + next / 8.0), 1.7).from(-TAU * at / 8.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	at = next
	await spin.finished
	_voice.speak("mall_east15/barn_" + SAYS[at].to_lower())
	_spinning = false
