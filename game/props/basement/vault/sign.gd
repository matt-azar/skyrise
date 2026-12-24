extends Prop
## A sign on a wall or hung from a ceiling, readable from +Z (and from behind if
## `two_sided`). The style is the bank's or the shelter's.

@export var text := ""
@export var letter := 0.12
@export var bank := false
@export var two_sided := false
@export var hangs := 0.0
@export var paint_only := false


func _ready() -> void:
	var wide := 0.0
	var lines := text.split("\n")
	for line: String in lines:
		wide = maxf(wide, line.length() * letter * (0.58 if bank else 0.46) + letter * 1.3)
	var high := lines.size() * letter * 1.35 + letter * 0.7
	var ink := Color("f0dcae") if bank else Color("1c1e1e")
	if paint_only:
		ink = Color("2c3430")
	else:
		box(Vector3(wide, high, 0.03), Vector3(0, 0, 0.015), "vault_bronze" if bank else "#e2b834 r0.55")
		if hangs > 0.0:
			for side: float in [-1.0, 1.0]:
				box(Vector3(0.012, hangs, 0.012), Vector3(side * (wide / 2.0 - 0.1), high / 2.0 + hangs / 2.0, 0.015), "#3a423a r0.5")
		BarMesh.merge(self)
	words(text, letter, Vector3(0, 0, 0.004 if paint_only else 0.032), ink, "serif_bold" if bank else "sign")
	if two_sided:
		words(text, letter, Vector3(0, 0, -0.002), ink, "serif_bold" if bank else "sign").rotation.y = PI
