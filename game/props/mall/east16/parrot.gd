extends Prop
## A perch that repeats things. It copies the last noise it heard, and when it
## has heard nothing it says something of its own.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const LINES := 14

@export var perch := Vector3(0, 1.55, 0)

var said := 0

var _voice: Voice
var _swing: Node3D
var _push := 0.0
var _clock := 0.0
var _wait := 6.0
var _busy := false
var _feather: MeshInstance3D


func _ready() -> void:
	add_to_group(&"mall_parrot")
	_swing = pivot(perch + Vector3(0, 0.42, 0))
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0, 0), Vector3(side * 0.14, -0.1, 0), Vector3(side * 0.16, -0.42, 0)], 0.006, "brass", _swing)
	cylinder(0.013, 0.4, Vector3(0, -0.42, 0), "wood", _swing).rotation.z = PI / 2
	for side: float in [-1.0, 1.0]:
		cylinder(0.03, 0.05, Vector3(side * 0.16, -0.4, 0.02), ["#1f8a86 r0.4", "#d86c9c r0.4"][0 if side < 0 else 1], _swing)
	_voice = Voice.add_to(self, perch, -2.0)
	_voice.earshot = 7.0
	handle("Say hello", Vector3(0.46, 0.5, 0.3), perch + Vector3(0, 0.12, 0), func(_player: Player) -> void: speak("parrot_0" if said % 3 == 0 else "parrot_%d" % (1 + said % (LINES - 1))))
	handle("Offer a seed", Vector3(0.2, 0.2, 0.2), Vector3(0.2, 1.0, 0.12), _offer)
	_feather = part(Shapes.prism(PackedVector2Array([Vector2(0, -0.05), Vector2(0.011, -0.01), Vector2(0.008, 0.035), Vector2(0, 0.05), Vector2(-0.009, 0.03), Vector2(-0.01, -0.01)]), 0.001, Blocks.material("#2fa84a r0.7")), Vector3(0.1, 0.04, 0.18))
	_feather.rotation.x = -PI / 2


func speak(line: String) -> void:
	if _voice.is_speaking():
		return
	said += 1
	_push = 0.16
	_voice.speak("mall_east16/" + line)
	_wait = randf_range(25.0, 45.0)


## Something in the shop made a noise. It says it back, a little worse.
func heard(id: String) -> void:
	if _busy or not is_inside_tree():
		return
	_busy = true
	_wait = 20.0
	await get_tree().create_timer(randf_range(1.6, 2.4), false).timeout
	_push = 0.12
	for i: int in 2:
		sound(id, perch, -7.0, 1.45 - i * 0.1)
		await get_tree().create_timer(0.55, false).timeout
	_busy = false


func _offer(_player: Player) -> void:
	sound("crunch", perch, -8.0, 1.7)
	_push = 0.2
	Captions.say(self, ["Taken, very gently.", "Half of it comes back.", "It says thank you in your voice."][said % 3])
	said += 1


func _process(delta: float) -> void:
	if not Stock.near(self, 9.0):
		return
	_clock += delta
	_push = move_toward(_push, 0.02, delta * 0.03)
	_swing.rotation.x = sin(_clock * 3.4) * _push
	_feather.position.y = 0.012
	_wait -= delta
	if _wait < 0.0:
		var line := "parrot_%d" % (randi() % LINES)
		if Facts.has("item_read:mall_east16/quiet_end") and not Facts.has("mall_east16.parrot"):
			line = "parrot_page"
			Facts.put("mall_east16.parrot")
		speak(line)


func goodbye() -> void:
	_voice.quiet()
	speak("parrot_adopt")
