extends Prop
## Rubber stamps on a carousel. Use one with a parcel in hand to mark it.

const WORDS: Array[String] = ["FRAGILE", "RUSH", "DO NOT BEND", "RETURN TO SENDER", "OPENED BY MISTAKE", "NO SUCH FLOOR"]


func _ready() -> void:
	for i: int in WORDS.size():
		var x := -0.2 + (i % 3) * 0.2
		var z := -0.06 + (i / 3) * 0.13
		var stamp := pivot(Vector3(x, 0.03, z))
		var m := FreightMesh.new()
		m.look(0.0, 0.5).box(Vector3(0.09, 0.025, 0.035), Vector3.ZERO, "#6a4226").cyl(0.012, 0.055, Vector3(0, 0.02, 0), "#7a5030").ball(Vector3.ONE * 0.036, Vector3(0, 0.065, 0), "#8f2f22")
		part(m.mesh(), Vector3.ZERO, stamp)
		words(WORDS[i], 0.012, Vector3(x, 0.006, z + 0.045), Color("7a2a22"), "sign").rotation.x = -PI / 2.0
		FreightHandle.add(self, Vector3(0.16, 0.14, 0.12), Vector3(x, 0.08, z), func(player: Player) -> String:
			var held := Hands.of(player).item
			return "Stamp it: " + WORDS[i].to_lower() if held != null and held.id == FreightGoods.PARCEL else "Stamp the pad: " + WORDS[i].to_lower(), func(player: Player) -> void:
			var held := Hands.of(player).item
			sound("freight_stamp", stamp.position, -6.0, randf_range(0.92, 1.08))
			var hop := stamp.create_tween()
			hop.tween_property(stamp, "position:y", 0.12, 0.07)
			hop.tween_property(stamp, "position:y", 0.03, 0.08)
			if held != null and held.id == FreightGoods.PARCEL:
				var marks: Array = held.data.stamps
				marks.append(WORDS[i])
				if marks.size() > 2:
					marks.pop_front()
				FreightGoods.dress(held)
				Blocks.light_from_probes(held))
