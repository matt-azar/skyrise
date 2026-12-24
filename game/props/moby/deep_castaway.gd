class_name MobyDeepCastaway
extends Prop
## What Pip saw: "the multitudinous, God-omnipresent, coral insects, that out of
## the firmament of waters heaved the colossal orbs", and a foot upon the treadle
## of the loom. The treadle goes by itself, slowly. The player may lend a foot.

const ORB_AT := Vector3(0, 3.28, 0.45)
const ORB_SIZE := 1.0
const PEDALS := Vector3(0, 0.2, 0.42)
const ROW_SECONDS := 5.0
const BY_ITSELF := 13.0

var rows := 0 # Laid by the player

var _orb: Node3D
var _coral: ShaderMaterial
var _treadles: Array[Node3D] = []
var _row := -1.0 # Seconds into the row now being laid
var _work := 0.2
var _wait := 4.0
var _age := 0.0
var _shown_work := -1.0


func _ready() -> void:
	MobyDeep.add(self, "loom")
	_orb = pivot(ORB_AT)
	_coral = MobyDeep.water("orb")
	MobyDeep.add(_orb, "orb", _coral)
	for x: float in [-0.13, 0.13]:
		var one := pivot(PEDALS + Vector3(x, 0, 0))
		one.rotation.x = -0.16
		MobyDeep.add(one, "treadle")
		_treadles.append(one)
	handle("Set a foot on the treadle", Vector3(0.6, 0.6, 0.6), Vector3(0, 0.35, -0.2), func(_player: Player) -> void:
		if _row < 0.0 or _row > 1.2:
			rows += 1
			press(1.0))
	MobyDeep.set_lamp(MobyDeep.Lamp.ORB, to_global(ORB_AT), 7.0, Vector3(0.34, 0.50, 0.62))
	remember()


func press(how: float) -> void:
	_row = 0.0
	_wait = BY_ITSELF
	_work = maxf(_work, how)
	var foot := _treadles[rows % 2]
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(foot, ^"rotation:x", 0.06, 0.5)
	tween.tween_property(foot, ^"rotation:x", -0.16, 1.4)
	sound("moby_deep_treadle", PEDALS, 0.0 if how >= 1.0 else -9.0)
	if how >= 1.0:
		sound("moby_deep_weave", ORB_AT, -2.0, pow(2.0, [0, 2, 4, 7, 9][rows % 5] / 12.0))
		if rows % 7 == 0:
			MobyDeep.ring(self, 0.8)


func _process(delta: float) -> void:
	var player := MobyDeep.player_near(self)
	if player == null or player.global_position.y > global_position.y + 5.0:
		return
	_age += delta
	_wait -= delta
	if _wait <= 0.0:
		press(0.45)
	if _row >= 0.0:
		_row += delta
		_coral.set_shader_parameter(&"course", _row / ROW_SECONDS * 2.6 - 1.3)
		if _row > ROW_SECONDS:
			_row = -1.0
	_work = lerpf(_work, 0.2, 1.0 - exp(-delta * 0.3))
	if absf(_work - _shown_work) > 0.004:
		_shown_work = _work
		_coral.set_shader_parameter(&"work", _work)
	# It heaves, and turns so slowly that only a patient eye would swear to it.
	_orb.position.y = ORB_AT.y + sin(_age * 0.35) * 0.05
	_orb.rotation.y = _age * 0.012
	_orb.scale = Vector3.ONE * (ORB_SIZE + minf(rows, 60) * 0.0008 + sin(_age * 0.35 + 0.8) * 0.006)


func capture() -> Dictionary:
	return {"rows": rows}


func restore(state: Dictionary) -> void:
	rows = int(state.get("rows", 0))
