class_name HotelAmenity
extends Prop
## Something small the hotel leaves for its guests, to take and put back: a
## "towel", "soap", "glass", "robe" or "slippers".

@export var what := "towel"

var taken := false

var _model: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var size := _size()
	_model = part(_mesh(), Vector3.ZERO)
	var middle := Vector3(0, size.y / 2.0, 0) if what != "robe" else Vector3(0, -0.55, 0)
	_handle = handle("", size.max(Vector3.ONE * 0.09), middle, _on_used)
	_show()


func capture() -> Variant:
	return taken


func restore(saved: Variant) -> void:
	taken = bool(saved)
	_show()


func _on_used(player: Player) -> void:
	if not taken:
		taken = true
		Hands.of(player).take(_make())
		sound("hotel_sheets" if what != "glass" and what != "soap" else "ice_drop", Vector3.ZERO, -16.0, 1.4)
	elif Hands.has(self, "hotel_" + what):
		taken = false
		Hands.of(player).discard()
		sound("click", Vector3.ZERO, -18.0, 0.7)
	else:
		Captions.say(self, "You left it somewhere else.")
	_show()


func _show() -> void:
	_model.visible = not taken
	_handle.prompt = ("Put back " if taken else "Take ") + ("the " if what != "towel" else ("the " if taken else "a ")) + what


func _size() -> Vector3:
	match what:
		"soap":
			return Vector3(0.09, 0.03, 0.06)
		"glass":
			return Vector3(0.07, 0.11, 0.07)
		"robe":
			return Vector3(0.12, 1.1, 0.44)
		"slippers":
			return Vector3(0.24, 0.09, 0.28)
	return Vector3(0.34, 0.09, 0.22)


func _mesh() -> ArrayMesh:
	return HotelParts.shared("amenity " + what, func() -> Array:
		match what:
			"soap":
				return [HotelParts.box(0.085, 0.022, 0.055, 0, 0.006, 0, "#cfc3dc r0.35", 0.01), HotelParts.box(0.11, 0.006, 0.075, 0, 0, 0, "hotel_china", 0.003)]
			"glass":
				return [HotelParts.lathe([Vector2(0, 0.004), Vector2(0.026, 0.004), Vector2(0.031, 0.1), Vector2(0.033, 0.1), Vector2(0.028, 0), Vector2(0, 0)], 0, 0, 0, "#d8ecf0 r0.05 a0.3"),
						HotelParts.cylinder(0.054, 0.07, 0, 0.005, 0, "#cfe6ea r0.05 a0.35")]
			"robe":
				return _robe()
			"slippers":
				var parts: Array = []
				for x: float in [-0.06, 0.06]:
					parts.append(HotelParts.box(0.09, 0.014, 0.26, x, 0, 0, "#6d4a2c r0.8", 0.006))
					parts.append(HotelParts.box(0.094, 0.055, 0.12, x, 0.012, 0.07, "hotel_velvet_red", 0.026))
				return parts
		return [HotelParts.box(0.34, 0.045, 0.22, 0, 0, 0, HotelParts.LINEN, 0.02), HotelParts.box(0.33, 0.04, 0.21, 0, 0.045, 0, HotelParts.LINEN, 0.019),
				HotelParts.box(0.344, 0.012, 0.224, 0, 0.012, 0, "#1f4a40 r0.9", 0.004)])


## Hangs edge-on from the rail, its shoulders along z.
static func _robe() -> Array:
	var parts: Array = [HotelParts.box(0.1, 0.96, 0.38, 0, -1.13, 0, HotelParts.LINEN, 0.045)]
	for side: float in [-1.0, 1.0]:
		parts.append(HotelParts.turned(HotelParts.box(0.09, 0.6, 0.11, 0, -0.76, side * 0.21, HotelParts.LINEN, 0.04), Vector3(side * 7.0, 0, 0)))
		parts.append(HotelParts.turned(HotelParts.box(0.1, 0.05, 0.12, 0, -0.75, side * 0.24, "#1f4a40 r0.9", 0.02), Vector3(side * 7.0, 0, 0)))
	parts.append(HotelParts.box(0.108, 0.05, 0.385, 0, -0.66, 0, "#1f4a40 r0.9", 0.02))
	return parts


func _make() -> Held:
	var titles := {"soap": "Bar of soap", "glass": "Water glass", "robe": "Hotel robe", "slippers": "Slippers", "towel": "Towel"}
	var verbs := {"soap": "Smell", "glass": "Drink", "robe": "Feel the pockets", "slippers": "Look inside", "towel": "Dry your hands"}
	var held := Held.new(StringName("hotel_" + what), titles[what], _size())
	held.verb = verbs[what]
	var model := MeshInstance3D.new()
	model.mesh = _mesh()
	held.add_child(model)
	if what == "robe":
		model.position.y = 1.13
		model.rotation.y = PI / 2.0
		held.size = Vector3(0.44, 0.12, 0.3)
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.3, 0.2, 0)).scaled(Vector3.ONE * 0.8), Vector3(0.4, -1.1, -0.75))
	if what == "glass":
		held.data["water"] = 1.0
	held.on_use = func(player: Player) -> void:
		_use(held, player)
	return held


static func _use(held: Held, player: Player) -> void:
	match String(held.id):
		"hotel_soap":
			Captions.say(player, "Violets, and something like rain.")
		"hotel_towel":
			Captions.say(player, "Thick, dry and still warm.")
		"hotel_robe":
			Captions.say(player, "One pocket holds a coat check stub. The number has worn off.")
		"hotel_slippers":
			Captions.say(player, "Your size. They are always your size.")
		"hotel_glass":
			if float(held.data.get("water", 0.0)) > 0.0:
				held.data["water"] = 0.0
				Sounds.play(player, "slurp", Vector3(0, 1.5, 0), -12.0, 0.9)
				Captions.say(player, "Cold and clear.")
			else:
				Captions.say(player, "It is empty. A tap would fill it.")
