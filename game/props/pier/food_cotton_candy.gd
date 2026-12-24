class_name PierFoodCottonCandy
extends Prop
## Pour colored sugar into the hot head. It flies out as floss and settles in the bowl.
## Turn a paper cone and take it around the bowl to wind the floss up.

const BOWL := Vector3(0, 1.17, -0.36)
const JARS := Vector3(-0.9, 0.965, -0.62)
const SUGARS: Array[Array] = [["Pink vanilla", "#ee94aa"], ["Blue raspberry", "#7fb8d8"], ["Lemon chiffon", "#ead27c"], ["Grape", "#ac90d2"]]
const PARTS := 32 # Of the bowl, going round.
const SPIN_SECONDS := 15.0
const FULL := 78.0 # Floss gathered for the largest candy.
const REACH := 0.185 # From the middle of the bowl to the cone.
const INCHES := 39.37 * 2.0

var best := 0.0 # Inches across.
var sugar := 0.0 # What is still in the head, 0 to 1.
var floss: PierFoodFloss

var _station: PropStation
var _head: Node3D
var _hand: Node3D # Holds the cone, and leans.
var _stream: MeshInstance3D
var _scoop: Node3D
var _pilot: Array[Node3D] = []
var _threads: ShaderMaterial
var _web: ShaderMaterial
var _amounts := PackedFloat32Array()
var _motor: AudioStreamPlayer3D
var _board: Label3D
var _kind := 0
var _pouring := true
var _speed := 0.0
var _at := 0.0 # Where the cone is, going round the bowl.
var _turned := 0.0
var _swing := 0.0
var _idle := 0.0


func _ready() -> void:
	remember()
	_amounts.resize(PARTS)
	_head = pivot(BOWL)
	var head := BowlingAssembly.new()
	head.lathe([Vector2(0.03, 0.02), Vector2(0.052, 0.03), Vector2(0.056, 0.075), Vector2(0.05, 0.082), Vector2(0.03, 0.084), Vector2(0.024, 0.07), Vector2(0, 0.066)], Vector3.ZERO, "#a08a5c r0.4 m0.65", Vector3.ZERO, 24)
	for i: int in 24:
		var angle := TAU * i / 24.0
		head.box(Vector3(0.004, 0.03, 0.003), Vector3(sin(angle) * 0.0545, 0.052, cos(angle) * 0.0545), "#241d18 r0.4 m0.65", Vector3(0, rad_to_deg(angle), 0))
	head.box(Vector3(0.012, 0.004, 0.03), Vector3(0.014, 0.086, 0.034), "#7a4027 r0.4 m0.65")
	part(head.build(), Vector3.ZERO, _head)
	var room := AABB(Vector3(-0.32, 0, -0.32), Vector3(0.64, 0.24, 0.64))
	_web = ShaderMaterial.new()
	_web.shader = preload("res://game/props/pier/food_web.gdshader")
	PierFood.layers(PierFood.grid(64, 6, room), 9, _web, room, self).position = BOWL
	_threads = ShaderMaterial.new()
	_threads.shader = preload("res://game/props/pier/food_threads.gdshader")
	PierFood.layers(PierFood.grid(48, 4, room), 3, _threads, room, self).position = BOWL
	# Jars of sugar, a scoop and the stream from it
	var jars := BowlingAssembly.new()
	for i: int in SUGARS.size():
		var at := JARS + Vector3(0.13 * i, 0, 0.03 * (i % 2))
		jars.cylinder(0.041, 0.1 + 0.02 * ((i * 3) % 4), at + Vector3.UP * (0.055 + 0.01 * ((i * 3) % 4)), String(SUGARS[i][1]) + " r0.8", Vector3.ZERO, 16)
		jars.cylinder(0.047, 0.016, at + Vector3.UP * 0.2, "#9b9c96 r0.4 m0.65", Vector3.ZERO, 16)
		jars.lathe([Vector2(0.046, 0), Vector2(0.046, 0.17), Vector2(0.04, 0.19)], at, "glass", Vector3.ZERO, 16)
	part(jars.build(), Vector3.ZERO)
	_scoop = pivot(Vector3(-0.42, 0.97, -0.24))
	var scoop := BowlingAssembly.new()
	scoop.lathe([Vector2(0.0, 0.0), Vector2(0.026, 0.004), Vector2(0.034, 0.034), Vector2(0.032, 0.034), Vector2(0.023, 0.008), Vector2(0.0, 0.006)], Vector3.ZERO, PierFood.STEEL)
	scoop.box(Vector3(0.11, 0.008, 0.016), Vector3(-0.084, 0.03, 0), PierFood.STEEL)
	part(scoop.build(), Vector3.ZERO, _scoop)
	_stream = cylinder(0.005, 1.0, Vector3.ZERO, "#ffffff r0.8")
	_stream.hide()
	_pilot = [ball(0.011, Vector3(0.05, 1.05, -0.084), "#3a342c r0.4"), ball(0.0115, Vector3(0.05, 1.05, -0.084), "#ff8a3c g2")]
	_hand = pivot(Vector3.ZERO)
	_motor = loop("loop_pier_food_spinner", BOWL, -9.0, 16.0)
	_board = words("", 0.06, Vector3(1.06, 1.44, -1.404), Color("cfc0a0"), "hand")
	_board.visibility_range_end = 9.0
	_station = station("Make cotton candy", "", Vector3(0.7, 0.5, 0.62), BOWL + Vector3(0, 0.04, 0.02), Vector3(0, 1.98, 0.3), Vector3(0, 1.26, -0.36))
	_station.began.connect(_start)
	_station.finished.connect(_stop)
	_station.pressed.connect(_on_pressed)
	_write_board()
	_show_web()
	set_process(false)
	PierFood.small(self, 8.0)


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = float(state)
	_write_board()


