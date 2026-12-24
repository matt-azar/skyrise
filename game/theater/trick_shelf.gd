class_name TrickShelf
extends Prop
## Miniatures from other pictures: a liner on a painted sea, a rocket and the
## moon it is not going to hit, and a spare monster, asleep.
##
## The shelves come from the prop's boxes. It stands against a wall, facing +Z.

const SEA := Vector3(0.0, 0.66, 0.02)
const SKY := Vector3(-0.44, 1.16, 0.0)
const BED := Vector3(0.44, 1.16, -0.03)
const BRASS := "#b78a48"
const COAT := "#6d5a72"

var _ship: Node3D
var _orbit: Node3D
var _lid: Node3D
var _pupil: Node3D
var _sleeper: TrickMonster
var _lids: MeshInstance3D
var _tweens: Dictionary[String, Tween] = {}


func _ready() -> void:
	_build_ship()
	_build_moon()
	_build_sleeper()
	handle("Rock the boat", Vector3(1.3, 0.4, 0.34), SEA + Vector3.UP * 0.2, func(_by: Player) -> void: _rock())
	handle("Launch the rocket", Vector3(0.8, 0.44, 0.34), SKY + Vector3.UP * 0.22, func(_by: Player) -> void: _launch())
	handle("Nudge it", Vector3(0.7, 0.36, 0.34), BED + Vector3.UP * 0.17, _nudge)
	Blocks.light_from_probes(self)


func _again(id: String) -> Tween:
	if _tweens.has(id) and _tweens[id].is_running():
		return null
	_tweens[id] = create_tween()
	return _tweens[id]


func _build_ship() -> void:
	var sea := TrickModel.new()
	sea.box(Vector3(1.2, 0.02, 0.27), SEA + Vector3.UP * 0.01, "#5a3a24")
	for row: int in 5: # Rows of cut-out waves.
		var outline := PackedVector2Array([Vector2(-0.58, 0.0)])
		for i: int in 47:
			var x := -0.58 + i * 1.16 / 46.0
			outline.append(Vector2(x, 0.03 + 0.014 * absf(sin(x * 27.0 + row * 1.3)) + row % 2 * 0.004))
		outline.append(Vector2(0.58, 0.0))
		sea.add(Shapes.prism(outline, 0.008, null), Transform3D(Basis.IDENTITY, SEA + Vector3(0, 0.018, 0.115 - row * 0.057)),
				["#35606a", "#2c515c", "#234550", "#2c515c", "#35606a"][row])
	sea.put(self)
	_ship = pivot(SEA + Vector3(0, 0.045, 0.0))
	var ship := TrickModel.new()
	var deck := PackedVector2Array()
	for i: int in 25: # The hull, seen from above.
		var x := lerpf(-0.42, 0.44, i / 24.0)
		deck.append(Vector2(x, 0.046 * pow(maxf(1.0 - pow(absf(x - 0.01) / 0.43, 3.6), 0.0), 0.6)))
	for i: int in range(24, -1, -1):
		deck.append(Vector2(deck[i].x, -deck[i].y - 0.0001))
	var flat := Basis(Vector3.RIGHT, PI / 2.0)
	ship.add(Shapes.prism(deck, 0.03, null), Transform3D(flat.scaled_local(Vector3(0.95, 0.9, 1)), Vector3(-0.004, 0.0, 0)), "#7a2226")
	ship.add(Shapes.prism(deck, 0.062, null), Transform3D(flat, Vector3(0, 0.046, 0)), "#1f2226")
	ship.add(Shapes.prism(deck, 0.006, null), Transform3D(flat.scaled_local(Vector3(1.004, 1.03, 1)), Vector3(0, 0.08, 0)), "#e8dfc6")
	ship.rounded(Vector3(0.56, 0.034, 0.066), 0.005, Vector3(-0.01, 0.1, 0), "#e8dfc6")
	ship.rounded(Vector3(0.44, 0.028, 0.058), 0.005, Vector3(0.0, 0.13, 0), "#e8dfc6")
	ship.rounded(Vector3(0.1, 0.028, 0.062), 0.005, Vector3(0.19, 0.156, 0), "#e8dfc6")
	for i: int in 3:
		var at := Vector3(0.1 - i * 0.125, 0.14, 0)
		ship.rod(0.048, 0.1, at + Vector3(-0.007, 0.05, 0), "#b0563a", Vector3(0, 0, 0.14))
		ship.rod(0.05, 0.022, at + Vector3(-0.015, 0.106, 0), "#1f2226", Vector3(0, 0, 0.14))
	for x: float in [-0.32, 0.33]:
		ship.bar(Vector3(x, 0.08, 0), Vector3(x - 0.02, 0.31, 0), 0.006, "#a9824f")
		ship.bar(Vector3(x - 0.018, 0.29, 0), Vector3(0.04 if x > 0 else -0.18, 0.235, 0), 0.0015, "#4b4a45")
		ship.bar(Vector3(x - 0.018, 0.29, 0), Vector3(x + signf(x) * 0.1, 0.085, 0), 0.0015, "#4b4a45")
	for side: float in [-1.0, 1.0]:
		for i: int in 5:
			ship.ball(Vector3(0.042, 0.016, 0.014), Vector3(-0.18 + i * 0.075, 0.125, side * 0.038), "#d3c18c")
	ship.put(_ship)
	var ports := TrickModel.new()
	for side: float in [-1.0, 1.0]:
		for i: int in 22:
			ports.rod(0.007, 0.004, Vector3(-0.26 + i * 0.024, 0.055, side * 0.0465), "#ffd9a0", Vector3(PI / 2.0, 0, 0), TrickModel.GLOW)
		for i: int in 16:
			ports.box(Vector3(0.012, 0.01, 0.003), Vector3(-0.24 + i * 0.03, 0.102, side * 0.0325), "#ffd9a0", Vector3.ZERO, TrickModel.GLOW)
	ports.put(_ship).visibility_range_end = 10.0


