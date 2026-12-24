class_name LullDeskTable
extends Prop
## The arranger's desk: the sheet that wants a riff, a lamp, a tuning fork, a pencil
## sharpener with a crank, and two drawers.

const WORDS := "res://data/jazz_club/desk.json"
const BOARD := Vector3(-0.2, 0.9, 0.02) # tools/floors/jazz_desk.py has the same.
const SLOPE := 24.0
const FORK := Vector3(0.62, 0.812, 0.08)
const SHARPENER := Vector3(0.82, 0.812, 0.1)
const ELBOW := Vector3(-0.82, 1.1, -0.29)
const PAPER := "#e8dcbc"

var sheet: LullDeskSheet
var riffs: LullDeskRiffs

var _bulb: MeshInstance3D
var _lamp: OmniLight3D
var _lit := true
var _fork: Node3D
var _ringing := 0.0
var _crank: Node3D
var _turning := 0.0
var _shavings: Node3D
var _sharpened := 0


func _ready() -> void:
	remember()
	riffs = LullDeskRiffs.new()
	riffs.name = "Riffs"
	riffs.set_meta(&"alone", {})
	add_child(riffs)
	var copies := LullDeskCopies.new()
	copies.name = "Copies"
	copies.riffs = riffs
	add_child(copies)
	sheet = LullDeskSheet.new()
	sheet.name = "Sheet"
	var tilt := Basis(Vector3.RIGHT, deg_to_rad(SLOPE - 90.0))
	sheet.transform = Transform3D(tilt, BOARD + tilt.z * 0.007 + tilt.y * 0.01)
	add_child(sheet)
	_build_lamp()
	_build_fork()
	_build_sharpener()
	handle("Take a pencil", Vector3(0.09, 0.2, 0.09), Vector3(0.8, 0.92, -0.2), _take_pencil)
	LullBoothDrawer.add(self, "Top", Vector3(0.68, 0.62, 0.282), Vector3(0.4, 0.26, 0.44), "jazz_wood_loose", "papers", "Clean manuscript paper. He has written “hopeful” on the box.")
	LullBoothDrawer.add(self, "Bottom", Vector3(0.68, 0.27, 0.282), Vector3(0.4, 0.4, 0.44), "jazz_wood_loose", "sandwich", "A sandwich, filed under S.")
	FloorManager.when_complete(_fetch_draft)
	var club := Lull.of(self)
	if club != null:
		club.restored.connect(_fetch_draft)


func capture() -> Variant:
	return {"lamp": _lit, "sharpened": _sharpened}


func restore(state: Variant) -> void:
	_lit = bool((state as Dictionary).get("lamp", true))
	_sharpened = int((state as Dictionary).get("sharpened", 0))
	_show_lamp()
	_show_shavings()


# --- The riff

func keep_draft() -> void:
	riffs.memory()["draft"] = sheet.riff()


func _fetch_draft() -> void:
	sheet.show_riff(riffs.memory().get("draft", {}))


## Gives the riff to the band, which plays the blues it is for.
func send(riff: Dictionary) -> void:
	riffs.send(riff)
	fact("jazz_desk_riff")
	var band := LullBand.of(self)
	if band == null:
		return
	if not band.playing or band.tune != LullDeskRiffs.TUNE:
		band.play(LullDeskRiffs.TUNE)
	Captions.say(self, "It’s on the stand. Listen for it behind the solos.", 5.0)


# --- The lamp

