class_name HospitalFrontVase
extends Prop
## A cobalt glass vase. A bouquet put in it stays.

var _inside: Dictionary = {}
var _stems: Node3D
var _spot: Interactable


func _ready() -> void:
	remember()
	lathe([Vector2(0.0001, 0.004), Vector2(0.036, 0.0), Vector2(0.044, 0.006), Vector2(0.056, 0.04), Vector2(0.054, 0.08), Vector2(0.034, 0.125), Vector2(0.032, 0.15), Vector2(0.044, 0.172),
			Vector2(0.041, 0.172), Vector2(0.029, 0.15), Vector2(0.031, 0.124), Vector2(0.05, 0.08), Vector2(0.05, 0.04), Vector2(0.0001, 0.01)], Vector3.ZERO, "#1b3fb0 r0.08 a0.75")
	_stems = pivot(Vector3(0, 0.02, 0))
	_spot = handle("Vase", Vector3(0.18, 0.4, 0.18), Vector3(0, 0.2, 0), _use)
	_show()


func capture() -> Variant:
	return _inside


func restore(state: Variant) -> void:
	_inside = {}
	if state is Dictionary and not (state.get("stems", []) as Array).is_empty():
		_inside = {"stems": (state.stems as Array).filter(func(kind: String) -> bool: return HospitalFrontBouquet.KINDS.has(kind)), "ribbon": int(state.get("ribbon", -1)), "card": state.get("card", {})}
	_show()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if held != null and held.id == HospitalFrontBouquet.ID:
		var before := _inside
		_inside = held.data.duplicate(true)
		hands.discard()
		if not before.is_empty():
			hands.take(HospitalFrontBouquet.make(before))
		Captions.say(self, "There. Somebody will wonder who.")
	elif not _inside.is_empty():
		hands.take(HospitalFrontBouquet.make(_inside))
		_inside = {}
	else:
		Captions.say(self, "Clean water, and room for a dozen.")
		return
	sound("greenhouse_leaves", Vector3(0, 0.2, 0), -10.0, 1.1)
	_show()


func _show() -> void:
	for old: Node in _stems.get_children():
		_stems.remove_child(old)
		old.queue_free()
	if not _inside.is_empty():
		HospitalFrontBouquet.arrange(_inside.stems, _stems, 0.42)
	_spot.prompt = "Vase" if _inside.is_empty() else "Take the flowers"