func _rock() -> void:
	var tween := _again("ship")
	if tween == null:
		return
	sound("creak", SEA, -12.0, 0.8)
	for i: int in 7:
		var fade := 1.0 - i / 7.0
		var way := 1.0 if i % 2 == 0 else -1.0
		tween.tween_property(_ship, "rotation", Vector3(way * 0.12, 0, -way * 0.07) * fade, 0.75).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_ship, "rotation", Vector3.ZERO, 0.6).set_trans(Tween.TRANS_SINE)


## A paper moon with a face that would rather be left alone.
func _build_moon() -> void:
	const PAPER := "#d9cfae"
	var middle := SKY + Vector3(0.06, 0.2, -0.02)
	var moon := TrickModel.new()
	moon.rod(0.16, 0.02, SKY + Vector3(0.06, 0.01, -0.02), "#5a3a24")
	moon.rod(0.02, 0.09, SKY + Vector3(0.06, 0.06, -0.02), BRASS, Vector3.ZERO, TrickModel.METAL)
	moon.ball(Vector3(0.25, 0.25, 0.23), middle, PAPER)
	moon.ball(Vector3(0.05, 0.075, 0.06), middle + Vector3(0.0, -0.012, 0.1), PAPER)
	for side: float in [-1.0, 1.0]:
		moon.ball(Vector3(0.075, 0.055, 0.04), middle + Vector3(side * 0.062, -0.034, 0.078), PAPER)
		moon.ball(Vector3(0.075, 0.018, 0.026), middle + Vector3(side * 0.05, 0.054, 0.096), PAPER, Vector3(0, side * 0.4, side * -0.22))
	moon.ball(Vector3(0.075, 0.014, 0.02), middle + Vector3(0.004, -0.066, 0.094), "#8a5a48", Vector3(0, 0, 0.12))
	moon.ball(Vector3(0.05, 0.02, 0.022), middle + Vector3(0, -0.077, 0.088), PAPER)
	for dent: Array in [[-0.085, 0.075, 0.034], [0.02, 0.105, 0.028], [0.092, 0.06, 0.02], [-0.09, -0.05, 0.026], [0.07, -0.085, 0.022]]:
		var way := Vector3(dent[0], dent[1], 0.0)
		way.z = sqrt(maxf(0.0156 - way.length_squared(), 0.0002)) * 0.92
		moon.add(Shapes.lathe(PackedVector2Array([Vector2(0.5, -0.1), Vector2(0.46, 0.14), Vector2(0.34, 0.12), Vector2(0.0, 0.02)]), null, 14),
				Transform3D(Basis(Quaternion(Vector3.UP, way.normalized())).scaled_local(Vector3.ONE * float(dent[2])), middle + way), "#c2b691")
	# The left eye never opens. The right one does.
	moon.ball(Vector3(0.05, 0.036, 0.03), middle + Vector3(-0.05, 0.027, 0.095), "#c9bd98")
	moon.box(Vector3(0.046, 0.003, 0.004), middle + Vector3(-0.05, 0.018, 0.1095), "#4a3f36", Vector3(0, -0.35, 0))
	moon.ball(Vector3(0.048, 0.034, 0.028), middle + Vector3(0.05, 0.027, 0.093), "#f3ecd8", Vector3.ZERO, TrickModel.METAL)
	moon.put(self)
	_pupil = pivot(middle + Vector3(0.05, 0.027, 0.1075))
	TrickModel.new().ball(Vector3(0.014, 0.018, 0.006), Vector3.ZERO, "#191410").put(_pupil)
	_lid = pivot(middle + Vector3(0.05, 0.027, 0.095))
	TrickModel.new().ball(Vector3(0.052, 0.038, 0.034), Vector3.ZERO, "#c9bd98").box(Vector3(0.046, 0.003, 0.004), Vector3(0, -0.009, 0.0155), "#4a3f36", Vector3(0, 0.3, 0)).put(_lid)
	# The rocket, on a wire arm that goes round behind.
	_orbit = pivot(middle)
	_orbit.rotation.y = -1.1
	var rocket := TrickModel.new()
	rocket.tube([Vector3(0, 0.15, 0), Vector3(0, 0.17, 0.06), Vector3(0, 0.15, 0.13), Vector3(0, 0.05, 0.165)], 0.0022, "#77756f", TrickModel.METAL)
	rocket.rod(0.014, 0.04, Vector3(0, 0.138, 0), BRASS, Vector3.ZERO, TrickModel.METAL)
	var place := Transform3D(Basis(Vector3.FORWARD, PI / 2.0 - 0.18), Vector3(0, 0.02, 0.17))
	rocket.add(Shapes.lathe(PackedVector2Array([Vector2(0, -0.075), Vector2(0.017, -0.075), Vector2(0.03, -0.045), Vector2(0.036, -0.01), Vector2(0.033, 0.025), Vector2(0.026, 0.045)]), null, 20), place, "#e8dfc6")
	rocket.add(Shapes.lathe(PackedVector2Array([Vector2(0.027, 0.044), Vector2(0.02, 0.062), Vector2(0.008, 0.08), Vector2(0.0, 0.1)]), null, 20), place, "#9c2b24", TrickModel.METAL)
	rocket.add(Shapes.lathe(PackedVector2Array([Vector2(0.0315, -0.043), Vector2(0.034, -0.04), Vector2(0.0365, -0.03), Vector2(0.0345, -0.028)]), null, 20), place, BRASS, TrickModel.METAL)
	rocket.add(Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.092), Vector2(0.02, -0.092), Vector2(0.013, -0.074)]), null, 16), place, "#3a3632", TrickModel.METAL)
	for i: int in 3:
		var fin := PackedVector2Array([Vector2(0.024, -0.02), Vector2(0.05, -0.05), Vector2(0.058, -0.1), Vector2(0.044, -0.082), Vector2(0.018, -0.07)])
		rocket.add(Shapes.prism(fin, 0.005, null), place * Transform3D(Basis(Vector3.UP, TAU * i / 3.0 + 0.5), Vector3.ZERO), "#9c2b24", TrickModel.METAL)
	for i: int in 3:
		rocket.add(Shapes.lathe(PackedVector2Array([Vector2(0.0, 0.004), Vector2(0.006, 0.004), Vector2(0.0095, 0.0)]), null, 12),
				place * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0.018 - i * 0.022, 0.0335 + (0.001 if i == 1 else 0.0))), BRASS if i != 1 else "#f0d9a0", TrickModel.METAL)
	rocket.put(_orbit)


