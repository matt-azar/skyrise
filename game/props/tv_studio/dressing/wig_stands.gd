extends Prop
## Five canvas heads with wigs, hats and glasses on them. Anything can be taken
## and put on another head. Whatever is lost finds its way home.

const HEADS := 5
const GAP := 0.42
const WORN := "worn:"
## Where each thing goes on a head, outermost first.
const SLOTS: Array[String] = ["hat", "eyes", "wig"]
const THINGS: Dictionary[String, Dictionary] = {
	"bob": {"slot": "wig", "title": "Copper bob", "home": 0},
	"wave": {"slot": "wig", "title": "Honey wave", "home": 1},
	"set": {"slot": "wig", "title": "Silver set", "home": 2},
	"fringe": {"slot": "wig", "title": "Black fringe", "home": 4},
	"porter": {"slot": "hat", "title": "Porter's cap", "home": 3},
	"sun": {"slot": "hat", "title": "Sun hat", "home": 1},
	"felt": {"slot": "hat", "title": "Felt hat", "home": 4},
	"round": {"slot": "eyes", "title": "Round glasses", "home": 2},
	"news": {"slot": "eyes", "title": "Newsreader's glasses", "home": 0},
	"dark": {"slot": "eyes", "title": "Dark glasses", "home": 3},
}

## What each head wears: {"wig": "bob", ...}.
var worn: Array[Dictionary] = []

var _tops: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _sway: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]


func _ready() -> void:
	remember()
	add_to_group(&"tv_blown")
	for i: int in HEADS:
		var stand := pivot(Vector3((i - (HEADS - 1) / 2.0) * GAP, 0, 0))
		lathe([Vector2(0, 0), Vector2(0.085, 0), Vector2(0.085, 0.012), Vector2(0.03, 0.022), Vector2(0.014, 0.05), Vector2(0.02, 0.09), Vector2(0.013, 0.13), Vector2(0.013, 0.17)], Vector3.ZERO, "walnut", stand)
		lathe([Vector2(0.045, 0), Vector2(0.05, 0.02), Vector2(0.044, 0.07)], Vector3(0, 0.145, -0.012), "#d9cfb8 r0.95", stand)
		part(Shapes.sphere(Vector3(0.15, 0.225, 0.185), Blocks.material("#d9cfb8 r0.95")), Vector3(0, 0.285, 0), stand)
		ball(0.011, Vector3(0, 0.27, 0.094), "#d9cfb8 r0.95", stand)
		tube([Vector3(0, 0.175, 0.052), Vector3(0, 0.23, 0.0845), Vector3(0, 0.3, 0.0925), Vector3(0, 0.36, 0.071)], 0.0012, "#a79f8d r0.9", stand)
		var top := pivot(Vector3(0, 0.285, 0), stand)
		_tops.append(top)
		worn.append({})
		_handles.append(handle("", Vector3(0.3, 0.5, 0.3), stand.position + Vector3(0, 0.27, 0), _on_used.bind(i)))
	TvWeld.all(self)
	for id: String in THINGS:
		worn[THINGS[id].home][THINGS[id].slot] = id
	_show()


func capture() -> Variant:
	return worn.duplicate(true)


func restore(state: Variant) -> void:
	var missing: Array = THINGS.keys()
	for i: int in HEADS:
		worn[i] = (state[i] as Dictionary).duplicate()
		for slot: String in worn[i]:
			missing.erase(worn[i][slot])
	for id: String in missing: # Left lying somewhere: home, or the nearest free head.
		for step: int in HEADS:
			var head := (int(THINGS[id].home) + step) % HEADS
			if not worn[head].has(THINGS[id].slot):
				worn[head][THINGS[id].slot] = id
				break
	_show()


## Hair and brims stir in a dryer's wind.
func blow(from: Vector3, way: Vector3) -> void:
	for i: int in HEADS:
		var to := _tops[i].global_position - from
		if to.length() < 1.6 and to.normalized().dot(way) > 0.8:
			_sway[i] = 1.0


func _process(delta: float) -> void:
	for i: int in HEADS:
		if _sway[i] <= 0.0:
			continue
		_sway[i] = maxf(_sway[i] - delta * 2.0, 0.0)
		var time := Time.get_ticks_msec() / 1000.0
		_tops[i].rotation = Vector3(-0.09 + sin(time * 23.0) * 0.05, sin(time * 17.0 + i) * 0.07, sin(time * 29.0) * 0.05) * _sway[i]


