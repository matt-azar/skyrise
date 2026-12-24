class_name RestPastryChocolate
extends RestPastryWork
## Tempering on marble. Spread the chocolate out and scrape it together until it has
## cooled to the first line on the thermometer, warm it a little to the second, and fill
## the mold. Tempered well it comes out glossy and snaps. Otherwise it is only delicious.

enum Step {COOL, WARM, FILL, KNOCK, DONE}

const TOP := 0.9
const SLAB := Vector3(-0.08, TOP + 0.004, 0.12)
const MOLD := Vector3(0.38, TOP, 0.12)
const TRAY := Vector3(0.76, TOP + 0.018, 0.12)
const MELTED := 45.0
const COOL := 27.0 # Degrees, where it sets.
const WORK := 31.5 # And where it can be poured.
const CAVITIES := 8
const KNOCKS := 3
const MOST := 16
## Name, paint, and what it is like.
const FILLINGS: Dictionary[String, Array] = {
	"praline": ["Praline", "#b98a50 r0.8", "Hazelnuts, burnt just enough."],
	"orange": ["Orange", "#e08a2a r0.5", "The peel does all the talking."],
	"coffee": ["Coffee", "#4a2c1c r0.6", "Awake. Suddenly, and for hours."],
	"cherry": ["Cherry in kirsch", "#8f1f2c r0.4", "Mostly kirsch. The cherry is a witness."],
}

var step := Step.COOL
var degrees := MELTED
## How well it was worked while it cooled, from 0 to 1.
var worked := 0.0
var filled: Array = []
var filling := "praline"
var knocks := 0
var gloss := 1.0
## What lies on the tray: [filling, gloss].
var tray: Array = []

