class_name WhiteRoomDinner
extends WhiteRoomProp
## Dinner for one, laid when the room is a little older. Covers lift, everything
## can be eaten, and whoever reaches for the salt knocks over the wine.
##
## The origin is the middle of the tabletop. The sitter is on the -Z side, and
## their right hand is toward -X.

signal broken

const TOP := 0.74 # The tabletop's height over the floor.
const RADIUS := 0.62
const BITES := 4
const SILVER := "#d6d8d6 r0.2 m0.6"
const CHINA := "#f4f5f0 r0.2"
const CLOTH := "#eef0ec r0.85"
const GLASS := "#dcebe8 r0.03 a0.3"
const WINE := "#6a0f22 r0.08"
const FALL := 9.8

const PLACES: Array[Vector3] = [Vector3(0, 0.004, -0.35), Vector3(0.27, 0.004, -0.1), Vector3(0, 0.004, -0.06)]
const WIDE: Array[float] = [0.135, 0.095, 0.085]
const ASIDE: Array[Vector3] = [Vector3(0.12, 0.004, 0.42), Vector3(0.38, 0.004, 0.22), Vector3(0.17, 0.004, 0.17)]
const GLASS_AT := Vector3(-0.4, 0.004, -0.04)
const SALT_AT := Vector3(-0.35, 0.004, 0.17)
const LANDS := Vector3(-0.86, 0.006 - TOP, 0.02)

## What each dish says, one line for each bite. An empty one says nothing.
const DISHES: Dictionary[String, Array] = {
	"roast": ["Eat the roast", "Beef, to look at. It tastes of being warm.", "", "The middle is the same as the outside.", "You finish it. It seems to matter to someone."],
	"peas": ["Eat the vegetables", "The peas are all one piece.", "The carrots are very good carrots.", "", ""],
	"loose_peas": ["Eat the vegetables", "The peas come apart now. Somebody has been reading.", "The carrots are very good carrots.", "", ""],
	"tart": ["Eat the tart", "Pear. Or the word for it.", "", "", "Sweet all the way down."],
	"broth": ["Eat the soup", "Clear soup. Easy to swallow.", "Still hot. It has always been still hot.", "", ""],
	"mash": ["Eat the potato", "No lumps. No anything.", "", "", ""],
	"custard": ["Eat the custard", "It asks nothing of your teeth.", "", "", ""],
}
const SIPS: Array[String] = ["Red. It tastes the way the word \"wine\" looks.", "", "That was the last of it."]

var dishes: Array[String] = ["roast", "peas", "tart"]
var open: Array[bool] = [false, false, false]
var bites: Array[int] = [0, 0, 0]
var bread := 3
var wine := 3
var is_broken := false
var is_falling := false
var laid := false

var _set: Node3D
var _domes: Array[Node3D] = []
var _lifts: Array[Interactable] = []
var _eats: Array[Interactable] = []
var _pieces: Array = [[], [], []]
var _liquids: Dictionary[int, MeshInstance3D] = {}
var _loaves: Array[MeshInstance3D] = []
var _bread_handle: Interactable
var _glass: Node3D
var _wine: MeshInstance3D
var _drink: Interactable
var _salt: Node3D
var _mess: Node3D
var _shards: Array[Shard] = []
var _supper: AudioStreamPlayer3D
var _heard := 0.0
var _wait := 0.0
var _kept: Variant = null


## A piece of the glass on its way to where it will lie.
class Shard:
	var node: Node3D
	var speed: Vector3
	var spin: Vector3
	var bounced := false


func _ready() -> void:
	remember()
	middle = Vector3(-0.35, -0.3, 0)
	room_needed = 2.6
	_supper = loop("loop_white_room_suite_supper", Vector3(0, 0.06, -0.35), -5.0, 16.0)
	live()
	if room == null:
		lay()


func _grow_old(age: int, _instant: bool) -> void:
	if age < WhiteRoom.DINNER:
		laid = false
		return
	dishes = ["roast", "loose_peas" if room.lives > 0 else "peas", "tart"]
	if age > WhiteRoom.DINNER:
		dishes = ["broth", "mash", "custard"]
	lay()
	if _kept is Dictionary and int(_kept.age) == age and int(_kept.lives) == room.lives:
		_put_back(_kept)
	_kept = null


