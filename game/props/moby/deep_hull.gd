class_name MobyDeepHull
extends Prop
## The Pequod's bottom over the sea floor, from her keel up to the evening. A diver rises beside her,
## stops gently under her, and can lay a hand on her. Knocks are answered from inside. A swordfish has
## left its sword in her planks. Sculpted by tools/moby/deep_hull.py. The origin is the plan's.

const GROUP := &"moby_deep_hull"
const ROOM := AABB(Vector3(-20, 4.0, 1.3), Vector3(40, 1.58, 13.7)) # Where any of her is drawn from
const KEEL := 9.4 # Its line on the plan
const HEIGHTS: Array[float] = [4.86, 4.95, 5.15, 5.4, 5.62]
## Along her, and half her width at each of HEIGHTS, as deep_hull.py prints it.
const BOTTOM: Array[Array] = [
	[-15.74, 0.07, 0.07, 0.07, 0.07, 0.07], [-13.77, 0.16, 0.36, 0.70, 0.94, 1.10], [-11.75, 0.3, 0.92, 1.46, 1.83, 2.06], [-9.49, 0.6, 1.48, 2.15, 2.59, 2.85],
	[-7.40, 0.8, 1.80, 2.53, 3.00, 3.27], [5.74, 0.8, 1.80, 2.53, 3.00, 3.27], [7.99, 0.7, 1.64, 2.36, 2.83, 3.11], [11.22, 0.16, 0.52, 0.97, 1.30, 1.52],
	[12.30, 0.07, 0.07, 0.17, 0.28, 0.37], [12.6, 0.07, 0.07, 0.07, 0.07, 0.07],
]
const TIMBER := Vector4(-17.3, 12.4, 4.6, 0.17) # Keel and rudder: from, to, how low, and half their width
const BODY := 0.42 # Room for a diver's shoulders
const HEAD := 1.88 # From the feet to the top of the helmet
const KNOCKING := Vector3(0.6, 4.85, 7.75) # The middle of where her planks can be knocked on
const SWORD := Vector3(-4.35, 5.0, 7.45)
const SWORD_TURN := Vector3(152, 24, 0)
const AWAKE_AGAIN := 150.0 # Seconds until somebody inside answers again

var sword_out := false

var _sword: Node3D
var _pull: Interactable
var _knocks := 0
var _since := -1.0
var _quiet := 0.0
var _at := Vector3.ZERO


func _ready() -> void:
	add_to_group(GROUP)
	var skin := MobyDeep.water("hull")
	var hung := MobyDeep.water("hung")
	for one: Array in [["hull", skin], ["timbers", hung], ["weed", MobyDeep.water("hung", {&"sway": 0.16})]]:
		MobyDeep.add(self, one[0], one[1]).custom_aabb = ROOM
	_sword = MobyDeep.add(self, "sword", MobyDeep.thing(0.12), SWORD, SWORD_TURN)
	_make_solid()
	handle("Knock on the hull", Vector3(2.6, 0.5, 1.3), KNOCKING, _knock)
	_pull = handle("", Vector3(0.45, 0.9, 0.7), SWORD + Vector3(0, -0.3, -0.12), _take_sword)
	_show()
	set_process(false)
	remember()


func _make_solid() -> void:
	var body := StaticBody3D.new()
	body.name = "Bottom"
	add_child(body)
	for i: int in BOTTOM.size() - 1:
		var points := PackedVector3Array()
		for row: Array in [BOTTOM[i], BOTTOM[i + 1]]:
			for k: int in HEIGHTS.size():
				for side: float in [-1.0, 1.0]:
					points.append(Vector3(row[0], HEIGHTS[k], KEEL + side * (row[k + 1] as float)))
		var shape := CollisionShape3D.new()
		shape.shape = ConvexPolygonShape3D.new()
		(shape.shape as ConvexPolygonShape3D).points = points
		body.add_child(shape)
	Blocks.add_shape(body, "Keel", Vector3(TIMBER.y - TIMBER.x, 0.4, TIMBER.w * 2.0), Vector3((TIMBER.x + TIMBER.y) / 2.0, TIMBER.z + 0.2, KEEL))
	Blocks.add_shape(body, "Rudder", Vector3(1.6, 1.0, 0.24), Vector3(-16.5, 5.1, KEEL))


