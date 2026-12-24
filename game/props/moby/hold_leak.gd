class_name MobyHoldLeak
extends Prop
## The leak: thirteen casks of oil, and one of them has started its bung.
##
## Listen at the heads, sound them with the mallet, or follow the oil with a lamp held low.
## If others lie on the bad one, hook the burton to them and haul them aside. Then drive the
## bung home. The next time the player comes aboard, a different cask leaks.

const GROUND := 7
const SECOND := 6
const ALL := GROUND + SECOND
const ASIDE: Array[float] = [3.93, 4.77] ## Two empty beds east of the stack.
const POST := Vector3(-3.42, 0, -0.98)
const BLOCK_HIGH := 2.44
const STROKES := 4
const HAULS := 3
const QUIET: Array[String] = [
	"Full, and fast asleep.", "Nothing. A good tight cask.", "Something shifts. It was only you, leaning.",
	"Oil to the bung, and not a word.", "A long way off, the sea.", "Tight as a drum, and duller.",
]

var leak := 3 ## Counted along the ground tier, then the second.
var found := false
var strokes := 0 ## On the bung.
var done := false
var aside: Array[int] = [] ## Casks standing on the two beds, in order.
var hooked := -1
var hauled := 0
var busy := false

var _at: Array[Vector3] = []
var _nodes: Array[Node3D] = []
var _bodies: Array[CollisionShape3D] = []
var _handles: Array[Interactable] = []
var _casks: MultiMesh
var _brands: MultiMesh
var _tilts: Array[Transform3D] = []
var _bung: Node3D
var _mark: Node3D
var _sheen: MeshInstance3D
var _film: ShaderMaterial
var _drip: AudioStreamPlayer3D
var _block: Node3D
var _ropes: Array[MeshInstance3D] = []
var _hooks: Node3D
var _fall: Interactable
var _pegs: Dictionary[String, Node3D] = {}
var _smelled := 0.0
var _heard := 0


func _ready() -> void:
	remember()
	var places: Array[Transform3D] = []
	for i: int in ALL:
		var home := _home(i)
		places.append(Transform3D(Basis.IDENTITY, home))
		_at.append(home)
	var drawn := MobyHoldCasks.draw(places, 9)
	add_child(drawn)
	_casks = drawn.multimesh
	var brands := MobyHoldCasks.draw_brands(places, "sperm")
	add_child(brands)
	_brands = brands.multimesh
	for i: int in ALL:
		_tilts.append(Transform3D(Basis.IDENTITY, -_at[i]) * _casks.get_instance_transform(i))
		var node := pivot(_at[i])
		node.name = "Cask%d" % i
		_nodes.append(node)
		Blocks.add_shape(self, "Body%d" % i, Vector3(0.8, 0.8 if i < GROUND else 0.72, 1.16), _at[i])
		_bodies.append(get_node("Body%d" % i) as CollisionShape3D)
		var use := handle("Listen at the cask", Vector3(0.7, 0.72, 1.24), Vector3(0, 0.03, 0), _use_cask.bind(i), node)
		use.name = "Use"
		_handles.append(use)
	add_child(MobyHoldKit.show(MobyHoldCasks.dunnage(GROUND)))
	var beds := MobyHoldKit.show(MobyHoldCasks.dunnage(2))
	beds.position = Vector3((ASIDE[0] + ASIDE[1]) / 2.0, 0, 0)
	add_child(beds)
	_make_leak()
	_make_burton()
	_make_pegs()
	var clock := Timer.new()
	clock.wait_time = 0.3
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)
	_show()


static func _home(i: int) -> Vector3:
	return MobyHoldCasks.spot(i, GROUND, 0) if i < GROUND else MobyHoldCasks.spot(i - GROUND, SECOND, 1)


func _make_leak() -> void:
	_bung = pivot(Vector3.ZERO)
	var wood := MobyHoldKit.new()
	wood.turned([Vector2(0.026, 0), Vector2(0.034, 0.03), Vector2(0.036, 0.06), Vector2(0.03, 0.064), Vector2(0, 0.064)], Vector3.ZERO, "new_wood", Vector3.UP, 12)
	wood.ball(Vector3(0.13, 0.012, 0.17), Vector3(0.02, 0.002, 0), "oil", 12)
	wood.rod([Vector3(0.05, 0, 0.02), Vector3(0.2, -0.06, 0.05), Vector3(0.33, -0.2, 0.06), Vector3(0.385, -0.36, 0.05)], 0.007, "oil", 5)
	_bung.add_child(wood.node(9.0))
	_mark = pivot(Vector3.ZERO)
	for side: float in [-1.0, 1.0]:
		for tilt: float in [-0.7, 0.75]:
			var stroke := box(Vector3(0.018, 0.3, 0.003), Vector3(0, 0.02, side * 0.553), "#d8d2c0 r1", _mark)
			stroke.rotation.z = tilt
	_sheen = MeshInstance3D.new()
	var flat := PlaneMesh.new()
	flat.size = Vector2(1.0, 1.9)
	_sheen.mesh = flat
	_film = ShaderMaterial.new()
	_film.shader = preload("res://game/props/moby/hold_sheen.gdshader")
	_sheen.material_override = _film
	_sheen.visibility_range_end = 9.0
	add_child(_sheen)
	_drip = loop("loop_moby_hold_drip", Vector3.ZERO, -9.0, 4.5)


