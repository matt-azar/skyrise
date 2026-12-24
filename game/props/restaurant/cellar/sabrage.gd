class_name RestCellarSabrage
extends Prop
## Opening champagne with a saber. Choose a bottle, turn it until a seam lies on top, lay the
## blade nearly flat, and run it to the lip in one stroke. The collars go on a board.

enum Stage { CHOOSE, TURN, ANGLE, STROKE, FLYING, POUR }

const TOP := 0.9
const LIE := Vector3(-0.16, 1.1, 0.12) ## The foot of the bottle while it is worked on.
const LEAN := deg_to_rad(76.0) ## From upright, toward the right.
const LIP := 0.292
const SEAM_MISS := deg_to_rad(15.0)
const FLAT := Vector2(deg_to_rad(9.0), deg_to_rad(33.0)) ## Blade angles that slide.
const CLEAN := 0.45 ## Seconds from the shoulder to the lip.
const SLOTS := 18
const HINTS: Array[String] = [
	"[A] [D]  Look along the bottles      [Space] or click  Take one      [Esc]  Leave",
	"Mouse or [A] [D]  Turn the bottle until a seam is on top      [Space] or click  Hold it there",
	"Mouse or [W] [S]  Lay the blade nearly flat      [Space] or click  Good",
	"Sweep the mouse to the right, all the way to the lip, or press [Space]",
	"", "[Space] or click  Take the glass      [Esc]  Leave it",
]

var collars: Array = [] ## The ids of the bottles opened, oldest first.
var stage := Stage.CHOOSE
var chosen := 0
var turn := 0.0
var angle := deg_to_rad(55.0)

var _station: PropStation
var _bucket: Array[Node3D] = []
var _bottle: Node3D
var _spin: Node3D
var _head: Node3D
var _saber: Node3D
var _glint: MeshInstance3D
var _glass: RestCellarGlass
var _foam: CPUParticles3D
var _hiss: AudioStreamPlayer3D
var _slide := 0.0
var _took := 0.0 # Seconds since the blade left the shoulder.
var _sweeping := false
var _board: MultiMeshInstance3D
var _count: Label3D


func _ready() -> void:
	remember()
	var champagnes: Array = RestCellarThings.data().champagnes
	for i: int in champagnes.size():
		var one := pivot(Vector3(-0.71 + (i % 2) * 0.15, TOP + 0.06, -0.1 + (i / 2) * 0.13))
		one.rotation = Vector3(0.1 - 0.2 * (i / 2), 0, 0.12 - 0.24 * (i % 2))
		_draw_bottle(one, champagnes[i].foil)
		_bucket.append(one)
	await FloorManager.breathe(self)
	_bottle = pivot(LIE)
	_bottle.rotation.z = -LEAN
	_spin = pivot(Vector3.ZERO, _bottle)
	_saber = pivot(Vector3.ZERO)
	_draw_saber()
	_glint = ball(0.006, Vector3.ZERO, "#fff6dc g4", _bottle)
	_glass = RestCellarGlass.new("flute")
	_glass.position = Vector3(0.5, TOP, 0.12)
	add_child(_glass)
	_foam = CPUParticles3D.new()
	_foam.emitting = false
	_foam.one_shot = true
	_foam.amount = 70
	_foam.lifetime = 0.9
	_foam.explosiveness = 0.35
	_foam.direction = Vector3(0, 1, 0)
	_foam.spread = 16.0
	_foam.initial_velocity_min = 0.6
	_foam.initial_velocity_max = 2.1
	_foam.gravity = Vector3(0, -5.0, 0)
	_foam.scale_amount_min = 0.4
	_foam.scale_amount_max = 1.3
	_foam.mesh = Shapes.sphere(Vector3.ONE * 0.012, Blocks.material("#fbf5e4 r0.6 g0.1"), 6)
	_foam.position.y = 0.26
	_bottle.add_child(_foam)
	_hiss = loop("loop_restaurant_cellar_foam", LIE + Vector3(0.25, 0.1, 0), -12.0)
	_make_board()
	_station = station("Open a bottle with the saber", HINTS[0], Vector3(1.6, 0.7, 0.6), Vector3(0, 1.1, 0.1), Vector3(-0.05, 1.62, 0.86), Vector3(-0.03, 1.02, 0.05))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_press)
	set_process(false)
	_rest()