## Three times round. The moon opens an eye to see what is going past.
func _launch() -> void:
	var tween := _again("rocket")
	if tween == null:
		return
	sound("foley_wind", SKY + Vector3.UP * 0.2, -20.0, 1.7)
	var from := -1.1
	_orbit.rotation.y = from
	tween.tween_method(func(turn: float) -> void:
		_orbit.rotation.y = from + turn
		var side := sin(_orbit.rotation.y)
		_pupil.position.x = SKY.x + 0.11 + clampf(side, -1.0, 1.0) * 0.012,
		0.0, TAU * 3.0, 7.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.parallel().tween_property(_lid, "rotation:x", -1.5, 0.35).set_delay(1.6)
	tween.parallel().tween_property(_lid, "scale", Vector3(1.0, 0.8, 0.75), 0.35).set_delay(1.6)
	tween.tween_interval(0.8)
	tween.tween_property(_lid, "rotation:x", 0.0, 0.9)
	tween.parallel().tween_property(_lid, "scale", Vector3.ONE, 0.9)


func _build_sleeper() -> void:
	var bed := TrickModel.new() # A folded dust sheet.
	bed.rounded(Vector3(0.62, 0.022, 0.29), 0.01, BED + Vector3(0, 0.011, 0.02), "#a79f8d")
	bed.rounded(Vector3(0.56, 0.02, 0.27), 0.009, BED + Vector3(0.01, 0.03, 0.015), "#b5ad9a")
	bed.put(self)
	_sleeper = TrickMonster.new(COAT)
	add_child(_sleeper)
	_sleeper.pose(PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 1]))
	_sleeper.get_node(^"Shadow").hide()
	_sleeper.scale = Vector3.ONE * 0.86
	_sleeper.position = BED + Vector3(0.13, 0.03, -0.01)
	_sleeper.rotation.y = -PI / 2.0 + 0.35
	_sleeper.body.position = Vector3(0, 0.115, 0)
	_sleeper.body.rotation = Vector3(1.32, 0, 0)
	_sleeper.neck.rotation = Vector3(-1.3, 0, 0.12)
	_sleeper.neck.position += Vector3(0, 0.0, 0.0)
	for i: int in 2:
		var side := -1.0 if i == 0 else 1.0
		_sleeper.legs[i].position = Vector3(side * 0.1, 0.075, -0.02)
		_sleeper.legs[i].rotation = Vector3(1.35, side * 0.4, 0)
		_sleeper.arms[i].rotation = Vector3(-2.5, 0, side * 0.35)
		_sleeper.elbows[i].rotation = Vector3(-0.3, 0, -side * 1.0)
	var shut := TrickModel.new()
	for side: float in [-1.0, 1.0]:
		shut.ball(Vector3(0.058, 0.058, 0.062), Vector3(side * 0.05, 0.118, 0.057), COAT)
		shut.box(Vector3(0.04, 0.0035, 0.004), Vector3(side * 0.05, 0.112, 0.0875), "#2a222c")
	_lids = shut.put(_sleeper.neck)
	bed = TrickModel.new() # A label on a string.
	bed.box(Vector3(0.075, 0.042, 0.002), BED + Vector3(0.2, 0.02, 0.166), "#d8caa4", Vector3(-0.3, 0, 0.08))
	bed.put(self)
	var label := words("SPARE", 0.017, BED + Vector3(0.2, 0.0205, 0.1675), Color(0.25, 0.1, 0.08), "typed")
	label.rotation = Vector3(-0.3, 0, 0.08)


## It opens its eyes, finds whoever did that, and thinks better of it.
func _nudge(by: Player) -> void:
	var tween := _again("sleeper")
	if tween == null:
		return
	var neck := _sleeper.neck
	var rest := neck.rotation
	var way := _sleeper.body.global_transform.affine_inverse() * by.camera.global_position - neck.position
	var facing := Basis.looking_at(-way.normalized(), _sleeper.body.global_basis.inverse() * Vector3.UP).get_euler()
	sound("creak", BED, -18.0, 0.7)
	tween.tween_property(neck, "rotation:x", rest.x - 0.08, 0.5)
	tween.tween_callback(_lids.hide)
	tween.tween_interval(0.35)
	tween.tween_property(neck, "quaternion", Quaternion.from_euler(facing), 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(1.7)
	tween.tween_property(neck, "quaternion", Quaternion.from_euler(rest), 1.1).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(_lids.show)
