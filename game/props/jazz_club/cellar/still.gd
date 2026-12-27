class_name LullCellarStill
extends Prop
## The copper pot still. Fill the pot, tip in the botanicals, light the gas, and keep the
## spirit coming in a thread. The spout in the safe goes to one of three vessels: the first
## of the run is thrown away, the heart of it goes in the demijohn, and the last is thrown
## away too. Nothing can go wrong, only taste of it.
##
## The spirit comes over at a slowly rising heat, so the gas has to follow it.

enum To {HEADS, HEARTS, TAILS}

const DEMIJOHN := &"jazz_cellar_demijohn"
const COLD := 62.0
const BOILS := 173.0 # Fahrenheit, where the run begins. It ends near 205.
const RUN_SECONDS := 42.0 # At a flow of 1.
const HEADS_END := 0.11
const TAILS_FROM := 0.72
const KEEP := 0.61 # The share of a run that is hearts.
const POT := Vector3(-0.95, 0.62, 0)
const DIAL := Vector3(-0.95, 1.68, 0.345)
const SAFE := Vector3(1.25, 0.66, 0)
const SPOUT := Vector3(1.25, 0.965, -0.1)
const VESSELS: Array[Vector3] = [Vector3(0.95, 0.12, 0.02), Vector3(1.25, 0.12, 0.05), Vector3(1.56, 0.12, 0.02)]
const NAMES: Array[String] = ["heads", "hearts", "tails"]
const HINT := "[A] [D]  Gas down, up, to keep the needle in the green      [Space]  Move the spout      [Esc]  Step back"

var filled := false
var botanicals: Array = []
var gas := 0.0
var temp := COLD
var run := 0.0 ## How much has come over, from 0 to 1.
var spout := To.HEADS
var caught: Array[float] = [0.0, 0.0, 0.0] ## Heads, hearts and tails in the demijohn.
var strength := 0.0 ## The sum of what went into the demijohn times its proof.
var scorch := 0.0
var batch: Dictionary = {} ## What was run off last, until the table has it.

var _station: PropStation
var _needle: Node3D
var _band: Node3D # The green part of the dial, which moves up as the run goes on.
var _arm: Node3D
var _stream: MeshInstance3D
var _fire: Node3D
var _cock: Node3D
var _wheel: Node3D
var _hatch: Node3D
var _hydrometer: Node3D
var _level: MeshInstance3D
var _fills: Array[MeshInstance3D] = []
var _amounts: Array[float] = [0.0, 0.0, 0.0]
var _jug: Node3D
var _jug_handle: Interactable
var _gas_handle: Interactable
var _roar: AudioStreamPlayer3D
var _boil: AudioStreamPlayer3D
var _drip: AudioStreamPlayer3D
var _said := ""
var _filling := false


func _ready() -> void:
	remember()
	add_to_group(&"jazz_cellar_still")
	_make_pot()
	_make_safe()
	_make_vessels()
	_station = station("Run the still", HINT, Vector3(1.0, 0.5, 0.42), SAFE + Vector3(0, 0.24, 0.03), Vector3(0.16, 1.55, 2.1), Vector3(0.16, 1.03, 0))
	_station.field_of_view = 47.0
	_station.pressed.connect(_press)
	_station.began.connect(_begin)
	_roar = loop("loop_jazz_cellar_gas", POT, -14.0, 9.0)
	_boil = loop("loop_jazz_cellar_boil", POT + Vector3(0, 0.4, 0), -20.0, 9.0)
	_drip = loop("loop_jazz_cellar_drip", SAFE + Vector3(0, 0.2, 0), -14.0, 8.0)
	set_process(false)
	_show()


# --- What the player does

func fill() -> void:
	if filled or _filling:
		Captions.say(self, "The pot is full.")
		return
	_filling = true
	sound("jazz_cellar_valve", POT + Vector3(-0.6, 0.6, 0), -8.0)
	sound("jazz_cellar_fill", POT, -5.0)
	create_tween().tween_property(_wheel, ^"rotation:z", _wheel.rotation.z - TAU, 1.0).set_trans(Tween.TRANS_SINE)
	var rise := create_tween()
	rise.tween_method(_set_level, 0.0, 1.0, 2.6)
	await rise.finished
	_filling = false
	filled = true
	batch = {}
	caught = [0.0, 0.0, 0.0]
	_amounts = [0.0, 0.0, 0.0]
	strength = 0.0
	scorch = 0.0
	run = 0.0
	spout = To.HEADS
	_show()