func _process(delta: float) -> void:
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.25
		_listen()
	if _shards.is_empty():
		return
	for i: int in range(_shards.size() - 1, -1, -1):
		var one := _shards[i]
		one.speed.y -= FALL * delta
		one.node.position += one.speed * delta
		one.node.rotation += one.spin * delta
		if one.node.position.y <= 0.004 - TOP:
			one.node.position.y = 0.004 - TOP
			if one.bounced:
				_settle(one)
				_shards.remove_at(i)
			else:
				one.bounced = true
				one.speed = Vector3(one.speed.x * 0.55, absf(one.speed.y) * 0.28, one.speed.z * 0.55)


# --- Somebody at the table


## Knives and forks, for as long as nobody is there to see them.
func _listen() -> void:
	if room == null or not laid:
		_supper.stop()
		return
	var near := room.age == WhiteRoom.DINNER and not is_broken and room.player_place() in ["bathroom", "wardrobe", "gallery"]
	if near and not _supper.playing:
		_supper.play()
		_heard = 0.0
	elif near:
		_heard += 0.25
	elif _supper.playing:
		_supper.stop()
		if _heard > 5.0 and room.player_place() == "suite":
			# Whoever it was has had a little of everything they could reach.
			for i: int in 2:
				bites[i] = maxi(bites[i], 1)
			bread = mini(bread, 2)
			wine = mini(wine, 2)
			_show()


# --- Laying the table


func lay() -> void:
	if _set != null:
		_set.queue_free()
	_shards.clear()
	_domes.clear()
	_lifts.clear()
	_eats.clear()
	_loaves.clear()
	_liquids.clear()
	_pieces = [[], [], []]
	_mess = null
	laid = true
	is_broken = false
	is_falling = false
	open = [false, false, false]
	bites = [0, 0, 0]
	bread = 3
	wine = 3
	_set = pivot(Vector3.ZERO)
	_lay_cloth()
	for i: int in 3:
		_lay_dish(i)
	_lay_bread()
	_lay_glass()
	_lay_salt()
	var napkin := part(WhiteRoomMeshes.gather([[Blocks.rounded_mesh(Vector3(0.09, 0.008, 0.17), 0.003, "#f7f8f4 r0.9"), Vector3(0, 0.004, 0)], [Blocks.rounded_mesh(Vector3(0.088, 0.007, 0.085), 0.003, "#f7f8f4 r0.9"), Vector3(0.001, 0.011, 0.04)]]), Vector3(0.245, 0.004, -0.4), _set)
	handle("Use the napkin", Vector3(0.09, 0.03, 0.17), Vector3(0, 0.012, 0), func(_player: Player) -> void:
		sound("museum_cloth", Vector3(0.24, 0, -0.4), -18.0, 1.3)
		Captions.say(self, "Pressed so flat that it only has one side."), napkin)
	_show()


func _lay_cloth() -> void:
	var parts: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(RADIUS, 0.004), Vector2(RADIUS + 0.008, 0)]), Blocks.material(CLOTH), 56), Vector3.ZERO]]
	part(WhiteRoomMeshes.gather(parts), Vector3.ZERO, _set)
	part(WhiteRoomMeshes.sheet(120, 5, CLOTH, func(around: float, down: float) -> Vector3:
		var angle := -around * TAU
		var out := RADIUS + 0.007 + down * (0.014 + 0.022 * sin(angle * 14.0) + 0.01 * sin(angle * 5.0))
		return Vector3(sin(angle) * out, -down * 0.2, cos(angle) * out)), Vector3.ZERO, _set)
	# A fork and a spoon on the left, a knife on the right.
	var cutlery: Array = []
	for one: Array in [[0.165, "fork"], [-0.16, "knife"], [-0.185, "spoon"]]:
		var x: float = one[0]
		cutlery.append([Blocks.rounded_mesh(Vector3(0.011, 0.004, 0.1), 0.0019, SILVER), Vector3(x, 0.007, -0.41)])
		match String(one[1]):
			"fork":
				cutlery.append([Blocks.rounded_mesh(Vector3(0.02, 0.003, 0.028), 0.0014, SILVER), Vector3(x, 0.008, -0.346)])
				for tine: int in 4:
					cutlery.append([Blocks.box_mesh(Vector3(0.0025, 0.002, 0.04), SILVER), Vector3(x - 0.0078 + tine * 0.0052, 0.009, -0.315)])
			"knife":
				cutlery.append([Blocks.rounded_mesh(Vector3(0.016, 0.002, 0.1), 0.0009, SILVER), Vector3(x + 0.002, 0.007, -0.312)])
			"spoon":
				cutlery.append([Blocks.box_mesh(Vector3(0.005, 0.003, 0.05), SILVER), Vector3(x, 0.007, -0.345)])
				cutlery.append([Shapes.sphere(Vector3(0.027, 0.008, 0.042), Blocks.material(SILVER), 14), Vector3(x, 0.008, -0.305)])
	part(WhiteRoomMeshes.gather(cutlery), Vector3.ZERO, _set)


