class_name DinerJukeFloor
extends Prop
## The dance floor. Footprints light a beat ahead of the record and teach whatever goes with it.
##
## The other pair of shoes belongs to nobody. It keeps time across from you, a little out of the corner of your
## eye, and when nobody watches it goes and stands somewhere else.

const HINT := "[W] [A] [S] [D]  Step      [Space]  Clap      [Q]  Another dance"
const SOUND := DinerJukeRecords.SOUND
const LEAD := 1.0 # Seconds that a ring takes to close on its print.
const SPOTS: Array[Vector3] = [Vector3(-0.46, 0, -0.1), Vector3(0.46, 0, -0.1), Vector3(0.0, 0, -0.5), Vector3(0.0, 0, 0.36), Vector3(0, 0, -0.09)]
const COLORS: Array[Color] = [Color("2fd0c4"), Color("ff5468"), Color("ffc95a"), Color("b78bff"), Color("fff0cf")]
const PARTNER := Vector3(0, 0.006, -1.12)
const STANDS: Array[Vector3] = [Vector3(1.25, 0.006, -1.3), Vector3(-1.3, 0.006, -1.1), Vector3(-1.1, 0.006, 1.3), Vector3(1.2, 0.006, 0.9)]
const FIRST_DANCE := "main_street"
const KEYS: Array[StringName] = [&"left", &"right", &"forward", &"back", &"fire"]

var steps: DinerJukeSteps
## The best share of each dance, by song.
var best: Dictionary = {}

var _station: PropStation
var _box: DinerJukeBox
var _prints: Array[StandardMaterial3D] = []
var _rings: Array[MeshInstance3D] = []
var _flash: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _said: Label3D
var _name: Label3D
var _said_for := 0.0
var _partner: Node3D
var _feet: Array[Node3D] = []
var _hops: Array[Tween] = [null, null]
var _led := -1.0 # The beat of the partner's last step.
var _stand := 0


func _ready() -> void:
	remember()
	_make_prints()
	_make_partner()
	_said = _lettering(0.16, Vector3(0, 0.0085, 0.78), "script")
	_name = _lettering(0.075, Vector3(0, 0.0085, 0.62), "sign")
	_station = station("Dance", HINT, Vector3(1.5, 0.3, 1.5), Vector3(0, 0.1, 0), Vector3(0, 1.78, 1.12), Vector3(0, 0, -0.33))
	_station.field_of_view = 66.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	var ask := handle("Ask for this dance", Vector3(0.36, 0.24, 0.4), Vector3(0, 0.1, 0), func(player: Player) -> void: _station.use(player), _partner)
	ask.name = "Ask"
	set_process(false)
	_wander()
	FloorManager.when_complete(func() -> void: _box = DinerJukeBox.of(self))


func capture() -> Variant:
	return best


func restore(state: Variant) -> void:
	best = (state as Dictionary).duplicate()


# Dancing

func _begin() -> void:
	if _box == null:
		_box = DinerJukeBox.of(self)
	steps = null
	_partner.position = PARTNER
	_partner.rotation.y = 0.0
	set_process(true)
	if _box == null or _box.doing == DinerJukeBox.Doing.IDLE:
		_another()
	elif _box.is_playing() and not DinerJukeRecords.side(_box.current).has("dance"):
		_say("No set steps for this record.")


func _end() -> void:
	_sum_up()
	steps = null
	set_process(false)
	for i: int in 5:
		_flash[i] = 0.0
		_rings[i].hide()
		_prints[i].emission_energy_multiplier = 0.0
	_say("")
	_name.text = ""
	_wander()


## Puts on a record that dances differently from this one.
func _another() -> void:
	if _box == null:
		_say("No record is playing.")
		return
	var now := String(DinerJukeRecords.side(_box.current).get("dance", ""))
	var next := DinerJukeRecords.find(FIRST_DANCE)
	for i: int in DinerJukeRecords.all().size():
		var side := posmod(_box.current + 1 + i, DinerJukeRecords.all().size())
		if not now.is_empty() and DinerJukeRecords.side(side).has("dance") and DinerJukeRecords.side(side).dance != now:
			next = side
			break
	_box.play_now(next)
	_say("Wait for the beat")


func _on_pressed(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"extra"):
		_another()
		return
	for to: int in KEYS.size():
		if event.is_action_pressed(KEYS[to]):
			step(to)


## A foot comes down, or the hands meet.
func step(to: int) -> void:
	var good := -1.0
	if steps != null and steps.has_steps():
		good = steps.step(to, _box.position_now())
	sound(SOUND + ("clap" if to == DinerJukeSteps.To.CLAP else "step"), SPOTS[to], -7.0 if good >= 0.0 else -14.0, randf_range(0.95, 1.05))
	_flash[to] = maxf(good, 0.35)
	if good < 0.0:
		if steps == null or not steps.has_steps():
			_partner_steps(to) # Following you, for a change
		elif not steps.fault.is_empty():
			_say(steps.fault)
		return
	if steps.streak > 0 and steps.streak % 8 == 0:
		_say(["On the beat", "Good", "Smooth", "Very good", "Perfect"][(steps.streak / 8 - 1) % 5])


