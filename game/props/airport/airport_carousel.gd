class_name AirportCarousel
extends Prop
## A baggage carousel. The belt comes out of the wall behind it through rubber
## strips, bends round and goes back in. An amber lamp and a buzzer start it.
##
## Any suitcase can be lifted off, and put back. The wall is at z = 0, the belt
## comes out on -X and returns on +X.

signal started

const LEG := 5.9 # From the wall to where the bend starts.
const BEND := 1.55 # Radius of the bend, along the belt's middle.
const WIDE := 0.95
const HEIGHT := 0.42
const SPEED := 0.40
const HIDDEN := 0.9 # Belt behind the wall at each end.
const APART := 2.05 # Between suitcases.
const WARNING := 2.6
const TURNS := 210.0 # Seconds before it rests.
const NEAR := 11.0

@export var number := 1
@export var bags: Array = ["tan", "grey", "blue", "red", "nest", "green", "black", "white"]
## Never stops, and has no lamp or buzzer.
@export var endless := false

var running := false
var speed := 0.0

var _belt: ShaderMaterial
var _gone := 0.0
var _lap := 0.0
var _riding: Array[Dictionary] = [] # {"case", "s", "handle"}
var _strips: Array[Dictionary] = []
var _lamp: Node3D
var _glow: OmniLight3D
var _dome: MeshInstance3D
var _hum: AudioStreamPlayer3D
var _left := 0.0
var _button: Interactable
var _place: Interactable
var _starting := false
var _rested := 0.0


func _ready() -> void:
	add_to_group(&"airport_carousel")
	_lap = 2.0 * (LEG + HIDDEN) + PI * BEND + 4.0 # The last part is out of sight.
	_build()
	_hum = loop("loop_airport_carousel", Vector3(0, 0.4, LEG * 0.5), -9.0, 24.0)
	_hum.unit_size = 5.0
	var list := bags.duplicate()
	var airport := Airport.of(self)
	if airport != null and number == 1:
		airport.news.connect(_on_news)
		if airport.times_flown() > 0:
			list.push_front(AirportCase.YOURS)
	for i: int in list.size():
		# All of them wait out of sight, and come out one at a time.
		_add(AirportCase.new(list[i]), -i * APART - 0.6)
	if endless:
		running = true
		speed = SPEED * 0.7
		for ride: Dictionary in _riding:
			ride.s = 9.0
			_set_down(ride)


func _build() -> void:
	_belt = ShaderMaterial.new()
	_belt.shader = load("res://game/props/airport/belt.gdshader") as Shader
	_belt.set_shader_parameter(&"kind", 1)
	_belt.set_shader_parameter(&"width", WIDE)
	var path := PackedVector3Array()
	path.append(Vector3(-BEND, 0, 0.02))
	for i: int in 25:
		var a := PI - PI * i / 24.0
		path.append(Vector3(cos(a) * BEND, 0, LEG + sin(a) * BEND))
	path.append(Vector3(BEND, 0, 0.02))
	part(AirportKit.sweep(PackedVector2Array([Vector2(-WIDE / 2, HEIGHT), Vector2(WIDE / 2, HEIGHT)]), path, _belt), Vector3.ZERO).name = "Belt"
	var steel := Blocks.material(AirportKit.STEEL)
	var rubber := Blocks.material(AirportKit.RUBBER)
	var edge := WIDE / 2.0
	# Which side of the path is outside depends on the way it runs: here it is -X first.
	for side: float in [-1.0, 1.0]:
		var out := -side
		var section := PackedVector2Array([Vector2(out * edge, HEIGHT - 0.03), Vector2(out * edge, HEIGHT + 0.035), Vector2(out * (edge + 0.10), HEIGHT + 0.035), Vector2(out * (edge + 0.10), 0.12), Vector2(out * (edge + 0.05), 0.12), Vector2(out * (edge + 0.05), 0.0)])
		if out < 0.0:
			section.reverse()
		var skin := AirportKit.sweep(section, path, steel)
		part(skin, Vector3.ZERO)
		var bumper := PackedVector2Array([Vector2(out * (edge + 0.10), HEIGHT - 0.02), Vector2(out * (edge + 0.10), HEIGHT + 0.04), Vector2(out * (edge + 0.125), HEIGHT + 0.03), Vector2(out * (edge + 0.125), HEIGHT - 0.01)])
		if out < 0.0:
			bumper.reverse()
		part(AirportKit.sweep(bumper, path, rubber), Vector3.ZERO)
	_build_island()
	_build_wall()
	# Solid enough to lean on. Nobody rides it.
	var reach := BEND + edge + 0.1
	Blocks.add_shape(self, "Legs", Vector3(reach * 2.0, HEIGHT + 0.04, LEG), Vector3(0, (HEIGHT + 0.04) / 2.0, LEG / 2.0))
	var round_end := CylinderShape3D.new()
	round_end.radius = reach
	round_end.height = HEIGHT + 0.04
	var end := CollisionShape3D.new()
	end.name = "Bend"
	end.shape = round_end
	end.position = Vector3(0, (HEIGHT + 0.04) / 2.0, LEG)
	add_child(end)
	_place = handle("Put it on the belt", Vector3(reach * 2.0, 0.12, LEG + reach), Vector3(0, HEIGHT + 0.06, (LEG + reach) / 2.0), _put_on)
	_place.name = "Belt surface"
	_place.enabled = false


