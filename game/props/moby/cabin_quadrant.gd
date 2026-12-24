class_name MobyCabinQuadrant
extends Prop
## Ahab's quadrant (chapter 118). Whole, it lies on its shelf and takes the sun
## through the stern windows, where it is always noon. Trampled, it lies on the
## deck. It goes from one to the other when nobody sees either place.

const ALTITUDE := 25.82 ## The sun at New York at noon on December 24, in degrees.
const NEAR := 0.35
const WAIT := 45.0

@export var shelf := Vector3(0, 1.02, 0.1)
@export var deck := Vector3(0.5, 0, 0.9)
@export var window := Vector3(1.4, 1.42, -2.2) ## Where the eye goes.
@export var beyond := Vector3(12.0, 1.42, -2.2)

var trampled := false
var arm := 8.0 ## Degrees on the arc.

var _whole: Node3D
var _index: Node3D
var _pieces: Node3D
var _station: PropStation
var _glass: MeshInstance3D
var _field: ShaderMaterial
var _reading: Label3D
var _sights := 0
var _since := 0.0


func _ready() -> void:
	remember()
	_whole = pivot(shelf)
	_whole.rotation = Vector3(-PI / 2.0 + 0.0, 0, 0.35)
	part(HotelParts.shared("moby_quadrant", _frame), Vector3.ZERO, _whole)
	_index = pivot(Vector3(0, 0.27, 0.012), _whole)
	part(HotelParts.shared("moby_quadrant_index", func() -> Array: return [
		HotelParts.box(0.014, 0.27, 0.003, 0, -0.262, 0, "#a8874a r0.35 m0.9"), HotelParts.box(0.036, 0.014, 0.004, 0, -0.268, 0, "#a8874a r0.35 m0.9"),
		HotelParts.box(0.03, 0.03, 0.004, 0, -0.014, 0.01, "#c9d2d4 r0.1 m0.9")]), Vector3.ZERO, _index)
	_pieces = pivot(deck)
	part(HotelParts.shared("moby_quadrant_wreck", _wreck), Vector3.ZERO, _pieces)
	handle("Look at what is left", Vector3(0.5, 0.12, 0.5), Vector3(0, 0.05, 0), func(_player: Player) -> void:
		sound("moby_cabin_smash", deck, -20.0, 1.3)
		Captions.say(self, "“Curse thee, thou quadrant!” Trampled, by one foot that was a foot and one that was not."), _pieces)
	_station = station("Take the sun", "[W] [S]  Move the arm      [Space]  Read it      [Esc]  Put it down", Vector3(0.36, 0.16, 0.34), shelf + Vector3(0, 0.06, 0), window, beyond)
	_station.field_of_view = 50.0
	_station.began.connect(_lift)
	_station.finished.connect(_put_back)
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire"):
			read())
	_make_glass()
	set_process(false)
	MobyCabinKit.behind_back(self, 5.0, Vector3.UP, _turn_about)
	_show()


func _frame() -> Array:
	const EBONY := "#1d1512 r0.4"
	const BRASS := "#a8874a r0.35 m0.9"
	var parts: Array = [HotelParts.cylinder(0.03, 0.012, 0, 0.27, 0, BRASS), HotelParts.box(0.03, 0.034, 0.006, -0.062, 0.14, 0.012, "#8a3a22 r0.2"), HotelParts.box(0.03, 0.034, 0.006, -0.062, 0.14, 0.024, "#7a5a1e r0.2")]
	for side: float in [-1.0, 1.0]: # The two legs of the frame, and its bridge
		parts.append(HotelParts.turned(HotelParts.box(0.016, 0.31, 0.013, side * 0.076, 0.118, 0, EBONY, 0.003), Vector3(0, 0, side * 29.0)))
	parts.append(HotelParts.box(0.09, 0.012, 0.012, 0, 0.13, 0, EBONY))
	var arc: Array[Vector3] = []
	var ivory: Array[Vector3] = []
	for i: int in 13:
		var a := deg_to_rad(-32.0 + 64.0 * i / 12.0)
		arc.append(Vector3(sin(a) * 0.272, 0.27 - cos(a) * 0.272, 0))
		ivory.append(Vector3(sin(a) * 0.272, 0.27 - cos(a) * 0.272, 0.006))
	parts.append(HotelParts.tube(arc, 0.0085, EBONY))
	parts.append(HotelParts.tube(ivory, 0.0045, "#ddd2b8 r0.5"))
	parts.append(HotelParts.cylinder(0.02, 0.05, 0.088, 0.16, 0.012, BRASS))
	return parts


