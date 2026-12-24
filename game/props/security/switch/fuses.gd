extends Prop
## The fuse board. Each fuse feeds something in the room, two are dead, and there
## are good ones in the drawer below.

const NAMES: Array[String] = ["RACK 1", "RACK 2", "RACK 3", "RACK 4", "FAN", "TELEPHONE", "SCOPE", "TIER 5"]
const GOOD := "good"
const DEAD := "dead"
const GONE := ""

var fuses: Array[String] = [GOOD, GOOD, DEAD, GOOD, GOOD, GOOD, GOOD, DEAD]
var is_open := false

var _bodies: Array[Node3D] = []
var _holders: Array[Interactable] = []
var _drawer: Node3D
var _pull: Interactable
var _take: Interactable


func _ready() -> void:
	remember()
	words("FUSES", 0.05, Vector3(0, 1.955, -0.089), Color("7a2a22"), "sign")
	for i: int in NAMES.size():
		var at := _place(i)
		words(NAMES[i], 0.024, at + Vector3(0, -0.135, 0.004), Color("e8e2cc"), "sign").position.z = -0.086
		var body := pivot(at)
		_bodies.append(body)
		var holder := handle("", Vector3(0.16, 0.26, 0.1), at + Vector3(0, 0, 0.02), _use.bind(i))
		holder.name = "Fuse%d" % i
		_holders.append(holder)
	_drawer = pivot(Vector3(0, 0.71, 0.2))
	rounded(Vector3(0.92, 0.2, 0.02), 0.006, Vector3.ZERO, "#8fa79a r0.5", _drawer)
	rounded(Vector3(0.2, 0.016, 0.024), 0.005, Vector3(0, 0.02, 0.02), "#b08d57 r0.3 m0.9", _drawer)
	box(Vector3(0.14, 0.04, 0.003), Vector3(0, 0.062, 0.011), "#e8e2cc r0.8", _drawer)
	words("SPARES", 0.024, Vector3(0, 0.062, 0.0135), Color("26241f"), "typed", _drawer)
	box(Vector3(0.88, 0.01, 0.34), Vector3(0, -0.08, -0.18), "#5c4a35 r0.6", _drawer)
	for x: float in [-0.44, 0.44]:
		box(Vector3(0.01, 0.12, 0.34), Vector3(x, -0.03, -0.18), "#5c4a35 r0.6", _drawer)
	for i: int in 10:
		var spare := pivot(Vector3(-0.27 + (i % 5) * 0.135, -0.055, -0.1 - (i / 5) * 0.12), _drawer)
		spare.rotation.z = PI / 2.0
		_draw_fuse(spare, GOOD)
	_pull = handle("Open the drawer", Vector3(0.92, 0.2, 0.05), Vector3(0, 0, 0.01), func(_player: Player) -> void: _slide(not is_open), _drawer)
	_pull.name = "Pull"
	_take = handle("Take a fuse", Vector3(0.8, 0.08, 0.28), Vector3(0, -0.02, -0.17), func(player: Player) -> void:
		sound("security_switch_fuse", Vector3(0, 0.75, 0.3), -8.0)
		Hands.of(player).take(_held(GOOD)), _drawer)
	_take.name = "Take"
	_take.enabled = false
	_show()
	FloorManager.when_complete(_feed)


func _place(i: int) -> Vector3:
	return Vector3(-0.33 + (i % 4) * 0.22, 1.38 + (1 - i / 4) * 0.32, -0.045)


static func _draw_fuse(parent: Node3D, state: String) -> void:
	var glass := MeshInstance3D.new()
	glass.mesh = Blocks.cylinder_mesh(Vector3(0.026, 0.11, 0.026), "#e8e2cc r0.3" if state == GOOD else "#3a332c r0.5")
	parent.add_child(glass)
	for y: float in [-0.058, 0.058]:
		var cap := MeshInstance3D.new()
		cap.mesh = Blocks.cylinder_mesh(Vector3(0.034, 0.03, 0.034), "#b08d57 r0.3 m0.9")
		cap.position.y = y
		parent.add_child(cap)


static func _held(state: String) -> Held:
	var made := Held.new(StringName("security_fuse:" + state), "Good fuse" if state == GOOD else "Dead fuse", Vector3(0.14, 0.03, 0.03))
	made.data = {"fuse": state}
	made.pose = Transform3D(Basis.from_euler(Vector3(0.2, 0.4, 0)), Vector3(0.16, -0.17, -0.36))
	var body := Node3D.new()
	body.rotation.z = PI / 2.0
	body.position.y = 0.016
	made.add_child(body)
	_draw_fuse(body, state)
	return made


func _use(player: Player, i: int) -> void:
	var held := Hands.of(player).item
	var carried := String(held.data.get("fuse", "")) if held != null else ""
	if fuses[i] == GONE:
		if carried == GOOD:
			fuses[i] = GOOD
			Hands.of(player).discard()
			sound("security_switch_fuse", _place(i), -3.0)
			if NAMES[i] == "TIER 5":
				Captions.say(self, "Something starts up, a long way overhead. There are four tiers.")
			elif i == 2:
				Captions.say(self, "Rack 3 wakes and starts to count.")
		else:
			Captions.say(self, "That one is dead too." if carried == DEAD else "An empty holder. Spares are in the drawer.")
			return
	else:
		var pulled := _held(fuses[i])
		fuses[i] = GONE
		sound("security_switch_fuse", _place(i), -5.0, 0.85)
		if carried == GOOD: # Swap them in one go.
			Hands.of(player).discard()
			fuses[i] = GOOD
		Hands.of(player).take(pulled)
	_show()
	_feed()


func _show() -> void:
	for i: int in NAMES.size():
		for old: Node in _bodies[i].get_children():
			old.queue_free()
		if fuses[i] != GONE:
			_draw_fuse(_bodies[i], fuses[i])
			Blocks.light_from_probes(_bodies[i])
		_holders[i].prompt = "Fit a fuse: %s" % NAMES[i].capitalize() if fuses[i] == GONE else "Pull the %sfuse: %s" % ["dead " if fuses[i] == DEAD else "", NAMES[i].capitalize()]


## Tells everything here whether it has power.
func _feed() -> void:
	if is_inside_tree():
		for i: int in NAMES.size():
			get_tree().call_group(&"security_switch_power", &"set_power", NAMES[i], fuses[i] == GOOD)


func _slide(out: bool, instant := false) -> void:
	is_open = out
	_take.enabled = out
	_pull.prompt = "Close the drawer" if out else "Open the drawer"
	var z := 0.2 + (0.28 if out else 0.0)
	if instant:
		_drawer.position.z = z
		return
	sound("drawer_open" if out else "drawer_close", _drawer.position, -8.0)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(_drawer, "position:z", z, 0.35)


func capture() -> Dictionary:
	return {"fuses": fuses.duplicate(), "open": is_open}


func restore(state: Dictionary) -> void:
	var was: Array = state.get("fuses", [])
	if was.size() == NAMES.size():
		fuses.assign(was)
	_slide(bool(state.get("open", false)), true)
	_show()
	_feed()