## Steel between the two runs, with a sign standing on it.
func _build_island() -> void:
	var inner := BEND - WIDE / 2.0 - 0.1
	var weld := Office80Weld.new()
	weld.box(Vector3(inner * 2.0, 0.62, LEG), Vector3(0, 0.31, LEG / 2.0), AirportKit.STEEL)
	weld.cylinder(inner, 0.62, Vector3(0, 0.31, LEG), AirportKit.STEEL)
	weld.box(Vector3(inner * 2.0 - 0.12, 0.012, LEG - 0.1), Vector3(0, 0.626, LEG / 2.0), "airport_wall")
	weld.cylinder(inner - 0.06, 0.012, Vector3(0, 0.6265, LEG), "airport_wall")
	Blocks.add_shape(self, "Island", Vector3(inner * 2.0, 0.63, LEG + inner), Vector3(0, 0.315, (LEG + inner) / 2.0))
	var post := Vector3(0, 0.62, LEG - 0.3)
	weld.box(Vector3(0.16, 1.9, 0.16), post + Vector3(0, 0.95, 0), AirportKit.STEEL)
	weld.box(Vector3(0.9, 1.26, 0.13), post + Vector3(0, 0.76, 0), AirportKit.DARK, Vector3.ZERO, 0.02)
	weld.box(Vector3(0.62, 0.5, 0.16), post + Vector3(0, 1.72, 0), "#121212 r0.5", Vector3.ZERO, 0.02)
	part(weld.done(), Vector3.ZERO).name = "Island frame"
	Blocks.add_shape(self, "Sign", Vector3(0.9, 1.9, 0.16), post + Vector3(0, 0.95, 0))
	var pictures := AirportKit.sheet("posters")
	for side: float in [1.0, -1.0]:
		var poster := part(AirportKit.picture("posters", pictures["unattended" if side > 0.0 else "ordinary"], Vector2(0.8, 1.18), 0.85), post + Vector3(0, 0.76, side * 0.067))
		poster.rotation.y = 0.0 if side > 0.0 else PI
		var digit := words(str(number), 0.44, post + Vector3(0, 1.72, side * 0.083), Color("f4b80c"), "sign")
		digit.rotation.y = 0.0 if side > 0.0 else PI
		digit.render_priority = 1
	if endless:
		return
	_dome = part(Shapes.lathe(PackedVector2Array([Vector2(0.075, 0), Vector2(0.075, 0.07), Vector2(0.055, 0.12), Vector2(0, 0.135)]), Blocks.material("#7a4a10 r0.25")), post + Vector3(0, 2.02, 0))
	cylinder(0.09, 0.03, post + Vector3(0, 2.0, 0), AirportKit.DARK)
	_lamp = pivot(post + Vector3(0, 2.08, 0))
	_glow = lamp(Vector3(0.12, 0.05, 0), Color("ffa321"), 0.0, 5.5, _lamp)
	_glow.visible = false
	# The button is on the near end of the frame, where a hand finds it.
	var at := Vector3(0, 0.30, LEG + BEND + WIDE / 2.0 + 0.105)
	var panel := pivot(at)
	rounded(Vector3(0.30, 0.15, 0.03), 0.01, Vector3.ZERO, "#2a2c2e r0.5", panel)
	cylinder(0.034, 0.035, Vector3(0.08, 0, 0.012), "#2f8a4c r0.35 g0.5", panel).rotation.x = PI / 2.0
	words("CALL\nBAGS", 0.034, Vector3(-0.05, 0, 0.0165), Color("f4b80c"), "sign", panel)
	_button = handle("Call the bags", Vector3(0.36, 0.24, 0.12), at + Vector3(0, 0, 0.03), func(_player: Player) -> void:
		sound("airport_button", at, -6.0)
		if running:
			rest()
		else:
			start())


