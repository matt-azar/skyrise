class_name HotelKeyRack
extends Prop
## The wall behind the front desk: a hook and a pigeonhole for every room, and
## the clerk's tea, still warm.

const GROUP := &"hotel_key_rack"
const UPPER: Array[String] = ["2501", "2502", "2503", "2504", "2505", "2506", "2508", "2513"]
const LOWER: Array[String] = ["2401", "2402", "2403", "2404", "2405", "2406", "2407", "house"]
const CELL := Vector2(0.42, 0.62)
const BASE := 1.06
const FRONT := 0.27

var _hanging: Dictionary[String, Node3D] = {}
var _hooks: Dictionary[String, Interactable] = {}
## Keys the player took. Weak, because they can be lost off the floor.
var _out: Dictionary[String, WeakRef] = {}
var _mail: Dictionary[String, Interactable] = {}
var _mail_models: Dictionary[String, Node3D] = {}
var _note: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	var random := RandomNumberGenerator.new()
	random.seed = 22
	for row: int in 2:
		var numbers := LOWER if row == 0 else UPPER
		for i: int in numbers.size():
			_make_cell(numbers[i], Vector3((i - 3.5) * CELL.x, BASE + row * CELL.y, 0), random)
			await FloorManager.breathe(self)
	_make_tea()
	await FloorManager.breathe(self)
	var hotel := Hotel.of(self)
	if hotel != null:
		hotel.restored.connect(_refresh)
		hotel.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what in [&"checked_in", &"key_found"]:
				_refresh())
	HotelPaper.every(self, 0.3, _look_after)
	_refresh()


## Takes a key off its hook for someone else to hand over, or returns null.
func release(number: String) -> Held:
	if not _hanging.has(number):
		return null
	_hanging[number].queue_free()
	_hanging.erase(number)
	var key := make(number)
	_out[number] = weakref(key)
	_describe(number)
	return key


## Remembers that a key found elsewhere is with the player, not on its hook.
func note_taken(key: Held) -> void:
	_out[String(key.id).get_slice(":", 1)] = weakref(key)


func has_key(number: String) -> bool:
	return _hanging.has(number)


func hook(number: String) -> Interactable:
	return _hooks[number]


func mail(number: String) -> Interactable:
	return _mail[number]


## A key as this rack hands it out. The one to 2513 has been outdoors.
static func make(number: String) -> Held:
	var key := Hotel.make_key(number)
	if number == "2513":
		for i: int in 7:
			var drop := Blocks.add_mesh(key, "Drop%d" % i, Shapes.sphere(Vector3(0.006, 0.003, 0.005) * (1.0 + 0.2 * (i % 3)), Blocks.material("#dfeef2 r0.02 a0.55"), 8),
					Vector3(-0.02 + 0.0061 * i, 0.0148, 0.058 - 0.021 * (i * 2 % 3)))
			drop.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var needle := Blocks.add_mesh(key, "PineNeedle", Blocks.box_mesh(Vector3(0.0018, 0.0016, 0.058), "#3c5a28 r0.6"), Vector3(0.012, 0.0165, 0.044))
		needle.rotation.y = 0.7
		var twin := Blocks.add_mesh(key, "PineNeedle2", Blocks.box_mesh(Vector3(0.0018, 0.0016, 0.05), "#46682e r0.6"), Vector3(0.015, 0.0165, 0.042))
		twin.rotation.y = 0.95
	return key


func _make_cell(number: String, at: Vector3, random: RandomNumberGenerator) -> void:
	var plate := part(TextMesh.new(), at + Vector3(0, 0.235, FRONT + 0.004))
	var mesh := plate.mesh as TextMesh
	mesh.text = "DESK" if number == "house" else number
	mesh.font = Lettering.font("deco")
	mesh.font_size = 40
	mesh.pixel_size = 0.0011
	mesh.depth = 0.004
	mesh.material = Blocks.material("hotel_gold")
	var letters := pivot(at + Vector3(0, 0.302, 0.02))
	for i: int in random.randi_range(1, 3):
		var size := Vector3(random.randf_range(0.13, 0.17), random.randf_range(0.1, 0.14), 0.003)
		var envelope := box(size, Vector3(random.randf_range(-0.07, 0.07), size.y / 2.0, 0.17 - i * 0.03),
				["#e9e0c8 r0.8", "#d8c9a4 r0.8", "#c9d3d4 r0.8"][random.randi() % 3], letters)
		envelope.rotation = Vector3(-0.16, 0, random.randf_range(-0.09, 0.09))
	HotelPaper.merge(letters, 14.0)
	_mail_models[number] = letters
	_mail[number] = handle("Read the mail for " + ("the desk" if number == "house" else number), Vector3(0.36, 0.25, 0.06), at + Vector3(0, 0.44, FRONT + 0.02),
			func(player: Player) -> void:
				HotelPaper.show(player, self, "hotel_hall/mail_" + number, Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.15), at + Vector3(0, 0.42, 0.2))))
	if number != "house":
		_hooks[number] = handle("", Vector3(0.3, 0.2, 0.08), at + Vector3(0, 0.1, FRONT + 0.03), _use_hook.bind(number))


