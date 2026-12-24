class_name MobyShipLog
extends Prop
## The log and line, hung beneath the after rail. Heave the chip over the stern, let the line run
## while the sand does, and nip it when the glass is out. The knots that went by are her speed.
## The line is old. The third time, it parts.
##
## The origin is on the deck at the stern, looking aft along +Z.

enum Stage { STOWED, RUNNING, HAULING, PARTED }

const REEL := Vector3(0, 0.80, 0.16)
const FAIRLEAD := Vector3(0.18, 1.60, 0.76)
const GLASS := 14.0 ## Seconds of sand.
const AT_SEA := Vector3(0.5, -1.17, 2.5)
const PARTS_ON := 3

var stage := Stage.STOWED
var speed := 5.0 ## Knots, this time.
var sand := 0.0 ## Seconds since the glass was turned.
var knots := 0.0 ## That have run out.
var heaves := 0

var _reel: Node3D
var _chip: MeshInstance3D
var _line: Array[MeshInstance3D] = []
var _glass: Node3D
var _high: MeshInstance3D
var _low: MeshInstance3D
var _station: PropStation
var _whir: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	for x: float in [-0.33, 0.33]: # Hooks on the bulwark
		tube([REEL + Vector3(x, 0.12, 0.46), REEL + Vector3(x, 0.02, 0.12), REEL + Vector3(x, -0.035, 0.0), REEL + Vector3(x, 0.02, -0.05)], 0.011, "#26282a r0.6 m0.6")
	_reel = pivot(REEL)
	part(MobyShipGear.mesh("Reel"), Vector3.ZERO, _reel).rotation.y = PI / 2.0
	_chip = part(MobyShipGear.mesh("Chip"), REEL + Vector3(0.52, -0.12, 0.17))
	_chip.visibility_range_end = 0.0
	for i: int in 2:
		var rope := cylinder(0.006, 1.0, Vector3.ZERO, "#8f7a55 r0.95")
		rope.visibility_range_end = 0.0
		_line.append(rope)
	tube([FAIRLEAD + Vector3(-0.06, -0.10, 0), FAIRLEAD + Vector3(-0.045, 0.0, 0), FAIRLEAD + Vector3(-0.03, 0.05, 0)], 0.010, "#cfc3a4 r0.5")
	tube([FAIRLEAD + Vector3(0.06, -0.10, 0), FAIRLEAD + Vector3(0.045, 0.0, 0), FAIRLEAD + Vector3(0.03, 0.05, 0)], 0.010, "#cfc3a4 r0.5")
	_add_glass()
	_station = station("Heave the log", "Space: heave the log   Esc: leave", Vector3(1.0, 0.62, 0.42), REEL + Vector3(0.05, 0, -0.06), Vector3(-0.02, 1.62, -0.46), Vector3(0.06, 0.98, 0.45))
	_station.rotation.y = PI # A station faces whoever uses it, and they stand forward of the reel.
	_station.view.transform = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO) * _station.view.transform
	_station.field_of_view = 68.0
	_station.pressed.connect(_press)
	_station.began.connect(func() -> void: _tell_how())
	_station.finished.connect(_stow)
	_whir = loop("loop_moby_ship_reel", REEL, -8.0, 16.0)
	_stow()


func _press(event: InputEvent) -> void:
	if not event.is_action_pressed(&"fire"):
		return
	match stage:
		Stage.STOWED:
			heave()
		Stage.RUNNING:
			nip()


func heave() -> void:
	heaves += 1
	speed = snappedf(randf_range(3.6, 8.4), 0.5)
	stage = Stage.RUNNING
	sand = -1.0 # The stray line goes out before the glass is turned.
	knots = 0.0
	sound("moby_ship_heave", REEL, -4.0)
	var tween := create_tween()
	var from := _chip.position
	tween.tween_method(func(t: float) -> void:
		_chip.position = from.lerp(AT_SEA, t) + Vector3.UP * sin(t * PI) * 0.9
		_chip.rotation = Vector3(t * 5.0, t * 2.0, 0), 0.0, 1.0, 0.8)
	tween.tween_callback(func() -> void: sound("moby_ship_plop", AT_SEA, -2.0))
	_tell_how()
	_whir.play()
	set_process(true)


## Stops the line. When the sand is just out, the count is her speed.
func nip() -> void:
	if stage != Stage.RUNNING or sand < 0.5:
		return
	stage = Stage.HAULING
	_whir.stop()
	sound("moby_ship_nip", REEL, -3.0)
	var late := sand - GLASS
	var count := _spoken(knots)
	if late < -1.2:
		Captions.say(self, "%s knots, but the sand was still running. She may be doing better than that." % count, 5.0)
	elif late > 1.2:
		Captions.say(self, "%s knots, with the sand long out. No ship ever went so well." % count, 5.0)
	else:
		Captions.say(self, "%s knots, and she is tied to a wharf at both ends." % count, 5.0)
		fact("moby_ship_log")
	_tell_how()