## Puts scoops of botanicals in the pot.
func charge(what: Array) -> void:
	botanicals.append_array(what)
	sound("jazz_cellar_scoop", POT + Vector3(0, 0.7, 0.4), -5.0, 0.8)
	var tween := create_tween()
	tween.tween_property(_hatch, ^"rotation:x", -1.5, 0.3)
	tween.tween_interval(0.6)
	tween.tween_property(_hatch, ^"rotation:x", 0.0, 0.3)


func _use_hatch(player: Player) -> void:
	var item := Hands.of(player).item
	if item != null and item.id == LullCellarBotanicals.PAN:
		if run > 0.0 and filled:
			Captions.say(self, "The still is running. Wait for the next batch.")
			return
		charge(item.data.botanicals)
		Hands.of(player).discard()
		Captions.say(self, "You tip them into the pot." if filled else "You tip them into the pot. It still has to be filled. The wheel is on the left.")
	elif botanicals.is_empty():
		Captions.say(self, "The pot is full of grain spirit and water." if filled else "The pot is clean and empty.")
	else:
		var names := LullCellarGin.kinds(botanicals).map(func(id: String) -> String: return LullCellarGin.title(id).to_lower())
		Captions.say(self, "The pot holds %s." % LullCellarGin.listed(names))


func use_gas() -> void:
	if gas > 0.0:
		set_gas(0.0)
	elif not filled:
		Captions.say(self, "The pot is empty. The wheel on the left fills it.")
	else:
		sound("hotel_match", POT + Vector3(0, -0.2, 0.5), -8.0)
		sound("jazz_cellar_gas_on", POT + Vector3(0, -0.2, 0.3), -6.0)
		set_gas(1.0)
		if botanicals.is_empty():
			Captions.say(self, "There are no botanicals in the pot, so this will be plain spirit.")


func set_gas(now: float) -> void:
	gas = clampf(now, 0.0, 1.0)
	set_process(is_inside_tree() and (gas > 0.0 or temp > COLD + 1.0))
	_show_heat()


func move_spout() -> void:
	spout = ((spout + 1) % 3) as To
	sound("jazz_cellar_spout", SPOUT, -9.0)
	_turn_arm(0.35)
	_station.say_hint("Spout: %s      %s" % [NAMES[spout], HINT])


func drain() -> void:
	if gas > 0.0:
		Captions.say(self, "Turn the gas out first.")
	elif not filled and botanicals.is_empty():
		Captions.say(self, "The pot is empty already.")
	else:
		sound("jazz_cellar_fill", POT, -9.0, 0.8)
		Captions.say(self, "You empty the pot into the drain.")
		_empty()
		create_tween().tween_method(_set_level, _level.scale.y, 0.0, 1.5)


## Lifts out the demijohn, which ends the run.
func take_demijohn(player: Player) -> void:
	if Hands.has(self, String(DEMIJOHN)):
		batch = Hands.of(player).item.data.duplicate(true)
		Hands.of(player).discard()
		sound("hotel_clink", VESSELS[1], -10.0, 0.6)
		_show()
		return
	if batch.is_empty():
		if caught[0] + caught[1] + caught[2] < 0.03:
			Captions.say(self, "The demijohn is empty. The good part of the run goes in here.")
			return
		finish()
	var item := Held.new(DEMIJOHN, "Demijohn of raw gin", Vector3(0.26, 0.42, 0.26))
	item.data = batch.duplicate(true)
	item.add_child(demijohn(clampf(float(batch.get("hearts", 0.5)) + 0.1, 0.1, 1.0)))
	item.pose = Transform3D(Basis.from_euler(Vector3(0.1, 0.4, 0)), Vector3(0.16, -0.62, -0.6))
	Hands.of(player).take(item)
	Captions.say(self, "The gin is too strong to drink. Add water to it at the table on the right.")
	_show()


