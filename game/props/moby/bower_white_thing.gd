extends Prop
## One of the things in the white room. `kind` says which, and what it does.

@export var kind := "saddle"

var busy := false
var count := 0
var up := false

var _room: MobyBowerWhite
var _parts: Dictionary[String, MeshInstance3D] = {}
var _own: ShaderMaterial
var _moving: Node3D
var _clock := 0.0
var _touch: Interactable
var _dish: Array[MeshInstance3D] = []


func _ready() -> void:
	_room = MobyBowerWhite.of(self)
	set_process(false)
	call("_" + kind)


func _paint(id := "", values := {}, shader := "white") -> ShaderMaterial:
	return _room.paint(id, values, shader) if _room != null else MobyBower.paint(shader, values)


func _mesh(id: String, skin: Material = null, at := Vector3.ZERO, parent: Node3D = null) -> MeshInstance3D:
	_parts[id] = MobyBower.add(self, "white/" + id, skin if skin != null else _paint(), at, parent)
	return _parts[id]


# --- "invested him with housings more resplendent than gold" ---

func _saddle() -> void:
	_mesh("saddle", _paint("leather", {"gloss": 1.0}))
	var seat := get_node_or_null(^"Seat1") as Seat
	if seat != null:
		seat.prompt = "Sit in the saddle"
		seat.used.connect(func(_player: Player) -> void:
			sound("moby_bower_hooves", Vector3(0, 0.5, 0), -9.0)
			Captions.say(self, "Far off, something westward trooping goes by without you.", 4.5))


func _chair() -> void:
	_mesh("chair", _paint("wool", {"grain": 0.10}))


func _salt() -> void:
	_mesh("salt", _paint("salt", {"grain": 0.14, "gloss": 0.5}))


# --- The bird. It sails round over the milky sea and never lands. ---

func _albatross() -> void:
	_moving = pivot(Vector3(1.75, 3.25, 0))
	_mesh("albatross", null, Vector3.ZERO, _moving)
	_touch = handle("Read the tally on its neck", Vector3(0.9, 0.7, 0.9), Vector3.ZERO, func(_player: Player) -> void:
		sound("moby_bower_wing", _moving.position, -8.0)
		Captions.say(self, "A leathern tally: “Ship *, of Nantucket. December 24, 1840. South of everything. All well. Let him go on.”", 6.5), _moving)
	set_process(true)


func _process(delta: float) -> void:
	if MobyBower.away(self) > 13.0:
		return
	_clock += delta
	match kind:
		"albatross":
			var turn := _clock * 0.22
			_moving.position = Vector3(cos(turn) * 1.75, 3.12 + 0.12 * sin(_clock * 0.5), sin(turn) * 1.45)
			_moving.rotation = Vector3(0, -turn, 0) # Its bill is toward +z.
			_moving.rotate_object_local(Vector3.BACK, 0.20 + 0.06 * sin(_clock * 0.7))
		"sea":
			_own.set_shader_parameter(&"clock", _clock)
		"globe":
			_own.set_shader_parameter(&"clock", _clock)
		"robe":
			_own.set_shader_parameter(&"beat", _clock)


# --- "a midnight sea of milky whiteness" ---

func _sea() -> void:
	_mesh("basin", _paint("marble_basin", {"gloss": 0.8}))
	_own = _paint("milk", {"swell": 0.35}, "milk")
	_mesh("sea", _own, Vector3(0, 0.575, 0))
	handle("Stir the milky sea", Vector3(2.7, 0.25, 2.7), Vector3(0, 0.62, 0), func(_player: Player) -> void:
		sound("moby_bower_milk", Vector3(0, 0.6, 0), -6.0)
		Captions.say(self, "“the muffled rollings of a milky sea”", 4.0)
		var rise := create_tween()
		rise.tween_method(_swell, 0.35, 1.5, 0.9).set_trans(Tween.TRANS_SINE)
		rise.tween_method(_swell, 1.5, 0.35, 9.0).set_trans(Tween.TRANS_SINE))
	set_process(true)


