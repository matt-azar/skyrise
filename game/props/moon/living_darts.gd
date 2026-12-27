extends Prop
## Darts where a dart hardly drops at all. The origin is on the wall, at the middle of the board.

const FROM := Vector3(0, -0.06, 2.35)
const SPEED := 5.2 # Harder than this and they'd be through the wall.
const G := 1.62
const ORDER: Array[int] = [20, 1, 18, 4, 13, 6, 10, 15, 2, 17, 3, 19, 7, 16, 8, 11, 14, 9, 12, 5]
const RADIUS := 0.17
const SLATE := Vector3(0.455, 0, 0.0305) ## The face of the slate in the right door. The case is in the data.

var best := 100
var score := 0
var thrown := 0
## Where the three landed, as [x, y].
var stuck: Array[Array] = [[0.031, 0.142], [-0.012, 0.081], [0.05, -0.06]]

var _station: PropStation
var _darts: Array[Node3D] = []
var _aim := Vector2.ZERO
var _clock := 0.0
var _flying := -1
var _speed := Vector3.ZERO
var _card: Label3D
var _mark: MeshInstance3D


func _ready() -> void:
	remember()
	_make_board()
	for i: int in 3:
		_darts.append(_make_dart())
	_mark = tube(_ring(0.006, 20), 0.0009, "#ffe2b0 g1.5")
	_mark.hide()
	words("THREE DARTS", 0.026, Vector3(SLATE.x, 0.17, SLATE.z), Color("e8e2d0"), "hand")
	words("Aim directly\nat the target.", 0.024, Vector3(SLATE.x, -0.14, SLATE.z), Color("e8e2d0"), "hand")
	_card = words("", 0.028, Vector3(SLATE.x, 0.03, SLATE.z), Color("e8e2d0"), "hand")
	_station = station("Play darts", "", Vector3(0.44, 0.44, 0.1), Vector3(0, 0, 0.06), FROM, Vector3.ZERO)
	_station.field_of_view = 30.0
	_station.began.connect(func() -> void:
		_aim = Vector2(0.03, 0.05)
		if _flying < 0:
			_collect()
		set_process(true))
	_station.pressed.connect(_on_pressed)
	_station.finished.connect(func() -> void: _mark.hide())
	set_process(false)
	_show()


func capture() -> Variant:
	return {"best": best, "stuck": stuck, "thrown": thrown, "score": score}


func restore(state: Variant) -> void:
	best = int(state.get("best", best))
	stuck.assign(state.get("stuck", stuck))
	thrown = int(state.get("thrown", 0))
	score = int(state.get("score", 0))
	_show()


static func points(at: Vector2) -> int:
	var out := at.length()
	if out <= 0.0065:
		return 50
	if out <= 0.016:
		return 25
	if out > RADIUS:
		return 0
	var number := ORDER[posmod(roundi(atan2(at.x, at.y) / (TAU / 20.0)), 20)] # Seen from the front.
	return number * (2 if out >= 0.159 else 3 if out >= 0.097 and out <= 0.108 else 1)


func _ring(radius: float, steps: int) -> Array[Vector3]:
	var points_round: Array[Vector3] = []
	for i: int in steps + 1:
		points_round.append(Vector3(sin(i * TAU / steps), cos(i * TAU / steps), 0) * radius)
	return points_round


func _make_board() -> void:
	cylinder(0.225, 0.03, Vector3(0, 0, 0.018), "#1a1a1a r0.9").rotation.x = PI / 2.0
	var bands: Array[Array] = [[0.016, 0.097, 0], [0.097, 0.108, 1], [0.108, 0.159, 0], [0.159, 0.17, 1]]
	var paints: Array[String] = ["#e2d6b4 r0.9", "#22221f r0.9", "#a8351f r0.85", "#3c6a3a r0.85"]
	for paint: int in 4:
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.BACK)
		for sector: int in 20:
			for band: Array in bands:
				if (2 if band[2] == 1 else 0) + (sector + (0 if band[2] == 1 else 1)) % 2 != paint:
					continue
				for step: int in 3:
					var a := (sector - 0.5 + step / 3.0) * TAU / 20.0
					var c := (sector - 0.5 + (step + 1) / 3.0) * TAU / 20.0
					var p := Vector3(sin(a), cos(a), 0)
					var q := Vector3(sin(c), cos(c), 0)
					for corner: Vector3 in [p * float(band[0]), p * float(band[1]), q * float(band[1]), p * float(band[0]), q * float(band[1]), q * float(band[0])]:
						tool.add_vertex(corner)
		tool.set_material(Blocks.material(paints[paint]))
		part(tool.commit(), Vector3(0, 0, 0.0345))
	cylinder(0.016, 0.002, Vector3(0, 0, 0.035), "#3c6a3a r0.85").rotation.x = PI / 2.0
	cylinder(0.0065, 0.003, Vector3(0, 0, 0.0355), "#a8351f r0.85").rotation.x = PI / 2.0
	# Wires between the beds.
	var wires := SurfaceTool.new()
	wires.begin(Mesh.PRIMITIVE_TRIANGLES)
	for radius: float in [0.0065, 0.016, 0.097, 0.108, 0.159, 0.17]:
		wires.append_from(Shapes.loose(Shapes.tube(PackedVector3Array(_ring(radius, 40)), 0.0006, null, 4)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0355)))
	for i: int in 20:
		var turn := (i + 0.5) * TAU / 20.0
		var way := Vector3(sin(turn), cos(turn), 0)
		wires.append_from(Shapes.loose(Shapes.tube(PackedVector3Array([way * 0.016, way * 0.172]), 0.0006, null, 4)), 0, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0355)))
	wires.set_material(Blocks.material("#b4b9bb r0.3 m0.8"))
	part(wires.commit(), Vector3.ZERO)
	for i: int in 20:
		var angle := i * TAU / 20.0
		words(str(ORDER[i]), 0.026, Vector3(sin(angle), cos(angle), 0) * 0.197 + Vector3(0, 0, 0.034), Color("e8e2d0"), "sign")