## How high a diver's feet may go at a place on the plan and stay clear of her, or INF beside her.
static func room_under(at: Vector2) -> float:
	var off := maxf(absf(at.y - KEEL) - BODY, 0.0)
	var low := INF
	if off <= TIMBER.w and at.x > TIMBER.x - BODY and at.x < TIMBER.y + BODY:
		low = TIMBER.z
	for i: int in BOTTOM.size() - 1:
		var a := BOTTOM[i]
		var b := BOTTOM[i + 1]
		if at.x < float(a[0]) or at.x > float(b[0]):
			continue
		var t := inverse_lerp(a[0], b[0], at.x)
		for k: int in HEIGHTS.size():
			if off <= lerpf(a[k + 1], b[k + 1], t):
				low = minf(low, HEIGHTS[k])
				break
	return low - HEAD


## Counts the knocks. Whoever is inside waits until they are over.
func _knock(player: Player) -> void:
	_at = to_local(player.camera.global_position)
	_at = Vector3(clampf(_at.x, KNOCKING.x - 1.3, KNOCKING.x + 1.3), 5.0, clampf(_at.z, 6.8, 8.6))
	sound("moby_deep_knock", _at, -2.0, randf_range(0.96, 1.04))
	_knocks += 1
	_since = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_quiet = maxf(_quiet - delta, 0.0)
	if _since >= 0.0:
		_since += delta
		if _since > 3.2:
			_since = -1.0
			var times := mini(_knocks, 7)
			_knocks = 0
			if _quiet <= 0.0:
				_quiet = AWAKE_AGAIN
				_answer(times)
	elif _quiet <= 0.0:
		set_process(false)


## As many knocks as there were, from the dry side.
func _answer(times: int) -> void:
	for i: int in times:
		sound("moby_deep_knock", _at + Vector3(1.6, 1.2, 1.2), -7.0, 0.82)
		await get_tree().create_timer(0.62).timeout
		if not is_inside_tree():
			return


func is_answering() -> bool:
	return _quiet > AWAKE_AGAIN - 5.0


func _take_sword(player: Player) -> void:
	var hands := Hands.of(player)
	if sword_out:
		if hands.item == null or hands.item.id != &"moby_deep_sword":
			Captions.say(self, "The hole is as wide as a thumb.", 3.0)
			return
		hands.discard()
		sword_out = false
		sound("moby_deep_plant", SWORD, -6.0, 1.3)
	else:
		sword_out = true
		hands.take(_held())
		sound("moby_deep_draw", SWORD, -2.0, 0.8)
		sound("moby_deep_hull", SWORD, -8.0)
	_show()


func _held() -> Held:
	var held := Held.new(&"moby_deep_sword", "Swordfish's sword", Vector3(0.09, 0.06, 1.0))
	held.pose = Transform3D(Basis.from_euler(Vector3(-1.2, 0.2, 0)), Vector3(0.28, -0.3, -0.1))
	held.mass = 0.8
	var node := MeshInstance3D.new()
	node.mesh = MobyDeep.mesh("sword")
	node.material_override = Blocks.material("#8d8168 r0.7") # It is carried up to dry rooms too.
	held.add_child(node)
	return held


func _show() -> void:
	_sword.visible = not sword_out
	_pull.prompt = "Put the sword back" if sword_out else "Pull the sword out"


func capture() -> Dictionary:
	return {"sword_out": sword_out}


func restore(state: Dictionary) -> void:
	sword_out = bool(state.get("sword_out", false))
	_show()