func _process(delta: float) -> void:
	var seconds := _box.position_now() if _box != null and _box.doing == DinerJukeBox.Doing.PLAY else -1.0
	if seconds < 0.0 and steps != null:
		_sum_up()
		steps = null
	elif seconds >= 0.0 and (steps == null or steps.side != _box.current):
		_sum_up()
		steps = DinerJukeSteps.new(_box.current, DinerJukeRecords.beat_at(_box.current, seconds))
		_led = -1.0
		var danced := float(best.get(String(DinerJukeRecords.side(steps.side).id), 0.0))
		_name.text = steps.dance_name() + ("     Best %d%%" % roundi(danced * 100.0) if danced > 0.0 and steps.has_steps() else "")
		_say("" if steps.has_steps() else "No set steps for this record.")
	var near: Array[float] = [INF, INF, INF, INF, INF]
	if steps != null:
		steps.follow(seconds)
		for due: Dictionary in steps.steps:
			var left := float(due.at) - seconds
			if not due.done and left > -0.1:
				near[due.to] = minf(near[due.to], maxf(left, 0.0))
			if left < 0.09 and float(due.beat) > _led:
				_led = due.beat
				_partner_steps(due.to)
	for i: int in 5:
		_flash[i] = maxf(_flash[i] - delta * 3.0, 0.0)
		var close := clampf(1.0 - near[i] / LEAD, 0.0, 1.0)
		_prints[i].emission_energy_multiplier = close * close * 0.9 + _flash[i] * 2.4
		_rings[i].visible = near[i] < LEAD
		_rings[i].scale = Vector3(1.0 + 1.3 * (1.0 - close), 1.0, 1.0 + 1.3 * (1.0 - close))
	_said_for -= delta
	_said.modulate.a = clampf(_said_for * 1.5, 0.0, 1.0)


func _sum_up() -> void:
	if steps == null or steps.hits + steps.missed < 8:
		return
	var id := String(DinerJukeRecords.side(steps.side).id)
	var better := steps.share() > float(best.get(id, 0.0))
	best[id] = maxf(steps.share(), float(best.get(id, 0.0)))
	fact("diner_danced:" + id)
	Captions.say(self, DinerJukeSteps.praise(steps.share()) + "  %d of %d steps." % [steps.hits, steps.hits + steps.missed] + ("  Your best yet." if better and best.size() > 1 else ""), 4.0)


func _say(text: String) -> void:
	_said.text = text
	_said_for = 3.0


# The other shoes

## Mirrors a step: your left is their right, on the same side of the floor.
func _partner_steps(to: int) -> void:
	var foot := 1 if to == DinerJukeSteps.To.LEFT else 0 if to == DinerJukeSteps.To.RIGHT else randi() % 2
	var home := _home(foot)
	var over: Vector3 = [Vector3(-0.2, 0, 0), Vector3(0.2, 0, 0), Vector3(0, 0, 0.2), Vector3(0, 0, -0.18), Vector3.ZERO][to]
	if _hops[foot] != null:
		_hops[foot].kill()
	var node := _feet[foot]
	var hop := create_tween()
	_hops[foot] = hop
	hop.tween_property(node, ^"position", home + over * 0.6 + Vector3.UP * 0.045, 0.06)
	hop.tween_property(node, ^"position", home + over, 0.06)
	hop.tween_property(node, ^"position", home, 0.18).set_delay(0.08).set_trans(Tween.TRANS_SINE)


## Seen by you, their right shoe (1) is on the left.
func _home(foot: int) -> Vector3:
	return Vector3(-0.085 if foot == 1 else 0.085, 0, 0)


## Goes to stand somewhere else as soon as nobody can see where it is or where it goes.
func _wander() -> void:
	if get_node_or_null(^"Wander") != null:
		return
	var timer := Timer.new()
	timer.name = "Wander"
	timer.wait_time = 1.5
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		if _station.in_use():
			return
		var diner := Diner.of(self)
		if diner == null or randf() > 0.12 and _partner.position != PARTNER:
			return
		var to := STANDS[(_stand + 1) % STANDS.size()]
		if diner.is_watched(_partner.global_position) or diner.is_watched(to_global(to)):
			return
		_stand = (_stand + 1) % STANDS.size()
		_partner.position = to
		_partner.rotation.y = atan2(-to.x, -to.z) + randf_range(-0.4, 0.4)
		_feet[0].position = _home(0) + Vector3(0, 0, randf_range(-0.05, 0.05)))
	add_child(timer)


# Making it