func _draw_bottle(root: Node3D, foil: String, headless := false) -> void:
	RestCellarThings.turned(root, [Vector2(0, 0), Vector2(0.04, 0), Vector2(0.044, 0.008), Vector2(0.044, 0.15), Vector2(0.036, 0.185), Vector2(0.019, 0.235), Vector2(0.0155, 0.262), Vector2(0, 0.262)], "#26402a r0.1")
	RestCellarThings.turned(root, [Vector2(0.0445, 0.04), Vector2(0.0445, 0.125)], "#efe6cf r0.8")
	RestCellarThings.turned(root, [Vector2(0.0448, 0.1), Vector2(0.0448, 0.112)], foil + " r0.35 m0.5")
	for side: float in [-1.0, 1.0]: # The seams, where the two halves of the mold met.
		tube([Vector3(0, 0.127, side * 0.044), Vector3(0, 0.15, side * 0.0445), Vector3(0, 0.185, side * 0.0365), Vector3(0, 0.235, side * 0.0195), Vector3(0, 0.262, side * 0.016)] as Array[Vector3], 0.0016, "#86a582 r0.15 g0.12", root)
	if not headless:
		_draw_head(root, foil)


func _draw_head(root: Node3D, foil: String) -> void:
	RestCellarThings.turned(root, [Vector2(0.0155, 0.262), Vector2(0.0205, 0.264), Vector2(0.0205, 0.276), Vector2(0.0165, 0.279), Vector2(0.016, LIP), Vector2(0, LIP)], "#26402a r0.1")
	RestCellarThings.turned(root, [Vector2(0.012, LIP), Vector2(0.0165, LIP + 0.012), Vector2(0.015, LIP + 0.026), Vector2(0, LIP + 0.03)], foil + " r0.35 m0.5")


## The grip is at the origin and the blade runs along +X, edge toward -Z.
func _draw_saber() -> void:
	var steel := Blocks.material("#d7dbdc r0.14 m0.95")
	var outline := PackedVector2Array()
	for i: int in 13:
		var t := i / 12.0
		outline.append(Vector2(0.07 + t * 0.5, 0.018 * sin(t * PI * 0.55)))
	for i: int in 13:
		var t := 1.0 - i / 12.0
		outline.append(Vector2(0.07 + t * 0.5, 0.018 * sin(t * PI * 0.55) - 0.024 * (1.0 - pow(t, 5.0)) - 0.001))
	var blade := RestCellarThings.meshed(_saber, Shapes.prism(outline, 0.003, steel))
	blade.rotation.x = -PI / 2.0
	tube([Vector3(-0.055, 0, 0), Vector3(0, 0.004, 0), Vector3(0.06, 0, 0)] as Array[Vector3], 0.012, "#2a1a14 r0.5", _saber)
	tube([Vector3(0.066, 0, -0.03), Vector3(0.064, 0, 0.0), Vector3(0.06, 0, 0.03), Vector3(0.02, 0, 0.05), Vector3(-0.04, 0, 0.034), Vector3(-0.06, 0, 0.0)] as Array[Vector3], 0.005, "#b08a45 r0.3 m0.85", _saber)
	ball(0.014, Vector3(-0.064, 0, 0), "#b08a45 r0.3 m0.85", _saber)


func _make_board() -> void:
	var ring := Shapes.lathe(PackedVector2Array([Vector2(0.012, 0), Vector2(0.021, 0.001), Vector2(0.021, 0.013), Vector2(0.017, 0.016), Vector2(0.0165, 0.028), Vector2(0.012, 0.028)]), Blocks.material("#3f6a48 r0.08"), 14)
	_board = MultiMeshInstance3D.new()
	_board.multimesh = MultiMesh.new()
	_board.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	_board.multimesh.mesh = ring
	_board.multimesh.instance_count = SLOTS
	for i: int in SLOTS:
		_board.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(-0.375 + (i % 6) * 0.15, 1.83 - (i / 6) * 0.13, -0.425)))
	_board.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_board)
	_count = words("", 0.05, Vector3(0, 1.47, -0.427), Color("e8d29a"), "hand")
	_show_board()


func _show_board() -> void:
	_board.multimesh.visible_instance_count = mini(collars.size(), SLOTS)
	_count.text = "Room for the first" if collars.is_empty() else "%d gone without their hats" % collars.size() if collars.size() > 1 else "One gone without her hat"


func capture() -> Dictionary:
	return {"collars": collars}


func restore(state: Dictionary) -> void:
	collars = Array(state.get("collars", [])).duplicate()
	_show_board()


# --- Using it


func _begin() -> void:
	set_process(true)
	if stage != Stage.POUR:
		_go(Stage.CHOOSE)


func _end() -> void:
	set_process(false)
	if stage != Stage.POUR and stage != Stage.FLYING:
		_rest()