## The end of the run. The pot is drained, and what was caught becomes a batch.
func finish() -> void:
	var all := caught[0] + caught[1] + caught[2]
	if all >= 0.03:
		batch = {
			"botanicals": botanicals.duplicate(),
			"heads": clampf(caught[0] / HEADS_END, 0.0, 1.0),
			"hearts": clampf(caught[1] / KEEP, 0.0, 1.0),
			"tails": clampf(caught[2] / (1.0 - TAILS_FROM), 0.0, 1.0),
			"scorch": clampf(scorch, 0.0, 1.0),
			"proof": strength / all,
		}
	_empty()


func _empty() -> void:
	filled = false
	botanicals = []
	run = 0.0
	caught = [0.0, 0.0, 0.0]
	set_gas(0.0)
	_show()


# --- The run

func _begin() -> void:
	if not filled:
		_station.say_hint("The pot is empty. The wheel on its left fills it.      [Esc]  Step back")
	elif gas <= 0.0:
		_station.say_hint("[D]  Light the gas      [Space]  Move the spout      [Esc]  Step back")
	else:
		_station.say_hint(HINT)


func _press(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"fire"):
		move_spout()
	elif event.is_action_pressed(&"right") and gas <= 0.0:
		use_gas()
		if gas > 0.0:
			_station.say_hint(HINT)


## How fast it comes over. Around 0.4 to 1.1 is a good run, and more is a hurried one.
func flow() -> float:
	return clampf((temp - BOILS - run * 26.0) / 14.0, 0.0, 1.8) if filled else 0.0


## The strength of what is coming over now.
func proof_now() -> float:
	return lerpf(172.0, 52.0, pow(run, 1.7))


func _process(delta: float) -> void:
	if _station.in_use():
		var side := _station.stick().x
		if side != 0.0 and gas > 0.0:
			set_gas(maxf(gas + side * delta * 0.45, 0.04))
	step(delta)


## Lets the still work for some seconds. A test can call it.
func step(delta: float) -> void:
	var goal := COLD + gas * 172.0 # At full gas it would pass 230, all in good time.
	temp += (goal - temp) * (1.0 - exp(-delta * 0.115))
	var now := flow()
	if now > 0.0:
		_run_off(now, delta)
	elif filled and run > 0.0 and not _said in ["", "cold"]:
		_said = "cold"
		Captions.say(self, "The spirit has stopped. It needs more heat.", 4.0)
	_show_heat()
	if gas <= 0.0 and temp < COLD + 1.0:
		set_process(false)


func _run_off(now: float, delta: float) -> void:
	var amount := minf(now * delta / RUN_SECONDS, 1.0 - run)
	scorch += maxf(now - 1.15, 0.0) * delta * 0.09
	var kind := 0 if run < HEADS_END else 1 if run < TAILS_FROM else 2
	_amounts[spout] += amount
	if spout == To.HEARTS:
		caught[kind] += amount
		strength += amount * proof_now()
	run += amount
	_show_amounts()
	_smell(kind, now)
	if run >= 0.999:
		sound("jazz_cellar_valve", POT, -8.0, 0.8)
		var kept := caught[0] + caught[1] + caught[2] >= 0.03
		finish()
		Captions.say(self, "The run is over. " + ("The demijohn is ready to take." if kept else "The demijohn is empty."), 5.0)
		if _station.in_use():
			_station.say_hint("[Esc]  Step back")


## What the safe smells of. This is how a distiller knows when to turn the spout.
func _smell(kind: int, now: float) -> void:
	var what: String = "hot" if now > 1.25 else ["heads", "hearts", "tails"][kind]
	if kind == 1 and what != "hot":
		what = "soon" if run > TAILS_FROM - 0.09 else "early" if run < HEADS_END + 0.05 else "hearts"
	if what == _said:
		return
	_said = what
	var words_: String = {
		"hot": "It is coming over too fast. Turn the gas down.",
		"heads": "The spirit is coming over. It smells of nail polish. These are the heads.",
		"early": "The smell of nail polish is gone. The hearts have started.",
		"hearts": "It smells clean. This belongs in the demijohn.",
		"soon": "The smell is getting weaker. The tails will start soon.",
		"tails": "It smells of wet cardboard. These are the tails.",
	}[what]
	Captions.say(self, words_, 4.0)