func _plate(wide: float) -> Mesh:
	return WhiteRoomMeshes.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(wide * 0.6, 0), Vector2(wide * 0.97, 0.013), Vector2(wide, 0.014), Vector2(wide * 0.98, 0.016), Vector2(wide * 0.66, 0.006), Vector2(0, 0.005)]), Blocks.material(CHINA), 40), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(wide * 0.95, 0.0165), Vector2(wide * 0.975, 0.0172), Vector2(wide * 0.955, 0.0166)]), Blocks.material("#c4a866 r0.38 m0.35"), 40), Vector3(0, -0.0008, 0)]])


func _lay_dish(i: int) -> void:
	var wide := WIDE[i]
	var plate := part(_plate(wide), PLACES[i], _set)
	var food := pivot(Vector3(0, 0.006, 0), plate)
	_make_food(i, food)
	var eat := handle(String(DISHES[dishes[i]][0]), Vector3(wide * 1.6, 0.07, wide * 1.6), Vector3(0, 0.035, 0), func(player: Player) -> void: _eat(i, player), plate)
	_eats.append(eat)
	var dome := pivot(PLACES[i] + Vector3(0, 0.012, 0), _set)
	var w := wide * 0.9
	part(WhiteRoomMeshes.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(w, 0), Vector2(w * 1.03, 0.003), Vector2(w * 0.98, 0.012), Vector2(w * 0.95, 0.03), Vector2(w * 0.84, w * 0.5), Vector2(w * 0.62, w * 0.74), Vector2(w * 0.34, w * 0.87), Vector2(0, w * 0.91)]), Blocks.material(SILVER), 40), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.006, 0), Vector2(0.004, 0.01), Vector2(0.011, 0.018), Vector2(0.012, 0.026), Vector2(0.006, 0.033), Vector2(0, 0.034)]), Blocks.material("#c4a866 r0.38 m0.35"), 16), Vector3(0, w * 0.9, 0)]]), Vector3.ZERO, dome)
	_domes.append(dome)
	_lifts.append(handle("Lift the cover", Vector3(w * 1.9, w + 0.03, w * 1.9), Vector3(0, w * 0.5, 0), func(_player: Player) -> void: lift(i, not open[i]), dome))


func _lay_bread() -> void:
	var plate := part(_plate(0.075), Vector3(0.4, 0.004, -0.29), _set)
	for i: int in 3:
		var slice := part(WhiteRoomMeshes.gather([
			[Blocks.rounded_mesh(Vector3(0.062, 0.05, 0.013), 0.006, "#b98246 r0.8"), Vector3.ZERO],
			[Blocks.rounded_mesh(Vector3(0.054, 0.042, 0.0142), 0.006, "#efe0bd r0.95"), Vector3.ZERO]]), Vector3(-0.006 + i * 0.003, 0.018 + i * 0.009, -0.014 + i * 0.012), plate)
		slice.rotation = Vector3(-1.2, 0.2 - i * 0.14, 0)
		_loaves.append(slice)
	_bread_handle = handle("Eat the bread", Vector3(0.14, 0.07, 0.14), Vector3(0, 0.035, 0), func(player: Player) -> void:
		bread -= 1
		Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -15.0, 0.85)
		if bread == 2:
			Captions.say(self, "Bread. It is crust in the picture and crust in the middle.")
		_show(), plate)


