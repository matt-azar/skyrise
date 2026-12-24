class_name HauntedFrontUrns
extends HauntedProp
## A row of urns, labeled by several people who did not talk to each other.
## Each lid lifts. What is in them is in data/haunted_front.json.

@export var spacing := 0.36

const SHAPES: Array[Array] = [
	[0.09, 0.26, "haunted_brass"], [0.1, 0.22, "#26343c r0.25"], [0.085, 0.2, "#d8d0bc r0.3"],
	[0.1, 0.28, "#3a2030 r0.25"], [0.075, 0.18, "haunted_silver"], [0.095, 0.24, "#17171a r0.2"]]


func _ready() -> void:
	var urns: Array = HauntedFrontKit.data().urns
	for i: int in urns.size():
		_urn((i - (urns.size() - 1) / 2.0) * spacing, i, urns[i])


func _urn(x: float, i: int, about: Array) -> void:
	var wide := float(SHAPES[i][0])
	var tall := float(SHAPES[i][1])
	var glaze := String(SHAPES[i][2])
	lathe([Vector2(0, 0), Vector2(wide * 0.62, 0), Vector2(wide * 0.6, 0.012), Vector2(wide * 0.35, 0.03), Vector2(wide * 0.7, tall * 0.3), Vector2(wide, tall * 0.62), Vector2(wide * 0.86, tall * 0.86), Vector2(wide * 0.6, tall * 0.95), Vector2(wide * 0.68, tall), Vector2(0, tall)], Vector3(x, 0, 0), glaze)
	var lid := pivot(Vector3(x, tall, 0))
	lathe([Vector2(0, 0), Vector2(wide * 0.72, 0), Vector2(wide * 0.6, 0.02), Vector2(wide * 0.25, 0.04), Vector2(wide * 0.12, 0.05), Vector2(wide * 0.22, 0.066), Vector2(0, 0.08)], Vector3.ZERO, glaze, lid)
	var tag := pivot(Vector3(x, 0.012, wide + 0.035))
	tag.rotation.x = -0.5
	rounded(Vector3(0.14, 0.045, 0.002), 0.001, Vector3(0, 0.02, 0), "#e0d6ba r0.9", tag)
	words(about[0], 0.027, Vector3(0, 0.02, 0.0025), Color("2a2218"), "hand", tag).shaded = true
	handle("Lift the lid", Vector3(wide * 2.1, tall + 0.12, wide * 2.1), Vector3(x, tall / 2.0 + 0.04, 0), func(_by: Player) -> void:
		if lid.position.y > tall + 0.001:
			return
		sound("hotel_china", Vector3(x, tall, 0), -12.0, 0.8)
		Captions.say(self, about[1])
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(lid, ^"position", Vector3(x + 0.05, tall + 0.13, 0.03), 0.4)
		tween.parallel().tween_property(lid, ^"rotation:z", -0.6, 0.4)
		tween.tween_interval(2.6)
		tween.tween_property(lid, ^"position", Vector3(x, tall, 0), 0.4)
		tween.parallel().tween_property(lid, ^"rotation:z", 0.0, 0.4))