## Dark openings, with strips the suitcases push aside.
func _build_wall() -> void:
	for side: float in [-1.0, 1.0]:
		var x := side * BEND
		box(Vector3(WIDE + 0.06, 0.92, 0.01), Vector3(x, HEIGHT + 0.42, 0.108), "#050505 r1")
		var weld := Office80Weld.new()
		for edge: float in [-1.0, 1.0]:
			weld.box(Vector3(0.07, 1.36, 0.09), Vector3(x + edge * (WIDE / 2.0 + 0.065), 0.68, 0.14), AirportKit.STEEL)
		weld.box(Vector3(WIDE + 0.2, 0.09, 0.09), Vector3(x, 1.345, 0.14), AirportKit.STEEL)
		part(weld.done(), Vector3.ZERO)
		for i: int in 8:
			var strip := pivot(Vector3(x - WIDE / 2.0 + 0.06 + i * 0.119, 1.31, 0.135 + (i % 2) * 0.008))
			box(Vector3(0.114, 0.86, 0.006), Vector3(0, -0.43, 0), AirportKit.RUBBER, strip)
			_strips.append({"node": strip, "x": strip.position.x, "swing": 0.0, "out": side < 0.0})


## Where the belt's middle is `s` meters from where it leaves the dark.
func spot(s: float) -> Transform3D:
	var straight := LEG + HIDDEN
	var bend := PI * BEND
	if s <= straight:
		return Transform3D(Basis.IDENTITY, Vector3(-BEND, HEIGHT, s - HIDDEN))
	if s <= straight + bend:
		var a := (s - straight) / BEND
		return Transform3D(Basis(Vector3.UP, a), Vector3(-cos(a) * BEND, HEIGHT, LEG + sin(a) * BEND))
	return Transform3D(Basis(Vector3.UP, PI), Vector3(BEND, HEIGHT, LEG - (s - straight - bend)))


