extends HauntedProp
## Mrs. Tansy's funeral cake under its dome. Take as many slices as you like:
## it is whole again when nobody has looked for a moment. It has waited a long
## time for its candle.

const SLICES := 8

var _dome: Node3D
var _is_open := false
var _slices: Array[Node3D] = []
var _handle: Interactable
var _candle: Node3D
var _flame: HauntedFlame


func _ready() -> void:
	for i: int in SLICES:
		var slice := pivot(Vector3(0, 0.116, 0))
		slice.rotation.y = TAU * i / SLICES
		_draw_slice(slice)
		_slices.append(slice)
	_candle = pivot(Vector3(0, 0.2, 0))
	HotelFood.turned(_candle, [0.0, 0.0, 0.004, 0.0, 0.004, 0.06, 0.0, 0.06], Vector3.ZERO, "#c8a0a8 r0.5", 8)
	_flame = HauntedFlame.add_to(_candle, Vector3(0, 0.064, 0), 0.8)
	_candle.hide()
	_flame.lit = false
	_dome = pivot(Vector3(0, 0.117, 0))
	lathe([Vector2(0.14, 0), Vector2(0.14, 0.1), Vector2(0.125, 0.15), Vector2(0.08, 0.185), Vector2(0.0, 0.2)], Vector3.ZERO, "#c8d8d8 r0.04 a0.16", _dome)
	lathe([Vector2(0, 0.2), Vector2(0.008, 0.2), Vector2(0.018, 0.22), Vector2(0.012, 0.236), Vector2(0, 0.24)], Vector3.ZERO, "#c8d8d8 r0.04 a0.5", _dome)
	_handle = handle("Lift the dome", Vector3(0.32, 0.34, 0.32), Vector3(0, 0.2, 0), _use)
	HauntedHouse.behind_back(self, 2.0, Vector3(0, 0.2, 0), _mend)


static func _draw_slice(root: Node3D) -> void:
	var outline := PackedVector2Array([Vector2.ZERO])
	for k: int in 5:
		outline.append(Vector2.from_angle(TAU / SLICES * k / 4.0) * 0.105)
	for layer: Array in [[0.0, 0.034, "#2a1712 r0.95"], [0.034, 0.008, "#c8b48a r0.6"], [0.042, 0.03, "#2a1712 r0.95"], [0.072, 0.01, "#14101a r0.4"]]:
		var mesh := HotelFood.mesh(root, HauntedShapes.prism(outline, layer[1], Blocks.material(layer[2])), Vector3(0, float(layer[0]) + float(layer[1]) / 2.0, 0))
		mesh.rotation.x = -PI / 2.0
	var middle := Vector2.from_angle(TAU / SLICES / 2.0) * 0.085
	HotelFood.ball(root, Vector3(0.016, 0.014, 0.016), Vector3(middle.x, 0.087, -middle.y), "#d8ccb0 r0.5", 8)


func _use(player: Player) -> void:
	if Hands.has(self, "birthday_candle"):
		Hands.of(player).discard()
		_light()
		return
	if not _is_open:
		_lift(true)
		return
	for slice: Node3D in _slices:
		if slice.visible:
			slice.hide()
			sound("penthouse_kitchen_cut", Vector3(0, 0.15, 0), -14.0)
			var made := HauntedSupper.morsel("funeral_cake", "Slice of cake", ["Ginger, black treacle, and something like Sunday.", "Very good, for 1911.", "All gone. Look away politely."])
			_draw_slice(made)
			Hands.of(player).take(made)
			return
	_lift(false)


func _lift(now: bool) -> void:
	_is_open = now
	sound("hotel_cloche", Vector3(0, 0.2, 0), -14.0, 1.3)
	var move := create_tween().set_parallel()
	move.tween_property(_dome, ^"position", Vector3(0.0, 0.3, -0.12) if now else Vector3(0, 0.117, 0), 0.4).set_trans(Tween.TRANS_SINE)
	move.tween_property(_dome, ^"rotation:x", -0.7 if now else 0.0, 0.4)
	_handle.prompt = "Take a slice" if now else "Lift the dome"


func _mend() -> void:
	var was_cut := false
	for slice: Node3D in _slices:
		was_cut = was_cut or not slice.visible
		slice.show()
	if was_cut and _is_open:
		_lift(false)


## The candle put away in 1897. It lights itself, and somebody blows it out.
func _light() -> void:
	_lift(true)
	_candle.show()
	var house := HauntedHouse.of(self)
	var scene := create_tween()
	scene.tween_interval(1.2)
	scene.tween_callback(func() -> void:
		_flame.lit = true
		sound("hotel_match", Vector3(0, 0.25, 0), -14.0, 1.3))
	scene.tween_interval(3.0)
	scene.tween_callback(func() -> void:
		if house != null:
			house.gutter(global_position, 6.0, 1.6)
		sound("haunted_table_blow", Vector3(0, 0.3, 0.2), -10.0))
	scene.tween_interval(0.35)
	scene.tween_callback(func() -> void:
		_flame.lit = false
		Captions.say(self, "Eight breaths, all at once. Then a very quiet giggle.")
		sound("haunted_table_giggle", Vector3(0, 0.3, 0.8), -14.0)
		HauntedSupper.tell(self, &"birthday"))