func _swell(now: float) -> void:
	_own.set_shader_parameter(&"swell", now)


# --- "if you but shake a fresh buffalo robe behind him" ---

func _robe() -> void:
	_own = _paint("robe", {"hang": 1.0, "grain": 0.10})
	_mesh("robe", _own)
	_mesh("rail")
	handle("Shake the robe", Vector3(1.4, 1.5, 0.35), Vector3(0, 1.05, 0.08), func(_player: Player) -> void:
		if busy:
			return
		busy = true
		_clock = 0.0
		set_process(true)
		sound("moby_bower_robe", Vector3(0, 1.2, 0), -3.0)
		if _room != null:
			_room.shake()
		var fall := create_tween()
		fall.tween_method(func(now: float) -> void: _own.set_shader_parameter(&"stir", now), 1.0, 0.0, 2.2)
		fall.tween_callback(func() -> void:
			busy = false
			set_process(false)))


func _colt() -> void:
	_moving = pivot(Vector3(0, 0.05, 0))
	_mesh("colt", null, Vector3.ZERO, _moving)
	if _room != null:
		_room.shaken.connect(_start)
	handle("Pat the colt", Vector3(0.9, 0.7, 0.45), Vector3(0, 1.05, 0), func(_player: Player) -> void:
		sound("moby_bower_pat", Vector3(0, 0.9, 0), -10.0)
		Captions.say(self, "“foaled in some peaceful valley of Vermont, far removed from all beasts of prey”", 4.5))
	MobyBower.every(self, 9.0, func() -> void: # Afterward it comes back, when nobody sees.
		if up and not MobyBower.is_watched(self, to_global(Vector3(0, 0.8, 0))):
			up = false
			_moving.position = Vector3(0, 0.05, 0)
			_moving.rotation = Vector3.ZERO)


## "why will he start, snort, and with bursting eyes paw the ground"
func _start() -> void:
	sound("moby_bower_snort", Vector3(0, 1.1, 0), -4.0)
	Captions.say(self, "“Though neither knows where lie the nameless things of which the mystic sign gives forth such hints”", 5.5)
	if up:
		return
	up = true
	var leap := create_tween()
	leap.tween_property(_moving, "position", Vector3(-0.12, 0.17, -0.05), 0.13).set_ease(Tween.EASE_OUT)
	leap.parallel().tween_property(_moving, "rotation", Vector3(0, 0.35, 0.10), 0.13)
	leap.tween_property(_moving, "position", Vector3(-0.22, 0.05, -0.08), 0.12).set_ease(Tween.EASE_IN)
	leap.parallel().tween_property(_moving, "rotation", Vector3(0, 0.42, 0), 0.12)


# --- "For Lima has taken the white veil" ---

func _veil() -> void:
	_mesh("form")
	_moving = pivot(Vector3.ZERO)
	var cloth := _mesh("veil", null, Vector3.ZERO, _moving)
	cloth.scale = Vector3.ONE
	_mesh("crown", null, Vector3.ZERO, _moving)
	handle("Lift the veil", Vector3(0.7, 1.5, 0.7), Vector3(0, 0.9, 0), func(_player: Player) -> void:
		if busy:
			return
		busy = true
		sound("moby_bower_veil", Vector3(0, 1.4, 0), -7.0)
		Captions.say(self, "“and there is a higher horror in this whiteness of her woe”" if count % 2 else "Nobody.", 3.5)
		count += 1
		var lift := create_tween().set_trans(Tween.TRANS_SINE)
		lift.tween_property(_moving, "position", Vector3(0, 1.05, 0), 1.1)
		lift.parallel().tween_property(_moving, "scale", Vector3(1.1, 0.62, 1.1), 1.1)
		lift.tween_interval(1.6)
		lift.tween_property(_moving, "position", Vector3.ZERO, 1.7)
		lift.parallel().tween_property(_moving, "scale", Vector3.ONE, 1.7)
		lift.tween_callback(func() -> void: busy = false))


