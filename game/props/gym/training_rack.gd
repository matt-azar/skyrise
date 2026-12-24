class_name GymRack
extends Prop
## A rack of dumbbells, kettlebells or medicine balls. Each place says what
## belongs in it, and takes back only that.

@export_enum("dumbbell", "kettlebell", "ball") var stock := "dumbbell"

const SETS: Dictionary[String, Array] = {
	"dumbbell": [5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0, 45.0, 50.0],
	"kettlebell": [18.0, 26.0, 35.0, 44.0], "ball": [6.0, 8.0, 10.0, 12.0],
}

var _things: Array[Node3D] = []


func _ready() -> void:
	var weights := SETS[stock]
	var tags := BowlingAssembly.new()
	for i: int in weights.size():
		var pounds: float = weights[i]
		var at := _place(i)
		var spot := pivot(at)
		_things.append(spot)
		match stock:
			"dumbbell": # A pair, handles pointing out of the rack.
				spot.rotation.x = 0.26
				for side: float in [-1.0, 1.0]:
					part(GymIron.bell(stock, pounds), Vector3(side * 0.098, 0, 0), spot).rotation.y = PI / 2.0
				tags.text(str(int(pounds)), 0.032, Vector3(at.x, at.y - 0.047, 0.2065 if at.y > 0.6 else 0.3365), "#1c2b4a r0.6", "bold")
				GymOffer.add(self, Vector3(0.36, 0.2, 0.36), at + Vector3(0, 0.07, 0.02), _ask.bind(i), _use.bind(i))
			"kettlebell":
				part(GymIron.bell(stock, pounds), Vector3.ZERO, spot)
				GymOffer.add(self, Vector3(0.27, 0.36, 0.3), at + Vector3(0, 0.16, 0), _ask.bind(i), _use.bind(i))
			_:
				part(GymIron.bell(stock, pounds), Vector3.ZERO, spot).rotation = Vector3(0.5, 0.0, 0.0)
				GymOffer.add(self, Vector3(0.3, 0.3, 0.34), at + Vector3(0, 0.12, 0), _ask.bind(i), _use.bind(i))
	if stock == "dumbbell":
		part(tags.build(), Vector3.ZERO)


## Where each thing stands, matching the shelves in tools/floors/gym_training.py.
func _place(i: int) -> Vector3:
	match stock:
		"dumbbell":
			return Vector3((i % 5 - 2) * 0.46, 0.79 if i < 5 else 0.4, -0.03 if i < 5 else 0.1)
		"kettlebell":
			return Vector3((i - 1.5) * 0.29, 0.32, 0)
	return Vector3((i % 2 - 0.5) * 0.36, 0.86 if i < 2 else 0.4, 0)


func _id(i: int) -> String:
	return "gym_%s:%d" % [stock, int(SETS[stock][i])]


func _title(i: int) -> String:
	return "%d lb %s" % [int(SETS[stock][i]), {"dumbbell": "dumbbells", "kettlebell": "kettlebell", "ball": "medicine ball"}[stock]]


func _ask(i: int) -> String:
	if _things[i].visible:
		return "Pick up the " + _title(i)
	return "Put back the " + _title(i) if Hands.has(self, _id(i)) else ""


func _use(player: Player, i: int) -> void:
	if _things[i].visible:
		_things[i].hide()
		Hands.of(player).take(_hold(i))
		sound("gym_training_stack" if stock != "ball" else "gym_training_catch", _things[i].position, -12.0, 1.2)
	elif Hands.has(self, _id(i)):
		Hands.of(player).discard()
		_things[i].show()
		sound("gym_training_plate" if stock != "ball" else "gym_training_thud", _things[i].position, -12.0, 1.25)


func _hold(i: int) -> Held:
	var pounds: float = SETS[stock][i]
	if stock == "ball":
		return GymMedicineBall.held(pounds, _id(i), _title(i))
	var held := Exercise.new()
	held.setup(stock, pounds, _id(i), _title(i))
	return held


## Dumbbells to curl, or a kettlebell to swing.
class Exercise extends Held:
	var count := 0
	var _kind := ""
	var _pounds := 0.0
	var _arms: Array[Node3D] = []
	var _phase := 0.0
	var _busy := false

	func setup(kind: String, pounds: float, new_id: String, new_title: String) -> void:
		_kind = kind
		_pounds = pounds
		id = StringName(new_id)
		title = new_title
		verb = "Curl" if kind == "dumbbell" else "Swing"
		mass = pounds * GymIron.POUND * (2.0 if kind == "dumbbell" else 1.0)
		size = Vector3(0.4, 0.12, 0.2) if kind == "dumbbell" else Vector3(0.2, 0.28, 0.2)
		pose = Transform3D(Basis.IDENTITY, Vector3(0, -0.42, -0.5))
		on_use = _start
		for side: float in ([-1.0, 1.0] if kind == "dumbbell" else [0.0]):
			var arm := Node3D.new()
			arm.position = Vector3(side * 0.24, 0, 0)
			add_child(arm)
			_arms.append(arm)
			var node := MeshInstance3D.new()
			node.mesh = GymIron.bell(kind, pounds)
			arm.add_child(node)
		set_process(false)

	func _start(player: Player) -> void:
		if _busy:
			return
		_busy = true
		_phase = 0.0
		count += 1
		set_process(true)
		Sounds.play(player.camera, "gym_training_breath", Vector3(0, -0.2, -0.2), -16.0, randf_range(0.95, 1.1))
		if count % 5 == 0:
			Captions.say(player, "%d." % count if count < 20 else "%d. Tomi would write that down." % count, 1.6)

	func _process(delta: float) -> void:
		_phase += delta / (0.95 + _pounds * 0.012)
		var up := sin(minf(_phase, 1.0) * PI)
		for i: int in _arms.size():
			if _kind == "dumbbell":
				_arms[i].position.y = up * 0.34
				_arms[i].position.z = up * 0.05 - sin(minf(_phase, 1.0) * TAU) * 0.07
				_arms[i].rotation.x = up * 0.9
			else: # Back between the knees, then out to eye height.
				var swing := sin(clampf(_phase * 1.25 - 0.25, 0.0, 1.0) * PI)
				var back := sin(clampf(_phase * 4.0, 0.0, 1.0) * PI)
				_arms[i].position = Vector3(0, swing * 0.36 - back * 0.1, -swing * 0.22 + back * 0.25)
				_arms[i].rotation.x = swing * 1.2 - back * 0.4
		if _phase >= 1.0:
			_busy = false
			set_process(false)
			for arm: Node3D in _arms:
				arm.position = Vector3(arm.position.x, 0, 0)
				arm.rotation = Vector3.ZERO
