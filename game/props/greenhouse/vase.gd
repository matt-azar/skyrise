extends Prop
## A green glass vase for up to five cut flowers. They keep for good.

const ROOM_FOR := 5

var flowers: Array[Dictionary] = []

var _spot: Interactable
var _stems: Node3D


func _ready() -> void:
	remember()
	lathe([Vector2(0.0001, 0.004), Vector2(0.034, 0.004), Vector2(0.036, 0.0), Vector2(0.042, 0.004), Vector2(0.052, 0.035), Vector2(0.05, 0.075), Vector2(0.034, 0.115), Vector2(0.029, 0.14), Vector2(0.038, 0.165),
			Vector2(0.036, 0.165), Vector2(0.026, 0.14), Vector2(0.031, 0.114), Vector2(0.046, 0.074), Vector2(0.048, 0.036), Vector2(0.036, 0.008), Vector2(0.0001, 0.008)], Vector3.ZERO, "#6fae92 r0.05 a0.42")
	lathe([Vector2(0.0001, 0.009), Vector2(0.035, 0.009), Vector2(0.047, 0.036), Vector2(0.045, 0.074), Vector2(0.034, 0.1), Vector2(0.0001, 0.1)], Vector3.ZERO, "#a9d2c4 r0.05 a0.3")
	_stems = pivot(Vector3(0, 0.012, 0))
	_spot = handle("", Vector3(0.18, 0.36, 0.18), Vector3(0, 0.18, 0), _use)
	_show()


func capture() -> Variant:
	return flowers


func restore(state: Variant) -> void:
	flowers.clear()
	if state is Array:
		for flower: Variant in state:
			if flower is Dictionary and GreenhouseBotany.KINDS.has(flower.get("kind", "")) and flower.get("form", "") in GreenhouseBotany.FORMS and flowers.size() < ROOM_FOR:
				flowers.append({"kind": flower.kind, "form": flower.form})
	_show()


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "greenhouse_flower"):
		if flowers.size() >= ROOM_FOR:
			Captions.say(self, "There is no room for another.")
			return
		var cut := hands.give()
		flowers.append({"kind": cut.data.kind, "form": cut.data.form})
		cut.queue_free()
	elif not flowers.is_empty():
		var last: Dictionary = flowers.pop_back()
		hands.take(GreenhouseBotany.flower(last.kind, last.form))
	else:
		Captions.say(self, "Clean water, and nothing in it.")
		return
	sound("greenhouse_leaves", Vector3(0, 0.15, 0), -12.0, 1.2)
	_show()


func _show() -> void:
	for old: Node in _stems.get_children():
		_stems.remove_child(old)
		old.queue_free()
	for i: int in flowers.size():
		var stem := part(GreenhouseBotany.cutting(flowers[i].kind, flowers[i].form), Vector3.ZERO, _stems)
		var heading := i * 2.51 + 0.4
		var lean := 0.0 if i == 0 else 0.34
		# Lean out from the neck, and turn the bloom toward the front.
		stem.basis = Basis(Vector3(cos(heading), 0, -sin(heading)), lean) * Basis(Vector3.UP, -0.5 + i * 0.35)
		stem.position = stem.basis.y * -0.02 + Vector3(-sin(heading), 0, -cos(heading)) * (0.0 if i == 0 else 0.036) + Vector3.UP * (0.035 + i * 0.007)
	_update()


func _update() -> void:
	var held := Hands.carried(self) if is_inside_tree() else null
	if held != null and String(held.id).begins_with("greenhouse_flower:"):
		_spot.prompt = "Put it in the vase" if flowers.size() < ROOM_FOR else "The vase is full"
	else:
		_spot.prompt = "Look in the vase" if flowers.is_empty() else "Take back the " + GreenhouseBotany.title(flowers[-1].kind).to_lower()


func _process(_delta: float) -> void:
	_update()