func _on_used(player: Player, head: int) -> void:
	var held := Hands.of(player).item
	var mine := String(held.id).trim_prefix(WORN) if held != null and String(held.id).begins_with(WORN) else ""
	if not mine.is_empty():
		var slot: String = THINGS[mine].slot
		var old: String = worn[head].get(slot, "")
		worn[head][slot] = mine
		Hands.of(player).discard()
		if not old.is_empty():
			_give(player, old)
	else:
		for slot: String in SLOTS:
			if worn[head].has(slot):
				var id: String = worn[head][slot]
				worn[head].erase(slot)
				_give(player, id)
				break
	sound("tv_makeup_puff", _tops[head].get_parent_node_3d().position + Vector3(0, 0.3, 0), -18.0, 1.4)
	_show()


func _show() -> void:
	for i: int in HEADS:
		for old: Node in _tops[i].get_children():
			old.queue_free()
		for slot: String in worn[i]:
			build(worn[i][slot], pivot(Vector3.ZERO, _tops[i]))
		for look: Node in _tops[i].get_children():
			if not look.is_queued_for_deletion():
				TvWeld.all(look as Node3D)


func _give(player: Player, id: String) -> void:
	var held := Held.new(StringName(WORN + id), THINGS[id].title, Vector3(0.24, 0.16, 0.24) if THINGS[id].slot != "eyes" else Vector3(0.15, 0.05, 0.14))
	var shape := pivot(Vector3(0, 0.0 if THINGS[id].slot == "eyes" else 0.06, 0), held)
	build(id, shape)
	TvWeld.all(shape)
	var carried := Transform3D(Basis.from_euler(Vector3(0.15, PI + 0.4, 0)), Vector3(0.2, -0.32, -0.55))
	held.pose = carried
	held.verb = "Try on"
	held.on_use = func(by: Player) -> void:
		# On the player's own head: out of sight, except in a mirror.
		var on := held.verb == "Try on"
		held.verb = "Take off" if on else "Try on"
		held.pose = Transform3D(Basis(Vector3.UP, PI), Vector3(0, -0.035, 0.1)) if on else carried
		held.transform = held.pose
		Sounds.play(by.camera, "tv_makeup_puff", Vector3(0, 0.1, 0), -18.0, 1.3)
		Hands.of(by).describe()
	Hands.of(player).take(held)


func _process_prompts() -> void:
	var held := Hands.carried(self)
	var mine := String(held.id).trim_prefix(WORN) if held != null and String(held.id).begins_with(WORN) else ""
	for i: int in HEADS:
		var words_now := ""
		if not mine.is_empty():
			words_now = ("Swap for the " if worn[i].has(THINGS[mine].slot) else "Put on the ") + String(THINGS[mine].title).to_lower()
		else:
			for slot: String in SLOTS:
				if words_now.is_empty() and worn[i].has(slot):
					words_now = "Take the " + String(THINGS[worn[i][slot]].title).to_lower()
		_handles[i].prompt = words_now
		_handles[i].enabled = not words_now.is_empty()


func _physics_process(_delta: float) -> void:
	_process_prompts()


