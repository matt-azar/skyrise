extends Prop
## A penny scale that needs no penny. It weighs the player, and everything they carry, and
## prints a card with their fortune.

const FACE := Vector3(0, 1.335, -0.028)
const STEP := 0.0118 # Radians for each pound.
const FORTUNES: Array[String] = [
	"You will be shown to a good table by somebody you cannot see.",
	"Order the sole. Do not ask why.",
	"A stranger has already paid for you. He always does.",
	"You will be remembered for how you folded your napkin.",
	"Somebody downstairs is cooking as if you mattered.",
	"The third star is only a matter of screws.",
	"You are lighter than you were at seven o'clock. Look for it in the cloakroom.",
	"Avoid parrots until Thursday.",
	"What you are looking for is in your other pocket. You have no other pocket.",
]

var weighed := 0

var _needle: Node3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 9:
		var turn := _angle(i * 50.0)
		words(str(i * 50), 0.024, FACE + Vector3(-sin(turn) * 0.135, cos(turn) * 0.135, 0.0), Color("2a2018"), "deco")
	words("Your weight\nand your fortune", 0.026, FACE + Vector3(0, -0.07, 0), Color("14565c"), "script").line_spacing = -14.0
	_needle = pivot(FACE + Vector3(0, 0, 0.004))
	box(Vector3(0.006, 0.13, 0.002), Vector3(0, 0.05, 0), "#7a2a22 r0.4", _needle)
	cylinder(0.012, 0.006, Vector3.ZERO, "#b99a55 r0.28 m0.9", _needle).rotation.x = PI / 2.0
	_needle.rotation.z = _angle(0.0)
	handle("Weigh yourself", Vector3(0.5, 0.95, 0.2), Vector3(0, 1.2, 0.02), _weigh)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return weighed


func restore(state: Variant) -> void:
	weighed = int(state)


func _angle(pounds: float) -> float:
	return (200.0 - pounds) * STEP


func _weigh(player: Player) -> void:
	if _busy:
		return
	_busy = true
	var held := Hands.of(player).item
	var pounds := 154.0 + (roundf(held.mass * 2.2) if held != null else 0.0)
	var hat := RestFoyerHat.worn(player)
	if hat == "diver": # Copper is heavy.
		pounds += 38.0
	var nobody := weighed % 4 == 2
	if nobody:
		pounds = 0.0
	sound("hotel_scale", Vector3(0, 1.2, 0), -6.0)
	var tween := create_tween()
	tween.tween_property(_needle, "rotation:z", _angle(pounds + 24.0), 0.45).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_needle, "rotation:z", _angle(pounds), 0.8).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(1.5, false).timeout
	var line := "You weigh nothing at all. Good evening, Monsieur Personne." if nobody else FORTUNES[(weighed - weighed / 4) % FORTUNES.size()]
	weighed += 1
	sound("hotel_card", Vector3(0, 1.0, 0.03), -8.0)
	Hands.of(player).take(_card("%d lb" % int(pounds), line))
	Captions.say(self, line, 5.0)
	var back := create_tween()
	back.tween_interval(1.2)
	back.tween_property(_needle, "rotation:z", _angle(0.0), 0.7).set_trans(Tween.TRANS_SINE)
	back.tween_callback(func() -> void: _busy = false)


func _card(weight: String, line: String) -> Held:
	var made := Held.new(&"fortune_card", "Fortune card", Vector3(0.1, 0.004, 0.062))
	box(Vector3(0.14, 0.0008, 0.086), Vector3.ZERO, "#f0e6cc r0.9", made)
	box(Vector3(0.13, 0.0009, 0.0012), Vector3(0, 0.0001, -0.013), "#14565c r0.8", made)
	for about: Array in [[weight, 0.017, -0.027, "deco"], [line, 0.0098, 0.014, "serif_italic"]]:
		var label := words(about[0], about[1], Vector3(0, 0.001, about[2]), Color("2a2018"), about[3], made)
		label.rotation.x = -PI / 2.0
		label.width = 0.128 / label.pixel_size
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.line_spacing = -8.0
	made.pose = Transform3D(Basis(Vector3.RIGHT, 1.3), Vector3(0, -0.085, -0.23))
	return made
