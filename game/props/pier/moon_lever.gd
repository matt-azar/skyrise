extends Prop
## Sends the boats on. The little gears beside it turn while they go.

const SECONDS := 0.45

var _arm: Node3D
var _gears: Array[Node3D] = []


func _ready() -> void:
	_arm = pivot(Vector3(0, 1.17, 0))
	cylinder(0.014, 0.5, Vector3(0, 0.25, 0), "#8d8d88 r0.4 m0.7", _arm)
	ball(0.04, Vector3(0, 0.52, 0), "#8a2f28 r0.4", _arm)
	_arm.rotation.x = -0.45
	var wheel := PierMoonFlats.gear()
	for spot: Array in [[Vector3(-0.04, 1.03, 0.112), 0.15], [Vector3(0.068, 0.955, 0.112), 0.10]]:
		var gear := part(wheel, spot[0] as Vector3)
		gear.scale = Vector3.ONE * float(spot[1])
		_gears.append(gear)
	words("BOATS", 0.045, Vector3(0, 1.12, 0.102), Color("e2d2aa"), "sign")
	var use := handle("Send the boats on", Vector3(0.3, 0.75, 0.3), Vector3(0, 1.33, 0), _pull)
	use.name = "Lever"
	set_process(false)
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var ride := PierMoonRide.of(self)
	if ride != null:
		ride.ran.connect(set_process)


func _process(delta: float) -> void:
	_gears[0].rotation.z += delta * 1.6
	_gears[1].rotation.z -= delta * 2.4


func _pull(_player: Player) -> void:
	sound("pier_moon_lever", Vector3.UP, -6.0)
	var swing := create_tween().set_trans(Tween.TRANS_SINE)
	swing.tween_property(_arm, "rotation:x", 0.5, SECONDS * 0.7)
	swing.tween_property(_arm, "rotation:x", -0.45, SECONDS * 1.6)
	var ride := PierMoonRide.of(self)
	if ride != null:
		ride.send()