## Makes a wig, hat or glasses for a head whose middle is the origin.
func build(id: String, on: Node3D) -> void:
	match id:
		"bob":
			_hair(on, "#a14a22 r0.55", 0.115, 0.02)
			for side: float in [-1.0, 1.0]:
				_lock(on, Vector3(side * 0.085, -0.055, 0.005), Vector3(0.045, 0.2, 0.15), "#a14a22 r0.55")
		"wave":
			_hair(on, "#c79a55 r0.5", 0.118, 0.025)
			for i: int in 5:
				for side: float in [-1.0, 1.0]:
					_lock(on, Vector3(side * (0.088 + 0.014 * sin(i * 1.7)), 0.03 - i * 0.047, -0.02 + 0.012 * cos(i * 2.1)), Vector3(0.062, 0.07, 0.11), "#c79a55 r0.5")
		"set":
			_hair(on, "#b9bcc2 r0.6", 0.112, 0.0)
			for i: int in 22:
				var angle := i * 2.4
				var up := 1.0 - i / 24.0
				var out := sqrt(1.0 - up * up * 0.9)
				var at := Vector3(sin(angle) * out * 0.095, 0.02 + up * 0.105, cos(angle) * out * 0.1 - 0.018)
				if at.z < 0.055 or at.y > 0.07:
					part(Shapes.sphere(Vector3.ONE * 0.056, Blocks.material("#b9bcc2 r0.6"), 10), at, on)
		"fringe":
			_hair(on, "#1b1a1e r0.35", 0.112, 0.03)
			var straight := rounded(Vector3(0.13, 0.05, 0.03), 0.014, Vector3(0, 0.06, 0.085), "#1b1a1e r0.35", on)
			straight.rotation.x = -0.2
			for side: float in [-1.0, 1.0]:
				_lock(on, Vector3(side * 0.083, -0.09, -0.01), Vector3(0.04, 0.29, 0.13), "#1b1a1e r0.35")
			_lock(on, Vector3(0, -0.1, -0.09), Vector3(0.17, 0.3, 0.05), "#1b1a1e r0.35")
		"porter":
			var cap := pivot(Vector3(0, 0.085, -0.01), on)
			cap.rotation = Vector3(0.0, 0, 0.1)
			lathe([Vector2(0.098, 0), Vector2(0.1, 0.006), Vector2(0.094, 0.068), Vector2(0, 0.072)], Vector3.ZERO, "#c9652a r0.7", cap)
			lathe([Vector2(0.1005, 0), Vector2(0.0995, 0.022)], Vector3(0, 0.004, 0), "#14213d r0.7", cap)
			tube([Vector3(-0.099, 0.012, 0.0), Vector3(-0.07, 0.008, 0.074), Vector3(0, 0.007, 0.104), Vector3(0.07, 0.008, 0.074), Vector3(0.099, 0.012, 0)], 0.003, "#b08a45 r0.3 m1", cap)
			words("45", 0.032, Vector3(0, 0.045, 0.099), Color("#e2d8c2"), "round", cap)
		"sun":
			var brim := pivot(Vector3(0, 0.07, -0.012), on)
			brim.rotation.x = 0.08
			lathe([Vector2(0.1, 0.006), Vector2(0.212, -0.016), Vector2(0.21, -0.012), Vector2(0.1, 0.014), Vector2(0.09, 0.07), Vector2(0.06, 0.096), Vector2(0.0, 0.1)], Vector3.ZERO, "#d8bd84 r0.95", brim)
			lathe([Vector2(0.1022, 0.012), Vector2(0.0965, 0.04)], Vector3.ZERO, "#2f6f73 r0.6", brim)
		"felt":
			var crown := pivot(Vector3(0, 0.075, -0.012), on)
			crown.rotation = Vector3(-0.06, 0, -0.06)
			lathe([Vector2(0.09, 0), Vector2(0.15, -0.005), Vector2(0.164, 0.005), Vector2(0.163, 0.01), Vector2(0.15, 0.0), Vector2(0.1, 0.01), Vector2(0.088, 0.09), Vector2(0.074, 0.108), Vector2(0.04, 0.094), Vector2(0.0, 0.092)], Vector3.ZERO, "#14213d r0.9", crown)
			lathe([Vector2(0.1015, 0.01), Vector2(0.0975, 0.034)], Vector3.ZERO, "#c79a3a r0.6", crown)
		"round":
			var pair := (load("res://art/models/round_spectacles/round_spectacles.gltf") as PackedScene).instantiate() as Node3D
			pair.position = Vector3(0, 0.02, 0.108)
			on.add_child(pair)
			Blocks.light_from_probes(on)
		"news":
			_frames(on, "#5a3418 r0.25", "#cfe0e4 r0.05 a0.18", Vector2(0.056, 0.042))
		"dark":
			_frames(on, "#121316 r0.2", "#101a20 r0.05 a0.93", Vector2(0.06, 0.046))


func _hair(on: Node3D, tint: String, wide: float, low: float) -> void:
	part(Shapes.sphere(Vector3(wide * 1.68, 0.21, 0.215), Blocks.material(tint)), Vector3(0, 0.043, -0.018), on)
	part(Shapes.sphere(Vector3(wide * 1.6, 0.24 + low * 2.0, 0.13), Blocks.material(tint)), Vector3(0, -0.02 - low, -0.055), on)


func _lock(on: Node3D, at: Vector3, size: Vector3, tint: String) -> void:
	part(Shapes.sphere(size, Blocks.material(tint), 16), at, on)


func _frames(on: Node3D, rim: String, pane: String, size: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var center := Vector3(side * 0.036, 0.018, 0.103)
		var half := size / 2.0
		var path: Array[Vector3] = []
		for i: int in 17:
			var angle := TAU * i / 16.0
			var way := Vector2(cos(angle), sin(angle))
			var square := way / pow(pow(absf(way.x), 4.0) + pow(absf(way.y), 4.0), 0.25)
			path.append(center + Vector3(square.x * half.x, square.y * half.y, 0))
		tube(path, 0.0026, rim, on)
		rounded(Vector3(size.x * 0.95, size.y * 0.93, 0.0015), 0.0006, center, pane, on)
		tube([center + Vector3(side * half.x, 0.012, 0), Vector3(side * 0.079, 0.03, 0.06), Vector3(side * 0.08, 0.03, -0.02), Vector3(side * 0.078, 0.008, -0.05)], 0.0022, rim, on)
	tube([Vector3(-0.009, 0.026, 0.104), Vector3(0, 0.029, 0.106), Vector3(0.009, 0.026, 0.104)], 0.0024, rim, on)
