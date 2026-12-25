class_name HospitalSurgeryOp
extends Node3D
## One operation on Mr. Pemberton, behind one of his doors. Everything lies in a flat
## working plane: x to the right, y up the picture (toward his head) and z toward the
## player's eyes, in meters. `size` is the space inside the door frame.
##
## The hand moves with the mouse, or with the arrow keys or a stick. `steady` is 1 with
## washed hands and the great lamp over him, and lower otherwise.

signal finished
signal said(hint: String)

const REACH := 0.00028 # Meters for each dot the mouse moves.
const WALK := 0.055 # Meters a second with keys.

## Mr. Pemberton, who has `ring_bell` and `to_dish`.
var body: Prop
var size := Vector2(0.155, 0.16)
var steady := 1.0
var hand := Vector2.ZERO
var holding := false
var is_done := false
## Bells rung, slips and so on. Nobody is told off for them.
var touches := 0

var _time := 0.0


## Builds the still parts, shown whenever the door is open.
func build(_done: bool) -> void:
	pass


## Starts from the beginning.
func start() -> void:
	is_done = false
	touches = 0


func stop() -> void:
	holding = false


## The hand moved by this much.
func move(_by: Vector2) -> void:
	pass


func press() -> void:
	pass


func let_go() -> void:
	pass


func tick(_delta: float) -> void:
	pass


## Finishes the work at once, for tests and pictures.
func solve() -> void:
	_finish()


func words_when_done() -> String:
	return ""


func step(delta: float, stick: Vector2) -> void:
	_time += delta
	if stick != Vector2.ZERO:
		move(Vector2(stick.x, -stick.y) * WALK * delta)
	tick(delta)


func ring_bell() -> void:
	touches += 1
	body.call(&"ring_bell")


func note(id: String, volume_db := -8.0, pitch := 1.0) -> void:
	Sounds.play(self, id, Vector3(0, 0, 0.05), volume_db, pitch)


func _finish() -> void:
	if is_done:
		return
	is_done = true
	finished.emit()


## A small tremble, less with a steady hand.
func _tremble() -> Vector2:
	var much := lerpf(0.0013, 0.00025, steady)
	return Vector2(sin(_time * 9.1) + sin(_time * 5.3 + 1.0), sin(_time * 7.7 + 2.0) + sin(_time * 4.1)) * 0.5 * much


static func _smooth(corners: Array[Vector2], steps := 9) -> PackedVector2Array:
	var line := PackedVector2Array()
	for i: int in corners.size() - 1:
		for j: int in steps:
			line.append(corners[i].cubic_interpolate(corners[i + 1], corners[maxi(i - 1, 0)], corners[mini(i + 2, corners.size() - 1)], float(j) / steps))
	line.append(corners[-1])
	return line


## A thin steel tool seen from above: its tip at the origin, its shank toward the
## player's right hand.
static func _shank(parent: Node3D, tip: float, thick: float, paint: String) -> MeshInstance3D:
	return HospitalSurgery.bar(parent, [Vector3(0, 0, 0), Vector3(0.012, -0.02, 0.014 + tip), Vector3(0.05, -0.085, 0.06), Vector3(0.09, -0.15, 0.09)], thick, paint, 8)
