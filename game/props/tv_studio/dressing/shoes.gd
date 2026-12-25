extends Prop
## A pair of shoes to pick up and tap together.

@export_enum("heels", "slippers", "oxfords") var style := "heels"


func _ready() -> void:
	var pair := pivot(Vector3.ZERO)
	_build(pair)
	var title: String = {"heels": "Orange heels", "slippers": "Worn slippers", "oxfords": "Polished oxfords"}[style]
	handle("Pick up the " + title.to_lower(), Vector3(0.24, 0.16, 0.3), Vector3(0, 0.07, 0), func(player: Player) -> void:
		if Hands.has(self, "shoes:" + style):
			Hands.of(player).discard()
			return
		var held := Held.new(StringName("shoes:" + style), title, Vector3(0.2, 0.12, 0.26))
		_build(held)
		held.pose = Transform3D(Basis.from_euler(Vector3(0.2, PI - 0.5, 0)), Vector3(0.18, -0.3, -0.5))
		held.verb = "Tap them together"
		held.on_use = func(by: Player) -> void:
			Sounds.play(by.camera, "tv_makeup_puff" if style == "slippers" else "tv_foley_shoe", Vector3(0.1, -0.2, -0.4), -8.0, randf_range(0.9, 1.1))
			var tap := held.create_tween()
			tap.tween_property(held, "rotation:z", 0.12, 0.05)
			tap.tween_property(held, "rotation:z", 0.0, 0.12)
		Hands.of(player).take(held)
		pair.hide()
		held.tree_exited.connect(func() -> void:
			if is_inside_tree():
				pair.show()))


func _build(on: Node3D) -> void:
	if style == "slippers":
		var pair := (load("res://art/models/clothes_slippers/clothes_slippers.gltf") as PackedScene).instantiate() as Node3D
		on.add_child(pair)
		return
	for side: float in [-1.0, 1.0]:
		var place := Transform3D(Basis(Vector3.UP, side * 0.1), Vector3(side * 0.055, 0, 0))
		if style == "heels":
			TintedModel.add(on, "costume_pump_shoe", "#d06a28 r0.2", place)
		else:
			TintedModel.add(on, "costume_oxford", "#3a2418 r0.15", place)
