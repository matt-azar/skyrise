extends RomeFlame
## The taper in the study.

const TALL := 0.2


func _init() -> void:
	at = Vector3(0, 0.1 + TALL, 0)
	height = 0.075
	energy = 0.7
	reach = 3.6
	hold = Vector3(0.12, 0.3, 0.12)


func _ready() -> void:
	super()
	cylinder(0.011, TALL, Vector3(0, 0.09 + TALL / 2.0, 0), "#e6dcbc r0.45 g0.12")
	cylinder(0.0014, 0.014, at, "#1c1814 r1")
