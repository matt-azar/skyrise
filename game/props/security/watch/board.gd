class_name SecurityWatchBoard
extends Prop
## Where the watchman's clock hangs, beside the paper discs of other nights. It
## keeps the round: which of the six keys have stamped the disc in the clock.
##
## Every disc has the same small gap, and so does the player's.

signal stamped(key: int)

const GROUP := &"security_watch_board"
const KEYS := 6
const CLOCK := &"watch_clock"
const HOOK := Vector3(-0.7, 1.3, 0.07)
const SHEET := Vector2i(1024, 512)
const NIGHTS: Array[Array] = [["Monday", "R. Oakes"], ["Tuesday", "R. Oakes"], ["Wednesday", "D. Lund"], ["Thursday", "M. Abara"], ["Friday", "IVY"], ["Saturday", "D. Lund"], ["Sunday", "M. Abara"]]
const HINT := "[A] [D]  Look along the discs     %s"

## The keys turned since the last disc was hung, in order.
var stamps: Array[int] = []
var rounds := 0

var _clock: Node3D
var _hook: Interactable
var _place: Interactable
var _paper: SubViewport
var _station: PropStation
var _at := 0


static func of(node: Node) -> SecurityWatchBoard:
	return node.get_tree().get_first_node_in_group(GROUP) as SecurityWatchBoard


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	words("THE ROUND", 0.045, Vector3(0.2, 1.865, 0.043), Color("e0a040"), "sign")
	_paper = SubViewport.new()
	_paper.size = SHEET
	_paper.disable_3d = true
	_paper.transparent_bg = true
	add_child(_paper)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 0.65)
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _paper.get_texture()
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	paint.roughness = 0.8
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = paint
	part(quad, Vector3(0.2, 1.475, 0.043))
	for i: int in 8:
		ball(0.006, _disc_at(i) + Vector3(0, 0, 0.004), "brass")
	_hook = handle("", Vector3(0.34, 0.44, 0.14), HOOK + Vector3(0, 0.1, 0), _use_hook)
	_hook.name = "Hook"
	_place = handle("Hang up your disc", Vector3(0.3, 0.3, 0.06), _disc_at(7) + Vector3(0, 0, 0.05), _hang)
	_place.name = "Place"
	_station = station("Look at the old discs", "", Vector3(1.25, 0.62, 0.04), Vector3(0.18, 1.48, 0.04), Vector3(0.2, 1.5, 0.75), Vector3(0.2, 1.48, 0))
	_station.field_of_view = 50.0
	_station.began.connect(_look)
	_station.pressed.connect(func(event: InputEvent) -> void:
		var step := int(event.is_action_pressed(&"right")) - int(event.is_action_pressed(&"left"))
		if step != 0:
			_at = posmod(_at + step, 8 if rounds > 0 else 7)
			sound("security_watch_paper", _disc_at(_at), -16.0, 1.3)
			_look())
	_draw_discs()
	FloorManager.when_complete(_show)


func _disc_at(i: int) -> Vector3:
	return Vector3(0.2 + ((i % 4) - 1.5) * 0.325, 1.475 + (0.1625 if i < 4 else -0.1625), 0.043)


func _look() -> void:
	var focus := _disc_at(_at)
	var eye := focus + Vector3(0, 0.02, 0.42)
	_station.aim(global_transform * Transform3D(Basis.looking_at(focus - eye), eye))
	var said := "%s. Signed %s." % NIGHTS[_at] if _at < 7 else "Last night. Yours. Eight rounds on it. You walked one."
	_station.say_hint(HINT % said)


# The clock


func _use_hook(player: Player) -> void:
	var held := Hands.of(player).item
	if held != null and held.id == CLOCK:
		Hands.of(player).discard()
		sound("security_watch_hook", HOOK, -6.0)
		_show()
	elif _clock != null:
		Hands.of(player).take(_held())
		sound("security_watch_hook", HOOK, -6.0, 1.1)
		_show()
		if stamps.is_empty():
			Captions.say(self, "Six keys, chained to the walls. One in every quarter of the round.")
	else:
		Captions.say(self, "The clock is out on its round.")