# --- What it shows

func _show() -> void:
	_set_level(1.0 - run * 0.8 if filled else 0.0)
	_turn_arm(0.0)
	_show_amounts()
	_show_heat()
	var away := is_inside_tree() and Hands.has(self, String(DEMIJOHN))
	_jug.visible = not away
	_jug_handle.prompt = "Put the demijohn back" if away else "Take the demijohn"
	if not batch.is_empty():
		_fills[1].visible = true
		_fills[1].scale.y = clampf(float(batch.hearts) + 0.1, 0.1, 1.0)


func _show_heat() -> void:
	_needle.rotation.z = deg_to_rad(lerpf(135.0, -135.0, clampf((temp - 60.0) / 180.0, 0.0, 1.0)))
	_band.rotation.z = -deg_to_rad(270.0 * run * 26.0 / 180.0)
	_cock.rotation.z = -gas * 1.4
	_gas_handle.prompt = "Turn out the gas" if gas > 0.0 else "Light the gas"
	_fire.visible = gas > 0.0
	_fire.scale = Vector3(1, 0.35 + gas * 0.9, 1)
	var now := flow()
	_stream.visible = now > 0.0
	_stream.scale = Vector3(0.5 + now, 1, 0.5 + now)
	_hydrometer.position.y = lerpf(0.0, 0.075, clampf((172.0 - proof_now()) / 120.0, 0.0, 1.0)) if now > 0.0 else -0.02
	for one: Array in [[_roar, gas > 0.0, gas * 8.0 - 20.0], [_boil, filled and temp > 160.0, clampf((temp - 200.0) * 0.4, -14.0, 0.0) - 12.0], [_drip, now > 0.0, -14.0]]:
		var speaker := one[0] as AudioStreamPlayer3D
		speaker.volume_db = one[2]
		if bool(one[1]) != speaker.playing and speaker.is_inside_tree():
			speaker.playing = one[1]
		speaker.pitch_scale = 1.0 if speaker != _drip else 0.8 + now * 0.4
	if filled:
		_set_level(1.0 - run * 0.8)


func _show_amounts() -> void:
	for i: int in 3:
		var size: float = [HEADS_END * 2.0, KEEP * 1.25, 0.5][i]
		_fills[i].visible = _amounts[i] > 0.002
		_fills[i].scale.y = clampf(_amounts[i] / size, 0.02, 1.0)


func _set_level(now: float) -> void:
	_level.visible = now > 0.01
	_level.scale.y = maxf(now, 0.01)


func _turn_arm(seconds: float) -> void:
	var goal := deg_to_rad([-62.0, 0.0, 62.0][spout])
	if seconds <= 0.0:
		_arm.rotation.y = goal
		return
	create_tween().tween_property(_arm, ^"rotation:y", goal, seconds).set_trans(Tween.TRANS_SINE)


# --- Its moving parts