func _make_burton() -> void:
	_block = pivot(Vector3(POST.x + 0.5, BLOCK_HIGH, 0))
	_block.name = "Block"
	_block.add_child(MobyHoldKit.show(MobyHoldKit.shared("burton block", _tackle_block)))
	_hooks = pivot(Vector3(0, -0.5, 0), _block)
	_hooks.add_child(MobyHoldKit.show(MobyHoldKit.shared("can hooks", _can_hooks)))
	for i: int in 4: # Three parts of the tackle and the fall to the post.
		_ropes.append(part(MobyHoldKit.shared("rope yard", func(kit: MobyHoldKit) -> void:
			kit.rod([Vector3(0, 0, 0), Vector3(0, 1, 0)], 0.011, "rope", 6)), Vector3.ZERO))
	_fall = handle("Haul on the burton", Vector3(0.5, 0.9, 0.5), POST + Vector3(0, 1.0, 0), _haul)
	_fall.name = "Fall"


func _tackle_block(kit: MobyHoldKit) -> void:
	kit.rod([Vector3(0, 0.3, 0), Vector3(0, 0.1, 0)], 0.014, "tarred", 6)
	for z: float in [-0.028, 0.028]:
		kit.turned([Vector2(0, 0), Vector2(0.075, 0.0), Vector2(0.085, 0.01), Vector2(0.075, 0.02), Vector2(0, 0.02)], Vector3(0, 0.03, z - 0.01), "oak", Vector3.BACK, 14)
	kit.turned([Vector2(0, -0.02), Vector2(0.06, -0.02), Vector2(0.06, 0.02), Vector2(0, 0.02)], Vector3(0, 0.03, 0), "iron", Vector3.BACK, 12)
	kit.rod([Vector3(0, 0.12, 0), Vector3(0.05, 0.09, 0), Vector3(0.09, 0.03, 0), Vector3(0.05, -0.035, 0), Vector3(-0.05, -0.035, 0), Vector3(-0.09, 0.03, 0), Vector3(-0.05, 0.09, 0), Vector3(0, 0.12, 0)], 0.008, "tarred", 6)


## Two flat hooks that grip a cask by its chimes, on a span from a small block.
func _can_hooks(kit: MobyHoldKit) -> void:
	kit.turned([Vector2(0, 0), Vector2(0.06, 0.0), Vector2(0.066, 0.02), Vector2(0.06, 0.04), Vector2(0, 0.04)], Vector3(0, 0.14, -0.02), "oak", Vector3.BACK, 12)
	kit.rod([Vector3(0, 0.1, 0), Vector3(0, 0.04, 0)], 0.01, "iron", 6)
	for side: float in [-1.0, 1.0]:
		kit.rod([Vector3(0, 0.05, 0), Vector3(0, -0.24, side * 0.6)], 0.009, "rope", 6)
		kit.rod([Vector3(0, -0.23, side * 0.6), Vector3(0, -0.3, side * 0.605), Vector3(0, -0.33, side * 0.585), Vector3(0, -0.315, side * 0.565)], 0.012, "iron", 6)


func _make_pegs() -> void:
	# The lamp and the mallet hang on the post.
	for one: Array in [["lamp", "Take the lamp", Vector3(-0.17, 1.3, -0.04)], ["mallet", "Take the mallet", Vector3(0.02, 1.52, -0.2)]]:
		var id := String(one[0])
		var peg := pivot(POST + (one[2] as Vector3))
		peg.name = id.capitalize()
		_pegs[id] = peg
		var shown := MobyHoldKit.show(_tool_mesh(id))
		shown.name = "Shown"
		if id == "mallet":
			shown.rotation = Vector3(0, PI / 2.0, 0.0)
		peg.add_child(shown)
		var take := handle(String(one[1]), Vector3(0.24, 0.34, 0.24), Vector3(0, 0.02, 0), _take.bind(id), peg)
		take.name = "Take"