func _lay_glass() -> void:
	_glass = pivot(GLASS_AT, _set)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.034, 0), Vector2(0.034, 0.002), Vector2(0.006, 0.006), Vector2(0.004, 0.02), Vector2(0.004, 0.085), Vector2(0.018, 0.096), Vector2(0.035, 0.122), Vector2(0.038, 0.148), Vector2(0.032, 0.19), Vector2(0.0305, 0.19), Vector2(0.036, 0.148), Vector2(0.033, 0.123), Vector2(0.016, 0.099), Vector2(0, 0.096)]), Blocks.material(GLASS), 28), Vector3.ZERO, _glass)
	_wine = part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.016, 0.002), Vector2(0.0325, 0.026), Vector2(0.0354, 0.048), Vector2(0, 0.048)]), Blocks.material(WINE), 24), Vector3(0, 0.098, 0), _glass)
	_drink = handle("Drink the wine", Vector3(0.08, 0.19, 0.08), Vector3(0, 0.1, 0), _sip, _glass)
	var carafe := pivot(Vector3(-0.13, 0.004, 0.27), _set)
	part(WhiteRoomMeshes.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0.004), Vector2(0.05, 0), Vector2(0.058, 0.03), Vector2(0.05, 0.075), Vector2(0.022, 0.125), Vector2(0.017, 0.17), Vector2(0.024, 0.2)]), Blocks.material(GLASS), 28), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0.006), Vector2(0.047, 0.006), Vector2(0.055, 0.03), Vector2(0.047, 0.074), Vector2(0.036, 0.095), Vector2(0, 0.095)]), Blocks.material(WINE), 28), Vector3.ZERO]]), Vector3.ZERO, carafe)
	handle("Pour more wine", Vector3(0.11, 0.21, 0.11), Vector3(0, 0.1, 0), func(_player: Player) -> void: _pour(carafe), carafe)


func _lay_salt() -> void:
	_salt = pivot(SALT_AT, _set)
	part(WhiteRoomMeshes.gather([
		[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.021, 0), Vector2(0.023, 0.005), Vector2(0.013, 0.014), Vector2(0.017, 0.03), Vector2(0.018, 0.05), Vector2(0.0135, 0.062)]), Blocks.material(CHINA), 20), Vector3.ZERO],
		[Shapes.lathe(PackedVector2Array([Vector2(0.0142, 0.06), Vector2(0.0142, 0.068), Vector2(0.009, 0.077), Vector2(0, 0.08)]), Blocks.material(SILVER), 20), Vector3.ZERO]]), Vector3.ZERO, _salt)
	handle("Reach for the salt", Vector3(0.07, 0.1, 0.07), Vector3(0, 0.045, 0), func(player: Player) -> void: reach_for_salt(player), _salt)


# --- Food


