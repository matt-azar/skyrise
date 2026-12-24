extends Prop
## One of Mr. Lindqvist's labels, on something that did not need it. The origin is the
## middle of its back, and it faces +Z. `lies` puts it flat on a table.

@export var text := "WALL"
@export var height := 0.012
@export var lies := false
@export var tilt := 0.0 ## Degrees. He is only human.


func _ready() -> void:
	collision_layer = 0
	var sheet := pivot(Vector3.ZERO)
	sheet.rotation = Vector3(-PI / 2.0 if lies else 0.0, 0, deg_to_rad(tilt))
	HospitalPharmacy.write_label(sheet, text, height)
