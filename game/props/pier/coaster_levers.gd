extends Prop
## The operator's two levers: one sends the train or stops the chain, one is the brake.

const LEAN := 0.42 # Radians.

var send: Interactable
var brake: Interactable

var _send_arm: Node3D
var _brake_arm: Node3D
var _ride: PierCoasterRide


func _ready() -> void:
	_send_arm = _arm(-0.17, "pier_car_teal", "#a8874a r0.4 m0.6")
	_brake_arm = _arm(0.17, "pier_car_coral", "#7c2f26 r0.5")
	_brake_arm.rotation.x = LEAN
	words("GO", 0.085, Vector3(-0.17, 0.66, 0.217), Color("3d3128"), "sign")
	words("BRAKE", 0.085, Vector3(0.13, 0.66, 0.217), Color("3d3128"), "sign")
	words("PULL TO SEND.", 0.035, Vector3(0, 0.55, 0.217), Color("6a5644"), "sign_light")
	send = handle("Send the train", Vector3(0.28, 0.62, 0.42), Vector3(-0.17, 1.2, 0), _pull_send)
	brake = handle("Let off the brake", Vector3(0.28, 0.62, 0.42), Vector3(0.17, 1.2, 0), _pull_brake)
	FloorManager.when_complete(_find)


func _find() -> void:
	_ride = PierCoasterRide.of(self)
	if _ride != null:
		_ride.changed.connect(_describe)
		_describe()


func _describe() -> void:
	match _ride.state:
		PierCoasterRide.State.READY:
			send.prompt = "Send the train"
		_ when _ride.is_on_lift():
			send.prompt = "Start the chain" if _ride.chain_held else "Stop the chain"
		_:
			send.prompt = "The train is out"
	brake.prompt = "Let off the brake" if _ride.brake_on else "Set the brake"


func _pull_send(_player: Player) -> void:
	if _ride == null:
		return
	_pull(_send_arm, true)
	if _ride.state == PierCoasterRide.State.READY:
		_ride.send()
	elif _ride.is_on_lift():
		_ride.hold_chain(not _ride.chain_held)
	else:
		Captions.say(self, "The train will be back in about a minute.", 2.0)
	fact("coaster_lever")


func _pull_brake(_player: Player) -> void:
	if _ride == null:
		return
	_ride.set_brake(not _ride.brake_on)
	_pull(_brake_arm, false)
	Captions.say(self, "The train will stop here." if _ride.brake_on else "The train will go round again.", 2.5)


func _pull(arm: Node3D, returns: bool) -> void:
	sound("pier_coaster_lever", arm.position, -6.0)
	var tween := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if returns:
		tween.tween_property(arm, ^"rotation:x", LEAN, 0.25)
		tween.tween_property(arm, ^"rotation:x", -LEAN, 0.6).set_trans(Tween.TRANS_SINE)
	else:
		tween.tween_property(arm, ^"rotation:x", LEAN if _ride.brake_on else -LEAN, 0.35)


func _arm(x: float, paint: String, grip: String) -> Node3D:
	var arm := pivot(Vector3(x, 0.78, 0))
	box(Vector3(0.022, 0.56, 0.045), Vector3(0, 0.28, 0), paint, arm)
	cylinder(0.021, 0.17, Vector3(0, 0.62, 0), grip, arm)
	box(Vector3(0.012, 0.2, 0.012), Vector3(0, 0.5, 0.045), "#5d5750 r0.4 m0.7", arm) # The catch
	arm.rotation.x = -LEAN
	return arm
