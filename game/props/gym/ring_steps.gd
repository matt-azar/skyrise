class_name GymRingSteps
extends GymRingProp
## Painted feet on the floor teach a box step. Each foot lights when it is stood
## on in its turn, and plays the next note of a waltz.

## Where each step goes, and which foot. They run in the order they are danced.
const STEPS: Array[Array] = [[Vector2(-0.16, -0.42), 0], [Vector2(0.5, -0.42), 1], [Vector2(0.2, -0.42), 0], [Vector2(0.5, 0.42), 1], [Vector2(-0.16, 0.42), 0], [Vector2(0.16, 0.42), 1]]
const TUNE: Array[float] = [1.0, 1.26, 1.5, 0.9439, 1.1892, 1.4142, 0.8409, 1.0595, 1.26, 0.75, 0.9439, 1.1225]

var next := 0
var boxes := 0

var _paint: Array[StandardMaterial3D] = []
var _light: Array[float] = []


func _ready() -> void:
	for i: int in STEPS.size():
		var at: Vector2 = STEPS[i][0]
		var side := -1.0 if STEPS[i][1] == 0 else 1.0
		var paint := StandardMaterial3D.new()
		paint.albedo_color = Color("1f57b8") if side < 0.0 else Color("7fb9e0")
		paint.roughness = 0.5
		paint.emission_enabled = true
		paint.emission = Color("ffd27a")
		paint.emission_energy_multiplier = 0.0
		_paint.append(paint)
		_light.append(0.0)
		var sole := PackedVector2Array()
		var heel := PackedVector2Array()
		for k: int in 22:
			var angle := TAU * k / 22.0
			var wide := 0.047 + 0.004 * sin(angle)
			sole.append(Vector2(cos(angle) * wide - side * 0.008 * sin(angle), 0.055 + sin(angle) * 0.088))
			heel.append(Vector2(cos(angle) * 0.034, -0.09 + sin(angle) * 0.04))
		var foot := part(joined([[Shapes.prism(sole, 0.003, paint), Vector3.ZERO], [Shapes.prism(heel, 0.003, paint), Vector3.ZERO]]), Vector3(at.x, 0.002, at.y))
		foot.rotation = Vector3(-PI / 2.0, 0, 0)
		foot.scale = Vector3(1.25, 1.25, 1.0)
		var number := words(str(i + 1), 0.07, Vector3(at.x, 0.005, at.y - 0.068), Color("f1ece0"), "round")
		number.rotation.x = -PI / 2.0
	var title := words("THE BOX STEP", 0.11, Vector3(0.17, 0.004, 0.72), Color("1f57b8"), "round")
	title.rotation.x = -PI / 2.0
	wake_within(1.8)


func is_busy() -> bool:
	return _light.max() > 0.01


func _process(delta: float) -> void:
	var who := player()
	if who != null and who.is_on_floor() and who.station == null:
		var at := to_local(who.global_position)
		if at.y < 0.3 and Vector2(at.x, at.z).distance_to(STEPS[next][0]) < 0.2:
			land()
	for i: int in _light.size():
		var hint := 0.22 if i == next and how_far() < 1.6 else 0.0
		_light[i] = maxf(move_toward(_light[i], hint, delta * 1.1), 0.0)
		_paint[i].emission_energy_multiplier = _light[i]


func land() -> void:
	_light[next] = 1.6
	sound(S + "step", Vector3(STEPS[next][0].x, 0.1, STEPS[next][0].y), -5.0, TUNE[(boxes % 2) * 6 + next])
	next = (next + 1) % STEPS.size()
	if next > 0:
		return
	boxes += 1
	fact("gym_ring_steps")
	if boxes == 1:
		tell("That was a waltz. Go round again.", 3.0)
	elif boxes == 4:
		tell("You lead very well.", 3.0)
