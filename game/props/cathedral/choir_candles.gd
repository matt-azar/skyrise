class_name CathedralChoirCandles
extends Prop
## The great candle stand at the crossing. One of its 24 candles burns for each duty in
## the verger's round book. When all of them do, the visitor can light the large one in
## the middle, which is the Christmas candle.

const RINGS: Array[Array] = [[12, 0.64, 1.22], [8, 0.42, 1.62], [4, 0.20, 1.98]] # As in tools/cathedral/choir_models.py
const CANDLE := 0.17
const MIDDLE := 2.575 # The wick of the large candle.

var lit := 0
var is_crowned := false ## The large candle burns.

var _flames: MultiMeshInstance3D
var _light: OmniLight3D
var _middle: MeshInstance3D
var _count_them: Interactable
var _asked := 0
var _here: Cathedral


func _ready() -> void:
	remember()
	add_child((load("res://art/models/cathedral/choir_crown.glb") as PackedScene).instantiate())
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
	add_child(_flames)
	_middle = part(CathedralChoirFlames.mesh(), Vector3(0, MIDDLE, 0))
	_middle.scale = Vector3.ONE * 1.8
	_middle.visibility_range_end = 0.0
	_light = lamp(Vector3(0, 1.95, 0), Color("ffb56b"), 0.0, 7.5)
	_count_them = handle("", Vector3(1.35, 1.3, 1.35), Vector3(0, 1.55, 0), func(_player: Player) -> void: _use())
	_show(0)
	FloorManager.when_complete(_join)


func _join() -> void:
	_here = Cathedral.of(self)
	if _here != null:
		_here.changed.connect(_follow.bind(true))
		_here.restored.connect(_follow.bind(false))
		_follow(false)


## Lights a candle for each duty kept.
func _follow(aloud: bool) -> void:
	var now := mini(_here.kept().size(), 24)
	if aloud and now > lit:
		sound("cathedral_choir_light", Vector3(0, 1.4, 0), 0.0)
	_show(now)


func _show(now: int) -> void:
	lit = now
	_flames.multimesh.visible_instance_count = lit
	_middle.visible = is_crowned and lit == 24
	_light.light_energy = 0.0 if lit == 0 else 0.25 + lit * 0.04 + (0.2 if is_crowned else 0.0)
	_count_them.prompt = "Light the Christmas candle" if lit == 24 and not is_crowned else "Count the candles"


func _use() -> void:
	if _here == null:
		return
	if lit == 24:
		if not is_crowned:
			is_crowned = true
			sound("cathedral_choir_light", Vector3(0, MIDDLE, 0), 0.0)
			_show(lit)
			_middle.scale = Vector3.ONE * 0.2
			create_tween().tween_property(_middle, ^"scale", Vector3.ONE * 1.8, 1.2)
		Captions.say(self, "All 24 candles are lit, and so is the Christmas candle.", 5.0)
		return
	var left := Cathedral.ROUND.keys().filter(func(id: String) -> bool: return not _here.has_kept(id))
	var next := String(left[_asked % left.size()])
	_asked += 1
	var many := "None of the 24 is lit." if lit == 0 else "%d of 24 %s." % [lit, "is lit" if lit == 1 else "are lit"]
	Captions.say(self, "%s Next in the round book: %s" % [many, Cathedral.ROUND[next]], 5.0)


func capture() -> Variant:
	return is_crowned


func restore(state: Variant) -> void:
	is_crowned = bool(state)
	_show(lit)
