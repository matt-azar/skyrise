class_name DinerCounterPies
extends Prop
## The pie case. Three pies go slowly around behind sliding glass, and slices come out
## of them. The one at the bottom is Ivy's, and stays whole.

const KINDS: Array[String] = ["lemon_pie", "apple_pie", "cherry_pie"]
const SHELVES: Array[float] = [0.285, 0.445, 0.605]
const BOTTOM := 0.105
const TURN := 0.22 # Radians a second.
const DOOR := Vector3(0.355, 0.68, 0.006)

## Slices left of each pie.
var slices: Array = [7, 6, 8]
var is_open := false

var _wheel: Node3D
var _pies: Array[MeshInstance3D] = []
var _cuts: Array[Interactable] = []
var _doors: Array[Node3D] = []
var _slide: Interactable
var _hers: Interactable
var _tag: Document


func _ready() -> void:
	remember()
	_wheel = pivot(Vector3.ZERO)
	part(DinerCounterMesh.once("pie shelves", _build_shelves), Vector3.ZERO, _wheel)
	for i: int in KINDS.size():
		_pies.append(part(null, Vector3(0, SHELVES[i] + 0.006, 0), _wheel))
		_cuts.append(handle("", Vector3(0.6, 0.12, 0.4), Vector3(0, SHELVES[i] + 0.05, 0.03), _cut.bind(i)))
	part(DinerCounterMesh.once("ivy's pie", _build_hers), Vector3(-0.05, BOTTOM, 0.0))
	_hers = handle("Cut a slice of Ivy's pie", Vector3(0.34, 0.1, 0.3), Vector3(-0.06, BOTTOM + 0.05, 0), func(_player: Player) -> void:
		Captions.say(self, ["The tag says it is paid for.", "The tag says it is paid for.", "The tag says it is paid for."].pick_random(), 3.0))
	_tag = Document.new()
	_tag.text = "diner_counter/ivy"
	_tag.lying = false
	add_child(_tag)
	_tag.position = Vector3(0.21, BOTTOM + 0.05, 0.13)
	_tag.rotation = Vector3(-0.35, -0.15, 0)
	for i: int in 2:
		var door := pivot(Vector3((i - 0.5) * 0.35, 0.44, 0.256 - i * 0.012))
		box(DOOR, Vector3.ZERO, "glass", door)
		rounded(Vector3(0.012, 0.09, 0.012), 0.004, Vector3((0.5 - i) * -0.3, 0, 0.008), "chrome", door)
		for side: float in [-1.0, 1.0]:
			box(Vector3(0.008, DOOR.y, 0.009), Vector3(side * DOOR.x / 2.0, 0, 0), "chrome", door)
		_doors.append(door)
	_slide = handle("", Vector3(0.7, 0.68, 0.03), Vector3(0, 0.44, 0.275), func(_player: Player) -> void: _set_open(not is_open))
	var seen := VisibleOnScreenNotifier3D.new()
	seen.aabb = AABB(Vector3(-0.4, 0, -0.3), Vector3(0.8, 0.9, 0.6))
	add_child(seen)
	seen.screen_entered.connect(func() -> void: set_process(true))
	seen.screen_exited.connect(func() -> void: set_process(false))
	set_process(false)
	_set_open(false, true)
	for i: int in KINDS.size():
		_show(i)
	Blocks.light_from_probes(self)


static func _build_shelves(mesh: DinerCounterMesh) -> void:
	mesh.cylinder(0.011, 0.6, Vector3(0, 0.46, 0), "chrome", Vector3.ZERO, 14)
	for y: float in SHELVES:
		mesh.lathe([Vector2(0.012, 0), Vector2(0.21, 0), Vector2(0.21, 0.004), Vector2(0.012, 0.004)], Vector3(0, y, 0), "#bfe0de r0.08 a0.35", Vector3.ZERO, 36)
		mesh.lathe([Vector2(0.21, -0.002), Vector2(0.215, -0.002), Vector2(0.215, 0.007), Vector2(0.21, 0.007)], Vector3(0, y, 0), "chrome", Vector3.ZERO, 36)