func _write_board() -> void:
	_board.text = "BIGGEST YET\n%s" % ("%.0f inches" % best if best > 0.0 else "your turn")


func left_in_bowl() -> float:
	var total := 0.0
	for amount: float in _amounts:
		total += amount
	return total


func _start() -> void:
	floss = PierFoodFloss.new()
	floss.set_tint(Color(String(SUGARS[_kind][1])))
	_hand.add_child(floss)
	_at = 0.0
	_turned = 0.0
	_pouring = sugar <= 0.0 and left_in_bowl() < 3.0
	_place_cone()
	_describe()
	set_process(true)


func _describe() -> void:
	if _pouring:
		_station.say_hint("%s      [A] [D]  Sugar   [Space]  Hold to pour it in   [Esc]  Leave" % SUGARS[_kind][0])
	else:
		_station.say_hint("[Space]  Hold to twirl   [A] [D] or mouse  Go around the bowl   [Esc]  Take it")


func _on_pressed(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null and not _pouring:
		_swing += motion.screen_relative.x * 0.006 * Settings.mouse_sensitivity
		return
	var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
	if step != 0 and _pouring and sugar <= 0.0:
		_kind = posmod(_kind + step, SUGARS.size())
		floss.set_tint(Color(String(SUGARS[_kind][1])))
		_show_web()
		sound("click", JARS + Vector3(0.13 * _kind, 0.1, 0), -14.0, 0.8)
		_describe()


func _process(delta: float) -> void:
	var here := _station.in_use()
	if here and _pouring:
		_pour(delta)
	var running := sugar > 0.0 and not _pouring
	_speed = move_toward(_speed, 1.0 if running else 0.0, delta / (1.6 if running else 3.0))
	_head.rotate_y(delta * 34.0 * _speed)
	_head.position = BOWL + Vector3(sin(Time.get_ticks_msec() * 0.06), 0, cos(Time.get_ticks_msec() * 0.071)) * 0.0012 * _speed
	_pilot[1].visible = running
	if _speed > 0.0 and not _motor.playing:
		_motor.play()
	elif _speed <= 0.0 and _motor.playing:
		_motor.stop()
	_motor.pitch_scale = 0.35 + 0.65 * _speed
	_motor.volume_db = lerpf(-26.0, -9.0, _speed)
	if running and _speed > 0.75:
		_spin_sugar(delta)
	_threads.set_shader_parameter(&"amount", clampf((_speed - 0.6) * 2.5, 0.0, 1.0) * float(running))
	if here and not _pouring:
		_wind_up(delta)
	if not here and _speed <= 0.0 and sugar <= 0.0:
		set_process(false)


func _pour(delta: float) -> void:
	var held := _station.is_held()
	var over := BOWL + Vector3(-0.02, 0.17, 0.02)
	_scoop.position = _scoop.position.lerp(over if held else JARS + Vector3(0.13 * _kind, 0.24, 0.05), 1.0 - exp(-delta * 9.0))
	_scoop.rotation.z = lerp_angle(_scoop.rotation.z, -1.1 if held else 0.0, 1.0 - exp(-delta * 9.0))
	var flowing := held and _scoop.position.distance_to(over) < 0.05
	_stream.visible = flowing
	if flowing:
		if not _motor.playing:
			sound("pier_food_sugar", BOWL, -8.0)
		_stream.material_override = Blocks.material(String(SUGARS[_kind][1]) + " r0.8")
		var low := BOWL.y + 0.07
		_stream.scale.y = _scoop.position.y - low
		_stream.position = Vector3(BOWL.x + 0.012, (low + _scoop.position.y) / 2.0, BOWL.z + 0.01)
		sugar = minf(sugar + delta / 1.4, 1.0)
	if sugar >= 1.0 or (sugar > 0.2 and not held):
		_stream.hide()
		_scoop.position = Vector3(-0.42, 0.97, -0.24)
		_scoop.rotation.z = 0.0
		_pouring = false
		_station._armed = false # Pouring runs into twirling only after letting go.
		sound("pier_food_switch", BOWL, -6.0, 0.8)
		_describe()


## Floss settles all around, a little unevenly.
func _spin_sugar(delta: float) -> void:
	sugar = maxf(sugar - delta / SPIN_SECONDS, 0.0)
	for i: int in PARTS:
		_amounts[i] = minf(_amounts[i] + delta * 0.19 * (1.0 + 0.4 * sin(i * 1.7 + Time.get_ticks_msec() * 0.002)), 1.0)
	_show_web()
	if sugar <= 0.0:
		sound("pier_food_switch", BOWL, -8.0, 0.65)
		if _station.in_use():
			Captions.say(self, "That's all the sugar. Get the last of it.", 3.0)


func _wind_up(delta: float) -> void:
	_at += (_station.stick().x * 2.6) * delta + _swing
	_swing = 0.0
	var twirl := _station.is_held()
	if twirl:
		_turned += delta * 8.0
	_place_cone()
	var got := 0.0
	var middle := fposmod(_at / TAU, 1.0) * PARTS
	for step: int in range(-3, 4):
		var i := posmod(roundi(middle) + step, PARTS)
		var take := minf(_amounts[i], delta * (3.2 if twirl else 0.7) * (1.0 - absf(step) * 0.22))
		_amounts[i] -= take
		got += take
	if got > 0.0:
		floss.gather(got / FULL, _at - _turned, 1.0 if twirl else 0.0)
		_show_web()
	_idle += got
	if _idle > 5.0:
		_idle = 0.0
		sound("pier_food_floss", BOWL, -14.0, randf_range(0.85, 1.15))


func _place_cone() -> void:
	var way := Vector3(sin(_at), 0, cos(_at))
	# It leans to the wall, and comes up as the candy grows.
	_hand.position = BOWL + way * (REACH - floss.across() * 0.35) + Vector3.UP * (floss.across() * 0.55 - 0.02)
	_hand.basis = Basis(Vector3.UP.cross(way).normalized(), 0.3)
	floss.rotation.y = _turned


func _show_web() -> void:
	_web.set_shader_parameter(&"amounts", _amounts)
	for paint: ShaderMaterial in [_web, _threads]:
		paint.set_shader_parameter(&"color", Color(String(SUGARS[_kind][1])))


func _stop() -> void:
	_stream.hide()
	_scoop.position = Vector3(-0.42, 0.97, -0.24)
	_scoop.rotation.z = 0.0
	if _pouring and sugar > 0.0:
		_pouring = false
	var made := floss
	floss = null
	_hand.remove_child(made)
	if made.amount < 0.02 or not is_inside_tree():
		made.queue_free()
		return
	fact("pier_cotton_candy")
	Hands.of(get_tree().get_first_node_in_group(&"player") as Player).take(serve(made))
	var wide := made.across() * INCHES
	var words_for := "It leans, but it's yours." if made.roundness() < 0.5 else "A nice round one."
	if wide > best + 0.4:
		best = wide
		_write_board()
		words_for += " %.0f inches, the biggest yet." % wide
	Captions.say(self, words_for, 3.0)


## Puts a finished cone in a form the player can carry and eat.
static func serve(made: PierFoodFloss) -> Held:
	var wide := made.across()
	var held := Held.new(&"cotton_candy", "Cotton candy", Vector3(wide * 1.4, made.top(), wide * 1.4))
	made.transform = Transform3D.IDENTITY
	held.add_child(made)
	held.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0, -0.16)), Vector3(0.24, -0.44, -0.55))
	held.mass = 0.1
	PierFood.edible(held, "Eat", PierFoodFloss.BITES, "pier_food_floss", made.bite, func(player: Player) -> void:
		made.finish()
		held.title = "Paper cone"
		Captions.say(player, "Nothing left but sticky fingers.", 2.5))
	return held
