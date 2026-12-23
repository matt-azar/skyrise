extends Prop
## A brown plate with white lettering. The origin is the middle of its back, or
## of its top edge when it `hangs` from the ceiling and shows both sides.

@export var text := "OFFICE"
@export var height := 0.09
@export var hangs := false
## Brass letters straight on the wall, with no plate.
@export var raised := false


func _ready() -> void:
	var middle := Vector3(0, -0.42 if hangs else 0.0, 0)
	var label := words(text, height, middle + Vector3(0, 0, 0.014), Color("c79a4a") if raised else Color("f1e8d2"), "round" if raised else "sign")
	label.double_sided = false
	if raised:
		return
	var wide := label.get_aabb().size
	var plate := Vector3(wide.x + height * 1.3, wide.y + height * 0.7, 0.02)
	rounded(plate, 0.008, middle, "#2e2019 r0.45")
	if not hangs:
		return
	var back := words(text, height, middle - Vector3(0, 0, 0.014), Color("f1e8d2"), "sign")
	back.double_sided = false
	back.rotation.y = PI
	for side: float in [-1.0, 1.0]:
		cylinder(0.005, 0.42 - plate.y / 2.0, Vector3(side * plate.x * 0.4, (middle.y + plate.y / 2.0) / 2.0, 0), "chrome")