func _make_pot() -> void:
	var brass := "#b8924e r0.32 m0.9"
	# The thermometer on the head.
	var dial := pivot(DIAL)
	var face := BowlingAssembly.new()
	face.cylinder(0.125, 0.03, Vector3(0, 0, -0.006), brass, Vector3(90, 0, 0), 32)
	face.cylinder(0.112, 0.004, Vector3(0, 0, 0.0095), "#ece2c8 r0.7", Vector3(90, 0, 0), 32)
	for i: int in 19:
		var f := 60.0 + i * 10.0
		var a := deg_to_rad(lerpf(135.0, -135.0, (f - 60.0) / 180.0))
		var long := 0.016 if i % 2 == 0 else 0.009
		face.box(Vector3(0.0022, long, 0.001), Vector3(-sin(a), cos(a), 0) * (0.107 - long / 2.0) + Vector3(0, 0, 0.012), "#26221e r0.7", Vector3(0, 0, rad_to_deg(a)))
	_band = pivot(Vector3.ZERO, dial)
	var green := BowlingAssembly.new()
	for i: int in 4: # The heat for a good run. The pot boils higher as it empties, so this follows.
		var a := deg_to_rad(lerpf(135.0, -135.0, (BOILS + 7.0 + i * 2.8 - 60.0) / 180.0))
		green.box(Vector3(0.0085, 0.009, 0.001), Vector3(-sin(a), cos(a), 0) * 0.082 + Vector3(0, 0, 0.0122), "#5f8a5a r0.7", Vector3(0, 0, rad_to_deg(a)))
	part(face.build(), Vector3.ZERO, dial)
	part(green.build(), Vector3.ZERO, _band)
	for f: int in [60, 100, 140, 180, 220]:
		var a := deg_to_rad(lerpf(135.0, -135.0, (f - 60.0) / 180.0))
		RomeStreet.paint(words(str(f), 0.019, Vector3(-sin(a) * 0.064, cos(a) * 0.064, 0.014), Color("26221e"), "serif_bold", dial))
	RomeStreet.paint(words("°F", 0.018, Vector3(0, -0.05, 0.014), Color("26221e"), "serif", dial))
	_needle = pivot(Vector3(0, 0, 0.016), dial)
	box(Vector3(0.004, 0.09, 0.0015), Vector3(0, 0.032, 0), "#a5281f r0.5", _needle)
	cylinder(0.009, 0.006, Vector3.ZERO, brass, _needle).rotation.x = PI / 2.0
	handle("Read the thermometer", Vector3(0.26, 0.26, 0.08), DIAL, func(_by: Player) -> void:
		Captions.say(self, "It reads %d degrees. %s" % [roundi(temp), "The spirit comes over at %d." % ceili(BOILS + run * 26.0) if flow() <= 0.0 else "The spirit is running well." if flow() < 1.2 else "That is too hot."]))
	# The hatch on the shoulder.
	var shoulder := pivot(POT + Vector3(0, 0.665, 0.39))
	shoulder.rotation.x = 0.9
	_hatch = pivot(Vector3(0, 0, -0.11), shoulder)
	var lid := BowlingAssembly.new()
	lid.lathe([Vector2(0, 0), Vector2(0.115, 0), Vector2(0.118, 0.006), Vector2(0.115, 0.014), Vector2(0.09, 0.02), Vector2(0.03, 0.034), Vector2(0, 0.036)], Vector3(0, 0.012, 0.11), "#c77a55 r0.28 m0.9", Vector3.ZERO, 24)
	lid.tube([Vector3(-0.035, 0.036, 0.11), Vector3(-0.03, 0.07, 0.11), Vector3(0.03, 0.07, 0.11), Vector3(0.035, 0.036, 0.11)], 0.007, brass)
	part(lid.build(), Vector3.ZERO, _hatch)
	handle("Open the hatch", Vector3(0.26, 0.2, 0.26), POT + Vector3(0, 0.71, 0.45), _use_hatch)
	# The wheel that fills it, and the sight glass.
	_wheel = pivot(POT + Vector3(-0.42, 0.98, 0.3))
	var wheel := BowlingAssembly.new()
	var rim: Array[Vector3] = []
	for i: int in 17:
		rim.append(Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * 0.075)
	wheel.tube(rim, 0.009, "#8a2f24 r0.5")
	for i: int in 3:
		wheel.box(Vector3(0.14, 0.01, 0.006), Vector3.ZERO, "#8a2f24 r0.5", Vector3(0, 0, i * 60))
	wheel.cylinder(0.014, 0.06, Vector3(0, 0, -0.02), brass, Vector3(90, 0, 0), 12)
	part(wheel.build(), Vector3.ZERO, _wheel)
	handle("Fill the pot", Vector3(0.22, 0.22, 0.14), _wheel.position, func(_by: Player) -> void: fill())
	_level = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.0085, 0), Vector2(0.0085, 0.4), Vector2(0, 0.4)]), Blocks.material("#e9c98a r0.1 g0.25"), 8), POT + Vector3(0.33, 0.12, 0.47))
	# The gas.
	_fire = pivot(POT + Vector3(0, -0.155, 0))
	var flames := BowlingAssembly.new()
	for ring: Vector2 in [Vector2(16, 0.24), Vector2(9, 0.13)]:
		for i: int in int(ring.x):
			var a := TAU * i / ring.x
			flames.lathe([Vector2(0, 0), Vector2(0.011, 0.012), Vector2(0.012, 0.035), Vector2(0.006, 0.085), Vector2(0, 0.12)], Vector3(cos(a) * ring.y, 0, sin(a) * ring.y), "#5b8cff g2.2 a0.7", Vector3.ZERO, 6)
			flames.lathe([Vector2(0, 0), Vector2(0.006, 0.01), Vector2(0.004, 0.035), Vector2(0, 0.05)], Vector3(cos(a) * ring.y, 0.002, sin(a) * ring.y), "#d8ecff g3", Vector3.ZERO, 5)
	var fire := part(flames.build(), Vector3.ZERO, _fire)
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cock = pivot(POT + Vector3(0.12, -0.3, 0.66))
	box(Vector3(0.016, 0.1, 0.012), Vector3(0, 0.035, 0.014), "#8a2f24 r0.5", _cock)
	cylinder(0.016, 0.03, Vector3.ZERO, brass, _cock).rotation.x = PI / 2.0
	_gas_handle = handle("Light the gas", Vector3(0.34, 0.26, 0.2), _cock.position + Vector3(0, 0.03, 0.02), func(_by: Player) -> void: use_gas())
	var tap := pivot(POT + Vector3(-0.3, 0.06, 0.52))
	tube([Vector3(0, 0, -0.1), Vector3(0, 0, 0.02), Vector3(0, -0.05, 0.035)], 0.013, brass, tap)
	box(Vector3(0.07, 0.01, 0.014), Vector3(0, 0.028, 0), brass, tap)
	handle("Drain the pot", Vector3(0.16, 0.16, 0.18), tap.position, func(_by: Player) -> void: drain())


