extends Prop
## A tapestry bell pull, and beside it the brass mouth of a speaking tube. Monsieur
## Anselme answers through it. Hang it on a wall; the origin is on the floor.

const LONG := 1.15
const TOP := 2.42
const TUBE := Vector3(0.24, 1.42, 0.1)
const LINES := 3

var rung := 0

var _cord: Node3D
var _voice: Voice
var _busy := false


func _ready() -> void:
	remember()
	_cord = pivot(Vector3(0, TOP, 0.035))
	rounded(Vector3(0.085, LONG, 0.012), 0.004, Vector3(0, -LONG / 2.0, 0), "rest_velvet_loose", _cord)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.043, 0, 0.004), Vector3(side * 0.043, -LONG, 0.004)], 0.004, "#b08a45 r0.34 m0.85", _cord)
	for i: int in 6: # Lilies, woven one above the other.
		for side: float in [-1.0, 0.0, 1.0]:
			var petal := part(Shapes.sphere(Vector3(0.012, 0.075, 0.004), Blocks.material("#b08a45 r0.34 m0.85"), 8), Vector3(side * 0.013, -0.13 - i * 0.175 + absf(side) * -0.008, 0.007), _cord)
			petal.rotation.z = -side * 0.42
	lathe([Vector2(0.004, -0.17), Vector2(0.027, -0.165), Vector2(0.022, -0.07), Vector2(0.012, -0.055), Vector2(0.02, -0.035), Vector2(0.016, -0.012), Vector2(0.004, 0)], Vector3(0, -LONG, 0), "#b08a45 r0.34 m0.85", _cord)
	handle("Ring for service", Vector3(0.18, 0.75, 0.14), Vector3(0, TOP - LONG + 0.12, 0.07), func(_player: Player) -> void: ring())
	_voice = Voice.add_to(self, TUBE + Vector3(0, 0, 0.1), -2.0)


func ring() -> void:
	if _busy:
		return
	_busy = true
	rung += 1
	var pull := create_tween()
	pull.tween_property(_cord, ^"position:y", TOP - 0.08, 0.16)
	pull.tween_callback(sound.bind("hotel_bell_far", Vector3(0, 1.5, 0.1), -6.0))
	pull.tween_property(_cord, ^"position:y", TOP, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var restaurant := Personne.of(self)
	if restaurant != null:
		restaurant.tell(&"bell", {"at": "salon"})
	await get_tree().create_timer(2.0, false).timeout
	_voice.speak("restaurant_salon/bell_%d" % ((rung - 1) % LINES + 1))
	await get_tree().create_timer(4.0, false).timeout
	_busy = false


func capture() -> Variant:
	return {"rung": rung}


func restore(state: Variant) -> void:
	rung = int((state as Dictionary).get("rung", 0))