func _held() -> Held:
	var made := Held.new(CLOCK, "Watchman's clock", Vector3(0.17, 0.2, 0.07))
	made.verb = "Open"
	made.pose = Transform3D(Basis.from_euler(Vector3(-0.35, -0.3, 0.05)), Vector3(0.2, -0.33, -0.5))
	made.mass = 0.9
	made.add_child(_case())
	made.on_use = func(player: Player) -> void:
		sound_at(player, "security_watch_paper")
		Captions.say(player, told())
	return made


static func sound_at(player: Player, id: String) -> void:
	Sounds.play(player, id, Vector3(0, 1.2, 0), -10.0)


## Which keys are left, in words.
func told() -> String:
	if stamps.size() >= KEYS:
		return "Six stamps. Hang the disc on the board in the watch room."
	var left := PackedStringArray()
	for key: int in range(1, KEYS + 1):
		if key not in stamps:
			left.append(str(key))
	return "Stamps on the disc: %d. Keys left: %s." % [stamps.size(), ", ".join(left)]


## The clock: a leather case with a dial that has the right time.
static func _case() -> Node3D:
	var made := Node3D.new()
	var now := Time.get_time_dict_from_system()
	var hour := TAU * (int(now.hour) % 12 + int(now.minute) / 60.0) / 12.0
	var minute := TAU * int(now.minute) / 60.0
	for piece: Array in [
		[Blocks.cylinder_mesh(Vector3(0.17, 0.055, 0.17), "#3a2a20 r0.6"), Vector3(0, 0.09, 0), Vector3(PI / 2.0, 0, 0)],
		[Blocks.cylinder_mesh(Vector3(0.138, 0.004, 0.138), "#b08d57 r0.3 m0.9"), Vector3(0, 0.09, 0.028), Vector3(PI / 2.0, 0, 0)],
		[Blocks.cylinder_mesh(Vector3(0.124, 0.004, 0.124), "#efe8d2 r0.6"), Vector3(0, 0.09, 0.03), Vector3(PI / 2.0, 0, 0)],
		[Blocks.box_mesh(Vector3(0.03, 0.03, 0.03), "#3a2a20 r0.6"), Vector3(0, 0.185, 0), Vector3.ZERO],
		[Blocks.cylinder_mesh(Vector3(0.022, 0.006, 0.022), "#b08d57 r0.3 m0.9"), Vector3(0.05, 0.022, 0.027), Vector3(PI / 2.0, 0, 0)],
		[Shapes.tube(PackedVector3Array([Vector3(-0.05, 0.19, 0), Vector3(-0.03, 0.24, 0), Vector3(0.03, 0.24, 0), Vector3(0.05, 0.19, 0)]), 0.006, Blocks.material("#3a2a20 r0.6")), Vector3.ZERO, Vector3.ZERO],
	]:
		_piece(made, piece[0] as Mesh, Transform3D(Basis.from_euler(piece[2] as Vector3), piece[1] as Vector3))
	for i: int in 12:
		var turn := TAU * i / 12.0
		_piece(made, Blocks.box_mesh(Vector3(0.003, 0.01, 0.001), "#1b1e1d r0.5"), Transform3D(Basis(Vector3.BACK, -turn), Vector3(sin(turn) * 0.053, 0.09 + cos(turn) * 0.053, 0.0325)))
	for hand: Array in [[hour, 0.03, 0.005], [minute, 0.045, 0.003]]:
		var turn: float = hand[0]
		var long: float = hand[1]
		_piece(made, Blocks.box_mesh(Vector3(hand[2], long, 0.001), "#1b1e1d r0.5"), Transform3D(Basis(Vector3.BACK, -turn), Vector3(sin(turn) * long / 2.0, 0.09 + cos(turn) * long / 2.0, 0.034)))
	return made


static func _piece(parent: Node3D, mesh: Mesh, at: Transform3D) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.transform = at
	node.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	parent.add_child(node)