static func _pan(mesh: DinerCounterMesh, at: Vector3) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.09, 0), Vector2(0.092, 0.002), Vector2(0.117, 0.028), Vector2(0.124, 0.029), Vector2(0.123, 0.031), Vector2(0.115, 0.031), Vector2(0.09, 0.003), Vector2(0, 0.003)], at, "#c3c8cb r0.35 m0.8", Vector3.ZERO, 32)


static func _build_hers(mesh: DinerCounterMesh) -> void:
	_pan(mesh, Vector3.ZERO)
	DinerFountainFood.pie(mesh, "cherry_pie", Vector3(0, 0.003, 0), 0.0, TAU)
	for i: int in 2: # Two forks, side by side
		DinerFountainFood.fork(mesh, Vector3(0.17 + i * 0.028, 0.0, 0.0), Vector3(0, -6 + i * 4, 0))


func capture() -> Dictionary:
	return {"slices": slices.duplicate(), "open": is_open}


func restore(state: Variant) -> void:
	var kept: Array = (state as Dictionary).get("slices", slices)
	for i: int in mini(kept.size(), slices.size()):
		slices[i] = int(kept[i])
		_show(i)
	_set_open(bool((state as Dictionary).get("open", false)), true)


func _process(delta: float) -> void:
	if not is_open:
		_wheel.rotation.y = fposmod(_wheel.rotation.y + TURN * delta, TAU)


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	_slide.prompt = "Slide it shut" if now else "Open the pie case"
	# Open, only the doors' side can be aimed at, and the pies behind can be reached.
	(_slide.get_child(0) as CollisionShape3D).shape = _slab(0.12 if now else 0.7)
	_slide.position.x = 0.31 if now else 0.0
	for i: int in _cuts.size():
		DinerHopStand.enable(_cuts[i], "Cut a slice of " + String(Diner.item(KINDS[i]).title).to_lower() if now and int(slices[i]) > 0 else "")
	DinerHopStand.enable(_hers, "Cut a slice of Ivy's pie" if now else "")
	_tag.enabled = now
	_tag.collision_layer = Interactable.LAYER if now else 0
	var to := 0.165 if now else -0.175
	if instant:
		_doors[0].position.x = to
		return
	sound("diner_counter_slide", Vector3(0, 0.4, 0.25), -9.0, 1.0 if now else 0.93)
	create_tween().tween_property(_doors[0], "position:x", to, 0.5).set_trans(Tween.TRANS_SINE)


static func _slab(wide: float) -> BoxShape3D:
	var shape := BoxShape3D.new()
	shape.size = Vector3(wide, 0.68, 0.03)
	return shape


func _cut(player: Player, i: int) -> void:
	if int(slices[i]) <= 0:
		return
	slices[i] = int(slices[i]) - 1
	sound("diner_counter_cut", Vector3(0, SHELVES[i], 0.1), -9.0)
	_show(i)
	_set_open(true, true)
	Hands.of(player).take(DinerDish.new({"item": KINDS[i], "quality": 1.0}))
	var diner := Diner.of(self)
	if diner != null:
		diner.tell(&"cooked", {"item": KINDS[i], "quality": 1.0})
	if int(slices[i]) == 0:
		Captions.say(self, "That was the last slice.")
		await get_tree().create_timer(25.0, false).timeout
		if is_inside_tree():
			Diner.when_unseen(self, Vector3(0, 0.45, 0.1), func() -> void:
				slices[i] = 8
				_show(i)
				_set_open(is_open, true))


func _show(i: int) -> void:
	_pies[i].mesh = DinerCounterMesh.once("%s of %d" % [KINDS[i], slices[i]], func(mesh: DinerCounterMesh) -> void:
		_pan(mesh, Vector3.ZERO)
		if int(slices[i]) > 0:
			DinerFountainFood.pie(mesh, KINDS[i], Vector3(0, 0.003, 0), 0.0, DinerFountainFood.SLICE * int(slices[i])))