func _make_safe() -> void:
	_arm = pivot(SPOUT)
	var arm := BowlingAssembly.new()
	arm.cylinder(0.018, 0.05, Vector3.ZERO, "#b8924e r0.3 m0.9", Vector3.ZERO, 14)
	arm.tube([Vector3(0, -0.01, 0), Vector3(0, -0.01, 0.14), Vector3(0, -0.02, 0.215), Vector3(0, -0.05, 0.235)], 0.011, "#c77a55 r0.3 m0.9", 8)
	part(arm.build(), Vector3.ZERO, _arm)
	_stream = cylinder(0.0024, 0.1, Vector3(0, -0.1, 0.235), "#eef6f8 r0.05 g0.4 a0.75", _arm)
	_hydrometer = pivot(SAFE + Vector3(0.36, 0.12, -0.13))
	var stem := pivot(Vector3.ZERO, _hydrometer)
	var glass := BowlingAssembly.new()
	glass.lathe([Vector2(0, 0), Vector2(0.008, 0.006), Vector2(0.009, 0.05), Vector2(0.0028, 0.07), Vector2(0.0028, 0.17), Vector2(0, 0.172)], Vector3.ZERO, "#e8dcae r0.2", Vector3.ZERO, 10)
	glass.lathe([Vector2(0, -0.012), Vector2(0.0075, -0.008), Vector2(0.0085, 0.004), Vector2(0, 0.006)], Vector3.ZERO, "#3a3c40 r0.3 m0.8", Vector3.ZERO, 10)
	part(glass.build(), Vector3.ZERO, stem)