## A key box calls this. True if the clock was there to be stamped.
func stamp(key: int, player: Player) -> bool:
	var held := Hands.of(player).item
	if held == null or held.id != CLOCK:
		return false
	if key in stamps:
		Captions.say(player, "Key %d is on the disc already. It prints again, in the same place." % key)
		return true
	stamps.append(key)
	stamped.emit(key)
	Captions.say(player, "Key %d. " % key + told())
	return true


func _hang(player: Player) -> void:
	if not Hands.has(self, CLOCK):
		Captions.say(self, "A nail for the next disc. The clock makes them." if rounds == 0 else "Your disc. The clock has a new one in it.")
		return
	if stamps.size() < KEYS:
		Captions.say(self, told())
		return
	rounds += 1
	stamps.clear()
	sound("security_watch_paper", _disc_at(7), -4.0)
	_draw_discs()
	Hands.of(player).describe()
	Captions.say(self, "It goes up beside the others. It looks just like them.")
	fact("security.round_done")
	_show()


func _show() -> void:
	if not is_inside_tree():
		return
	var out := Hands.has(self, CLOCK)
	if out and _clock != null:
		_clock.queue_free()
		_clock = null
	elif not out and _clock == null:
		_clock = _case()
		_clock.position = HOOK
		add_child(_clock)
		Blocks.light_from_probes(_clock)
	_hook.prompt = "Hang the clock back" if out else "Take the watchman's clock"


# Paper


func _draw_discs() -> void:
	for old: Node in _paper.get_children():
		old.queue_free()
	var page := Control.new()
	page.size = SHEET
	page.draw.connect(func() -> void:
		for i: int in 8 if rounds > 0 else 7:
			_draw_disc(page, Vector2(128 + (i % 4) * 256, 128 + (i / 4) * 256), i))
	_paper.add_child(page)
	_paper.render_target_update_mode = SubViewport.UPDATE_ONCE


## One night: sixteen rounds of six stamps, less the ones after ten past three.
func _draw_disc(page: Control, middle: Vector2, night: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 311 + night
	var ink := Color("26304a")
	var typed := Lettering.font("typed")
	page.draw_circle(middle, 122.0, Color("ece4cc") if night != 4 else Color("e4e6d2"))
	for ring: float in [118.0, 94.0, 34.0]:
		page.draw_arc(middle, ring, 0, TAU, 72, Color("8a7a6a"), 1.2, true)
	for i: int in 48:
		var way := Vector2.UP.rotated(TAU * i / 48.0)
		page.draw_line(middle + way * (110.0 if i % 4 else 104.0), middle + way * 118.0, Color("8a7a6a"), 1.2)
	for hour: int in range(1, 13):
		var at := middle + Vector2.UP.rotated(TAU * hour / 12.0) * 102.0
		page.draw_string(typed, at + Vector2(-9, 5), str(hour), HORIZONTAL_ALIGNMENT_CENTER, 18, 13, ink)
	for turn: int in 16:
		for key: int in KEYS:
			var minutes := 22.0 * 60.0 + turn * 30.0 + 2.0 + key * 4.0 + dice.randf_range(-0.7, 0.7)
			if in_gap(minutes):
				continue
			var at := middle + Vector2.UP.rotated(TAU * minutes / 720.0) * (44.0 + key * 8.6)
			page.draw_string(typed, at + Vector2(-4, 4), str(key + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, ink)
	var who: String = NIGHTS[night][1] if night < 7 else "you"
	page.draw_string(Lettering.font("hand"), middle + Vector2(-32, 6), who, HORIZONTAL_ALIGNMENT_CENTER, 64, 19, Color("7a2a22") if who == "IVY" else ink)


## Minutes past noon or midnight that no disc has a stamp for.
static func in_gap(minutes: float) -> bool:
	var after := fmod(minutes, 1440.0)
	return after >= 189.0 and after < 226.0


func capture() -> Dictionary:
	return {"stamps": stamps.duplicate(), "rounds": rounds}


func restore(state: Dictionary) -> void:
	stamps.clear()
	for key: Variant in state.get("stamps", []) as Array:
		if int(key) not in stamps:
			stamps.append(int(key))
	rounds = int(state.get("rounds", 0))
	_draw_discs()
	FloorManager.when_complete(_show)