func _make_prints() -> void:
	for i: int in 5:
		var paint := StandardMaterial3D.new()
		paint.albedo_color = COLORS[i].darkened(0.35)
		paint.roughness = 0.5
		paint.emission_enabled = true
		paint.emission = COLORS[i]
		paint.emission_energy_multiplier = 0.0
		_prints.append(paint)
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_material(paint)
		tool.set_normal(Vector3.UP)
		if i == DinerJukeSteps.To.CLAP:
			var points := PackedVector2Array()
			for k: int in 16:
				points.append(Vector2.from_angle(TAU * k / 16.0) * (0.1 if k % 2 == 0 else 0.045))
			_fan(tool, points)
		else:
			var side := 1.0 if i == 1 or i == 2 else -1.0
			var sole := PackedVector2Array()
			for point: Vector2 in [Vector2(-0.034, 0.02), Vector2(-0.047, -0.03), Vector2(-0.046, -0.075), Vector2(-0.03, -0.115), Vector2(0.0, -0.13), Vector2(0.03, -0.118),
					Vector2(0.05, -0.08), Vector2(0.053, -0.035), Vector2(0.04, 0.02)]:
				sole.append(point * Vector2(side, 1.0) * 1.25)
			_fan(tool, sole)
			var heel := PackedVector2Array()
			for k: int in 12:
				heel.append((Vector2(0.002 * side, 0.09) + Vector2.from_angle(TAU * k / 12.0) * Vector2(0.034, 0.042)) * 1.25)
			_fan(tool, heel)
		part(tool.commit(), SPOTS[i] + Vector3(0, 0.0072, 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ring_paint := StandardMaterial3D.new()
		ring_paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		ring_paint.albedo_color = COLORS[i]
		var ring := SurfaceTool.new()
		ring.begin(Mesh.PRIMITIVE_TRIANGLES)
		ring.set_material(ring_paint)
		ring.set_normal(Vector3.UP)
		for k: int in 40:
			var a := Vector3.RIGHT.rotated(Vector3.UP, TAU * k / 40.0)
			var b := Vector3.RIGHT.rotated(Vector3.UP, TAU * (k + 1) / 40.0)
			for corner: Vector3 in [a * 0.185, b * 0.2, a * 0.2, a * 0.185, b * 0.185, b * 0.2]:
				ring.add_vertex(corner)
		var node := part(ring.commit(), SPOTS[i] + Vector3(0, 0.0082 + 0.0002 * i, 0))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.hide()
		_rings.append(node)


func _fan(tool: SurfaceTool, points: PackedVector2Array) -> void:
	var order := Geometry2D.triangulate_polygon(points)
	for i: int in range(0, order.size(), 3):
		var three := [points[order[i]], points[order[i + 1]], points[order[i + 2]]]
		if ((three[1] as Vector2) - (three[0] as Vector2)).cross((three[2] as Vector2) - (three[0] as Vector2)) < 0.0:
			three.reverse()
		for point: Vector2 in three:
			tool.add_vertex(Vector3(point.x, 0, point.y))


func _lettering(high: float, at: Vector3, font: String) -> Label3D:
	var label := words("", high, at, Color("fff0cf"), font)
	label.rotation.x = -PI / 2.0
	label.shaded = false
	label.outline_size = 12
	label.outline_modulate = Color("3a1d18")
	return label


## Saddle shoes: white bucks with a navy saddle, red soles and bobby socks folded over nothing.
func _make_partner() -> void:
	_partner = pivot(STANDS[0])
	_partner.rotation.y = -2.3
	for foot: int in 2:
		var node := pivot(_home(foot), _partner)
		var shoe := BowlingAssembly.new()
		var lean := 0.006 if foot == 0 else -0.006
		shoe.rounded(Vector3(0.084, 0.02, 0.15), 0.009, Vector3(lean * 0.5, 0.01, 0.05), "#b5432f r0.7")
		shoe.rounded(Vector3(0.07, 0.026, 0.12), 0.01, Vector3(0, 0.013, -0.06), "#b5432f r0.7")
		shoe.ball(Vector3(0.082, 0.07, 0.13), Vector3(lean, 0.034, 0.066), "#efeadd r0.45")
		shoe.ball(Vector3(0.074, 0.09, 0.11), Vector3(0, 0.044, -0.066), "#efeadd r0.45")
		shoe.ball(Vector3(0.08, 0.1, 0.13), Vector3(lean * 0.5, 0.043, 0.0), "#1f2c55 r0.35")
		shoe.lathe([Vector2(0.03, 0.0), Vector2(0.033, 0.01), Vector2(0.034, 0.04), Vector2(0.038, 0.045), Vector2(0.039, 0.062), Vector2(0.036, 0.068), Vector2(0.03, 0.066), Vector2(0.028, 0.03)], Vector3(0, 0.075, -0.045), "#f6f3ea r0.95", Vector3.ZERO, 16)
		for k: int in 3: # Laces
			shoe.box(Vector3(0.036, 0.004, 0.006), Vector3(lean * 0.6, 0.093 - k * 0.008, 0.002 + k * 0.016), "#f6f3ea r0.9", Vector3(28, 0, 0))
		part(shoe.build(), Vector3.ZERO, node)
		_feet.append(node)
