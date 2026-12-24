extends Prop
## A rack of gel frames. Each has its own slot to go back to.


func _ready() -> void:
	for i: int in GelFrame.IDS.size():
		var id := GelFrame.IDS[i]
		var slot := pivot(Vector3(-0.2 + i * 0.1, 0.032, 0))
		slot.rotation = Vector3(0, PI / 2.0 - 0.12, 0)
		GelFrame.dress(self, id, slot)
		var tag := words(id.capitalize(), 0.016, Vector3(-0.2 + i * 0.1, 0.092, 0.107), Color("#14213d"), "bold")
		rounded(Vector3(0.082, 0.026, 0.003), 0.001, Vector3(-0.2 + i * 0.1, 0.092, 0.1045), "#d9cfb8 r0.75")
		tag.name = "Tag%d" % i
		var use := handle("Take the %s gel" % id, Vector3(0.095, 0.26, 0.24), Vector3(-0.2 + i * 0.1, 0.14, 0), func(_player: Player) -> void: pass)
		use.name = "Slot%d" % i
		use.used.connect(func(player: Player) -> void:
			var hands := Hands.of(player)
			if hands.item != null and hands.item.id == StringName("gel:" + id) and not slot.visible:
				hands.discard()
				slot.show()
				use.prompt = "Take the %s gel" % id
			elif slot.visible:
				slot.hide()
				hands.take(GelFrame.make(self, id))
				use.prompt = "Put the %s gel back" % id
			sound("tv_frame", slot.position, -12.0, randf_range(0.95, 1.05)))