## Everything back in its place.
func _rest() -> void:
	stage = Stage.CHOOSE
	_bottle.visible = false
	_glint.visible = false
	_hiss.stop()
	_glass.fill(0.0, Color.WHITE)
	for i: int in _bucket.size():
		_bucket[i].visible = true
		_bucket[i].position.y = TOP + 0.06
	_saber.transform = Transform3D(Basis.from_euler(Vector3(0, 0.12, 0)), Vector3(0.02, TOP + 0.03, 0.3))


func _go(to: Stage) -> void:
	stage = to
	_station.say_hint(HINTS[to])
	match to:
		Stage.CHOOSE:
			_rest()
			_look_along(0)
		Stage.TURN:
			_bottle.visible = true
			_saber.transform = Transform3D(Basis.from_euler(Vector3(0, 0.12, 0)), Vector3(0.02, TOP + 0.03, 0.3))
		Stage.ANGLE, Stage.STROKE:
			_slide = 0.0
			_took = 0.0
			_sweeping = false
	_glint.visible = false
	_place()


func _look_along(step: int) -> void:
	chosen = posmod(chosen + step, _bucket.size())
	for i: int in _bucket.size():
		_bucket[i].position.y = TOP + (0.14 if i == chosen else 0.06)
	var facts: Dictionary = RestCellarThings.data().champagnes[chosen]
	Captions.say(self, "%s. %s" % [facts.name, facts.about], 5.0)
	if step != 0:
		sound("hotel_clink", _bucket[chosen].position, -18.0, randf_range(0.7, 0.9))


