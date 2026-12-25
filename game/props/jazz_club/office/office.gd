class_name LullOffice
## What the things in Gus's office share.


## What the office remembers for the night.
static func memory(from: Node) -> Dictionary:
	var club := Lull.of(from)
	return club.memory.get_or_add("office", {}) as Dictionary if club != null else {}


## The player's name, if they signed one at the stage door or typed one here.
static func name_of(from: Node) -> String:
	var typed := str(memory(from).get("name", ""))
	if not typed.is_empty():
		return typed
	var club := Lull.of(from)
	return str((club.memory.get("alley", {}) as Dictionary).get("name", "")) if club != null else ""


static func allow(thing: Interactable, on: bool) -> void:
	thing.enabled = on
	thing.collision_layer = Interactable.LAYER if on else 0


## A page to read, lying in or on a prop.
static func page(prop: Prop, text: String, at: Vector3, yaw := 0.0, parent: Node3D = null) -> Document:
	var sheet := Document.new()
	sheet.name = text.get_slice("/", 1).to_pascal_case()
	sheet.text = text
	sheet.position = at
	sheet.rotation.y = yaw
	(parent if parent != null else prop).add_child(sheet)
	return sheet
