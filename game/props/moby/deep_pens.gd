class_name MobyDeepPens
extends Prop
## Four beds of sea pens. Touch one and it lights, and the others answer in
## turn across the dark. The origin is the plan's.

const BEDS: Array[Vector3] = [Vector3(-10.2, 0, 5.4), Vector3(9.5, 0, 10.2), Vector3(-18.2, 0, 6.9), Vector3(12.9, 0, 12.9)]
const STAY := 26.0 # Seconds they stay awake
const SPEED := 6.0 # Metres a second that an answer travels

var awake := Vector4.ZERO

var _pens: ShaderMaterial
var _tweens: Array[Tween] = [null, null, null, null]


func _ready() -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 58
	var places: Array[Transform3D] = []
	var luck: Array[Color] = []
	for bed: int in BEDS.size():
		for i: int in 17:
			var way := Vector2.from_angle(dice.randf() * TAU) * sqrt(dice.randf()) * 0.95
			var size := dice.randf_range(0.65, 1.5)
			places.append(Transform3D(Basis(Vector3.UP, dice.randf() * TAU).scaled(Vector3.ONE * size), BEDS[bed] + Vector3(way.x, 0.03, way.y)))
			luck.append(Color(bed, dice.randf(), dice.randf(), 0))
		handle("Touch the sea pens", Vector3(1.6, 0.9, 1.6), BEDS[bed] + Vector3(0, 0.45, 0), func(_player: Player) -> void: touch(bed))
	_pens = MobyDeep.water("thing", {&"patches": true, &"sway": 0.07})
	MobyDeep.many(self, MobyDeep.mesh("sea_pen"), _pens, places, luck, AABB(Vector3(-20, 0, 2), Vector3(35, 2, 13)))


func touch(bed: int) -> void:
	_wake(bed, true)
	for other: int in BEDS.size():
		if other != bed:
			var wait := BEDS[bed].distance_to(BEDS[other]) / SPEED
			create_tween().tween_callback(_wake.bind(other, false)).set_delay(wait)


func _wake(bed: int, touched: bool) -> void:
	sound("moby_deep_pens", BEDS[bed] + Vector3.UP * 0.5, -4.0 if touched else -10.0, [1.0, 1.122, 0.841, 1.335][bed])
	if _tweens[bed] != null:
		_tweens[bed].kill()
	_tweens[bed] = create_tween()
	_tweens[bed].tween_method(_set_awake.bind(bed), awake[bed], 1.0 if touched else 0.7, 0.7)
	_tweens[bed].tween_method(_set_awake.bind(bed), 1.0 if touched else 0.7, 0.0, STAY).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)


func _set_awake(now: float, bed: int) -> void:
	awake[bed] = now
	_pens.set_shader_parameter(&"awake", awake)
	# There is one lamp for each pair, so it goes to the brighter bed.
	var twin := bed ^ 1
	if awake[twin] <= now or now > 0.95:
		var slot := MobyDeep.Lamp.NEAR_PENS if bed < 2 else MobyDeep.Lamp.FAR_PENS
		MobyDeep.set_lamp(slot, to_global(BEDS[bed] + Vector3.UP * 0.5), 5.0 if now > 0.0 else 0.0, Vector3(0.05, 0.30, 0.42) * now)
