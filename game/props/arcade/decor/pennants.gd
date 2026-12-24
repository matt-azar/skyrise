extends Prop
## Felt pennants from tournaments and shops, pinned up in two rows.

const FLAGS: Array[Array] = [ # Words, felt, band, middle, tilt.
	["HALFMOON", "#5b2a1d", "#ecd9a8", Vector2(-0.98, 0.17), 5.0], ["CITY FINALS 84", "#1f3f6e", "#f0c04a", Vector2(-0.02, 0.2), -4.0],
	["TIN ROBOT", "#2f7370", "#f08a3c", Vector2(0.95, 0.16), 4.0], ["CITY FINALS 85", "#7a2030", "#f2e6cc", Vector2(-0.52, -0.19), -3.0],
	["KESTREL", "#24262f", "#e0404a", Vector2(0.46, -0.2), 5.0],
]


func _ready() -> void:
	var kit := ModelKit.new()
	for i: int in FLAGS.size():
		var flag := FLAGS[i]
		var middle: Vector2 = flag[3]
		var tilt: float = flag[4]
		kit.place = Transform3D(Basis(Vector3.BACK, deg_to_rad(tilt)), Vector3(middle.x, middle.y, 0.006 + i * 0.0012))
		kit.cut([Vector2(-0.4, -0.145), Vector2(-0.4, 0.145), Vector2(0.44, 0.012), Vector2(0.44, -0.012)], 0.003, Vector3.ZERO, flag[1])
		kit.box(Vector3(0.045, 0.3, 0.004), Vector3(-0.402, 0, 0.0005), flag[2])
		for y: float in [-0.12, -0.04, 0.04, 0.12]: # Ties.
			kit.box(Vector3(0.09, 0.012, 0.002), Vector3(-0.455, y, 0.0), flag[2], 0.0, Vector3(0, 0, -14 if y > 0 else 12))
		for spot: Vector2 in [Vector2(-0.4, 0.13), Vector2(-0.4, -0.13), Vector2(0.42, 0)]:
			kit.ball(Vector3(0.013, 0.013, 0.01), Vector3(spot.x, spot.y, 0.005), "#d8dadd", Vector3.ZERO, ModelKit.Look.METAL, 8)
		var text: String = flag[0]
		var label := words(text, 0.13 if text.length() < 10 else 0.092, Vector3.ZERO, Color(String(flag[2])), "bold")
		label.transform = kit.place * Transform3D(Basis.IDENTITY, Vector3(-0.13, 0.002, 0.0035))
	kit.finish(self)
	lamp(Vector3(0, -0.1, 0.9), Color("ffdcb0"), 0.6, 2.0)