# --- "as in marbles, japonicas, and pearls" ---

func _flowers() -> void:
	_mesh("stand", _paint("marble_basin", {"gloss": 0.8}))
	_mesh("japonicas", null, Vector3(0, 0.95, 0))
	_moving = pivot(Vector3(0, 0.95, 0))
	_mesh("bloom", null, Vector3.ZERO, _moving)
	_touch = handle("Smell the japonicas", Vector3(0.5, 0.5, 0.5), Vector3(0, 1.45, 0), func(_player: Player) -> void:
		sound("moby_bower_leaves", Vector3(0, 1.4, 0), -16.0, 1.3)
		if up:
			Captions.say(self, "They smell of nothing at all.", 3.0)
			return
		up = true
		Captions.say(self, "They smell of nothing at all. One lets go.", 3.5)
		var drop := create_tween()
		drop.tween_property(_moving, "position", Vector3(0.20, 0.55, 0.22), 0.45).set_ease(Tween.EASE_IN)
		drop.tween_property(_moving, "position", Vector3(0.32, -0.60, 0.34), 1.0).set_trans(Tween.TRANS_SINE)
		drop.parallel().tween_property(_moving, "rotation", Vector3(0.5, 2.0, 0.3), 1.0))
	MobyBower.every(self, 11.0, func() -> void:
		if up and not MobyBower.is_watched(self, to_global(Vector3(0, 1.3, 0))) and not MobyBower.is_watched(self, to_global(Vector3(0.3, 0.4, 0.3))):
			up = false
			_moving.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)))


# --- "among the Romans a white stone marked a joyful day" ---

func _stones() -> void:
	remember()
	_mesh("stand", _paint("marble_basin", {"gloss": 0.8}))
	_mesh("bowl", null, Vector3(-0.42 * 0.0, 0.95, 0))
	for i: int in 12: # Laid along the rail beside it, one for each such day
		var stone := _mesh("pebble", null, Vector3(-0.62 - 0.052 * (i % 6), 0.905, 0.045 - 0.09 * (i / 6)))
		stone.hide()
		_dish.append(stone)
	box(Vector3(0.44, 0.03, 0.26), Vector3(-0.75, 0.88, 0), "#ffffff").material_override = _paint("foot", {"flat_color": 0.75})
	for x: float in [-0.93, -0.57]:
		box(Vector3(0.03, 0.87, 0.2), Vector3(x, 0.435, 0), "#ffffff").material_override = _paint("foot", {"flat_color": 0.75})
	handle("Mark a joyful day", Vector3(0.4, 0.25, 0.4), Vector3(0, 1.05, 0), func(_player: Player) -> void:
		count += 1
		_show_days()
		sound("moby_bower_pebble", Vector3(-0.7, 0.9, 0), -8.0, randf_range(0.95, 1.08))
		if count == 1:
			Captions.say(self, "“for among the Romans a white stone marked a joyful day”", 4.5)
		else:
			Captions.say(self, "%d joyful days." % count if count <= 12 else "%d joyful days. The older ones have been put back in the bowl." % count, 3.0))


func _show_days() -> void:
	for i: int in _dish.size():
		_dish[i].visible = i < count


# --- "a white flag hung out from a craven soul" ---

func _flag() -> void:
	remember()
	_mesh("staff")
	_moving = pivot(Vector3(0.05, 1.45, 0))
	_mesh("flag", _paint("flag", {"hang": 2.0, "stir": 0.3}), Vector3.ZERO, _moving)
	handle("Haul on the halyard", Vector3(0.5, 0.7, 0.5), Vector3(0, 1.15, 0.05), func(_player: Player) -> void:
		up = not up
		sound("moby_bower_halyard", Vector3(0, 1.5, 0), -6.0)
		create_tween().tween_property(_moving, "position:y", 4.05 if up else 1.45, 2.2).set_trans(Tween.TRANS_SINE)
		if up:
			Captions.say(self, "“thou surrenderest to a hypo, Ishmael.”", 4.0))


