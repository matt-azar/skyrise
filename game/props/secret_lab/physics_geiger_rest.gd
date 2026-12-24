extends Prop
## Where the Geiger counter stands. Take it, and put it back.

var _counter: LabPhysicsGeiger
var _handle: Interactable


func _ready() -> void:
	_counter = LabPhysicsGeiger.new()
	_counter.is_on = false
	add_child(_counter)
	_counter.position = Vector3(0, 0.02, 0)
	_counter.set_process(false)
	_handle = handle("Take the Geiger counter", Vector3(0.18, 0.2, 0.28), Vector3(0, 0.1, 0), _use)
	LabPhysicsKit.label(self, "COUNTER.  PUT BACK.", 0.014, Vector3(0, 0.011, 0.171))


func _use(player: Player) -> void:
	sound("lab_physics_tap", Vector3.ZERO, -8.0)
	if _counter != null:
		var taken := _counter
		_counter = null
		taken.is_on = true
		taken.verb = "Switch off"
		taken.set_process(true)
		Hands.of(player).take(taken)
		_handle.prompt = "Put the counter back"
	elif Hands.has(self, "lab_physics_geiger"):
		_counter = Hands.of(player).give() as LabPhysicsGeiger
		add_child(_counter)
		_counter.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0))
		_counter.is_on = false
		_counter.rate = 0.0
		_counter.set_process(false)
		_handle.prompt = "Take the Geiger counter"
	else:
		Captions.say(self, "The counter's place. The counter is somewhere else.")
