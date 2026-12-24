class_name HauntedFlytrap
extends HauntedProp
## Horace, who eats anything. Three mouths on long stems turn to look at you.

const MOUTHS: Array[Vector3] = [Vector3(0.02, 1.35, 0.12), Vector3(-0.3, 0.98, 0.16), Vector3(0.32, 1.08, 0.1)]
const LIKES: Dictionary[String, String] = {
	"egg": "He swallows it whole. Something inside him taps, politely.", "milk": "He leaves the bottle. It is very clean.", "bread": "He would have liked butter.", "black_rose": "He gives you a look, and eats it anyway.",
	"tea": "He drinks it, reads the leaves, and laughs.", "funeral_cake": "He closes his eyes for this one.", "bun": "He eats it and hums.", "sherry": "He hiccups for a while.", "apple": "Crunch.",
	"soup_plate": "He licks it and gives it back.", "silver_spoon": "He was told about this. He hands it back.", "wine_glass": "He spits it out, whole. Not the silver, not the glass.", "tureen": "He looks at the soup for a long time, and shakes all three heads.",
	"spirit_lantern": "He knows better.", "white_candle": "He gives it back. Wax sticks in his teeth.", "birthday_candle": "He knows whose it is. He gives it back.", "watering_can": "He drinks the water, and gives back the can.",
}
const KEEPS: Array[String] = ["egg", "milk", "bread", "black_rose", "tea", "funeral_cake", "bun", "sherry", "apple"]

var meals := 0

var _heads: Array[Node3D] = []
var _jaws: Array[Array] = []
var _gape: Array[float] = [0.5, 0.35, 0.4]
var _handle: Interactable
var _time := 0.0
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 3:
		var at := MOUTHS[i]
		tube([Vector3(at.x * 0.2, 0.4, 0.0), Vector3(at.x * 0.7, 0.4 + at.y * 0.25, -0.12), Vector3(at.x * 1.1, at.y * 0.85, -0.08), at + Vector3(0, -0.05, -0.05)], 0.024 if i == 0 else 0.017, "#33502a r0.6")
		_add_head(at, 1.0 if i == 0 else 0.68)
	for i: int in 9: # Leaves around the foot.
		var leaf := part(HauntedShapes.sphere(Vector3(0.12, 0.012, 0.42), Blocks.material("#2e4826 r0.6"), 10), Vector3(cos(i * 0.7) * 0.2, 0.52 + 0.03 * (i % 3), sin(i * 0.7) * 0.2))
		leaf.rotation = Vector3(-0.55, PI / 2.0 - i * 0.7, 0)
	box(Vector3(0.24, 0.09, 0.012), Vector3(0, 0.3, 0.34), "haunted_boards").rotation.x = -0.08
	words("HORACE", 0.045, Vector3(0, 0.3, 0.349), Color("e8dcc0"), "hand").rotation.x = -0.08
	_handle = handle("", Vector3(1.0, 1.3, 0.7), Vector3(0, 0.95, 0.1), _use)


func capture() -> Variant:
	return meals


func restore(state: Variant) -> void:
	meals = int(state)


func _add_head(at: Vector3, size: float) -> void:
	var head := pivot(at)
	head.scale = Vector3.ONE * size
	var both: Array[Node3D] = []
	for side: float in [1.0, -1.0]:
		var jaw := pivot(Vector3.ZERO, head)
		var shell := PackedVector2Array([Vector2(0, 0.075), Vector2(0.07, 0.068), Vector2(0.125, 0.04), Vector2(0.15, 0.0), Vector2(0.14, 0.0), Vector2(0.115, 0.03), Vector2(0.065, 0.054), Vector2(0, 0.06)])
		var outside := part(HauntedShapes.lathe(shell, Blocks.material("#3e5a2c r0.5"), 22), Vector3(0, 0, 0.14), jaw)
		var inside := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.056), Vector2(0.063, 0.05), Vector2(0.112, 0.027), Vector2(0.138, -0.002)]), Blocks.material("#8a1c30 r0.3"), 22), Vector3(0, 0, 0.14), jaw)
		(inside.mesh.surface_get_material(0) as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		outside.scale.y = side
		inside.scale.y = side
		for k: int in 13: # Teeth.
			var way := -0.35 + (PI + 0.7) * k / 12.0
			HotelFood.bar(jaw, [Vector3(cos(way) * 0.145, 0, 0.14 + sin(way) * 0.145), Vector3(cos(way) * 0.155, -side * 0.045, 0.14 + sin(way) * 0.16)], 0.0035, "#d8dcb8 r0.4")
		both.append(jaw)
	_heads.append(head)
	_jaws.append(both)


func _use(player: Player) -> void:
	if _busy:
		return
	var held := Hands.of(player).item
	if held == null:
		Captions.say(self, "All three mouths open. He would like something." if meals == 0 else "He has had %d. He would like another." % meals)
		return
	var id := String(held.id)
	_busy = true
	if id in KEEPS or not LIKES.has(id):
		Hands.of(player).give()
		add_child(held)
		held.position = to_local(player.camera.global_position) + Vector3(0, -0.2, 0)
		var toss := create_tween()
		toss.tween_property(held, ^"position", MOUTHS[0] + Vector3(0, 0, 0.12), 0.45).set_trans(Tween.TRANS_SINE)
		toss.tween_callback(func() -> void:
			held.queue_free()
			meals += 1)
	var chew := create_tween()
	chew.tween_interval(0.45)
	for i: int in 4:
		chew.tween_callback(func() -> void:
			_gape[0] = 0.0
			sound("crunch", MOUTHS[0], -10.0, 0.8))
		chew.tween_interval(0.22)
		chew.tween_callback(func() -> void: _gape[0] = 0.25)
		chew.tween_interval(0.2)
	chew.tween_callback(func() -> void:
		_gape[0] = 0.5
		_busy = false
		sound("haunted_table_burp", MOUTHS[0], -8.0)
		Captions.say(self, LIKES.get(id, "Gone. He looks at your other hand.")))


func _process(delta: float) -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player() == null or house.distance(global_position) > 9.0:
		return
	_time += delta
	var held := Hands.carried(self)
	_handle.prompt = "Horace" if held == null else "Feed him the " + held.title.to_lower()
	var face := house.player().global_position + Vector3.UP * 1.45
	for i: int in 3:
		var head := _heads[i]
		var size := head.scale.x
		var wanted := head.global_transform.looking_at(face, Vector3.UP, true).basis.get_rotation_quaternion()
		head.global_basis = Basis(head.global_basis.get_rotation_quaternion().slerp(wanted, 1.0 - exp(-1.8 * delta))).scaled(Vector3.ONE * size)
		head.position = MOUTHS[i] + Vector3(sin(_time * 0.9 + i * 2.0), sin(_time * 1.3 + i), 0) * 0.02
		var gape := _gape[i] + 0.06 * sin(_time * 1.7 + i) + (0.18 if held != null and not _busy else 0.0)
		for k: int in 2:
			var jaw := _jaws[i][k] as Node3D
			jaw.rotation.x = lerpf(jaw.rotation.x, (-1.0 if k == 0 else 1.0) * gape, 1.0 - exp(-16.0 * delta))