var _pool: Node3D
var _pool_mesh: MeshInstance3D
var _ridges: Array[MeshInstance3D] = []
var _paint: StandardMaterial3D
var _scraper: Node3D
var _mercury: MeshInstance3D
var _digits: Label3D
var _mold: Node3D
var _wells: Array[MeshInstance3D] = []
var _dots: Array[MeshInstance3D] = []
var _bonbons: Array[Node3D] = []
var _tray_handle: Interactable
var _spread := 0.0
var _stroke := 0.0
var _clock := 0.0
var _scraping: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_paint = fresh("#3b2014 r0.12")
	_pool = pivot(SLAB)
	_pool_mesh = part(Shapes.sphere(Vector3(0.3, 0.02, 0.26), Blocks.material("#ffffff"), 30), Vector3.ZERO, _pool)
	_pool_mesh.material_override = _paint
	for i: int in 6:
		var ridge := part(Shapes.sphere(Vector3(0.03, 0.009, 0.2 - 0.02 * absi(i - 3)), Blocks.material("#ffffff"), 10), Vector3(-0.1 + 0.04 * i, 0.008, 0), _pool)
		ridge.material_override = _paint
		_ridges.append(ridge)
	_scraper = pivot(SLAB + Vector3(-0.19, 0, 0))
	box(Vector3(0.003, 0.08, 0.13), Vector3(0, 0.04, 0), "#c9c8c2 r0.2 m0.95", _scraper)
	rounded(Vector3(0.022, 0.03, 0.135), 0.01, Vector3(0, 0.092, 0), "#8a5a34 r0.6", _scraper)
	# The thermometer leans on the marble, with a gilt line at each place that matters.
	var gauge := pivot(Vector3(-0.4, TOP + 0.01, -0.12))
	gauge.rotation = Vector3(-0.25, 0.25, 0)
	rounded(Vector3(0.075, 0.27, 0.012), 0.005, Vector3(0, 0.135, 0), "#c39a66 r0.6", gauge)
	box(Vector3(0.012, 0.21, 0.004), Vector3(0, 0.145, 0.007), "#f6f1e2 r0.3", gauge)
	_mercury = box(Vector3(0.0055, 1.0, 0.003), Vector3.ZERO, "#a3222a r0.3", gauge)
	ball(0.009, Vector3(0, 0.034, 0.008), "#a3222a r0.3", gauge)
	for mark: Array in [[COOL, "SETS"], [WORK, "POURS"], [MELTED, "HOT"]]:
		box(Vector3(0.022, 0.0022, 0.004), Vector3(0.006, _rung(mark[0]), 0.0085), "#1f6468 r0.4", gauge)
		words(mark[1], 0.0095, Vector3(0.026, _rung(mark[0]) + 0.007, 0.0075), Color("1f2a28"), "deco", gauge)
	_digits = words("", 0.015, Vector3(-0.022, 0.255, 0.0075), Color("1f2a28"), "deco", gauge)
	await FloorManager.breathe(self)
	_mold = pivot(MOLD)
	rounded(Vector3(0.25, 0.026, 0.15), 0.005, Vector3(0, 0.013, 0), "#a9adae r0.25 m0.85", _mold)
	for i: int in CAVITIES:
		var at := Vector3(-0.084 + 0.056 * (i % 4), 0.0262, -0.034 + 0.068 * (i / 4))
		cylinder(0.021, 0.002, at, "#55595a r0.3 m0.8", _mold)
		var well := cylinder(0.0205, 0.003, at + Vector3.UP * 0.0008, "#3b2014 r0.12", _mold)
		well.hide()
		_wells.append(well)
		var dot := cylinder(0.011, 0.003, at + Vector3.UP * 0.0022, "#ffffff", _mold)
		dot.hide()
		_dots.append(dot)
	_tray_handle = handle("", Vector3(0.46, 0.14, 0.28), TRAY + Vector3(0, 0.05, 0), _taste)
	_scraping = loop("loop_restaurant_pastry_scrape", SLAB, -10.0, 8.0)
	open_work("Temper chocolate", Vector3(0.95, 0.34, 0.3), Vector3(0, 1.08, 0.22), Vector3(0.08, 1.52, 0.74), Vector3(0.08, 0.93, 0.04), 52.0)
	plane = TOP + 0.03
	Blocks.light_from_probes(self)
	tray = [["praline", 1.0], ["orange", 1.0], ["cherry", 1.0]]
	_show()
	_show_tray()
	restore({"step": 2, "filled": ["praline", "orange", "cherry"], "tray": [["orange", 1.0], ["cherry", 1.0], ["coffee", 0.2], ["praline", 0.2], ["praline", 1.0], ["praline", 1.0], ["praline", 1.0], ["praline", 1.0], ["orange", 1.0]]}) # SAMPLE


func capture() -> Variant:
	return {"step": step, "degrees": degrees, "worked": worked, "filled": filled, "filling": filling, "knocks": knocks, "gloss": gloss, "tray": tray}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	step = clampi(int(was.get("step", 0)), 0, Step.DONE) as Step
	degrees = float(was.get("degrees", MELTED))
	worked = float(was.get("worked", 0.0))
	filled = (was.get("filled", []) as Array).duplicate()
	filling = String(was.get("filling", "praline"))
	knocks = int(was.get("knocks", 0))
	gloss = float(was.get("gloss", 1.0))
	tray = (was.get("tray", []) as Array).duplicate(true)
	if not FILLINGS.has(filling):
		filling = "praline"
	_show()
	_show_tray()


static func _rung(heat: float) -> float:
	return 0.05 + 0.18 * clampf((heat - 22.0) / 24.0, 0.0, 1.0)


func _begun() -> void:
	_tell()


func _ended() -> void:
	_scraping.stop()
	Captions.offer(self, [])


func _tell() -> void:
	Captions.offer(self, [])
	match step:
		Step.COOL:
			work.say_hint("Hold and sweep the scraper from side to side, or hold Space")
		Step.WARM:
			work.say_hint("Hold to warm it over the pan. Let go at the second line")
		Step.FILL:
			work.say_hint("Choose a filling.   Click to fill each cup")
			var names: Array = []
			for id: String in FILLINGS:
				names.append(FILLINGS[id][0])
			Captions.offer(self, names)
		Step.KNOCK:
			work.say_hint("It has set. Click to knock them out")
		Step.DONE:
			work.say_hint("Click to melt some more")