func _build_lamp() -> void:
	const COPPER := "#c77a55 r0.3 m0.9"
	lathe([Vector2(0.03, 0), Vector2(0.032, 0.03), Vector2(0.012, 0.05), Vector2(0, 0.05)], ELBOW, COPPER)
	tube([ELBOW + Vector3(0, 0.04, 0), ELBOW + Vector3(-0.02, 0.34, -0.02), ELBOW + Vector3(0.0, 0.46, 0.0), ELBOW + Vector3(0.1, 0.52, 0.06), ELBOW + Vector3(0.26, 0.48, 0.14)], 0.008, COPPER)
	var head := pivot(ELBOW + Vector3(0.3, 0.44, 0.16))
	head.rotation = Vector3(-0.3, 0, 0.35)
	lathe([Vector2(0.1, -0.03), Vector2(0.102, -0.026), Vector2(0.07, 0.04), Vector2(0.024, 0.07), Vector2(0.018, 0.09), Vector2(0, 0.09)], Vector3.ZERO, "#e8836a r0.45", head)
	lathe([Vector2(0.022, 0.066), Vector2(0.068, 0.038), Vector2(0.1, -0.0295)], Vector3.ZERO, "#f3e4cc r0.6", head).scale.x = -1.0
	_bulb = ball(0.028, Vector3(0, 0.012, 0), "#ffdcae g3", head)
	_lamp = lamp(ELBOW + Vector3(0.36, 0.34, 0.2), Color("ffcf94"), 0.8, 2.6)
	handle("Switch the lamp", Vector3(0.24, 0.2, 0.24), head.position, func(_by: Player) -> void:
		_lit = not _lit
		sound("switch", head.position, -14.0)
		_show_lamp())
	_show_lamp()


func _show_lamp() -> void:
	_lamp.visible = _lit
	_bulb.set_surface_override_material(0, Blocks.material("#ffdcae g3" if _lit else "#d9cdb8 r0.3"))


# --- The fork

func _build_fork() -> void:
	const STEEL := "#c9c8c4 r0.22 m1"
	rounded(Vector3(0.2, 0.012, 0.05), 0.004, FORK, "#23325a r0.9")
	_fork = pivot(FORK + Vector3(0, 0.012, 0))
	tube([Vector3(-0.085, 0, 0), Vector3(-0.03, 0, 0)], 0.003, STEEL, _fork)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(-0.03, 0, 0), Vector3(-0.022, 0, side * 0.006), Vector3(-0.01, 0, side * 0.009), Vector3(0.085, 0, side * 0.009)], 0.0026, STEEL, _fork)
	handle("Strike the fork", Vector3(0.22, 0.06, 0.08), FORK + Vector3(0, 0.02, 0), _strike)


func _strike(_by: Player) -> void:
	_ringing = 3.0
	sound("jazz_desk_fork", FORK, -6.0)
	Captions.say(self, "A. The only one he allows in here, and he makes it lie down.")
	var up := create_tween()
	up.tween_property(_fork, "position:y", FORK.y + 0.09, 0.2)
	up.parallel().tween_property(_fork, "rotation:z", 0.5, 0.2)
	up.tween_interval(2.2)
	up.tween_property(_fork, "position:y", FORK.y + 0.012, 0.4)
	up.parallel().tween_property(_fork, "rotation:z", 0.0, 0.4)


# --- Pencils

func _build_sharpener() -> void:
	const STEEL := "#a9acb0 r0.3 m0.9"
	rounded(Vector3(0.07, 0.014, 0.09), 0.004, SHARPENER + Vector3(0, 0.007, 0), "#1c1c22 r0.4 m0.4")
	rounded(Vector3(0.016, 0.05, 0.05), 0.004, SHARPENER + Vector3(0, 0.035, 0), "#1c1c22 r0.4 m0.4")
	var drum := cylinder(0.034, 0.066, SHARPENER + Vector3(0, 0.086, -0.004), "#c9d6d8 r0.1 a0.45")
	drum.rotation.x = PI / 2.0
	for end: float in [-1.0, 1.0]:
		cylinder(0.035, 0.008, SHARPENER + Vector3(0, 0.086, end * 0.034 - 0.004), STEEL).rotation.x = PI / 2.0
	cylinder(0.006, 0.01, SHARPENER + Vector3(0, 0.086, 0.04), "#17130f r0.6").rotation.x = PI / 2.0
	_shavings = pivot(SHARPENER + Vector3(0, 0.054, -0.004))
	_crank = pivot(SHARPENER + Vector3(0, 0.086, -0.046))
	tube([Vector3(0, 0, 0.01), Vector3(0, 0, -0.01), Vector3(0.05, 0, -0.012)], 0.0035, STEEL, _crank)
	cylinder(0.007, 0.028, Vector3(0.05, 0, -0.026), "#8a2f22 r0.4", _crank).rotation.x = PI / 2.0
	handle("Sharpen a pencil", Vector3(0.11, 0.16, 0.13), SHARPENER + Vector3(0, 0.08, 0), _sharpen)
	_show_shavings()


