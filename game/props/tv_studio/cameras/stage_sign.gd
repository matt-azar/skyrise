extends Prop
## A warning sign on the catwalk.

@export var text := ""
@export var line := ""


func _ready() -> void:
	var big := words(text, 0.062 if text.length() < 16 else 0.05, Vector3(0, 0.035, 0.0155), Color("#c79a3a"), "bold")
	big.name = "Text"
	words(line, 0.026, Vector3(0, -0.055, 0.0155), Color("#d9cfb8")).name = "Line"
	for i: int in 9: # Hazard stripes along the lower edge.
		var stripe := box(Vector3(0.03, 0.016, 0.0012), Vector3(-0.24 + i * 0.06, -0.115, 0.0152), "#c79a3a r0.6")
		stripe.name = "Stripe%d" % i
