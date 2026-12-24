class_name LullBoothGrooves
extends Control
## What the microscope shows: the groove, swinging as wide as the band is loud.

const LINES := 7
const STEPS := 64
const SIZE := Vector2(720, 450)

var _waves: Array[PackedFloat32Array] = []
var _share := 1.0
var _at := 0.0
var _seed := 0.0


func _init() -> void:
	size = SIZE
	for i: int in LINES:
		var wave := PackedFloat32Array()
		wave.resize(STEPS)
		_waves.append(wave)


func show_disc(share: float) -> void:
	_share = share
	for i: int in LINES:
		for j: int in STEPS:
			_waves[i][j] = _swing(i * 9.7 + j * 0.31) * 0.55
	queue_redraw()


## Adds what the cutter does now to the newest groove.
func push(loud: float, delta: float) -> void:
	_at += delta * 40.0
	_seed += delta * 12.0
	var newest := ceili(LINES * _share) - 1
	for step_: int in maxi(int(_at), 0):
		_waves[newest].remove_at(0)
		_waves[newest].append(_swing(_seed + step_ * 0.31) * loud)
	_at = fposmod(_at, 1.0)
	queue_redraw()


func _swing(at: float) -> float:
	return sin(at * 2.1) * 0.6 + sin(at * 5.3 + 1.0) * 0.3 + sin(at * 11.9) * 0.18


func _draw() -> void:
	var middle := SIZE / 2.0
	draw_rect(Rect2(Vector2.ZERO, SIZE), Color.BLACK)
	draw_circle(middle, 212.0, Color("15161b"), true, -1.0, true)
	draw_circle(middle + Vector2(-60, -70), 120.0, Color(0.5, 0.45, 0.38, 0.05), true, -1.0, true)
	var shown := ceili(LINES * _share)
	var gap := 424.0 / LINES
	for i: int in shown:
		var x := middle.x - 212.0 + gap * (i + 0.5)
		var line := PackedVector2Array()
		for j: int in STEPS:
			line.append(Vector2(x + _waves[i][j] * gap * 0.36, 450.0 * j / (STEPS - 1.0)))
		draw_polyline(line, Color("2c2d35"), 19.0, true)
		draw_polyline(line, Color("050506"), 11.0, true)
		for j: int in line.size():
			line[j].x -= 7.5
		draw_polyline(line, Color("b9ab90"), 1.6, true)
	if shown == 0:
		var face := Lettering.font("typed")
		draw_string(face, Vector2(middle.x - 170, middle.y), "Lacquer. Black glass, so far.", HORIZONTAL_ALIGNMENT_CENTER, 340, 18, Color("8a8172"))
	# Everything outside the eyepiece is dark.
	draw_arc(middle, 330.0, 0.0, TAU, 72, Color.BLACK, 236.0, true)
