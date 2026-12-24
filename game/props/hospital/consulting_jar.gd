extends HospitalConsultingProp
## Lollipops, for being brave.

const COLORS: Array[String] = ["#c8281e", "#17307f", "#e8a820", "#d86a1e", "#8a2a5a"]

var _lid: Node3D


func _ready() -> void:
	var made := BowlingAssembly.new()
	for i: int in 11:
		var turn := i * 2.4
		var away := 0.012 + 0.034 * float(i % 3) / 2.0
		var at := Vector3(cos(turn) * away, 0.1 + 0.02 * (i % 4), sin(turn) * away)
		made.cylinder(0.0018, 0.095, at + Vector3(0, -0.045, 0), "#f0ece0 r0.8", Vector3(sin(turn) * 8.0, 0, -cos(turn) * 8.0), 6)
		made.cylinder(0.0155, 0.009, at, COLORS[i % 5] + " r0.15", Vector3(90, rad_to_deg(turn), 0), 16)
	made.rounded(Vector3(0.075, 0.032, 0.002), 0.001, Vector3(0, 0.075, 0.0795), PAPER)
	made.text("for being brave", 0.017, Vector3(0, 0.075, 0.081), "#26304a r0.9", "hand")
	part(made.build(), Vector3.ZERO)
	_lid = pivot(Vector3(0, 0.16, 0))
	lathe([Vector2(0, 0), Vector2(0.056, 0), Vector2(0.056, 0.012), Vector2(0.02, 0.024), Vector2(0.009, 0.03), Vector2(0.016, 0.044), Vector2(0, 0.052)], Vector3.ZERO, STEEL, _lid)
	handle("Take a lollipop", Vector3(0.18, 0.24, 0.18), Vector3(0, 0.11, 0), func(player: Player) -> void:
		sound("lid", Vector3(0, 0.16, 0), -14.0, 1.4)
		var tween := create_tween()
		tween.tween_property(_lid, ^"position", Vector3(0.05, 0.22, 0), 0.18)
		tween.parallel().tween_property(_lid, ^"rotation:z", -0.6, 0.18)
		tween.tween_interval(0.25)
		tween.tween_property(_lid, ^"position", Vector3(0, 0.16, 0), 0.2)
		tween.parallel().tween_property(_lid, ^"rotation:z", 0.0, 0.2)
		Hands.of(player).take(HospitalConsultingLollipop.new(randi() % COLORS.size())))
