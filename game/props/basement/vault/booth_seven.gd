extends Prop
## The door of coupon room 7. It is always engaged, with a light on inside.


func _ready() -> void:
	box(Vector3(0.9, 2.1, 0.05), Vector3(0, 1.05, 0), "hotel_walnut")
	for y: float in [0.6, 1.5]:
		box(Vector3(0.62, 0.7, 0.02), Vector3(0, y, 0.025), "walnut")
	box(Vector3(0.04, 0.12, 0.05), Vector3(0.36, 1.02, 0.04), "hotel_brass")
	rounded(Vector3(0.24, 0.07, 0.012), 0.004, Vector3(0, 1.98, 0.032), "hotel_brass")
	words("ENGAGED", 0.036, Vector3(0, 1.98, 0.04), Color("8f2f22"), "serif_bold")
	Blocks.add_shape(self, "Solid", Vector3(0.9, 2.1, 0.06), Vector3(0, 1.05, 0))
	box(Vector3(0.86, 0.012, 0.02), Vector3(0, 0.008, 0.026), "#ffd38a r0.4 g2.5")
	lamp(Vector3(0, 0.06, 0.12), Color("ffc877"), 0.5, 1.4)
	handle("Knock", Vector3(0.9, 1.9, 0.09), Vector3(0, 1.0, 0.03), _knock)


func _knock(_player: Player) -> void:
	sound("hotel_knock", Vector3(0, 1.4, 0.05), -4.0)