func _press(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		match stage:
			Stage.TURN:
				turn += motion.relative.x * 0.006
			Stage.ANGLE:
				angle = clampf(angle + motion.relative.y * 0.004, 0.0, deg_to_rad(70.0))
			Stage.STROKE:
				_slide = clampf(_slide + motion.relative.x * 0.0022, 0.0, 1.0)
		return
	if event.is_echo():
		return
	if stage == Stage.CHOOSE and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		_look_along(1 if event.is_action_pressed(&"right") else -1)
	elif event.is_action_pressed(&"fire") or event.is_action_pressed(&"interact"):
		_next()


func _next() -> void:
	match stage:
		Stage.CHOOSE:
			_bucket[chosen].visible = false
			for old: Node in _spin.get_children():
				old.queue_free()
			var foil: String = RestCellarThings.data().champagnes[chosen].foil
			_draw_bottle(_spin, foil, true)
			_head = pivot(Vector3.ZERO, _spin)
			_draw_head(_head, foil)
			Blocks.light_from_probes(_spin)
			turn = (1.0 if randf() < 0.5 else -1.0) * randf_range(0.6, 1.4)
			angle = deg_to_rad(55.0)
			sound("deep_plop", _bucket[chosen].position, -14.0, 1.4)
			_go(Stage.TURN)
		Stage.TURN:
			sound("click", LIE, -18.0, 0.7)
			_go(Stage.ANGLE)
		Stage.ANGLE:
			sound("click", LIE, -18.0, 0.7)
			_go(Stage.STROKE)
		Stage.STROKE:
			_sweeping = true
		Stage.POUR:
			_take()


## How far the nearest seam is from the top, either way.
func seam_off() -> float:
	return absf(wrapf(turn, -PI / 2.0, PI / 2.0))


func _process(delta: float) -> void:
	var stick := _station.stick()
	match stage:
		Stage.TURN:
			turn += stick.x * delta * 1.2
		Stage.ANGLE:
			angle = clampf(angle + stick.y * delta * 0.7, 0.0, deg_to_rad(70.0))
		Stage.STROKE:
			if _sweeping:
				_slide = minf(_slide + delta * 4.5, 1.0)
			if _slide < 0.12: # Not off the shoulder yet, so take as long as you like.
				_took = 0.0
			else:
				_took += delta
			if _slide >= 1.0:
				_strike()
		_:
			return
	_place()


## Puts the bottle and the blade where the hands have them.
func _place() -> void:
	_spin.rotation.y = turn - PI / 2.0
	_glint.visible = stage == Stage.TURN and seam_off() < SEAM_MISS
	_glint.position = Vector3(-0.0225, 0.225, 0)
	if stage != Stage.ANGLE and stage != Stage.STROKE:
		return
	# The blade lies across the neck and slides up it, from the shoulder to the collar.
	var along := lerpf(0.175, 0.256, _slide)
	var wide := lerpf(0.04, 0.017, clampf((along - 0.175) / 0.07, 0.0, 1.0))
	var up := (Vector3.UP - _bottle.basis.y * _bottle.basis.y.y).normalized()
	var touch := LIE + _bottle.basis.y * along + up * (wide + 0.002)
	var way := Basis(Vector3.UP, deg_to_rad(38.0)) # The blade points away and to the right.
	var tilt := way * Basis(Vector3.RIGHT, -angle)
	_saber.transform = Transform3D(tilt, touch - tilt * Vector3(0.25, 0, 0))


func _strike() -> void:
	var trouble := ""
	if seam_off() > SEAM_MISS:
		trouble = "Ting. That was plain glass. Turn her until the seam is on top."
	elif angle > FLAT.y:
		trouble = "Ting. Too steep. The blade should slide, not chop."
	elif angle < FLAT.x:
		trouble = "Ting. Too flat. It went over the collar and waved."
	elif _took > CLEAN:
		trouble = "Ting. Too polite. One stroke, and mean it."
	if not trouble.is_empty():
		sound("restaurant_cellar_ting", LIE + Vector3(0.25, 0.06, 0), -4.0, randf_range(0.95, 1.08))
		Captions.say(self, trouble)
		_go(Stage.TURN if seam_off() > SEAM_MISS else Stage.ANGLE if _took <= CLEAN else Stage.STROKE)
		return
	_open()


func _open() -> void:
	_go(Stage.FLYING)
	var id: String = RestCellarThings.data().champagnes[chosen].id
	collars.append(id)
	fact("restaurant_saber")
	sound("restaurant_cellar_saber", LIE + Vector3(0.28, 0.06, 0), 0.0)
	var from := _head.global_transform
	_head.reparent(self)
	var start := transform_to_local(from)
	var land := Vector3(1.5, 0.015, 0.75)
	var flight := create_tween()
	flight.tween_method(func(t: float) -> void:
		var at := start.origin.lerp(land, t) + Vector3.UP * (4.0 * t * (1.0 - t) * 0.55)
		_head.transform = Transform3D(start.basis * Basis(Vector3.RIGHT, t * 14.0), at), 0.0, 1.0, 0.55)
	flight.tween_callback(sound.bind("restaurant_cellar_collar", land, 0.0))
	flight.tween_interval(1.2)
	flight.tween_callback(func() -> void:
		_head.queue_free()
		_show_board())
	_foam.restart()
	_foam.emitting = true
	_hiss.play()
	# The blade follows through, and rests.
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_saber, ^"transform", Transform3D(Basis.from_euler(Vector3(0, 0.12, 0)), Vector3(0.02, TOP + 0.03, 0.3)), 0.6)
	var pour := create_tween()
	pour.tween_interval(1.1)
	pour.tween_method(func(t: float) -> void:
		var over := _glass.position + Vector3(-0.05, 0.26, 0)
		var lean := lerpf(-LEAN, -LEAN - 0.55, t)
		var tip := Basis(Vector3.BACK, lean)
		_bottle.transform = Transform3D(tip, LIE.lerp(over - tip * Vector3(0, 0.262, 0), t)), 0.0, 1.0, 0.7)
	pour.tween_callback(sound.bind("hotel_pour", _glass.position, -8.0))
	pour.tween_method(func(t: float) -> void: _glass.fill(t * 0.8, Color("e8c873"), 0.03 * t), 0.0, 1.0, 1.3)
	pour.tween_method(func(t: float) -> void:
		var tip := Basis(Vector3.BACK, lerpf(-LEAN - 0.55, 0.0, t))
		_bottle.transform = Transform3D(tip, (_glass.position + Vector3(-0.05, 0.26, 0) - Basis(Vector3.BACK, -LEAN - 0.55) * Vector3(0, 0.262, 0)).lerp(Vector3(0.25, TOP, -0.12), t)), 0.0, 1.0, 0.7)
	pour.tween_callback(func() -> void:
		_hiss.stop()
		_glass.fill(0.7, Color("e8c873"), 0.006)
		_go(Stage.POUR)
		if collars.size() % 5 == 1:
			RestCellarLucien.say(self, "sabre")
		else:
			Captions.say(self, "%s. Collar %d for the board." % [String(RestCellarThings.data().champagnes[chosen].name).get_slice(",", 0), collars.size()]))


func transform_to_local(world: Transform3D) -> Transform3D:
	return global_transform.affine_inverse() * world


func _take() -> void:
	var player := _station.player
	var facts: Dictionary = RestCellarThings.data().champagnes[chosen]
	_bottle.transform = Transform3D(Basis(Vector3.BACK, -LEAN), LIE)
	_rest()
	_station.leave()
	Hands.of(player).take(RestCellarThings.served("flute", "Glass of champagne", Color("e8c873"), "%s. %s" % [facts.name, facts.about]))