func _make_food(i: int, food: Node3D) -> void:
	match dishes[i]:
		"roast":
			part(Blocks.cylinder_mesh(Vector3(0.15, 0.002, 0.13), "#5a2f18 r0.2"), Vector3(0.0, 0.001, 0), food)
			for slice: int in 4:
				_morsel(i, WhiteRoomMeshes.gather([
					[Blocks.rounded_mesh(Vector3(0.085, 0.012, 0.055), 0.0055, "#5e3220 r0.55"), Vector3.ZERO],
					[Blocks.rounded_mesh(Vector3(0.075, 0.0128, 0.046), 0.005, "#a9605a r0.5"), Vector3.ZERO]]), Transform3D(Basis.from_euler(Vector3(0.24, 0.08 * slice, 0)), Vector3(-0.02, 0.011 + slice * 0.004, 0.033 - slice * 0.02)), food)
			for lump: int in 4:
				_morsel(i, Shapes.sphere(Vector3(0.04, 0.03, 0.032), Blocks.material("#d9b060 r0.6"), 14), Transform3D(Basis(Vector3.UP, lump * 1.1), Vector3(0.048 + 0.01 * (lump % 2), 0.013, -0.045 + lump * 0.029)), food)
		"peas", "loose_peas":
			var stuck := dishes[i] == "peas"
			for stick: int in 4:
				_morsel(i, Shapes.tube(PackedVector3Array([Vector3(-0.03, 0, 0), Vector3(0.03, 0.001, 0)]), 0.0065, Blocks.material("#dd7a2c r0.5"), 10), Transform3D(Basis(Vector3.UP, 0.2 * stick - 0.3), Vector3(0.015, 0.007 + 0.006 * (stick % 2), 0.022 + 0.009 * stick)), food)
			var heap: Array = []
			for pea: int in 34:
				var out := 0.0072 * sqrt(pea)
				var at := Vector3(sin(pea * 2.4) * out - 0.008, 0.006 + maxf(0.0, 0.022 - out * 0.62), cos(pea * 2.4) * out * 0.75 - 0.027)
				var ball_mesh := Shapes.sphere(Vector3.ONE * 0.0105, Blocks.material("#6f9a3c r0.45"), 8)
				if stuck:
					heap.append([ball_mesh, at])
				elif pea % 3 == 0:
					_morsel(i, WhiteRoomMeshes.gather([[ball_mesh, Vector3.ZERO], [ball_mesh, Vector3(0.0095, -0.001, 0.004)], [ball_mesh, Vector3(0.002, -0.002, 0.0098)]]), Transform3D(Basis.IDENTITY, at), food)
			if stuck:
				heap.append([Shapes.sphere(Vector3(0.075, 0.03, 0.056), Blocks.material("#64903a r0.5"), 16), Vector3(-0.008, 0.008, -0.027)])
				(_pieces[i] as Array).push_front(part(WhiteRoomMeshes.gather(heap), Vector3.ZERO, food))
		"tart":
			for slice: int in 4:
				var angle := slice * PI / 2.0
				_morsel(i, WhiteRoomMeshes.gather([
					[Shapes.prism(PackedVector2Array([Vector2(0.001, 0.001), Vector2(0.044, 0.001), Vector2(0.04, 0.018), Vector2(0.031, 0.031), Vector2(0.018, 0.04), Vector2(0.001, 0.044)]), 0.014, Blocks.material("#c98f4a r0.7")), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.007, 0))],
					[Shapes.sphere(Vector3(0.034, 0.012, 0.018), Blocks.material("#eed79a r0.3"), 12), Transform3D(Basis(Vector3.UP, PI / 4.0), Vector3(0.02, 0.015, -0.02))]]), Transform3D(Basis(Vector3.UP, angle), Vector3.ZERO), food)
		_: # In a bowl, for somebody without much of an appetite.
			var wide := WIDE[i] * 0.72
			part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(wide * 0.5, 0), Vector2(wide * 0.92, 0.026), Vector2(wide, 0.044), Vector2(wide * 0.965, 0.044), Vector2(wide * 0.88, 0.028), Vector2(wide * 0.48, 0.004), Vector2(0, 0.004)]), Blocks.material(CHINA), 32), Vector3.ZERO, food)
			var tint: String = {"broth": "#c69a4a r0.08", "mash": "#efe4c0 r0.8", "custard": "#ecc95e r0.25"}[dishes[i]]
			_liquids[i] = part(Shapes.sphere(Vector3(wide * 1.84, 0.006 if dishes[i] == "broth" else 0.026, wide * 1.84), Blocks.material(tint), 28), Vector3(0, 0.03, 0), food)


func _morsel(i: int, mesh: Mesh, at: Transform3D, food: Node3D) -> void:
	var node := part(mesh, Vector3.ZERO, food)
	node.transform = at
	(_pieces[i] as Array).append(node)


func lift(i: int, now: bool, instant := false) -> void:
	open[i] = now
	var home := PLACES[i] + Vector3(0, 0.012, 0)
	var to := ASIDE[i] if now else home
	if instant:
		_domes[i].position = to
	else:
		sound("hotel_silver", PLACES[i], -11.0, [0.9, 1.05, 1.15][i] * (1.0 if now else 0.92))
		var over := _domes[i].position.lerp(to, 0.4) + Vector3(0, 0.2, 0)
		var going := _domes[i].create_tween().set_trans(Tween.TRANS_SINE)
		going.tween_property(_domes[i], ^"position", over, 0.32)
		going.tween_property(_domes[i], ^"position", to, 0.4)
	_show()


func _eat(i: int, player: Player) -> void:
	if bites[i] >= BITES:
		return
	bites[i] += 1
	var line: String = DISHES[dishes[i]][bites[i]]
	Sounds.play(player.camera, "slurp" if _liquids.has(i) else "bite", Vector3(0, -0.1, -0.3), -17.0, 0.92)
	sound("hotel_clink", PLACES[i], -22.0, randf_range(1.05, 1.2))
	if not line.is_empty():
		Captions.say(self, line)
	if i == 0 and bites[i] == BITES:
		fact("white_room_dinner")
	_show()