# --- "the bleak rustlings of the festooned frosts of mountains" ---

func _globe() -> void:
	_mesh("table")
	_mesh("hills", null, Vector3(0, 0.645, 0))
	_mesh("globe_foot", null, Vector3(0, 0.643, 0))
	var glass := ball(0.058, Vector3(0, 0.682, 0), "#ffffff")
	_own = MobyBower.paint("globe")
	glass.material_override = _own
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var hold := station("Look into the snow globe", "[Space]  Shake it", Vector3(0.18, 0.2, 0.18), Vector3(0, 0.69, 0), Vector3(-0.24, 0.80, 0.17), Vector3(0, 0.685, 0))
	hold.field_of_view = 40.0
	hold.began.connect(func() -> void:
		set_process(true)
		Captions.say(self, "The White Hills, in New Hampshire: “that gigantic ghostliness over the soul at the bare mention of that name”.", 5.5))
	hold.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and hold._armed:
			storm())


func storm() -> void:
	sound("moby_bower_globe", Vector3(0, 0.7, 0), -9.0)
	set_process(true)
	if _moving != null:
		return
	_moving = self
	var fall := create_tween()
	for i: int in 5:
		fall.tween_callback(func() -> void: _own.set_shader_parameter(&"storm", 1.0))
		fall.tween_interval(0.05)
	fall.tween_method(func(now: float) -> void: _own.set_shader_parameter(&"storm", now), 1.0, 0.0, 14.0)
	fall.tween_callback(func() -> void: _moving = null)


# --- A music box that has most of its tune ---

func _music() -> void:
	_mesh("table")
	_mesh("music_case", _paint("leather", {"gloss": 1.0}), Vector3(0, 0.595, 0))
	var drum := _mesh("music_drum", null, Vector3(0, 0.650, -0.012))
	_moving = pivot(Vector3(0, 0.676, -0.07))
	var lid := box(Vector3(0.20, 0.012, 0.14), Vector3(0, 0.006, 0.07), "#ffffff", _moving)
	lid.material_override = _paint("foot", {"flat_color": 0.80})
	var crank := tube([Vector3(0.10, 0.65, -0.012), Vector3(0.135, 0.65, -0.012), Vector3(0.135, 0.685, -0.012), Vector3(0.16, 0.685, -0.012)] as Array[Vector3], 0.004, "#ffffff")
	crank.material_override = _paint("foot", {"flat_color": 0.75})
	handle("Wind the music box", Vector3(0.32, 0.22, 0.24), Vector3(0, 0.69, 0), func(_player: Player) -> void:
		if busy:
			return
		busy = true
		sound("moby_bower_wind", Vector3(0, 0.66, 0), -12.0)
		var play := create_tween()
		play.tween_property(_moving, "rotation:x", -1.75, 0.7)
		play.tween_callback(func() -> void: sound("moby_bower_music_%d" % (2 if _room != null and _room.blank > 0.5 else 1), Vector3(0, 0.7, 0), -7.0))
		play.tween_property(drum, "rotation:x", TAU * 3.0, 25.0).from(0.0)
		play.tween_property(_moving, "rotation:x", 0.0, 0.9)
		play.tween_callback(func() -> void:
			sound("click", Vector3(0, 0.68, 0), -18.0, 0.8)
			busy = false))


func capture() -> Dictionary:
	return {"count": count, "up": up}


func restore(state: Dictionary) -> void:
	count = int(state.get("count", 0))
	up = bool(state.get("up", false))
	if kind == "stones":
		_show_days()
	elif kind == "flag":
		_moving.position.y = 4.05 if up else 1.45
