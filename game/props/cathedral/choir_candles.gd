class_name CathedralChoirCandles
extends Prop
## The great candle stand at the crossing. One of its 24 candles burns for each duty
## in the verger's round book. When all of them do, the warm air turns the crown and
## its twelve boats, a lamp lights itself at the top, and somebody hums.

const RINGS: Array[Array] = [[12, 0.64, 1.22], [8, 0.42, 1.62], [4, 0.20, 1.98]] # As in tools/cathedral/choir_models.py
const CANDLE := 0.17
const LAMP := 2.345
const NEAR := 7.5
const TURN := 0.16 # Radians a second at full warmth.

var lit := 0
var is_home := false ## All of them have burned with somebody near.

var _crown: Node3D
var _flames: MultiMeshInstance3D
var _light: OmniLight3D
var _lamp_flame: MeshInstance3D
var _turning := 0.0
var _asked := 0
var _watch: Timer
var _here: Cathedral


func _ready() -> void:
	remember()
	_crown = pivot(Vector3.ZERO)
	_crown.add_child((load("res://art/models/cathedral/choir_crown.glb") as PackedScene).instantiate())
	_flames = MultiMeshInstance3D.new()
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = CathedralChoirFlames.mesh()
	many.instance_count = 24
	var i := 0
	for ring: Array in RINGS:
		for k: int in int(ring[0]):
			var turn := TAU * k / float(ring[0])
			many.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 1.25), Vector3(sin(turn) * float(ring[1]), float(ring[2]) + CANDLE, cos(turn) * float(ring[1]))))
			i += 1
	many.visible_instance_count = 0
	_flames.multimesh = many
	_flames.custom_aabb = AABB(Vector3(-0.8, 1.2, -0.8), Vector3(1.6, 1.3, 1.6))
	_flames.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	_flames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_crown.add_child(_flames)
	_lamp_flame = part(CathedralChoirFlames.mesh(), Vector3(0, LAMP, 0), _crown)
	_lamp_flame.scale = Vector3.ONE * 2.2
	_lamp_flame.visibility_range_end = 0.0
	_lamp_flame.hide()
	_light = lamp(Vector3(0, 1.95, 0), Color("ffb56b"), 0.0, 7.5)
	handle("Count the candles", Vector3(1.35, 1.3, 1.35), Vector3(0, 1.55, 0), func(_player: Player) -> void: _count())
	_watch = Timer.new()
	_watch.wait_time = 1.0
	_watch.timeout.connect(_look_round)
	add_child(_watch)
	set_process(false)
	FloorManager.when_complete(_join)


func _join() -> void:
	_here = Cathedral.of(self)
	if _here != null:
		_here.changed.connect(_show.bind(true))
		_here.restored.connect(_show.bind(false))
		_show(false)


## Lights a candle for each duty kept.
func _show(aloud: bool) -> void:
	var now := mini(_here.kept().size(), 24)
	if aloud and now > lit:
		sound("cathedral_choir_light", Vector3(0, 1.4, 0), 0.0)
	lit = now
	_flames.multimesh.visible_instance_count = lit
	_light.light_energy = 0.0 if lit == 0 else 0.25 + lit * 0.04
	if lit == 24:
		_watch.start()


func _count() -> void:
	if _here == null:
		return
	var left := Cathedral.ROUND.keys().filter(func(id: String) -> bool: return not _here.has_kept(id))
	if left.is_empty():
		Captions.say(self, "Twenty-four, and the lamp. Everyone is home.")
		return
	var next := String(left[_asked % left.size()])
	_asked += 1
	var many := "None of the 24 is lit." if lit == 0 else "%d of 24 %s." % [lit, "is lit" if lit == 1 else "are lit"]
	Captions.say(self, "%s Still dark: “%s”" % [many, Cathedral.ROUND[next]], 5.0)


## Waits for somebody to be near before the crown begins to turn.
func _look_round() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.global_position.distance_to(global_position) > NEAR:
		return
	_watch.stop()
	_come_home()


func _come_home() -> void:
	set_process(true)
	sound("cathedral_choir_hum", Vector3(0, 2.4, 0), 2.0)
	await get_tree().create_timer(2.5, false).timeout
	if not is_inside_tree():
		return
	_lamp_flame.show()
	_lamp_flame.scale = Vector3.ONE * 0.2
	create_tween().tween_property(_lamp_flame, ^"scale", Vector3.ONE * 2.2, 2.5)
	sound("cathedral_choir_chime", Vector3(0, LAMP, 0), -4.0)
	if not is_home:
		is_home = true
		Captions.say(self, "Twenty-four. For as long as they burn, everyone is home.", 6.0)


func _process(delta: float) -> void:
	_turning = move_toward(_turning, TURN, delta * 0.02)
	var before := _crown.rotation.y
	_crown.rotation.y = fposmod(before + _turning * delta, TAU)
	if _crown.rotation.y < before: # Once in each turn the empty boat comes round to the west.
		sound("cathedral_choir_chime", Vector3(0, LAMP, 0), -14.0)


func capture() -> Variant:
	return is_home


func restore(state: Variant) -> void:
	is_home = bool(state)
