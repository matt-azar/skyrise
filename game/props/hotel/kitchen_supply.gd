class_name HotelSupply
extends Prop
## A stack, crate or shelf of something to take one of, and put one back.

@export var item := "plate"
@export var prompt := "Take a plate"
@export var wide := 0.26
@export var high := 0.2
@export var deep := 0.26
## What it says when something else is in hand and cannot be put here.
@export var full := ""

var _handle: Interactable


func _ready() -> void:
	_handle = handle(prompt, Vector3(wide, high, deep), Vector3(0, high / 2.0, 0), _use)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and hands.item.id == StringName(item):
		hands.discard()
		sound(_noise(), Vector3.UP * high, -14.0, 0.95)
		Captions.say(self, "Back where it was.")
		return
	hands.take(make(item))
	sound(_noise(), Vector3.UP * high, -12.0, randf_range(0.95, 1.1))


func _noise() -> String:
	return "hotel_china" if item in ["plate", "bowl", "cup", "drink:milk"] else "page" if item in ["linen", "towels", "sheet", "bread"] else "click"


static func make(id: String) -> Held:
	match id:
		"plate", "bowl":
			return HotelFood.held_dish({"id": id})
		"cup":
			return HotelFood.held_drink("cup")
		"drink:milk":
			return HotelFood.held_drink("milk")
		"egg":
			var egg := HotelFood.held("egg", "Egg", Vector3(0.05, 0.05, 0.05), Vector3(0.12, -0.17, -0.38))
			HotelFood.turned(egg, [0.0, 0.0, 0.014, 0.003, 0.0215, 0.014, 0.022, 0.024, 0.017, 0.042, 0.009, 0.053, 0.0, 0.056], Vector3.ZERO, "#e8cfae r0.6", 20)
			egg.rotation.z = 0.3
			return egg
		"bread":
			var bread := HotelFood.held("bread", "Slice of bread", Vector3(0.11, 0.02, 0.11), Vector3(0.1, -0.2, -0.4))
			HotelFood.toast(bread, 0.0)
			bread.verb = "Eat"
			bread.on_use = func(player: Player) -> void:
				Sounds.play(player.camera, "bite", Vector3(0, -0.1, -0.3), -10.0)
				Hands.of(player).discard()
				Captions.say(player, "Good bread. Baked today.")
			return bread
		"sheet":
			var sheet := HotelFood.held("sheet", "Bed sheet", Vector3(0.36, 0.2, 0.3), Vector3(0.0, -0.34, -0.5))
			crumple(sheet)
			return sheet
		"towels":
			var towels := HotelFood.held("towels", "Clean towels", Vector3(0.36, 0.15, 0.26), Vector3(0, -0.34, -0.5))
			for i: int in 3:
				HotelFood.soft(towels, Vector3(0.36, 0.048, 0.26), 0.02, Vector3(0, 0.025 + 0.049 * i, 0), "#ece5d6 r0.95")
				HotelFood.box(towels, Vector3(0.362, 0.006, 0.02), Vector3(0, 0.025 + 0.049 * i, 0.121), "#8a2430 r0.9")
			return towels
	var linen := HotelFood.held("linen", "Folded sheet", Vector3(0.38, 0.09, 0.3), Vector3(0, -0.32, -0.5))
	for i: int in 3:
		HotelFood.soft(linen, Vector3(0.38 - 0.006 * i, 0.028, 0.3), 0.012, Vector3(0, 0.015 + 0.028 * i, 0), "#ece5d6 r0.95")
	HotelFood.box(linen, Vector3(0.05, 0.002, 0.04), Vector3(0.13, 0.087, 0.1), "#d8b060 r0.8")
	return linen


## Dropped washing: soft folds in a heap.
static func crumple(root: Node3D) -> void:
	for i: int in 7:
		var at := Vector3(cos(i * 2.4) * 0.09, 0.055 + 0.02 * (i % 3), sin(i * 2.4) * 0.075)
		var fold := HotelFood.ball(root, Vector3(0.2, 0.09, 0.13), at, "#ece5d6 r0.95", 12)
		fold.rotation = Vector3(0.4 * sin(i * 1.7), i * 1.1, 0.35 * cos(i))
