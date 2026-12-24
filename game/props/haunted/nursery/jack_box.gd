class_name HauntedJackBox
extends HauntedNursery
## A jack-in-the-box. The tune ends, and nothing comes out. He takes his time,
## and he would rather you were not looking.

const STEP: Array[int] = [0, 0, 2, 2, 4, 7, 4, 0, 0, 0, 2, 2, 4, 0, 0, 0, 2, 2, 4, 7, 4, 0, 9, 2, 5, 4, 0]
const LAST := 22 # "Pop!"

var turned := 0
var is_out := false

var _lid: Node3D
var _jack: Node3D
var _doll: HauntedDoll
var _crank: Node3D
var _handle: Interactable
var _waiting := 0.0


func _ready() -> void:
	var colors: Array[String] = ["#7a2622 r0.5", "#28455a r0.5", "#a8802e r0.5", "#2c4a34 r0.5"]
	var root := pivot(Vector3.ZERO)
	for i: int in 4:
		var side := pivot(Vector3.ZERO, root)
		side.rotation.y = i * PI / 2.0
		rounded(Vector3(0.2, 0.2, 0.012), 0.004, Vector3(0, 0.1, 0.094), colors[i], side)
		for edge: float in [-1.0, 1.0]:
			box(Vector3(0.2, 0.012, 0.003), Vector3(0, 0.1 + edge * 0.088, 0.1015), "haunted_brass", side)
			box(Vector3(0.012, 0.2, 0.003), Vector3(edge * 0.093, 0.1, 0.1015), "haunted_brass", side)
		part(HauntedShapes.prism(_star(), 0.003, Blocks.material("#d8b464 r0.5")), Vector3(0, 0.1, 0.1015), side)
	fuse(root)
	_lid = pivot(Vector3(0, 0.2, -0.096))
	rounded(Vector3(0.206, 0.014, 0.206), 0.004, Vector3(0, 0.007, 0.096), "#7a2622 r0.5", _lid)
	ball(0.012, Vector3(0, 0.018, 0.18), "haunted_brass", _lid)
	_crank = pivot(Vector3(0.102, 0.1, 0))
	tube([Vector3.ZERO, Vector3(0.03, 0, 0), Vector3(0.032, 0.05, 0), Vector3(0.05, 0.052, 0)], 0.004, "haunted_brass", _crank)
	ball(0.011, Vector3(0.056, 0.052, 0), "#1c1512 r0.3", _crank)
	_jack = pivot(Vector3(0, 0.02, 0))
	var spring: Array[Vector3] = []
	for i: int in 61:
		spring.append(Vector3(cos(i * 0.62) * 0.05, i * 0.0042, sin(i * 0.62) * 0.05))
	tube(spring, 0.004, "haunted_iron", _jack)
	_doll = HauntedDoll.make(_jack, Vector3(0, 0.06, 0), {"face": "smile", "boy": true, "hair": "short", "hair_color": "b8432a", "dress": "6c2a5c", "print": "stripe", "cap": "a8802e", "eyes": "green", "arms": "wide", "sits": true, "size": 0.86})
	_handle = handle("Turn the crank", Vector3(0.3, 0.26, 0.24), Vector3(0.02, 0.12, 0), _use)
	_pose(0.0)


func _use(_by: Player) -> void:
	if is_out:
		is_out = false
		turned = 0
		sound(N + "spring", Vector3.ZERO, -14.0, 1.5)
		_pose(0.0)
		_handle.prompt = "Turn the crank"
		return
	if _waiting > 0.0:
		say("It is wound as far as it goes.")
		return
	for i: int in 4: # Four notes to a turn.
		if turned >= STEP.size():
			break
		create_tween().tween_property(_crank, ^"rotation:x", _crank.rotation.x + PI / 2.0, 0.2)
		if turned == LAST:
			_almost()
			return
		sound(N + "tine", Vector3(0, 0.1, 0), -8.0, pow(2.0, STEP[turned] / 12.0))
		turned += 1
		if not await pause(0.27):
			return


## The tune stops where it should pop.
func _almost() -> void:
	_waiting = 5.0
	sound(N + "clunk", Vector3(0, 0.1, 0), -10.0)
	if await pause(1.2):
		say("Nothing.", 2.0)


func _process(delta: float) -> void:
	if _waiting > 0.0:
		_waiting -= delta
		if _waiting <= 0.0:
			var there := house()
			var is_free := there == null or not there.is_watched(to_global(Vector3(0, 0.2, 0)))
			if is_free:
				pop()
			else:
				_waiting = 0.4
	if is_out and away() < 7.0:
		var player := get_tree().get_first_node_in_group(&"player") as Player
		if player != null and not is_watched(Vector3(0, 0.4, 0)):
			_doll.look_toward(player.camera.global_position)
		_jack.rotation.z = sin(Time.get_ticks_msec() * 0.004) * 0.05


func pop() -> void:
	_waiting = 0.0
	is_out = true
	_handle.prompt = "Push him back in"
	sound(N + "spring", Vector3(0, 0.3, 0), 0.0)
	create_tween().tween_method(_pose, 0.0, 1.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	fact("haunted_jack_box")


func _pose(now: float) -> void:
	_lid.rotation.x = -1.9 * clampf(now * 1.4, 0.0, 1.0)
	_jack.scale.y = lerpf(0.06, 1.0, now) if now < 0.99 else 1.0
	_jack.visible = now > 0.01


static func _star() -> PackedVector2Array:
	var made := PackedVector2Array()
	for i: int in 10:
		made.append(Vector2.from_angle(PI / 2.0 + i * PI / 5.0) * (0.05 if i % 2 == 0 else 0.021))
	return made
