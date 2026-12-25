class_name DinerJukeBanner
extends Prop
## Tonight's hop, a letter to a card.

const TEXT := "HOP TONIGHT"


func _ready() -> void:
	var made := BowlingAssembly.new()
	var paints: Array[String] = ["#c4202b r0.8", "#2aa39b r0.8", "#f3c95a r0.8"]
	for i: int in TEXT.length():
		if TEXT[i] == " ":
			continue
		var x := (i - (TEXT.length() - 1) / 2.0) * 0.27
		var y := 0.34 - 0.16 * (1.0 - pow(x / 1.6, 2.0))
		var tilt := rad_to_deg(atan(0.32 * x / 2.56)) + (3.0 if i % 2 == 0 else -2.0)
		made.box(Vector3(0.22, 0.27, 0.003), Vector3(x, y - 0.13, 0.004), paints[i % 3], Vector3(0, 0, tilt))
		made.text(TEXT[i], 0.24, Vector3(x, y - 0.135, 0.0065), "#fff3d6 r0.8" if i % 3 < 2 else "#231f20 r0.8", "sign", Vector3(0, 0, tilt))
	part(made.build(), Vector3.ZERO)