func _make_dart() -> Node3D:
	var dart := pivot(Vector3.ZERO) # Its point is the origin and it flies toward -Z.
	tube([Vector3(0, 0, 0.0), Vector3(0, 0, 0.03)], 0.001, "#b4b9bb r0.2 m0.9", dart)
	tube([Vector3(0, 0, 0.028), Vector3(0, 0, 0.08)], 0.0034, "#b08a3a r0.3 m0.8", dart)
	tube([Vector3(0, 0, 0.08), Vector3(0, 0, 0.125)], 0.0018, "#2a2d2e r0.5", dart)
	for i: int in 2:
		box(Vector3(0.034, 0.0012, 0.032), Vector3(0, 0, 0.135), "#d2571e r0.6", dart).rotation.z = i * PI / 2.0
	MoonLivingKit.Squash.parts(dart)
	return dart


func _collect() -> void:
	stuck.clear()
	thrown = 0
	score = 0
	_show()


func _show() -> void:
	for i: int in 3:
		if i < stuck.size():
			var out := Vector2(float(stuck[i][0]), float(stuck[i][1]))
			_darts[i].show()
			_darts[i].transform = Transform3D(Basis.from_euler(Vector3(-0.05, 0.04 * (i - 1), i)), Vector3(out.x, out.y, 0.026))
		elif i != _flying:
			_darts[i].hide()
	var worths := PackedStringArray()
	for i: int in mini(thrown, stuck.size()):
		worths.append(str(points(Vector2(float(stuck[i][0]), float(stuck[i][1])))))
	_card.text = "%s\nTotal:  %d\nBest:  %d" % [" + ".join(worths) if not worths.is_empty() else "--", score, best]
	_station.say_hint("[W] [A] [S] [D] or mouse  Aim   [Space]  %s   [Esc]  Leave" % ("Throw" if thrown < 3 else "Pull them out"))


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_aim += (event as InputEventMouseMotion).screen_relative * Vector2(1, -1) * 0.0006 * Settings.mouse_sensitivity
	elif event.is_action_pressed(&"fire") and _flying < 0:
		if thrown >= 3:
			sound("click", Vector3.ZERO, -12.0)
			_collect()
		else:
			throw_at(_wavering())


func _wavering() -> Vector2:
	return _aim + Vector2(sin(_clock * 1.1) + 0.5 * sin(_clock * 2.7), cos(_clock * 0.9) + 0.5 * sin(_clock * 2.3 + 1.0)) * 0.017


## Lets one go toward a point on the board.
func throw_at(goal: Vector2) -> void:
	_flying = thrown
	thrown += 1
	set_process(true)
	var dart := _darts[_flying]
	dart.show()
	dart.position = FROM + Vector3(0.12, -0.16, -0.3)
	var way := Vector3(goal.x, goal.y, 0.034) - dart.position
	var seconds := way.length() / SPEED
	_speed = way / seconds + Vector3(0, 0.5 * G * seconds, 0) # The hand allows for the drop by itself, so it lands where the ring was.
	sound("moon_living_whoosh", FROM, -14.0, 1.3)


func _process(delta: float) -> void:
	_clock += delta
	if _station.in_use():
		var stick := _station.stick()
		_aim = (_aim + Vector2(stick.x, -stick.y) * delta * 0.16).limit_length(0.3)
		var at := _wavering()
		_mark.position = Vector3(at.x, at.y, 0.05)
		_mark.visible = _flying < 0 and thrown < 3
	elif _flying < 0:
		set_process(false)
		return
	if _flying >= 0:
		_fly(delta)


func _fly(delta: float) -> void:
	var dart := _darts[_flying]
	var left := delta
	while left > 0.0:
		var step := minf(left, 0.01)
		left -= step
		_speed.y -= G * step
		dart.position += _speed * step
		if dart.position.z <= 0.03:
			break
	dart.basis = Basis.looking_at(_speed.normalized())
	if dart.position.z > 0.03:
		return
	var at := Vector2(dart.position.x, dart.position.y)
	_flying = -1
	stuck.append([snappedf(at.x, 0.001), snappedf(at.y, 0.001)])
	var worth := points(at)
	score += worth
	sound("moon_living_dart", Vector3(at.x, at.y, 0), -4.0, randf_range(0.92, 1.08))
	if thrown == 3:
		if score > best:
			best = score
		fact("moon_darts")
	_show()