func _process(delta: float) -> void:
	match stage:
		Stage.RUNNING:
			var before := floori(knots)
			sand += delta
			knots += speed / GLASS * delta if sand > 0.0 else 0.0
			_reel.rotation.x -= delta * speed * 4.5
			_whir.pitch_scale = 0.75 + speed * 0.05 + 0.04 * sin(sand * 2.0)
			_chip.position = AT_SEA + Vector3(sin(sand * 0.8) * 0.12, sin(sand * 1.7) * 0.02, clampf(sand * 0.02, 0.0, 0.3)) if sand > 0.0 else _chip.position
			if floori(knots) > before:
				sound("moby_ship_knot", FAIRLEAD, -8.0, 1.0 + 0.02 * before)
				_station.say_hint("%s   Space: nip the line when the sand is out" % ["One knot", "Two knots", "Three knots", "Four knots", "Five knots", "Six knots", "Seven knots", "Eight knots", "Nine knots", "Ten knots"][mini(before, 9)])
			if heaves % PARTS_ON == 0 and sand > GLASS * 0.62:
				_part()
			elif sand > GLASS + 6.0: # Nobody is minding it.
				nip()
		Stage.HAULING:
			_chip.position = _chip.position.move_toward(FAIRLEAD + Vector3(0, -0.5, 0.35), delta * 1.6)
			_reel.rotation.x += delta * 9.0
			if _chip.position.distance_to(FAIRLEAD + Vector3(0, -0.5, 0.35)) < 0.02:
				_stow()
				if _station.in_use():
					_tell_how()
	_show_sand()
	_draw_line()


func _part() -> void:
	stage = Stage.PARTED
	_whir.stop()
	sound("moby_ship_snap", FAIRLEAD, 0.0)
	_chip.visible = false
	Captions.say(self, "Snap! the overstrained line sagged down in one long festoon; the tugging log was gone.", 6.0)
	fact("moby_ship_log_parted")
	_tell_how()
	get_tree().create_timer(7.0).timeout.connect(func() -> void:
		if _station.in_use() and stage == Stage.PARTED:
			Captions.say(self, "“These lines run whole, and whirling out: come in broken, and dragging slow.”", 6.0))


func _stow() -> void:
	_whir.stop()
	if stage == Stage.PARTED and _station != null and _station.in_use():
		return
	stage = Stage.STOWED # After it parts, the carpenter has made another by the time anybody comes back.
	_chip.visible = true
	_chip.position = REEL + Vector3(0.52, -0.12, 0.17)
	_chip.rotation = Vector3(0, PI, 0)
	sand = 0.0
	set_process(false)
	_show_sand()
	_draw_line()


func _tell_how() -> void:
	_station.say_hint({
		Stage.STOWED: "Space: heave the log   Esc: leave",
		Stage.RUNNING: "Space: nip the line when the sand is out",
		Stage.HAULING: "Hauling in",
		Stage.PARTED: "The log is gone.   Esc: leave",
	}[stage])


static func _spoken(count: float) -> String:
	const WORDS: Array[String] = ["No", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven", "Twelve"]
	var halves := roundi(count * 2.0)
	var whole := mini(halves / 2, 12)
	return WORDS[whole] + (" and a half" if halves % 2 == 1 else "") if whole > 0 else ("Half a" if halves == 1 else "No")


func _draw_line() -> void:
	var out := stage == Stage.RUNNING or stage == Stage.HAULING
	for rope: MeshInstance3D in _line:
		rope.visible = out or stage == Stage.PARTED
	if out:
		_stretch(_line[0], REEL + Vector3(0.0, 0.12, 0.05), FAIRLEAD)
		_stretch(_line[1], FAIRLEAD, _chip.position + Vector3(0, 0.08, 0))
	elif stage == Stage.PARTED:
		_stretch(_line[0], REEL + Vector3(0.0, 0.12, 0.05), FAIRLEAD)
		_stretch(_line[1], FAIRLEAD, FAIRLEAD + Vector3(0.05, -0.75, 0.42))


static func _stretch(rope: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var along := b - a
	var up := along.normalized()
	var across := up.cross(Vector3.RIGHT).normalized()
	rope.transform = Transform3D(Basis(up.cross(across), up * along.length(), across).orthonormalized() * Basis.from_scale(Vector3(1, along.length(), 1)), (a + b) / 2.0)


func _add_glass() -> void:
	_glass = pivot(Vector3(-0.30, 1.565, 0.77))
	for y: float in [0.0, 0.17]:
		cylinder(0.05, 0.014, Vector3(0, y + 0.007, 0), "#5a4430 r0.7", _glass).visibility_range_end = 0.0
	for i: int in 3:
		var a := TAU * i / 3.0
		cylinder(0.005, 0.17, Vector3(cos(a) * 0.042, 0.09, sin(a) * 0.042), "#cfc3a4 r0.5", _glass).visibility_range_end = 0.0
	var bulb: Array[Vector2] = [Vector2(0.030, 0.014), Vector2(0.034, 0.04), Vector2(0.024, 0.07), Vector2(0.005, 0.091), Vector2(0.024, 0.112), Vector2(0.034, 0.142), Vector2(0.030, 0.168)]
	lathe(bulb, Vector3.ZERO, "#cfe0e4 r0.05 a0.22", _glass).visibility_range_end = 0.0
	var pile: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.030, 0.0), Vector2(0.032, 0.025), Vector2(0.020, 0.052), Vector2(0.0, 0.058)]
	_low = lathe(pile, Vector3(0, 0.015, 0), "#c9b184 r0.95", _glass)
	var hung: Array[Vector2] = [Vector2(0.0, 0.0), Vector2(0.020, 0.022), Vector2(0.031, 0.048), Vector2(0.0, 0.05)]
	_high = lathe(hung, Vector3(0, 0.094, 0), "#c9b184 r0.95", _glass)
	_low.visibility_range_end = 0.0
	_high.visibility_range_end = 0.0


func _show_sand() -> void:
	var gone := clampf(sand / GLASS, 0.0, 1.0) if stage == Stage.RUNNING else 1.0
	_high.scale = Vector3.ONE * maxf(1.0 - gone, 0.02) ** 0.5
	_low.scale = Vector3(1, maxf(gone, 0.02), 1)


func capture() -> Dictionary:
	return {"heaves": heaves}


func restore(state: Dictionary) -> void:
	heaves = int(state.get("heaves", 0))