static func _tool_mesh(id: String) -> ArrayMesh:
	return MobyHoldKit.shared("hold " + id, MobyHoldLamp.hand_lamp if id == "lamp" else _mallet)


static func _mallet(kit: MobyHoldKit) -> void:
	kit.turned([Vector2(0.05, 0), Vector2(0.058, 0.02), Vector2(0.06, 0.09), Vector2(0.058, 0.16), Vector2(0.05, 0.18), Vector2(0, 0.18)], Vector3(-0.09, 0.1, 0), "oak", Vector3.RIGHT, 14)
	kit.turned([Vector2(0, 0), Vector2(0.05, 0)], Vector3(-0.09, 0.1, 0), "oak", Vector3.LEFT, 14)
	for x: float in [-0.06, 0.06]:
		kit.turned([Vector2(0.0605, 0), Vector2(0.0605, 0.014)], Vector3(x - 0.007, 0.1, 0), "iron", Vector3.RIGHT, 14)
	kit.turned([Vector2(0.014, -0.22), Vector2(0.016, -0.1), Vector2(0.013, 0.1)], Vector3.ZERO, "pine", Vector3.UP, 8)


func _take(player: Player, id: String) -> void:
	var own := "moby_" + id
	if Hands.has(self, own):
		Hands.of(player).discard()
		sound("moby_hold_tool", _pegs[id].position, -8.0)
		return
	var held := Held.new(StringName(own), "Lamp" if id == "lamp" else "Mallet", Vector3(0.12, 0.26, 0.12))
	var shown := MobyHoldKit.show(_tool_mesh(id))
	held.add_child(shown)
	if id == "lamp":
		shown.position.y = 0.13
		held.pose = Transform3D(Basis.IDENTITY, Vector3(-0.24, -0.42, -0.52))
		var light := OmniLight3D.new()
		light.position = Vector3(0, 0.16, 0)
		light.light_color = Color("ffbd78")
		light.light_energy = 0.75
		light.omni_range = 4.0
		light.light_specular = 0.6
		light.light_bake_mode = Light3D.BAKE_DISABLED
		held.add_child(light)
	else:
		shown.position.y = 0.2
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 0.4, -0.25)), Vector3(0.27, -0.42, -0.5))
	Hands.of(player).take(held)
	sound("moby_hold_tool", _pegs[id].position, -8.0)


# What it looks like now

func _show() -> void:
	for i: int in ALL:
		_move_cask(i, _at[i])
	_block.position = Vector3(_at[hooked].x if hooked >= 0 else POST.x + 0.75, BLOCK_HIGH, 0)
	_stretch_ropes()
	_show_leak()
	_update_prompts()


func _show_leak() -> void:
	_mark.position = _at[leak]
	_mark.visible = found
	_bung.position = _at[leak] + Vector3(0, MobyHoldCasks.BELLY - 0.004 - 0.045 * strokes / STROKES, 0)
	_sheen.position = Vector3(_at[leak].x + 0.12, 0.012, -0.98)
	_film.set_shader_parameter(&"amount", 0.0 if done else 1.0)
	_sheen.rotation.y = PI
	_drip.position = _at[leak]


func _move_cask(i: int, to: Vector3) -> void:
	_at[i] = to
	_nodes[i].position = to
	_bodies[i].position = to
	_casks.set_instance_transform(i, Transform3D(Basis.IDENTITY, to) * _tilts[i])
	_brands.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, sin(i * 2.7) * 0.05), to))


## Which casks lie on this one, and are still there.
func covers(i: int) -> Array[int]:
	var over: Array[int] = []
	if i < GROUND:
		for j: int in [i - 1, i]:
			if j >= 0 and j < SECOND and not aside.has(GROUND + j) :
				over.append(GROUND + j)
	return over


func _update_prompts() -> void:
	var mallet := Hands.has(self, "moby_mallet") if is_inside_tree() else false
	for i: int in ALL:
		var words := "Sound the cask" if mallet else "Listen at the cask"
		if found and not done and i in covers(leak) and hooked < 0:
			words = "Hook on the burton"
		elif found and not done and i == leak and covers(leak).is_empty():
			words = "Drive the bung home"
		_handles[i].prompt = words
	var may := not busy and (hooked >= 0 or (done and not aside.is_empty()))
	_fall.prompt = "Strike them down again" if done else ("Haul away" if hauled > 0 else "Haul on the burton")
	MobyHoldKit.allow(_fall, may)


# Looking for it