func _sip(player: Player) -> void:
	if wine <= 0 or is_falling:
		return
	wine -= 1
	Sounds.play(player.camera, "slurp", Vector3(0, -0.1, -0.3), -20.0, 1.1)
	if not SIPS[2 - wine].is_empty():
		Captions.say(self, SIPS[2 - wine])
	_show()


func _pour(carafe: Node3D) -> void:
	if is_broken or is_falling:
		Captions.say(self, "There is nothing to pour it into.")
		return
	if wine >= 3:
		Captions.say(self, "The glass is as full as it was in the picture.")
		return
	var home := Vector3(-0.13, 0.004, 0.27)
	if not carafe.position.is_equal_approx(home):
		return
	sound("hotel_pour", GLASS_AT, -12.0)
	var going := carafe.create_tween().set_trans(Tween.TRANS_SINE)
	going.tween_property(carafe, ^"position", GLASS_AT + Vector3(0.17, 0.26, 0.05), 0.45)
	going.parallel().tween_property(carafe, ^"rotation:z", 1.5, 0.45).set_delay(0.15)
	going.tween_callback(func() -> void:
		wine = 3
		_show())
	going.tween_interval(0.7)
	going.tween_property(carafe, ^"rotation:z", 0.0, 0.35)
	going.parallel().tween_property(carafe, ^"position", home, 0.5)


## Makes what is on the table agree with what has been eaten.
func _show() -> void:
	for i: int in 3:
		var left := 1.0 - float(bites[i]) / BITES
		var pieces: Array = _pieces[i]
		for number: int in pieces.size():
			(pieces[number] as Node3D).visible = number >= roundi((1.0 - left) * pieces.size())
		if _liquids.has(i):
			_liquids[i].visible = left > 0.0
			_liquids[i].position.y = 0.01 + 0.02 * left
			_liquids[i].scale = Vector3(0.62 + 0.38 * left, 1, 0.62 + 0.38 * left)
		_lifts[i].prompt = "Put the cover back" if open[i] else "Lift the cover"
		_allow(_eats[i], open[i] and left > 0.0)
	for i: int in 3:
		_loaves[i].visible = i < bread
	_allow(_bread_handle, bread > 0)
	_wine.visible = wine > 0
	_wine.scale = Vector3.ONE * (0.55 + 0.15 * wine)
	_allow(_drink, wine > 0 and not is_broken and not is_falling)


func _allow(what: Interactable, now: bool) -> void:
	what.enabled = now
	what.collision_layer = Interactable.LAYER if now and here else 0


# --- The glass