func _answered(which: int) -> void:
	if which < FILLINGS.size():
		filling = FILLINGS.keys()[which]
		sound("click", MOLD, -20.0)
		Captions.say(self, FILLINGS[filling][0] + ".")


func _pressed() -> void:
	_clock = 0.0
	match step:
		Step.FILL:
			fill_cup()
		Step.KNOCK:
			knock()
		Step.DONE:
			step = Step.COOL
			degrees = MELTED
			worked = 0.0
			filled = []
			sound("restaurant_pastry_fold", SLAB, -8.0, 0.8)
			_tell()
			_show()


func _released() -> void:
	if step == Step.WARM and degrees > COOL + 1.0:
		_settle()


func _moved(from: Vector3, to: Vector3) -> void:
	if step == Step.COOL and is_down:
		_stroke += Vector2(to.x - from.x, to.z - from.z).length()


func _process(delta: float) -> void:
	if step == Step.COOL:
		if is_down and by_key:
			_clock += delta
			hand = SLAB + Vector3(sin(_clock * 4.0) * 0.14, 0, 0)
			_stroke += absf(cos(_clock * 4.0)) * 0.56 * delta
		var moved := minf(_stroke, 1.6 * delta)
		_stroke = 0.0
		RestPastryWork.play_while(_scraping, moved > 0.05 * delta and is_down)
		if is_down:
			_scraper.position = Vector3(clampf(hand.x, SLAB.x - 0.2, SLAB.x + 0.2), TOP + 0.004, clampf(hand.z, SLAB.z - 0.08, SLAB.z + 0.08))
			_scraper.rotation.z = 0.3 * signf(hand.x - SLAB.x)
		if moved > 0.0:
			scrape(moved)
	elif step == Step.WARM and is_down:
		degrees += delta * 1.5
		if degrees > 40.0:
			_settle()
		_show()


## Moves the chocolate over cold marble by so many meters of the scraper.
func scrape(meters: float) -> void:
	_spread = clampf(_spread + meters * 0.4, 0.0, 1.0)
	degrees = maxf(degrees - meters * 2.1, COOL)
	worked = minf(worked + meters * 0.13, 1.0)
	if degrees <= COOL:
		step = Step.WARM
		_scraping.stop()
		is_down = false
		_spread = 0.0
		sound("restaurant_pastry_glint", SLAB, -16.0, 0.8)
		Captions.say(self, "Thick and cool. Now back over the pan, only for a moment.")
		if work.in_use():
			_tell()
	_show()


func _settle() -> void:
	var off := absf(degrees - WORK)
	gloss = clampf(1.15 - 0.22 * off, 0.0, 1.0)
	step = Step.FILL
	is_down = false
	Captions.say(self, "It shines like a piano." if gloss > 0.85 else "A little warm. It will bloom, like an old mirror." if degrees > WORK else "A little cool. Quickly, then.")
	if work.in_use():
		_tell()
	_show()


func fill_cup() -> void:
	filled.append(filling)
	sound("restaurant_pastry_drop", MOLD, -12.0, randf_range(0.9, 1.15))
	if filled.size() >= CAVITIES:
		step = Step.KNOCK
		knocks = 0
		if work.in_use():
			_tell()
	_show()


func knock() -> void:
	knocks += 1
	sound("restaurant_pastry_knock", MOLD, -4.0, randf_range(0.95, 1.05))
	var jolt := create_tween()
	jolt.tween_property(_mold, "position:y", TOP + 0.05, 0.08)
	jolt.tween_property(_mold, "position:y", TOP, 0.06)
	if knocks >= KNOCKS:
		for each: String in filled:
			tray.append([each, gloss])
		while tray.size() > MOST: # Nobody has been eating.
			tray.pop_front()
		_show_tray()
		filled = []
		step = Step.DONE
		Captions.say(self, "They fall out like buttons, shining." if gloss > 0.85 else "They fall out, a little gray. They will be eaten first.")
		if work.in_use():
			_tell()
	_show()


