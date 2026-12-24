extends Prop
## A turnstile with three arms. It turns as somebody walks through, either way,
## and counts them. It has not lost count since 1961.

const HUB := Vector3(-0.345, 0.79, 0)
const AXLE := Vector3(0.57735, -0.8165, 0)
const REACH := 0.42 # How far from the arm a walker starts and stops pushing it.
const THIRD := TAU / 3.0

@export var count := 0
@export var label := "IN"

var _arms: Node3D
var _number: Label3D
var _walker: Node3D
var _from := 0.0
var _turned := 0.0
var _teeth := 0
var _spinning := false


func _ready() -> void:
	remember()
	_arms = pivot(HUB)
	var bars := BowlingAssembly.new()
	bars.ball(Vector3.ONE * 0.13, Vector3.ZERO, "#6d6f6c r0.4 m0.8")
	for way: Vector3 in [Vector3.RIGHT, Vector3(0, -0.7071, 0.7071), Vector3(0, -0.7071, -0.7071)]:
		bars.tube([way * 0.05, way * 0.62], 0.017, "#8c8d88 r0.35 m0.85")
		bars.ball(Vector3.ONE * 0.04, way * 0.62, "#a8874a r0.4 m0.8")
	part(bars.build(), Vector3.ZERO, _arms)
	box(Vector3(0.12, 0.05, 0.004), Vector3(-0.47, 1.075, 0.352), "#15130f r0.5")
	_number = words("", 0.045, Vector3(-0.47, 1.075, 0.3545), Color("efe2c0"), "typed")
	var name_ := words(label, 0.11, Vector3(-0.47, 0.62, 0.4015), Color("e2d2aa"), "deco")
	name_.visibility_range_end = 14.0
	var top := words("COUNT", 0.018, Vector3(-0.47, 1.108, 0.353), Color("2a1c12"), "sign")
	top.visibility_range_end = 6.0
	handle("Push the turnstile", Vector3(0.62, 0.2, 0.2), Vector3(-0.02, 0.79, 0), func(_player: Player) -> void: _push())
	var lane := Area3D.new()
	lane.name = "Lane"
	lane.collision_layer = 0
	lane.collision_mask = 4 # The player's
	add_child(lane)
	Blocks.add_shape(lane, "Shape", Vector3(0.62, 1.4, 0.9), Vector3(0.0, 0.8, 0))
	lane.body_entered.connect(func(body: Node3D) -> void:
		if body is Player and not _spinning:
			_walker = body
			_from = signf(to_local(body.global_position).z)
			_teeth = 0
			set_process(true))
	lane.body_exited.connect(func(body: Node3D) -> void:
		if body == _walker:
			_walker = null)
	set_process(false)
	_show()
	PierStoryModels.fade(self, 16.0)


func capture() -> Variant:
	return count


func restore(state: Variant) -> void:
	count = int(state)
	_show()


func _show() -> void:
	_number.text = " ".join(("%04d" % (count % 10000)).split(""))


func _process(delta: float) -> void:
	var share := 0.0
	if _walker != null:
		var z := to_local(_walker.global_position).z * _from
		share = clampf((REACH - z) / (REACH * 2.0), 0.0, 1.0)
	elif _turned < 0.5:
		share = move_toward(_turned, 0.0, delta * 4.0) # Backed out: the arm swings home.
	if share >= 1.0 or (_walker == null and _turned >= 0.5):
		_pass()
		_from = -_from # They are on the other side now.
		_turned = 0.0
		_teeth = 0
		_arms.basis = Basis.IDENTITY
		set_process(_walker != null)
		return
	_turned = share
	_arms.basis = Basis(AXLE, -_from * THIRD * smoothstep(0.0, 1.0, share))
	if int(share * 4.0) != _teeth:
		_teeth = int(share * 4.0)
		sound("pier_story_ratchet", HUB, -8.0, randf_range(0.95, 1.05))
	if _walker == null and share <= 0.0:
		set_process(false)


func _pass() -> void:
	count += 1
	sound("pier_story_turnstile", HUB, -3.0, randf_range(0.97, 1.03))
	var roll := create_tween()
	roll.tween_property(_number, "scale:y", 0.1, 0.06)
	roll.tween_callback(_show)
	roll.tween_property(_number, "scale:y", 1.0, 0.09)
	var pier := Pier.of(self)
	if pier != null:
		pier.tell(&"counted", {"way": label, "count": count})


## Oil from the workshop stops the squeal. The count is not for sale.
func _push() -> void:
	if Hands.has(self, "pier_oil"):
		sound("pier_story_oil", HUB, -6.0)
		Captions.say(self, "It takes the oil and keeps the count.")
	if _spinning or _turned > 0.05:
		return
	_spinning = true
	set_process(false)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_method(func(angle: float) -> void: _arms.basis = Basis(AXLE, angle), 0.0, -THIRD, 0.5)
	await tween.finished
	_arms.basis = Basis.IDENTITY
	_pass()
	_spinning = false
	set_process(_walker != null)