func _wreck() -> Array:
	const EBONY := "#1d1512 r0.4"
	const BRASS := "#8a6f3e r0.5 m0.8"
	var parts: Array = []
	for piece: Array in [[0.17, -0.12, 0.06, 20.0], [0.11, 0.1, -0.1, 74.0], [0.2, 0.05, 0.12, -35.0], [0.07, -0.16, -0.08, 110.0], [0.05, 0.19, 0.03, 160.0]]:
		parts.append(HotelParts.turned(HotelParts.box(piece[0], 0.012, 0.015, piece[1], 0.001, piece[2], EBONY, 0.003), Vector3(0, piece[3], 0)))
	parts.append(HotelParts.turned(HotelParts.box(0.2, 0.004, 0.014, -0.02, 0.004, -0.02, BRASS), Vector3(4, 48, 3)))
	parts.append(HotelParts.turned(HotelParts.box(0.09, 0.004, 0.012, 0.08, 0.002, 0.03, "#ddd2b8 r0.5"), Vector3(0, -20, 0)))
	parts.append(HotelParts.turned(HotelParts.box(0.07, 0.004, 0.012, -0.1, 0.002, 0.14, "#ddd2b8 r0.5"), Vector3(0, 65, 0)))
	for i: int in 16:
		var a := i * 2.4
		var r := 0.03 + 0.012 * i
		parts.append(HotelParts.turned(HotelParts.box(0.007 + 0.003 * (i % 3), 0.002, 0.006, cos(a) * r, 0.001, sin(a) * r, ["#8a3a22 r0.2", "#c9d2d4 r0.1 m0.6", "#7a5a1e r0.2"][i % 3]), Vector3(0, i * 47.0, 0)))
	return parts


func _make_glass() -> void:
	var holder := pivot(window)
	holder.basis = Basis.looking_at(beyond - window)
	_field = ShaderMaterial.new()
	_field.shader = load("res://game/props/moby/cabin_quadrant.gdshader")
	var sheet := QuadMesh.new()
	sheet.size = Vector2.ONE * 0.24
	sheet.material = _field
	_glass = MeshInstance3D.new()
	_glass.mesh = sheet
	_glass.position = Vector3(0, 0.02, -0.42)
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	holder.add_child(_glass)
	var rim := part(HotelParts.shared("moby_quadrant_rim", func() -> Array:
		var ring: Array[Vector3] = []
		for i: int in 41:
			ring.append(Vector3(cos(TAU * i / 40.0) * 0.12, sin(TAU * i / 40.0) * 0.12, 0))
		return [HotelParts.tube(ring, 0.0055, "#a8874a r0.35 m0.9 g0.1"), HotelParts.box(0.16, 0.036, 0.004, 0, -0.172, 0, "#ddd2b8 r0.5 g0.25", 0.002),
				HotelParts.box(0.022, 0.03, 0.004, 0, -0.142, 0, "#a8874a r0.35 m0.9 g0.1")]), Vector3(0, 0, 0.001), _glass)
	rim.visibility_range_end = 0.0
	_reading = words("", 0.02, Vector3(0, -0.154, 0.006), Color("2a2230"), "serif", _glass)
	_glass.hide()


func capture() -> Dictionary:
	return {"trampled": trampled, "sights": _sights}


func restore(state: Dictionary) -> void:
	trampled = bool(state.get("trampled", false))
	_sights = int(state.get("sights", 0))
	_show()


func _show() -> void:
	_whole.visible = not trampled and not _station.in_use()
	MobyCabinKit.enable(_station, not trampled)
	_pieces.visible = trampled
	MobyCabinKit.enable((_pieces.get_child(1) as Interactable), trampled)
	_index.rotation.z = deg_to_rad(arm / 2.0 - 15.0)


func _lift() -> void:
	arm = 8.0
	sound("moby_cabin_brass", shelf, -10.0)
	_glass.show()
	set_process(true)
	_show()


func _put_back() -> void:
	_glass.hide()
	set_process(false)
	sound("moby_cabin_brass", shelf, -14.0, 0.85)
	_show()


func _process(delta: float) -> void:
	var push := -_station.stick().y
	if push != 0.0:
		var slow := 0.25 if absf(arm - ALTITUDE) < 2.5 else 1.0
		if floori(arm) != floori(arm + push * delta * 9.0 * slow):
			sound("moby_cabin_brass", Vector3(0, 1.4, 0), -30.0, 1.6)
		arm = clampf(arm + push * delta * 9.0 * slow, 0.0, 45.0)
	_field.set_shader_parameter(&"height", 0.13 + (ALTITUDE - arm) * 0.11)
	_reading.text = "%d° %02d′" % [floori(arm), floori(fposmod(arm, 1.0) * 60.0)]


func read() -> void:
	if absf(arm - ALTITUDE) > NEAR:
		sound("moby_cabin_brass", Vector3(0, 1.4, 0), -18.0, 1.2)
		Captions.say(self, "The sun is %s the sea. Bring it down until it touches." % ("over" if arm < ALTITUDE else "under"))
		return
	_sights += 1
	sound("moby_cabin_pencil", Vector3(0, 1.4, 0), -12.0)
	match (_sights - 1) % 3:
		0:
			Captions.say(self, "Noon, and latitude 40° 45′ North. It is evening, and this is Manhattan. Half right.", 5.5)
		1:
			Captions.say(self, "“… thou tellest me truly where I am—but canst thou cast the least hint where I shall be?” It can't.", 6.0)
		2:
			Captions.say(self, "The same as last time. The sun hasn't moved. Neither have you.", 4.5)
	fact("moby_quadrant")


## Trampled some while after it was used, and whole again some while after that.
func _turn_about() -> void:
	if _station.in_use() or not MobyCabinKit.is_unseen(self, deck) or not MobyCabinKit.is_unseen(self, shelf):
		return
	_since += 5.0
	if _since < WAIT or (not trampled and _sights == 0):
		return
	_since = 0.0
	trampled = not trampled
	if trampled:
		sound("moby_cabin_smash", deck, -8.0)
	else:
		_sights = 0
	_show()
