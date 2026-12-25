class_name RomeForumBequest
extends Prop
## Caesar's money, on a table by the bier. Seventy-five drachmas make one citizen's share.

const SHARE := 75
const PILE := 5
const BOARD := Vector3(0.3, 0.838, 0.06)
const CUP := Vector3(0.05, 0.832, -0.2)

var count := 0
var shares := 0

var _station: PropStation
var _coins: MultiMeshInstance3D
var _next := 0.0
var _held := 0.0


func _ready() -> void:
	remember()
	part(RomeFinds.mesh("bowl_red"), CUP).scale = Vector3.ONE * 0.62
	var one := Blocks.cylinder_mesh(Vector3(0.021, 0.0032, 0.021), "#c2bcae r0.32 m0.8")
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = one
	many.instance_count = SHARE
	var dice := RandomNumberGenerator.new()
	dice.seed = 75
	for i: int in SHARE:
		var pile := i / PILE
		var at := Vector3(-0.17 + (pile % 5) * 0.085, 0.0016 + (i % PILE) * 0.0033, -0.1 + (pile / 5) * 0.1 - 0.0)
		many.set_instance_transform(i, Transform3D(Basis(Vector3.UP, dice.randf() * TAU), BOARD + at + Vector3(dice.randf_range(-0.0015, 0.0015), 0.004, dice.randf_range(-0.0015, 0.0015))))
	var spare := MultiMesh.new() # The rest of the money, heaped in the bowl
	spare.transform_format = MultiMesh.TRANSFORM_3D
	spare.mesh = one
	spare.instance_count = 60
	for i: int in 60:
		var out := 0.036 * sqrt(dice.randf())
		var way := dice.randf() * TAU
		spare.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(dice.randf_range(-0.5, 0.5), way, dice.randf_range(-0.5, 0.5))), CUP + Vector3(cos(way) * out, 0.03 + 0.022 * (1.0 - out / 0.036) + 0.0002 * i, sin(way) * out)))
	var heap := MultiMeshInstance3D.new()
	heap.multimesh = spare
	add_child(heap)
	_coins = MultiMeshInstance3D.new()
	_coins.multimesh = many
	_coins.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	add_child(_coins)
	_station = station("Count out one citizen's share", "Hold [Space]  Count      [Q]  Put them back      [Esc]  Stop counting", Vector3(0.5, 0.14, 0.42), BOARD + Vector3(-0.04, 0.05, -0.04), Vector3(0.28, 1.42, 0.36), BOARD + Vector3(-0.05, 0, -0.02))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event.is_action_pressed(&"fire") and _station.is_held():
			_count()
		elif event.is_action_pressed(&"extra"):
			empty())
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	_show()


func capture() -> Dictionary:
	return {"count": count, "shares": shares}


func restore(state: Dictionary) -> void:
	count = clampi(int(state.get("count", 0)), 0, SHARE)
	shares = int(state.get("shares", 0))
	_show()


func empty() -> void:
	if count == 0:
		return
	count = 0
	sound("hotel_coin", CUP, -4.0, 0.8)
	_show()


func _process(delta: float) -> void:
	if not _station.is_held() or count >= SHARE:
		_held = 0.0
		_next = 0.28
		return
	_held += delta
	_next -= delta
	if _next <= 0.0:
		_next = lerpf(0.16, 0.05, minf(_held / 3.0, 1.0))
		_count()


func _count() -> void:
	if count >= SHARE:
		empty()
		return
	count += 1
	sound("museum_coin_drop" if count % PILE == 0 else "hotel_coin", BOARD, -14.0, 1.0 + (count % PILE) * 0.05)
	_show()
	if count == SHARE:
		shares += 1
		Captions.say(self, ["That is seventy-five. One citizen is paid.", "That is seventy-five. Two citizens are paid.", "That is seventy-five. Another citizen is paid."][mini(shares, 3) - 1], 4.0)
		fact("rome_share_counted")
	elif count % 25 == 0:
		Captions.say(self, "%d." % count, 1.2)


func _show() -> void:
	_coins.multimesh.visible_instance_count = count
