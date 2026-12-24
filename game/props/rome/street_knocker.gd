class_name RomeStreetKnocker
extends Prop
## A shut door with a bronze ring to knock with. Whoever is behind it has something to
## say, though never the same thing twice running. The words are in
## data/julius_caesar/street_doors.json.

const WORDS := "res://data/julius_caesar/street_doors.json"
const AT := Vector3(0, 1.32, 0.05)

@export var who := "baker"

var knocks := 0

var _ring: Node3D
var _busy := false
var _voice: Voice


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.008), Vector2(0.045, 0.016), Vector2(0.03, 0.034), Vector2(0, 0.04)], AT, "#7a5a30 r0.4 m0.8", Vector3(90, 0, 0), 20)
	part(made.build(), Vector3.ZERO)
	_ring = pivot(AT + Vector3(0, 0, 0.034))
	var ring := BowlingAssembly.new()
	var path: Array[Vector3] = []
	for i: int in 17:
		var turn := TAU * i / 16.0
		path.append(Vector3(sin(turn) * 0.05, -0.052 + cos(turn) * 0.052, 0.004))
	ring.tube(path, 0.0075, "#8f6d3a r0.35 m0.85")
	ring.ball(Vector3.ONE * 0.026, Vector3(0, -0.104, 0.004), "#8f6d3a r0.35 m0.85")
	part(ring.build(), Vector3.ZERO, _ring)
	handle("Knock", Vector3(0.36, 0.5, 0.2), AT + Vector3(0, -0.05, 0.06), func(_player: Player) -> void: knock())
	_voice = Voice.add_to(self, Vector3(0, 1.5, -0.2), -2.0)


func knock() -> void:
	if _busy:
		return
	_busy = true
	var tween := create_tween()
	for i: int in 3:
		tween.tween_property(_ring, "rotation:x", -0.75, 0.11)
		tween.tween_property(_ring, "rotation:x", 0.0, 0.07)
		tween.tween_callback(func() -> void: sound("rome_street_knock", AT, -7.0, randf_range(0.96, 1.04)))
	await get_tree().create_timer(1.5, false).timeout
	var answers: Array = Building.read_json(WORDS)[who]
	var answer: Dictionary = answers[knocks % answers.size()]
	knocks += 1
	if answer.has("sound"):
		sound(String(answer.sound), Vector3(0, 1.2, -0.3), float(answer.get("volume", -8.0)), float(answer.get("pitch", 1.0)))
		await get_tree().create_timer(0.7, false).timeout
	if answer.has("voice"):
		_voice.speak("rome_street/" + String(answer.voice))
	else:
		Captions.say(self, String(answer.text))
	await get_tree().create_timer(0.8, false).timeout
	_busy = false


func capture() -> Variant:
	return knocks


func restore(state: Variant) -> void:
	knocks = int(state)