func _make_vessels() -> void:
	var clear := "#c8dcd8 r0.05 a0.24"
	var spirit := "#e6eef0 r0.05 a0.5"
	var jar := VESSELS[0]
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.072, 0), Vector2(0.076, 0.008), Vector2(0.076, 0.2), Vector2(0.06, 0.225), Vector2(0.06, 0.25)]), Blocks.material(clear), 18), jar)
	_fills.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.07, 0), Vector2(0.07, 0.19), Vector2(0, 0.19)]), Blocks.material(spirit), 18), jar + Vector3(0, 0.006, 0)))
	_jug = pivot(VESSELS[1])
	_jug.add_child(demijohn(0.0))
	_fills.append(part(Shapes.lathe(_shoulders(0.118), Blocks.material(spirit), 20), Vector3(0, 0.008, 0), _jug))
	var bucket := BowlingAssembly.new()
	bucket.lathe([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.115, 0.2), Vector2(0.12, 0.205), Vector2(0.12, 0.215), Vector2(0.112, 0.213)], VESSELS[2], "#8d9296 r0.45 m0.7", Vector3.ZERO, 20)
	bucket.lathe([Vector2(0.111, 0.21), Vector2(0.083, 0.008), Vector2(0, 0.008)], VESSELS[2], "#7d8286 r0.5 m0.6", Vector3.ZERO, 20)
	var hoop: Array[Vector3] = []
	for i: int in 9:
		var a := PI * i / 8.0
		hoop.append(VESSELS[2] + Vector3(cos(a) * 0.118, 0.19 - sin(a) * 0.05, 0.02 + sin(a) * 0.1))
	bucket.tube(hoop, 0.003, "#5c6064 r0.4 m0.8", 5)
	part(bucket.build(), Vector3.ZERO)
	_fills.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.106, 0.17), Vector2(0, 0.17)]), Blocks.material("#cdd2c8 r0.05 a0.6"), 20), VESSELS[2] + Vector3(0, 0.01, 0)))
	_jug_handle = handle("Take the demijohn", Vector3(0.26, 0.44, 0.24), VESSELS[1] + Vector3(0, 0.21, 0.03), func(player: Player) -> void: take_demijohn(player))


static func _shoulders(wide: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(0, 0), Vector2(wide * 0.9, 0), Vector2(wide, 0.02), Vector2(wide, 0.2), Vector2(wide * 0.8, 0.27), Vector2(wide * 0.4, 0.31), Vector2(0, 0.31)])


## A glass demijohn in its basket, standing on its underside.
static func demijohn(full: float) -> Node3D:
	var made := Node3D.new()
	var weld := BowlingAssembly.new()
	for i: int in 5:
		weld.lathe([Vector2(0.128, 0), Vector2(0.133, 0.008), Vector2(0.128, 0.016)], Vector3(0, 0.004 + i * 0.017, 0), ["#a8874f r0.9", "#8f7040 r0.9"][i % 2], Vector3.ZERO, 20)
	weld.cylinder(0.022, 0.03, Vector3(0, 0.41, 0), "#a8855c r0.9", Vector3.ZERO, 12)
	Blocks.add_mesh(made, "Basket", weld.build(), Vector3.ZERO)
	Blocks.add_mesh(made, "Glass", Shapes.lathe(PackedVector2Array([Vector2(0, 0.002), Vector2(0.12, 0.002), Vector2(0.126, 0.02), Vector2(0.126, 0.21), Vector2(0.105, 0.28), Vector2(0.05, 0.325), Vector2(0.027, 0.345), Vector2(0.025, 0.39), Vector2(0.031, 0.393), Vector2(0.031, 0.406)]), Blocks.material("#9fc2ae r0.05 a0.3"), 22), Vector3.ZERO)
	if full > 0.0:
		var spirit := Blocks.add_mesh(made, "Spirit", Shapes.lathe(_shoulders(0.118), Blocks.material("#e6eef0 r0.05 a0.5"), 20), Vector3(0, 0.008, 0))
		spirit.scale.y = full
	return made


# --- Saves

func capture() -> Variant:
	return {"filled": filled, "botanicals": botanicals, "gas": gas, "temp": temp, "run": run, "spout": spout, "caught": caught, "amounts": _amounts, "strength": strength, "scorch": scorch, "batch": batch}


func restore(state: Variant) -> void:
	var saved := state as Dictionary
	filled = bool(saved.get("filled", false))
	botanicals = saved.get("botanicals", [])
	temp = float(saved.get("temp", COLD))
	run = float(saved.get("run", 0.0))
	spout = int(saved.get("spout", 0)) as To
	strength = float(saved.get("strength", 0.0))
	scorch = float(saved.get("scorch", 0.0))
	batch = saved.get("batch", {})
	for i: int in 3:
		caught[i] = float((saved.get("caught", caught) as Array)[i])
		_amounts[i] = float((saved.get("amounts", _amounts) as Array)[i])
	set_gas(float(saved.get("gas", 0.0)))
	_show()