func start() -> void:
	if running or _starting or endless:
		return
	_starting = true
	_glow.visible = true
	_glow.light_energy = 1.6
	(_dome.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#ffb02e r0.3 g1.6"))
	sound("airport_buzzer", _lamp.position, -5.0)
	await get_tree().create_timer(WARNING, false).timeout
	if not is_inside_tree():
		return
	_starting = false
	running = true
	_left = TURNS
	_button.prompt = "Stop the belt"
	sound("airport_carousel_start", Vector3(0, 0.3, LEG * 0.6), -6.0)
	started.emit()


func rest() -> void:
	running = false
	_rested = 0.0
	if _button != null:
		_button.prompt = "Call the bags"
		sound("airport_carousel_stop", Vector3(0, 0.3, LEG * 0.6), -7.0)
	if _glow != null:
		_glow.visible = false
		(_dome.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#7a4a10 r0.25"))


func is_riding(which: String) -> bool:
	return _riding.any(func(ride: Dictionary) -> bool: return (ride.case as AirportCase).which() == which)


## Sends a suitcase round again from behind the wall.
func send(case: AirportCase) -> void:
	var last := 0.0
	for ride: Dictionary in _riding:
		if ride.s < 0.3:
			last = minf(last, float(ride.s))
	_add(case, last - APART)


func _add(case: AirportCase, s: float) -> void:
	add_child(case)
	Blocks.light_from_probes(case)
	var grip := handle("Lift off the " + case.title.to_lower(), case.size + Vector3(0.02, 0.06, 0.02), Vector3.ZERO, func(player: Player) -> void: _lift(case, player))
	if case.which() == "green":
		var ticking := loop("loop_airport_clocks", Vector3(0, 0.1, 0), -14.0, 6.0, grip)
		ticking.autoplay = true
		if is_inside_tree():
			ticking.play()
	var ride := {"case": case, "s": s, "grip": grip, "turn": (hash(case.which()) % 100 - 50) * 0.006 + (PI if hash(case.which()) % 2 == 0 else 0.0)}
	_riding.append(ride)
	_set_down(ride)


func _lift(case: AirportCase, player: Player) -> void:
	for i: int in _riding.size():
		if _riding[i].case == case:
			(_riding[i].grip as Node).queue_free()
			_riding.remove_at(i)
			break
	sound("airport_case_lift", to_local(case.global_position), -5.0)
	remove_child(case)
	Hands.of(player).take(case)
	Captions.say(self, case.tag())


func _put_on(player: Player) -> void:
	if not Hands.has(self, "airport_case"):
		return
	var case := Hands.of(player).give() as AirportCase
	var near := to_local(player.global_position)
	var best := 0.0
	var least := INF
	for i: int in 60:
		var s := HIDDEN + 0.6 + (_lap - 4.0 - 2.0 * HIDDEN - 1.2) * i / 59.0
		var away := spot(s).origin.distance_to(near)
		for ride: Dictionary in _riding:
			if absf(ride.s - s) < 0.85:
				away += 20.0 # Taken.
		if away < least:
			least = away
			best = s
	_add(case, best)
	sound("airport_case_down", spot(best).origin, -4.0)


func _set_down(ride: Dictionary) -> void:
	var case := ride.case as AirportCase
	var shown: bool = ride.s > 0.05 and ride.s < _lap - 4.0
	case.visible = shown
	var at := spot(clampf(ride.s, 0.0, _lap - 4.0))
	at.basis = at.basis * Basis(Vector3.UP, PI / 2.0 + float(ride.turn))
	case.transform = at
	var grip := ride.grip as Interactable
	grip.enabled = shown and at.origin.z > 0.45
	grip.transform = Transform3D(at.basis, at.origin + Vector3.UP * case.size.y / 2.0)


func _process(delta: float) -> void:
	var player := AirportKit.player(self)
	if player == null:
		return
	var apart := to_local(player.global_position) - Vector3(0, 0, LEG / 2.0)
	var near := absf(apart.y) < 2.5 and Vector2(apart.x, apart.z).length() < NEAR
	if _place.enabled != Hands.has(self, "airport_case"):
		_place.enabled = not _place.enabled
	if not running and not _starting and not endless:
		_rested += delta
		if near and _rested > 1.2 and _left <= 0.0:
			_rested = -120.0
			start()
	if (running or _starting) and not endless:
		_lamp.rotate_y(delta * 5.5)
		if running and _lamp.visible:
			_left -= delta
			if _left < TURNS - 14.0 and _glow.visible:
				_glow.visible = false
				(_dome.mesh as ArrayMesh).surface_set_material(0, Blocks.material("#7a4a10 r0.25"))
			if _left <= 0.0:
				rest()
				_left = 0.0
				_rested = -90.0
	speed = move_toward(speed, (SPEED * (0.7 if endless else 1.0)) if running else 0.0, delta * 0.35)
	if speed <= 0.0:
		if _hum.playing:
			_hum.stop()
		return
	var heard := absf(apart.y) < 3.0 and Vector2(apart.x, apart.z).length() < 26.0
	if heard != _hum.playing:
		if heard:
			_hum.play(randf() * 2.0)
		else:
			_hum.stop()
	_hum.pitch_scale = maxf(speed / SPEED, 0.05)
	if not heard and not endless:
		return
	_gone = fposmod(_gone + speed * delta, 720.0)
	_belt.set_shader_parameter(&"gone", _gone)
	for ride: Dictionary in _riding:
		ride.s += speed * delta
		if ride.s > _lap:
			ride.s -= _lap
		if _riding.size() > 1:
			_keep_apart(ride)
		_set_down(ride)
	_swing_strips(delta)


## One that comes round too close behind another waits a moment in the dark.
func _keep_apart(ride: Dictionary) -> void:
	if ride.s > 0.3:
		return
	for other: Dictionary in _riding:
		if other != ride and other.s >= ride.s and other.s - ride.s < APART * 0.62 and other.s < 2.0:
			ride.s -= speed * get_process_delta_time()
			return


func _swing_strips(delta: float) -> void:
	for strip: Dictionary in _strips:
		var pushed := 0.0
		for ride: Dictionary in _riding:
			var case := ride.case as AirportCase
			if not case.visible or absf(case.position.x - strip.x) > case.size.z / 2.0 + 0.1:
				continue
			var past := case.position.z - 0.13
			if absf(past) < case.size.x / 2.0 + 0.05:
				pushed = 0.75 if strip.out else -0.75
				pushed *= clampf(1.0 - absf(past) / 0.6, 0.35, 1.0)
		strip.swing = lerpf(strip.swing, pushed, 1.0 - exp(-7.0 * delta))
		(strip.node as Node3D).rotation.x = -strip.swing + sin(_gone * 6.0 + strip.x * 9.0) * 0.012


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what != &"arrived":
		return
	if not is_riding(AirportCase.YOURS) and not Hands.has(self, "airport_case:yours"):
		# Next out of the wall.
		_add(AirportCase.new(AirportCase.YOURS), -0.4)
	_left = 0.0
	_rested = 2.0
