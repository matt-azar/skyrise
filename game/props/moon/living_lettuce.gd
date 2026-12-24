extends Prop
## Dr. Achterberg's lettuce, in two trays under a lamp. What has been watered is bigger the next time
## somebody comes in from outside or back to the floor. The racks are in the data.

const FOOD := preload("res://game/props/moon/living_food.gd")
const ACROSS := 4
const LEVELS: Array[float] = [0.52, 1.12]
const TALL: Array[float] = [0.2, 0.45, 0.75, 1.0]
const TASTES: Array[String] = ["Crisp. The first loud thing you've eaten here.", "Lettuce. It has never seen the sun, or a rabbit.", "It tastes of water that has been around a few times."]

## How far along each of the eight is, 0 to 3.
var grown: Array[int] = [3, 2, 3, 1, 2, 3, 0, 2]
var watered := false
var lamp_on := true

var _heads: Array[MeshInstance3D] = []
var _uses: Array[Interactable] = []
var _tubes: Array[MeshInstance3D] = []
var _drops: MoonLivingDrops
var _bottle: Node3D
var _water: Interactable
var _picked := 0


func _ready() -> void:
	remember()
	for i: int in ACROSS * LEVELS.size():
		var at := _spot(i)
		cylinder(0.05, 0.03, at + Vector3(0, -0.008, 0), "#e9ebe5 r0.5")
		var head := MeshInstance3D.new()
		head.mesh = MoonLivingKit.lettuce()
		head.material_override = MoonLivingKit.thin(["#7fae3c", "#93b84a", "#6a9c3c", "#8a4a48"][(i * 3) % 4], 0.65)
		head.position = at
		head.rotation.y = i * 1.9
		head.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
		add_child(head)
		_heads.append(head)
		_uses.append(handle("Pick a lettuce", Vector3(0.24, 0.2, 0.3), at + Vector3(0, 0.08, 0.02), func(player: Player) -> void: _pick(i, player)))
	MoonLivingKit.Squash.parts(self, _heads)
	for level: float in LEVELS:
		_tubes.append(box(Vector3(1.36, 0.02, 0.05), Vector3(0, level + 0.445, 0.0), "#ffe4f0 g2.2"))
		_tubes.append(box(Vector3(1.36, 0.02, 0.05), Vector3(0, level + 0.445, 0.14), "#ffe4f0 g2.2"))
	handle("Switch the lamps", Vector3(0.09, 0.09, 0.05), Vector3(0.64, 1.63, 0.2), func(_player: Player) -> void:
		lamp_on = not lamp_on
		sound("click", Vector3(0.64, 1.63, 0.2), -8.0)
		_show())
	rounded(Vector3(0.05, 0.05, 0.02), 0.006, Vector3(0.64, 1.63, 0.19), "#e9ebe5 r0.4")
	cylinder(0.007, 0.03, Vector3(0.64, 1.635, 0.205), "#d2571e r0.4").rotation.x = 1.2
	_bottle = pivot(Vector3(-0.62, 0.92, 0.2))
	lathe([Vector2(0, 0), Vector2(0.036, 0), Vector2(0.04, 0.01), Vector2(0.04, 0.11), Vector2(0.014, 0.145), Vector2(0.012, 0.17), Vector2(0, 0.17)], Vector3.ZERO, "#dfe6e4 r0.2", _bottle)
	tube([Vector3(0, 0.165, 0), Vector3(0, 0.21, 0), Vector3(0.03, 0.235, 0), Vector3(0.075, 0.23, 0)], 0.005, "#d2571e r0.4", _bottle)
	_drops = MoonLivingDrops.new(Color(0.82, 0.88, 0.88, 0.75), Vector3(0, 0.23, 0.02), -0.36)
	_drops.spread = 0.02
	_drops.rate = 40.0
	add_child(_drops)
	_water = handle("Water the lettuce", Vector3(0.12, 0.26, 0.12), _bottle.position + Vector3(0, 0.12, 0), func(_player: Player) -> void: _on_water())
	_show()
	FloorManager.when_complete(_listen)


func _listen() -> void:
	var base := MoonBase.of(self)
	if base != null:
		base.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"airlock" and not bool(about.get("out", true)):
				grow())


func capture() -> Variant:
	return {"grown": grown, "watered": watered, "lamp": lamp_on}


## Coming back to the floor counts as a night.
func restore(state: Variant) -> void:
	grown.assign((state.get("grown", grown) as Array).map(func(size: Variant) -> int: return clampi(int(size), 0, 3)))
	watered = bool(state.get("watered", false))
	lamp_on = bool(state.get("lamp", true))
	grow()


## What had water and light is one size bigger.
func grow() -> void:
	if watered and lamp_on:
		for i: int in grown.size():
			grown[i] = mini(grown[i] + 1, 3)
		watered = false
	_show()


func _spot(i: int) -> Vector3:
	return Vector3((i % ACROSS - 1.5) * 0.34, LEVELS[i / ACROSS] + 0.02, 0.07 if i % 2 == 0 else 0.0)


func _pick(i: int, player: Player) -> void:
	if grown[i] < 2:
		Captions.say(self, "Too small yet. It wants water, and to be left alone.")
		return
	grown[i] = 0
	sound("moon_living_snip", _spot(i), -6.0)
	var lines: Array[String] = [TASTES[_picked % TASTES.size()]]
	_picked += 1
	Hands.of(player).take(FOOD.new("lettuce", FOOD.Kind.LEAF, "Lettuce", "#86b043", lines))
	MoonBase.enter(self, "lettuce")
	_show()


func _on_water() -> void:
	if _drops.pouring:
		return
	var home := _bottle.position
	MoonLivingKit.allow(_water, false)
	var trip := create_tween()
	trip.tween_property(_bottle, "position", Vector3(-0.6, 1.36, 0.26), 0.5).set_trans(Tween.TRANS_SINE)
	trip.parallel().tween_property(_bottle, "rotation:z", -0.9, 0.5)
	await trip.finished
	sound("moon_living_hiss", home, -12.0, 1.2)
	for i: int in 2:
		_drops.position = Vector3(-0.5, 1.5, 0.12) if i == 0 else Vector3(-0.5, 0.9, 0.12)
		_drops.floor_y = LEVELS[1 - i] + 0.03 - _drops.position.y
		if i == 1:
			_bottle.position.y = 0.76
		_drops.pour(true)
		var along := create_tween().set_parallel()
		along.tween_property(_drops, "position:x", 0.56, 1.5)
		along.tween_property(_bottle, "position:x", 0.46, 1.5)
		await along.finished
		_drops.pour(false)
		await get_tree().create_timer(0.5).timeout
		_bottle.position.x = -0.6
	watered = true
	var back := create_tween()
	back.tween_property(_bottle, "position", home, 0.5).set_trans(Tween.TRANS_SINE)
	back.parallel().tween_property(_bottle, "rotation:z", 0.0, 0.5)
	MoonLivingKit.allow(_water, true)
	Captions.say(self, "The water sits on the leaves in beads. Now leave them be." if lamp_on else "Watered. They'd like the lamp on, too.")


func _show() -> void:
	for i: int in _heads.size():
		_heads[i].scale = Vector3.ONE * TALL[grown[i]] * 1.18
		_uses[i].prompt = "Pick a lettuce" if grown[i] >= 2 else "Look at the seedling"
	for tube_light: MeshInstance3D in _tubes:
		tube_light.visible = lamp_on
