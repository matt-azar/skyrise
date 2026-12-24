class_name LullCellarChute
extends Prop
## Where the bottles behind the bar go in a raid: down a chute, onto stones, and out through
## the drain. When the bar's lever is thrown there is a crash and a fresh pile to sweep up.

const SWEEPS := 4
const PIECES := 130
const PILE := Vector3(0.0, 0.0, 0.78)
const COLORS: Array[String] = ["#3f6a4a r0.06 a0.8", "#8a5a26 r0.06 a0.8", "#c9dcd8 r0.04 a0.55"]

var left := 2
var falls := 0

var _hiding := false
var _shards: Array[MultiMeshInstance3D] = []
var _handle: Interactable
var _flap: Node3D
var _next := 0


func _ready() -> void:
	remember()
	for color: String in COLORS:
		var some := MultiMeshInstance3D.new()
		some.multimesh = MultiMesh.new()
		some.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		some.multimesh.mesh = Shapes.prism(PackedVector2Array([Vector2(-0.02, -0.012), Vector2(0.017, -0.016), Vector2(0.024, 0.006), Vector2(-0.004, 0.02)]), 0.0032, Blocks.material(color))
		some.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		some.visibility_range_end = 14.0
		some.position = PILE
		add_child(some)
		_shards.append(some)
	_handle = handle("Sweep up the glass", Vector3(0.95, 0.08, 0.7), PILE + Vector3(0, 0.04, 0), _sweep)
	_flap = pivot(Vector3(0, 1.62, 0.37))
	var weld := BowlingAssembly.new()
	weld.box(Vector3(0.62, 0.5, 0.02), Vector3(0, -0.25, 0), "#3a3836 r0.6 m0.5")
	for x: float in [-0.27, 0.27]:
		weld.box(Vector3(0.04, 0.5, 0.012), Vector3(x, -0.25, 0.014), "#29282a r0.5 m0.5")
	part(weld.build(), Vector3.ZERO, _flap)
	handle("Look up the chute", Vector3(0.62, 0.5, 0.14), Vector3(0, 1.37, 0.4), func(_by: Player) -> void:
		_swing_flap()
		Captions.say(self, ["It comes down from under the bar. Somebody up there owes somebody down here a broom.", "Dark, and it smells like every drink at once.", "A cork goes by."][_next % 3])
		_next += 1)
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_raid)
		_hiding = club.hiding
	_scatter()


func _swing_flap() -> void:
	sound("jazz_cellar_flap", _flap.position, -9.0)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [-0.8, 0.25, -0.3, 0.1, 0.0]:
		tween.tween_property(_flap, ^"rotation:x", angle, 0.24)


func _raid(hiding: bool) -> void:
	if hiding == _hiding: # A save said so already.
		return
	_hiding = hiding
	if hiding:
		fall()


## A shelf of bottles comes down.
func fall() -> void:
	falls += 1
	left = SWEEPS
	_scatter()
	sound("jazz_cellar_crash", Vector3(0, 1.0, 0.4), 4.0)
	_swing_flap()
	var club := Lull.of(self)
	if club != null and club.player_place() == "cellar":
		Captions.say(self, "Twenty years of good intentions, all at once.")


func _sweep(_player: Player) -> void:
	if not Hands.has(self, "broom"):
		Captions.say(self, "Broken glass, green and brown. The broom is against the wall.")
		return
	left -= 1
	sound("jazz_cellar_sweep", PILE, -3.0, randf_range(0.92, 1.08))
	var broom := Hands.carried(self)
	var tween := broom.create_tween()
	tween.tween_property(broom, ^"rotation:z", 0.45, 0.16)
	tween.tween_property(broom, ^"rotation:z", -0.25, 0.2)
	tween.tween_property(broom, ^"rotation:z", 0.0, 0.16)
	_show()
	if left == 0:
		Captions.say(self, "All swept up. The drain takes the rest, and says nothing.")


func _scatter() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 11 + falls * 17
	for some: MultiMeshInstance3D in _shards:
		some.multimesh.instance_count = PIECES / _shards.size()
		for i: int in some.multimesh.instance_count:
			var out := absf(dice.randfn(0.0, 0.2))
			var angle := dice.randf() * TAU
			var size := dice.randf_range(0.6, 2.0) * (1.0 if out > 0.2 else 1.5)
			var turn := Basis.from_euler(Vector3(-PI / 2.0 + dice.randfn(0, 0.35), dice.randf() * TAU, dice.randf() * TAU)).scaled(Vector3.ONE * size)
			var up := 0.006 + maxf(0.11 - out * 0.5, 0.0) * dice.randf()
			some.multimesh.set_instance_transform(i, Transform3D(turn, Vector3(cos(angle) * out * 1.25, up, sin(angle) * out * 0.8)))
	_show()


func _show() -> void:
	for some: MultiMeshInstance3D in _shards:
		some.multimesh.visible_instance_count = some.multimesh.instance_count * left / SWEEPS
	_handle.enabled = left > 0
	_handle.collision_layer = Interactable.LAYER if left > 0 else 0


func capture() -> Variant:
	return {"left": left, "falls": falls, "hiding": _hiding}


func restore(state: Variant) -> void:
	left = clampi(int((state as Dictionary).get("left", 2)), 0, SWEEPS)
	falls = int((state as Dictionary).get("falls", 0))
	_hiding = bool((state as Dictionary).get("hiding", false))
	_scatter()