func _sharpen(player: Player) -> void:
	if _turning > 0.0:
		return
	_turning = 1.3
	sound("jazz_desk_sharpen", SHARPENER, -4.0)
	var held := Hands.of(player).item
	if held != null and held.id == &"pencil":
		held.data["long"] = float(held.data.long) - 0.024
		if float(held.data.long) < 0.05:
			Hands.of(player).discard()
			Captions.say(self, "And that was the pencil. A very fine point, right to the end.")
			return
		_draw_pencil(held)
		held.title = "Sharp pencil"
		Hands.of(player).describe()
	_sharpened += 1
	if _sharpened == 5:
		Captions.say(self, "Five sharp pencils and no tune. You’re getting the hang of this.")
	_show_shavings()


func _show_shavings() -> void:
	var tall := minf(0.008 + _sharpened * 0.004, 0.04)
	for old: Node in _shavings.get_children():
		old.queue_free()
	rounded(Vector3(0.036, tall, 0.052), 0.004, Vector3(0, tall / 2.0, 0), "#c99a5c r0.95", _shavings)


func _take_pencil(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == &"pencil":
		hands.discard()
		sound("click", Vector3(0.8, 0.9, -0.2), -16.0, 1.2)
		return
	var held := Held.new(&"pencil", "Blunt pencil", Vector3(0.18, 0.01, 0.01))
	held.data = {"long": 0.17}
	held.verb = "Tap it"
	held.on_use = func(by: Player) -> void:
		Sounds.play(by, "jazz_desk_tick", Vector3(0, 1.4, -0.3), -10.0, randf_range(1.2, 1.4))
	held.pose = Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, 0.7), Vector3(0.18, -0.18, -0.42))
	_draw_pencil(held)
	hands.take(held)
	sound("click", Vector3(0.8, 0.9, -0.2), -16.0, 1.4)


func _draw_pencil(held: Held) -> void:
	for old: Node in held.get_children():
		held.remove_child(old)
		old.queue_free()
	var long := float(held.data.long)
	var made: Array[MeshInstance3D] = [
		cylinder(0.0038, long, Vector3(-long / 2.0, 0.004, 0), "#c8a23c r0.5", held), cylinder(0.004, 0.012, Vector3(-long - 0.006, 0.004, 0), "#d58a7a r0.95", held),
		part(Shapes.lathe(PackedVector2Array([Vector2(0.0036, 0), Vector2(0.0011, 0.014), Vector2(0, 0.0141)]), Blocks.material("#dcbc8a r0.9")), Vector3(0, 0.004, 0), held),
		part(Shapes.lathe(PackedVector2Array([Vector2(0.0011, 0.014), Vector2(0, 0.019)]), Blocks.material("#2a2a2e r0.5")), Vector3(0, 0.004, 0), held)]
	for piece: MeshInstance3D in made:
		piece.rotation.z = -PI / 2.0


func _process(delta: float) -> void:
	if _turning > 0.0:
		_turning -= delta
		_crank.rotation.z -= delta * 15.0
	if _ringing > 0.0:
		_ringing -= delta
		_fork.position.z = FORK.z + sin(_ringing * 220.0) * 0.0009 * clampf(_ringing, 0.0, 1.0)