## Three times a second: whether the player is near enough to hear, smell or see it.
func _look_about() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	var near := player != null and player.global_position.distance_to(global_position) < 9.0
	if not near:
		if _drip.playing:
			_drip.stop()
		return
	_update_prompts()
	for id: String in _pegs:
		var gone := Hands.has(self, "moby_" + id)
		(_pegs[id].get_node(^"Shown") as Node3D).visible = not gone
		(_pegs[id].get_node(^"Take") as Interactable).prompt = ("Hang up the " if gone else "Take the ") + id
	if done:
		return
	if not _drip.playing:
		_drip.play()
	var eye := get_viewport().get_camera_3d()
	if eye == null:
		return
	var away := eye.global_position.distance_to(_sheen.global_position)
	var low := clampf((1.75 - (eye.global_position.y - global_position.y)) / 0.6, 0.0, 1.0)
	var lit := (0.25 + 0.75 * low) * clampf(2.6 - away, 0.0, 1.0) if Hands.has(self, "moby_lamp") else 0.0
	var before := float(_film.get_shader_parameter(&"glint")) if _film.get_shader_parameter(&"glint") != null else 0.0
	if absf(before - lit) > 0.01:
		_film.set_shader_parameter(&"glint", lerpf(before, lit, 0.5))
	var flat := Vector2(player.global_position.x - _sheen.global_position.x, player.global_position.z - _sheen.global_position.z)
	_smelled -= 0.3
	if not found and _smelled <= 0.0 and flat.length() < 0.95:
		_smelled = 75.0
		Captions.say(self, "“It is sweet as early grass butter in April.” Oil. Somewhere near your feet.", 4.0)


func _use_cask(player: Player, i: int) -> void:
	if busy:
		return
	var mallet := Hands.has(self, "moby_mallet")
	if found and not done:
		if i == leak and covers(leak).is_empty():
			_drive(mallet)
			return
		if i in covers(leak) and hooked < 0:
			_hook(i)
			return
	if mallet:
		_swing(player)
		sound("moby_hold_cask_hollow" if i == leak and not done else "moby_hold_cask_full", _at[i], -2.0, 0.94 + 0.012 * i)
	else:
		sound("moby_hold_ear", _at[i], -12.0)
	if done:
		Captions.say(self, "Tight. All thirteen of them.", 2.0)
	elif i == leak:
		if not found:
			found = true
			sound("moby_hold_chalk", _at[i], -6.0)
		_show_leak()
		var over := covers(leak).size()
		Captions.say(self, "%s You chalk it.%s" % ["Tock. There is air in there." if mallet else "Tick. Tick. A slow drip, right against your ear.",
				"" if over == 0 else " It has a friend on top." if over == 1 else " It has two friends on top."], 4.0)
	elif absf(_home(i).x - _home(leak).x) < 0.9:
		Captions.say(self, "Thud. Full. But the next one answered." if mallet else "A drip, but not in this one. Close by.", 3.0)
	else:
		Captions.say(self, "Thud. Full." if mallet else QUIET[_heard % QUIET.size()], 2.2)
		_heard += 1
	_update_prompts()


func _swing(player: Player) -> void:
	var held := Hands.of(player).item
	if held == null or held.get_child_count() == 0:
		return
	var shown := held.get_child(0) as Node3D
	var blow := shown.create_tween()
	blow.tween_property(shown, "rotation:x", -0.9, 0.07)
	blow.tween_property(shown, "rotation:x", 0.0, 0.25).set_trans(Tween.TRANS_SINE)


# Up burton and break out

func _hook(i: int) -> void:
	hooked = i
	hauled = 0
	busy = true
	sound("moby_hold_block", _block.position, -6.0)
	Captions.say(self, "Hooked on. Up burton, and break out.", 3.0)
	var over := create_tween()
	over.tween_method(func(x: float) -> void:
		_block.position.x = x
		_stretch_ropes(), _block.position.x, _at[i].x, 0.9).set_trans(Tween.TRANS_SINE)
	await over.finished
	sound("moby_hold_hook", _at[i], -4.0)
	busy = false
	_stretch_ropes()
	_update_prompts()


