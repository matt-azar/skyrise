class_name HospitalConsultingChart
extends HospitalConsultingProp
## The lit eye chart. Read from the top, its letters are a sentence. Its last line is
## very small and worth the trouble. Below it, a drum shows one E at a time.

const GROUP := &"hospital_consulting_chart"
## Each line's letters, their height in meters, and the feet it should be read from.
const LINES: Array[Array] = [
	["H", 0.13, "200"], ["AL", 0.092, "100"], ["EME", 0.07, "70"], ["MORI", 0.052, "50"], ["ALTAK", 0.041, "40"],
	["ESCARE", 0.031, "30"], ["OFYOUALL", 0.0235, "25"], ["NIGHTLONG", 0.0175, "20"],
]
const LAST := "IF YOU CAN READ THIS, MY GLASSES ARE BEHIND THE LIVER.  E. F."
const FRONT := 0.0785
const WINDOW := Vector3(0, 0.975, FRONT)

var shown_way := -1 ## Where the E points: 0 right, 1 up, 2 left, 3 down. -1 while none shows.

var _letter: Node3D


func _ready() -> void:
	add_to_group(GROUP)
	var face := BowlingAssembly.new()
	var y := 1.905
	for line: Array in LINES:
		var tall := float(line[1])
		y -= tall / 2.0 + 0.008
		var letters := String(line[0])
		var apart := minf(tall * 1.45, 0.4 / maxf(letters.length() - 1, 1))
		for i: int in letters.length():
			face.text(letters[i], tall, Vector3((i - (letters.length() - 1) / 2.0) * apart, y, FRONT), INK, "serif_bold")
		face.text(String(line[2]), 0.011, Vector3(0.245, y, FRONT), "#8a1a10 r0.8", "sign")
		y -= tall / 2.0 + 0.008
	face.box(Vector3(0.4, 0.002, 0.0005), Vector3(0, 1.194, FRONT), "#8a1a10 r0.8")
	face.text(LAST, 0.0058, Vector3(0, 1.181, FRONT), INK, "sign")
	part(face.build(), Vector3.ZERO).visibility_range_end = 0.0
	_letter = pivot(WINDOW)
	var made := BowlingAssembly.new() # One unit is a fifth of the letter.
	made.box(Vector3(0.2, 1, 0.001), Vector3(-0.4, 0, 0), INK)
	for arm: int in 3:
		made.box(Vector3(0.8, 0.2, 0.001), Vector3(0.1, (arm - 1) * 0.4, 0), INK)
	part(made.build(), Vector3.ZERO, _letter).visibility_range_end = 0.0
	_letter.hide()


## Turns up an E of this many meters. `way` is 0 right, 1 up, 2 left, 3 down.
func show_letter(tall: float, way: int) -> void:
	shown_way = way
	_letter.show()
	_letter.scale = Vector3(tall, tall, 1)
	_letter.rotation.z = way * PI / 2.0
	sound("hospital_consulting_roller", WINDOW, -4.0)


func hide_letter() -> void:
	shown_way = -1
	_letter.hide()


func last_line() -> Vector3:
	return to_global(Vector3(0, 1.184, FRONT))


func window() -> Vector3:
	return to_global(WINDOW)


func middle() -> Vector3:
	return to_global(Vector3(0, 1.53, FRONT))