func reach_for_salt(_player: Player) -> void:
	if is_falling:
		return
	if is_broken:
		sound("hotel_clink", SALT_AT, -22.0, 1.5)
		Captions.say(self, "You salt the dinner. It was already salted.")
		return
	is_falling = true
	_show()
	var mine := _set
	var glass := _glass
	var salt := _salt.create_tween().set_trans(Tween.TRANS_SINE)
	salt.tween_property(_salt, ^"position", SALT_AT + Vector3(0.03, 0, -0.05), 0.3)
	# It rocks on its foot, once too far, and rolls to the edge.
	sound("white_room_suite_tip", GLASS_AT, -4.0)
	var going := glass.create_tween().set_trans(Tween.TRANS_SINE)
	for rock: Array in [[0.2, 0.1], [-0.12, 0.17], [0.1, 0.13], [-0.05, 0.1], [0.24, 0.14]]:
		going.tween_property(glass, ^"rotation:z", rock[0], rock[1])
	going.parallel().tween_property(glass, ^"position:x", GLASS_AT.x - 0.05, 0.14)
	going.tween_property(glass, ^"rotation:z", PI / 2.0 + 0.06, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	going.parallel().tween_property(glass, ^"position:y", 0.036, 0.2)
	going.tween_callback(func() -> void:
		_wine.hide()
		_stain(Vector3(-0.56, 0.0052, -0.02), 0.075, 0.5))
	going.tween_property(glass, ^"position", Vector3(-0.6, 0.036, 0.0), 0.24).set_trans(Tween.TRANS_LINEAR)
	# Over the edge.
	var from := Vector3(-0.6, 0.036, 0.0)
	var seconds := sqrt(2.0 * (from.y - LANDS.y) / FALL)
	going.tween_method(func(time: float) -> void:
		var share := time / seconds
		glass.position = Vector3(lerpf(from.x, LANDS.x, share), from.y - 0.5 * FALL * time * time, lerpf(from.z, LANDS.z, share))
		glass.rotation = Vector3(share * 0.7, 0, PI / 2.0 + 0.06 + share * 2.2), 0.0, seconds, seconds).set_trans(Tween.TRANS_LINEAR)
	await going.finished
	if mine != _set or not is_inside_tree():
		return
	_break(false)
	broken.emit()
	fact("white_room_glass")
	# Nothing, for a moment. Then somebody breathes out, over by the bed.
	await get_tree().create_timer(2.8, false).timeout
	if not is_inside_tree():
		return
	if room != null:
		var bed := room.get_parent().find_child("Bed", true, false) as Node3D
		if bed != null and room.age <= WhiteRoom.DINNER:
			Sounds.play(bed, "white_room_suite_breath", Vector3(0, 0.8, -0.6), 0.0)
		room.grow(WhiteRoom.ABED)
		if mine == _set: # Older rooms don't change, so the table waits by itself.
			_mend(mine)


## Lays the table again once the player has gone a little way off, if the room
## has not done it already.
func _mend(mine: Node3D) -> void:
	room.when_unseen(self, middle, func() -> void:
		if mine == _set and is_broken and here:
			lay(), 4.5)


func _break(instant: bool) -> void:
	is_broken = true
	is_falling = false
	_glass.hide()
	_salt.position = SALT_AT + Vector3(0.03, 0, -0.05)
	_mess = pivot(Vector3.ZERO, _set)
	_scatter(instant)
	_puddle(instant)
	if instant:
		_stain(Vector3(-0.56, 0.0052, -0.02), 0.075, 0.0)
	else:
		sound("white_room_suite_break", LANDS, 2.0)
	handle("Look at the glass", Vector3(0.6, 0.1, 0.6), LANDS + Vector3(0, 0.05, 0), func(_player: Player) -> void:
		Captions.say(self, "It broke along the lines somebody had drawn for it."), _mess)
	_show()


func _scatter(instant: bool) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 21
	var paint := Blocks.material("#e4f2ef r0.02 a0.5")
	var bits: Array[Node3D] = []
	for i: int in 26: # Pieces of the bowl, which was round.
		var size := dice.randf_range(0.008, 0.021) if i > 6 else dice.randf_range(0.022, 0.034)
		var angle := dice.randf_range(0.0, TAU)
		var points: Array[Vector2] = []
		for corner: int in 3 + i % 2:
			points.append(Vector2.from_angle(angle + corner * TAU / (3 + i % 2) + dice.randf_range(-0.5, 0.5)) * size * dice.randf_range(0.6, 1.0))
		bits.append(part(_curved(points, 0.036, paint), LANDS, _mess))
	bits.append(part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.034, 0), Vector2(0.034, 0.002), Vector2(0.006, 0.006), Vector2(0.004, 0.02), Vector2(0.004, 0.066), Vector2(0, 0.07)]), paint, 24), LANDS, _mess))
	for i: int in bits.size():
		var one := Shard.new()
		one.node = bits[i]
		var way := dice.randf_range(0.0, TAU)
		var fast := dice.randf_range(0.15, 1.15) if i < 26 else 0.35
		one.speed = Vector3(cos(way) * fast - 0.3, dice.randf_range(0.5, 1.9), sin(way) * fast)
		if i == 26:
			one.speed = Vector3(-0.2, 0.5, 0.3)
		one.spin = Vector3(dice.randf_range(-14, 14), dice.randf_range(-14, 14), dice.randf_range(-14, 14))
		if instant:
			one.node.position += Vector3(one.speed.x, 0, one.speed.z) * 0.32
			_settle(one)
		else:
			_shards.append(one)


## Lets a piece lie flat, except the foot, which rests on its rim.
func _settle(one: Shard) -> void:
	one.node.position.y = 0.004 - TOP
	one.node.rotation = Vector3(0, one.node.rotation.y, 0)
	if one.node == _mess.get_child(26):
		one.node.position.y = 0.033 - TOP
		one.node.rotation.x = PI / 2.0 - 0.42


