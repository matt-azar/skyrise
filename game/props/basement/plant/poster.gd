extends Prop
## A safety poster in the company's own hand.

const WORDS: Dictionary[String, Array] = {
	"hands": ["#1d4537", "COUNT YOUR", "HANDS", "BEFORE AND AFTER"],
	"oil": ["#7a2a1a", "IF IT SINGS", "OIL IT", "IF IT TALKS, TELL THE CHIEF"],
	"water": ["#24465c", "WATCH THE", "WATER", "IT IS WATCHING THE FIRE"],
	"eyes": ["#2b2723", "GOGGLES", "ON", "THE FIRE LOOKS BACK"],
	"cold": ["#24465c", "SHUT THE", "VALVE", "COLD IS COMPANY PROPERTY"],
	"sleeves": ["#7a2a1a", "ROLL YOUR", "SLEEVES", "BELTS DO NOT LET GO"],
	"smoke": ["#2b2723", "NO FLAME", "HERE", "ACID AND AIR REMEMBER"],
	"coffee": ["#1d4537", "TEN", "MINUTES", "THE HALLS CAN COUNT TOO"],
}

@export var picture := "hands"


func _ready() -> void:
	var words_now: Array = WORDS[picture]
	var ink: String = String(words_now[0]) + " r0.8"
	var paper := "#dccfa6 r0.85"
	var made := BowlingAssembly.new()
	made.box(Vector3(0.7, 1.0, 0.02), Vector3(0, 0.5, 0.01), PlantKit.BLACK)
	made.box(Vector3(0.64, 0.94, 0.022), Vector3(0, 0.5, 0.0112), paper)
	made.box(Vector3(0.64, 0.6, 0.002), Vector3(0, 0.67, 0.0225), ink)
	for i: int in 9: # Rays, which the company put on everything.
		made.prism(PackedVector2Array([Vector2.ZERO, Vector2(-0.018, 0.54), Vector2(0.018, 0.54)]), 0.001, Vector3(0, 0.38, 0.0236), "#d8b45c r0.8", Vector3(0, 0, (i - 4) * 6.3))
	_figure(made)
	made.text(words_now[1], 0.075, Vector3(0, 0.315, 0.0235), ink, "deco")
	made.text(words_now[2], minf(0.15, 0.72 / String(words_now[2]).length()), Vector3(0, 0.2, 0.0235), "#8a2015 r0.8", "deco")
	made.text(words_now[3], 0.034, Vector3(0, 0.09, 0.0235), ink, "sign")
	part(made.build(), Vector3.ZERO).visibility_range_end = 24.0


func _figure(made: BowlingAssembly) -> void:
	var at := Vector3(0, 0.66, 0.026)
	var pale := "#efe3c0 r0.8"
	match picture:
		"hands":
			made.rounded(Vector3(0.17, 0.17, 0.006), 0.003, at - Vector3(0, 0.05, 0), pale)
			for i: int in 6: # One finger too many.
				made.rounded(Vector3(0.025, 0.13 + 0.02 * minf(i, 5 - i), 0.006), 0.003, at + Vector3(-0.073 + i * 0.029, 0.08, 0), pale)
		"eyes", "sleeves":
			for side: float in [-1.0, 1.0]:
				made.cylinder(0.085, 0.006, at + Vector3(side * 0.1, 0, 0), pale, Vector3(90, 0, 0))
				made.cylinder(0.06, 0.008, at + Vector3(side * 0.1, 0, 0), "#2b2723 r0.8", Vector3(90, 0, 0))
				made.cylinder(0.02, 0.01, at + Vector3(side * 0.1, 0, 0), "#e0702a r0.8", Vector3(90, 0, 0))
			made.box(Vector3(0.06, 0.02, 0.006), at, pale)
		"coffee":
			made.lathe([Vector2(0.07, 0), Vector2(0.1, 0.14), Vector2(0.09, 0.14), Vector2(0.06, 0.01)], at - Vector3(0, 0.1, 0), pale)
			made.tube([at + Vector3(0.09, 0.02, 0), at + Vector3(0.15, 0, 0), at + Vector3(0.08, -0.06, 0)], 0.01, pale)
		_:
			var drop := PackedVector2Array()
			for i: int in 20:
				var a := TAU * i / 20.0
				drop.append(Vector2(sin(a) * 0.1 * (1.0 - 0.45 * maxf(cos(a), 0.0)), cos(a) * 0.1 + (0.11 * pow(maxf(cos(a), 0.0), 4.0))))
			made.prism(drop, 0.004, at, pale)
			made.cylinder(0.03, 0.006, at - Vector3(0.03, 0.02, 0), "#b8893e r0.8", Vector3(90, 0, 0))