func _haul(_player: Player) -> void:
	if busy:
		return
	if done:
		_strike_down()
		return
	if hooked < 0:
		return
	busy = true
	hauled += 1
	_update_prompts()
	sound("moby_hold_haul", POST + Vector3.UP, -4.0, 0.95 + 0.05 * hauled)
	var i := hooked
	var up := create_tween()
	up.tween_method(func(high: float) -> void:
		_move_cask(i, Vector3(_at[i].x, high, _at[i].z))
		_stretch_ropes(), _at[i].y, _home(i).y + 0.14 * hauled, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await up.finished
	if hauled >= HAULS:
		var slot := aside.size()
		aside.append(i)
		await _swing_over(i, Vector3(ASIDE[slot], MobyHoldCasks.DUNNAGE + MobyHoldCasks.BELLY, 0))
		hooked = -1
		hauled = 0
		if covers(leak).is_empty():
			Captions.say(self, "There it is. The bung has started." if Hands.has(self, "moby_mallet") else "There it is. The bung has started. It wants a mallet.", 3.5)
	busy = false
	_update_prompts()


## Out over the aisle, along, back in and down.
func _swing_over(i: int, to: Vector3, seconds := 1.0) -> void:
	sound("moby_hold_sway", _at[i], -4.0)
	var high := maxf(_at[i].y, 1.62)
	var path: Array[Vector3] = [_at[i], Vector3(_at[i].x, high, 1.45), Vector3(to.x, high, 1.45), Vector3(to.x, high, 0), to]
	var times: Array[float] = [0.7, 0.35 + absf(to.x - _at[i].x) * 0.3, 0.7, 0.8]
	for leg: int in 4:
		var move := create_tween()
		move.tween_method(func(share: float) -> void:
			_move_cask(i, path[leg].lerp(path[leg + 1], share))
			_block.position.x = _at[i].x
			_block.position.z = _at[i].z
			_stretch_ropes(), 0.0, 1.0, times[leg] * seconds).set_trans(Tween.TRANS_SINE)
		await move.finished
	sound("moby_hold_cask_down", to, -1.0)


func _stretch_ropes() -> void:
	var top := _block.position
	var low := 1.75
	if hooked >= 0:
		low = _at[hooked].y + 0.34 + 0.3
	elif busy and done and not aside.is_empty():
		low = _at[aside[-1]].y + 0.64
	_hooks.position.y = low - top.y
	for n: int in 3:
		_run_rope(_ropes[n], top + Vector3((n - 1) * 0.035, 0, 0), Vector3(top.x + (n - 1) * 0.03, low + 0.14, top.z))
	_run_rope(_ropes[3], top + Vector3(0.05, 0.03, 0), POST + Vector3(0.0, 1.12, 0.12))


func _run_rope(rope: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	var along := to - from
	rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, along.normalized())).scaled_local(Vector3(1, along.length(), 1)), from)


func _drive(mallet: bool) -> void:
	if not mallet:
		Captions.say(self, "You push it with your thumb. It pushes back. Fetch the mallet from the post.", 3.5)
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	_swing(player)
	strokes += 1
	sound("moby_hold_bung", _bung.position, 0.0, 1.0 + 0.1 * strokes)
	_show_leak()
	if strokes < STROKES:
		return
	done = true
	_drip.stop()
	var dry := create_tween()
	dry.tween_method(func(left: float) -> void: _film.set_shader_parameter(&"amount", left), 1.0, 0.0, 4.0)
	Captions.say(self, "Home. The dripping stops, and the ship goes on creaking without it.", 4.0)
	Pequod.enter(self, "leak")
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"leak_stopped")
	_update_prompts()


func _strike_down() -> void:
	busy = true
	_update_prompts()
	sound("moby_hold_haul", POST + Vector3.UP, -4.0)
	while not aside.is_empty():
		var i := aside[-1]
		_block.position = Vector3(_at[i].x, BLOCK_HIGH, 0)
		await _swing_over(i, _home(i), 0.75)
		aside.pop_back()
	_stretch_ropes()
	busy = false
	_update_prompts()
	Captions.say(self, "Struck down and stowed. Bungs up, bilges free.", 3.0)


func capture() -> Dictionary:
	return {"leak": leak, "found": found, "strokes": strokes, "done": done, "aside": aside}


## Coming aboard again after mending one leak, there is another.
func restore(state: Dictionary) -> void:
	leak = clampi(int(state.get("leak", leak)), 0, ALL - 1)
	found = bool(state.get("found", false))
	strokes = int(state.get("strokes", 0))
	aside.clear()
	hooked = -1
	hauled = 0
	done = false
	if bool(state.get("done", false)):
		leak = (leak + 1 + randi() % (ALL - 1)) % ALL
		found = false
		strokes = 0
	else:
		for i: Variant in state.get("aside", []) as Array:
			aside.append(int(i))
	for i: int in ALL:
		_at[i] = _home(i)
	for slot: int in mini(aside.size(), 2):
		_at[aside[slot]] = Vector3(ASIDE[slot], MobyHoldCasks.DUNNAGE + MobyHoldCasks.BELLY, 0)
	_show()
