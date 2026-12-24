extends Prop
## A stopwatch on its hook. F starts it, stops it and clears it.

const RIM := 0.032

var _hung: Node3D


func _ready() -> void:
	_hung = pivot(Vector3(0, 0.0, 0.012))
	_dress(_hung)
	GymOffer.add(self, Vector3(0.14, 0.2, 0.1), Vector3(0, 0.02, 0.02), _ask, _use)


func _ask() -> String:
	if _hung.visible:
		return "Take the stopwatch"
	return "Hang up the stopwatch" if Hands.has(self, "gym_stopwatch") else ""


func _use(player: Player) -> void:
	if _hung.visible:
		_hung.hide()
		var watch := Watch.new()
		_dress(watch.turner)
		watch.make_hands(self)
		Hands.of(player).take(watch)
	else:
		Hands.of(player).discard()
		_hung.show()
	sound("gym_training_pin", Vector3.ZERO, -14.0, 1.3)


## The case, facing +Z.
func _dress(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.cylinder(RIM + 0.003, 0.014, Vector3.ZERO, "#cfd2d6 r0.26 m0.5", Vector3(90, 0, 0), 28)
	made.cylinder(RIM, 0.0145, Vector3(0, 0, 0.0004), "#f1ece0 r0.6", Vector3(90, 0, 0), 28)
	made.cylinder(0.005, 0.014, Vector3(0, RIM + 0.009, 0), "#cfd2d6 r0.26 m0.5", Vector3.ZERO, 12)
	for i: int in 60:
		var turn := TAU * i / 60.0
		var long := 0.005 if i % 5 == 0 else 0.0025
		made.box(Vector3(0.0009 if i % 5 == 0 else 0.0004, long, 0.0002), Vector3(sin(turn), cos(turn), 0) * (RIM - 0.002 - long / 2.0) + Vector3(0, 0, 0.0078), "#1c2b4a r0.6", Vector3(0, 0, -rad_to_deg(turn)))
		if i % 10 == 0:
			made.text(str(i if i > 0 else 60), 0.0062, Vector3(sin(turn), cos(turn), 0) * (RIM - 0.011) + Vector3(0, 0, 0.0078), "#1c2b4a r0.6", "bold")
	made.text("LAPWING", 0.0036, Vector3(0, -0.008, 0.0078), "#e4572e r0.6", "round")
	part(made.build(), Vector3.ZERO, on)


class Watch extends Held:
	var turner := Node3D.new()
	var time := 0.0
	var state := 0 # Cleared, running, stopped.
	var _sweep: Node3D
	var _readout: Label3D

	func _init() -> void:
		super(&"gym_stopwatch", "Stopwatch", Vector3(0.08, 0.02, 0.08))
		verb = "Start"
		pose = Transform3D(Basis.from_euler(Vector3(-0.25, -0.2, 0.05)), Vector3(0.13, -0.1, -0.27))
		add_child(turner)
		on_use = _press
		set_process(false)

	func make_hands(by: Prop) -> void:
		_sweep = by.pivot(Vector3(0, 0, 0.0085), turner)
		by.box(Vector3(0.0009, 0.034, 0.0004), Vector3(0, 0.0105, 0), "#e4572e r0.5", _sweep)
		by.cylinder(0.002, 0.001, Vector3.ZERO, "#e4572e r0.5", _sweep).rotation.x = PI / 2.0
		_readout = by.words("0:00.0", 0.0075, Vector3(0, 0.0085, 0.008), Color("1c2b4a"), "bold", turner)

	func _press(player: Player) -> void:
		state = (state + 1) % 3
		if state == 0:
			time = 0.0
		elif state == 2:
			Captions.say(player, GymClub.written("track_lap", time))
		verb = ["Start", "Stop", "Clear"][state]
		set_process(state == 1)
		_show()
		Sounds.play(player.camera, "gym_training_tick", Vector3(0.1, -0.1, -0.3), -8.0)
		Hands.of(player).describe()

	func _process(delta: float) -> void:
		time += delta
		_show()

	func _show() -> void:
		_sweep.rotation.z = -TAU * snappedf(time, 0.2) / 60.0
		_readout.text = GymClub.written("track_lap", time)
