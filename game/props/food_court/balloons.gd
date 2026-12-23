extends Prop
## Party balloons, tied to the table. They pop.

@export var count := 5


func _ready() -> void:
	var tints: Array[String] = ["#d86c9c", "#58b8d8", "#f0b040", "#1f8a86", "#c83c30", "#8a5ab0"]
	for i: int in count:
		var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * (0.1 + 0.075 * i)
		var top := out + Vector3.UP * (1.05 + 0.13 * (i % 3))
		var balloon := pivot(Vector3.ZERO)
		tube([Vector3.ZERO, top * 0.5 + out * 0.2, top + Vector3.DOWN * 0.13], 0.002, "#e8e4dc r0.8", balloon)
		var skin := lathe([Vector2(0, -0.15), Vector2(0.014, -0.145), Vector2(0.008, -0.13), Vector2(0.07, -0.06), Vector2(0.105, 0.02), Vector2(0.095, 0.08), Vector2(0.05, 0.12), Vector2(0, 0.13)], top, tints[i % tints.size()] + " r0.12", balloon)
		balloon.set_meta(&"sway", i * 1.7)
		handle("Pop the balloon", Vector3(0.24, 0.3, 0.24), top, func(_player: Player) -> void:
			sound("pop", skin.position, -2.0, randf_range(0.9, 1.15))
			balloon.queue_free()
			if find_children("*", "Interactable", true, false).size() <= 1:
				Captions.say(self, "A child laughs, or a hinge."), balloon)


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for child: Node in get_children():
		if child.has_meta(&"sway"):
			(child as Node3D).rotation = Vector3(sin(now * 0.6 + float(child.get_meta(&"sway"))) * 0.05, 0, cos(now * 0.5 + float(child.get_meta(&"sway"))) * 0.05)