func _taste(player: Player) -> void:
	if tray.is_empty():
		Captions.say(self, "Only a print of where they were.")
		return
	var one: Array = tray.pop_back()
	var made := Held.new("bonbon:" + String(one[0]), String(FILLINGS[one[0]][0]) + " bonbon", Vector3(0.05, 0.03, 0.05))
	made.pose = Transform3D(Basis(Vector3.RIGHT, 0.4), Vector3(0.1, -0.16, -0.32))
	made.data = {"filling": one[0], "gloss": one[1]}
	made.verb = "Eat"
	made.on_use = func(eater: Player) -> void:
		Sounds.play(made, "restaurant_pastry_tink" if float(made.data.gloss) > 0.85 else "bite", Vector3.ZERO, -10.0, 0.7)
		Captions.say(made, ("Snap. " if float(made.data.gloss) > 0.85 else "") + String(FILLINGS[made.data.filling][2]))
		Hands.of(eater).discard()
	_bonbon(made, one)
	Hands.of(player).take(made)
	sound("hotel_clink", TRAY, -22.0)
	_show_tray()


func _bonbon(root: Node3D, facts: Array) -> Node3D:
	var made := pivot(Vector3.ZERO, root)
	var shine := clampf(float(facts[1]), 0.0, 1.0)
	var coat := "#%s r%.2f" % [Color("6d5446").lerp(Color("35190e"), shine).to_html(false), lerpf(0.7, 0.08, shine)]
	lathe([Vector2(0, 0), Vector2(0.02, 0), Vector2(0.0205, 0.004), Vector2(0.017, 0.013), Vector2(0.011, 0.018), Vector2(0, 0.0195)], Vector3.ZERO, coat, made)
	ball(0.0035, Vector3(0, 0.0195, 0), String(FILLINGS[facts[0]][1]), made)
	return made


func _show() -> void:
	var on_slab := step == Step.COOL or step == Step.WARM
	_pool.visible = on_slab
	var thick := clampf((MELTED - degrees) / (MELTED - COOL), 0.0, 1.0)
	_pool.scale = Vector3(0.75 + 0.45 * _spread, 1.0 + thick * 0.8 - 0.35 * _spread, 0.85 + 0.2 * _spread) if step == Step.COOL else Vector3(0.6, 2.0, 0.6)
	_paint.roughness = lerpf(0.08, 0.34, thick) if step != Step.WARM else 0.2
	for ridge: MeshInstance3D in _ridges:
		ridge.visible = step == Step.COOL and thick > 0.12
		ridge.scale.y = maxf(thick * 1.5, 0.05)
	_mercury.scale.y = _rung(degrees) - 0.034
	_mercury.position = Vector3(0, 0.034 + _mercury.scale.y / 2.0, 0.0085)
	_digits.text = "%d°" % roundi(degrees)
	for i: int in CAVITIES:
		_wells[i].visible = i < filled.size()
		_dots[i].visible = i < filled.size() and step == Step.FILL
		if i < filled.size():
			_dots[i].material_override = Blocks.material(String(FILLINGS[filled[i]][1]))


func _show_tray() -> void:
	for old: Node3D in _bonbons:
		old.queue_free()
	_bonbons.clear()
	for i: int in tray.size():
		var made := _bonbon(self, tray[i])
		made.position = TRAY + Vector3(-0.17 + 0.048 * (i % 8), 0, -0.05 + 0.1 * (i / 8))
		_bonbons.append(made)
	_tray_handle.prompt = "Take a bonbon" if not tray.is_empty() else "An empty tray"
