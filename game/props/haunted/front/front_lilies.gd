class_name HauntedFrontLilies
extends HauntedProp
## Seven lilies along the front path, one for each spirit. They are shut and
## grey until theirs is at rest, and then open white.

const PLACES: Array[Vector3] = [Vector3(-1.42, 0, -0.85), Vector3(1.42, 0, -0.6), Vector3(-1.48, 0, -0.25), Vector3(1.5, 0, 0.0), Vector3(-1.4, 0, 0.3), Vector3(1.42, 0, 0.55), Vector3(-1.46, 0, 0.8)]

var _petals: Dictionary[String, Array] = {}
var _throats: Dictionary[String, MeshInstance3D] = {}
var _white: StandardMaterial3D
var _grey: StandardMaterial3D


func _ready() -> void:
	_grey = Blocks.paint("#6c675a r0.9")
	_white = Blocks.paint("#f0ead8 r0.6 g0.35")
	var i := 0
	for who: String in HauntedHouse.data().spirits:
		_plant(who, PLACES[i], i)
		i += 1
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.restored.connect(func() -> void:
		for who: String in _petals:
			_open(who, 1.0 if house.is_rested(who) else 0.0))
	house.news.connect(func(what: StringName, about: Dictionary) -> void:
		if what == &"rested" and _petals.has(about.spirit):
			var who: String = about.spirit
			create_tween().tween_method(func(now: float) -> void: _open(who, now), 0.0, 1.0, 3.0))


## How far a spirit's lily is open, from 0 to 1.
func _open(who: String, amount: float) -> void:
	for i: int in _petals[who].size():
		var petal := _petals[who][i] as MeshInstance3D
		petal.rotation.x = lerpf(0.08, 1.02 if i % 2 == 0 else 0.86, amount)
		petal.material_override = _white if amount > 0.3 else _grey
	_throats[who].visible = amount > 0.3


func _plant(who: String, at: Vector3, i: int) -> void:
	var root := pivot(at)
	root.rotation.y = i * 1.7
	var tall := 0.62 + 0.13 * sin(i * 2.3)
	tube([Vector3.ZERO, Vector3(0.012, tall * 0.5, 0.01), Vector3(0.03, tall * 0.92, 0.0), Vector3(0.055, tall, 0.0)], 0.0065, "#3c4a34 r0.9", root)
	for leaf: int in 7:
		var blade := part(HauntedShapes.prism(PackedVector2Array([Vector2(-0.011, 0), Vector2(0.011, 0), Vector2(0.016, 0.1), Vector2(0, 0.27), Vector2(-0.016, 0.1)]), 0.002, Blocks.material("#34432f r0.9")), Vector3(0, 0.02 + leaf * tall * 0.095, 0), root)
		blade.rotation = Vector3(0.75, leaf * 2.4, 0)
		blade.rotation_order = EULER_ORDER_YXZ
	var head := pivot(Vector3(0.055, tall, 0), root)
	head.rotation.z = -0.55
	var petals: Array[MeshInstance3D] = []
	for petal: int in 6:
		var turn := pivot(Vector3.ZERO, head)
		turn.rotation.y = TAU * petal / 6.0
		petals.append(part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.017, 0.045), Vector2(0.021, 0.09), Vector2(0.0, 0.155), Vector2(-0.021, 0.09), Vector2(-0.017, 0.045)]), 0.0025, _grey), Vector3.ZERO, turn))
	_petals[who] = petals
	_throats[who] = lathe([Vector2(0, 0), Vector2(0.004, 0.02), Vector2(0.003, 0.08), Vector2(0.007, 0.088), Vector2(0, 0.095)], Vector3.ZERO, "#d09030 r0.8 g0.3", head)
	_open(who, 0.0)
	handle("Look at the lily", Vector3(0.2, tall + 0.1, 0.2), Vector3(0, tall / 2.0, 0), func(_by: Player) -> void:
		var house := HauntedHouse.of(self)
		var name_ := String(HauntedHouse.spirit(who).name).get_slice(",", 0)
		Captions.say(self, name_ + ". The lily is open." if house != null and house.is_rested(who) else name_ + ". The lily is shut."), root)