## A chip out of something round, both sides of it.
func _curved(points: Array[Vector2], radius: float, paint: Material) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	var ground: Array[Vector3] = []
	for point: Vector2 in points:
		ground.append(Vector3(point.x, point.x * point.x / (2.0 * radius), point.y))
	for side: int in 2:
		var lift_by := Vector3(0, 0.0014 * side, 0)
		var heart := Vector3(0, -0.001, 0) + lift_by
		for i: int in ground.size():
			var a := ground[i] + lift_by
			var b := ground[(i + 1) % ground.size()] + lift_by
			for corner: Vector3 in ([heart, a, b] if side == 0 else [heart, b, a]):
				tool.add_vertex(corner)
	for i: int in ground.size(): # The broken edge, which catches the light.
		var a := ground[i]
		var b := ground[(i + 1) % ground.size()]
		var up := Vector3(0, 0.0014, 0)
		for corner: Vector3 in [a, a + up, b, b, a + up, b + up]:
			tool.add_vertex(corner)
	tool.generate_normals()
	return tool.commit()


func _puddle(instant: bool) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = 5
	var paint := Blocks.material("#6a0f22 r0.05 a0.86")
	var drops: Array = []
	for i: int in 13: # Thrown on past where it landed.
		var out := 0.12 + 0.36 * dice.randf()
		var way := PI + dice.randf_range(-1.3, 1.3)
		drops.append([_blot(0.004 + 0.014 * dice.randf() * (0.6 - out), dice.randi(), paint), Vector3(cos(way) * out, 0, sin(way) * out)])
	var spots := part(WhiteRoomMeshes.gather(drops), LANDS + Vector3(0, -0.003, 0), _mess)
	spots.visibility_range_end = 0.0
	var pool := part(_blot(0.1, 3, paint), LANDS + Vector3(-0.04, -0.0035, 0), _mess)
	pool.visibility_range_end = 0.0
	if not instant:
		pool.scale = Vector3(0.25, 1, 0.25)
		pool.create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC).tween_property(pool, ^"scale", Vector3.ONE, 2.6)


func _stain(at: Vector3, wide: float, seconds: float) -> void:
	var stain := part(_blot(wide, 11, Blocks.material("#8a2338 r0.9")), at, _set)
	stain.visibility_range_end = 0.0
	stain.scale = Vector3(0.7, 1, 1)
	if seconds > 0.0:
		stain.scale = Vector3(0.15, 1, 0.15)
		stain.create_tween().tween_property(stain, ^"scale", Vector3(0.7, 1, 1), seconds * 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## A flat spill with a wandering edge.
func _blot(radius: float, number: int, paint: Material) -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(paint)
	tool.set_normal(Vector3.UP)
	var rim: Array[Vector3] = []
	for i: int in 40:
		var angle := TAU * i / 40.0
		var out := radius * (0.82 + 0.1 * sin(angle * 2.0 + number) + 0.07 * sin(angle * 5.0 + number * 2.0) + 0.04 * sin(angle * 9.0 + number * 3.0))
		rim.append(Vector3(cos(angle) * out, 0, sin(angle) * out))
	for i: int in 40:
		for corner: Vector3 in [Vector3.ZERO, rim[i], rim[(i + 1) % 40]]:
			tool.add_vertex(corner)
	return tool.commit()


# --- Remembering


func capture() -> Variant:
	if room == null or not laid:
		return {"age": -1, "lives": 0}
	return {"age": room.age, "lives": room.lives, "open": open.duplicate(), "bites": bites.duplicate(), "bread": bread, "wine": wine, "broken": is_broken or is_falling}


## The room may be restored before this or after it.
func restore(state: Variant) -> void:
	_kept = state
	if room != null and room.is_restored and laid and int(_kept.age) == room.age and int(_kept.lives) == room.lives:
		_put_back(_kept)


func _put_back(state: Dictionary) -> void:
	for i: int in 3:
		bites[i] = int(state.bites[i])
		lift(i, bool(state.open[i]), true)
	bread = int(state.bread)
	wine = int(state.wine)
	_show()
	if bool(state.broken) and not is_broken:
		_wine.hide()
		_break(true)
		if room != null:
			room.grow(WhiteRoom.ABED)
			_mend(_set)