func _use_hook(player: Player, number: String) -> void:
	if _hanging.has(number):
		var key := release(number)
		sound("hotel_key", _hooks[number].position, -8.0, randf_range(0.95, 1.08))
		Hands.of(player).take(key)
		if number == "2513":
			Captions.say(self, "Cold, and a little damp.")
		_look_after()
	elif Hands.has(self, "room_key:" + number):
		Hands.of(player).discard()
		_out.erase(number)
		sound("hotel_key", _hooks[number].position, -10.0, 0.9)
		_hang(number)
	elif number == "2508" and not _is_found():
		HotelPaper.show(player, self, "hotel_hall/mail_2508", Transform3D(Basis(Vector3.RIGHT, PI / 2.0), _hooks[number].position))


func _hang(number: String) -> void:
	if _hanging.has(number):
		return
	var key := make(number)
	key.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), _hooks[number].position + Vector3(0, -0.02, -0.024))
	key.rotation.z = (float(number.hash() % 100) / 100.0 - 0.5) * 0.14
	add_child(key)
	HotelPaper.merge(key, 14.0)
	_hanging[number] = key
	_describe(number)


func _refresh() -> void:
	for number: String in _hooks:
		var gone := _out.has(number) and _out[number].get_ref() != null
		if not gone and (number != "2508" or _is_found()):
			_hang(number)
	if _note == null:
		_note = pivot(_hooks["2508"].position + Vector3(0, -0.01, -0.03))
		var card := box(Vector3(0.11, 0.08, 0.002), Vector3.ZERO, "#f1e9a8 r0.8", _note)
		card.rotation.z = 0.06
		words("SEE LOST\nAND FOUND", 0.019, Vector3(0, 0, 0.002), Color("26304a"), "hand", card)
	_note.visible = not _is_found()
	var hotel := Hotel.of(self)
	var checked_in := hotel != null and hotel.memory.has("checked_in")
	_mail_models["2401"].visible = checked_in
	HotelPaper.allow(_mail["2401"], checked_in)
	_describe("2508")


func _is_found() -> bool:
	var hotel := Hotel.of(self)
	return hotel != null and bool(hotel.memory.get("found_2508", false))


## Keeps the prompts right for what the player carries, and hangs lost keys back
## up once nobody is looking.
func _look_after() -> void:
	if not HotelPaper.is_near(self, 5.0):
		return
	for number: String in _hooks:
		if _out.has(number) and _out[number].get_ref() == null and (Hotel.of(self) == null or not Hotel.of(self).is_watched(_hooks[number].global_position)):
			_out.erase(number)
			_hang(number)
		_describe(number)


func _describe(number: String) -> void:
	var on_hook := _hanging.has(number)
	_hooks[number].prompt = ("Take the key to " if on_hook else "Hang up the key to ") + number
	var card := number == "2508" and not on_hook and not _is_found()
	if card:
		_hooks[number].prompt = "Read the card on 2508's hook"
	HotelPaper.allow(_hooks[number], on_hook or card or Hands.has(self, "room_key:" + number))


func _make_tea() -> void:
	var at := Vector3(1.3, 0.963, 0.36)
	lathe([Vector2(0.0, 0), Vector2(0.03, 0.0), Vector2(0.065, 0.012), Vector2(0.068, 0.014), Vector2(0.03, 0.006), Vector2(0, 0.006)], at, "hotel_china")
	lathe([Vector2(0.0, 0.006), Vector2(0.02, 0.006), Vector2(0.034, 0.03), Vector2(0.038, 0.058), Vector2(0.035, 0.058), Vector2(0.031, 0.045), Vector2(0, 0.045)], at, "hotel_china")
	cylinder(0.032, 0.001, at + Vector3(0, 0.0465, 0), "#5a2c10 r0.1")
	tube([at + Vector3(0.036, 0.048, 0), at + Vector3(0.055, 0.044, 0), at + Vector3(0.053, 0.026, 0), at + Vector3(0.032, 0.02, 0)], 0.003, "hotel_china")
	handle("Feel the cup", Vector3(0.14, 0.09, 0.14), at + Vector3(0, 0.04, 0), func(_player: Player) -> void:
		Captions.say(self, "Tea. Still warm."))
