class_name HauntedDressForm
extends HauntedSleep
## A dressmaker's form, under a sheet or in a mourning gown. One of them has
## always changed when you look back, and one was never a form at all.

enum { SHEET, BLACK, GRAY, BARE }

const FELL: Array[String] = ["The sheet comes down. There was nothing under it.", "Nothing again. It had shoulders a moment ago."]
const LIFTED: Array[String] = ["First year of mourning. Black, and no shine to it.", "Second year. Gray is allowed, if you are sorry about it.", "Linen over horsehair. It has been stuck with pins in one place only."]

## Nothing holds this one's sheet up.
@export var hollow := false
@export var look := SHEET

var _turning: Node3D
var _looks: Array[Node3D] = []
var _heap: Node3D
var _use: Interactable
var _falls := 0
var _busy := false


func _ready() -> void:
	remember()
	_turning = pivot(Vector3.ZERO)
	for which: int in 4:
		var one := pivot(Vector3.ZERO, _turning)
		if not hollow:
			_stand(one, which != SHEET)
			match which:
				BLACK:
					_gown(one, "haunted_velvet_black", "#0e0c10 r0.7")
				GRAY:
					_gown(one, "#575361 r0.95", "#2c2833 r0.9")
		if which == SHEET:
			part(folded([Vector2(0.36, 0.05), Vector2(0.31, 0.4), Vector2(0.25, 0.85), Vector2(0.21, 1.1), Vector2(0.225, 1.3), Vector2(0.21, 1.41), Vector2(0.1, 1.49), Vector2(0.075, 1.56), Vector2(0.09, 1.66), Vector2(0.075, 1.74), Vector2(0.02, 1.78)] as Array[Vector2],
					Vector2(1.0, 0.82), 9, 0.13, cloth("dust_sheet")), Vector3.ZERO, one)
		fuse(one)
		_looks.append(one)
	_heap = pivot(Vector3.ZERO)
	part(HauntedShapes.sphere(Vector3(0.9, 0.12, 0.7), Blocks.material("dust_sheet"), 16), Vector3(0, 0.03, 0), _heap)
	for i: int in 9:
		var fold := part(HauntedShapes.sphere(Vector3(0.5, 0.07, 0.11), Blocks.material("dust_sheet"), 10), Vector3(sin(i * 2.4) * 0.2, 0.06 + 0.012 * (i % 4), cos(i * 2.4) * 0.16), _heap)
		fold.rotation = Vector3(0, i * 1.3, sin(i * 5.0) * 0.12)
	fuse(_heap)
	_use = handle("", Vector3(0.55, 1.6, 0.5), Vector3(0, 0.85, 0), _on_used)
	_show(look)
	HauntedHouse.behind_back(self, 9.0, Vector3(0, 1.2, 0), _change)


func capture() -> Variant:
	return look


func restore(state: Variant) -> void:
	_show(int(state))


func _on_used(_player: Player) -> void:
	if _busy:
		return
	if look == SHEET:
		sound("hotel_sheet", Vector3(0, 1.2, 0), -8.0, 0.85)
		if hollow:
			_fall()
			return
		_show(BLACK if randf() < 0.5 else GRAY)
		Captions.say(self, LIFTED[look - 1])
	elif look == BARE:
		sound("hotel_coat", Vector3(0, 1.2, 0), -14.0)
		Captions.say(self, LIFTED[2])
	else:
		_show(SHEET)
		sound("hotel_sheet", Vector3(0, 1.2, 0), -8.0, 0.9)


## Sinks to the floor as whatever held it up goes somewhere else.
func _fall() -> void:
	_busy = true
	allow(_use, false)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(_looks[SHEET], "scale", Vector3(1.25, 0.06, 1.25), 0.9)
	tween.tween_callback(func() -> void:
		_looks[SHEET].hide()
		_heap.show()
		Captions.say(self, FELL[mini(_falls, FELL.size() - 1)])
		_falls += 1)


func _change() -> void:
	if hollow:
		if _busy and not is_close(2.0):
			_busy = false
			allow(_use, true)
			_show(SHEET)
	elif randf() < 0.3:
		_show([SHEET, SHEET, BLACK, GRAY, BARE][randi() % 5])
	var player := visitor()
	if player != null and randf() < 0.5: # They like to see who it is.
		var away := to_local(player.global_position)
		_turning.rotation.y = atan2(away.x, away.z)


func _show(now: int) -> void:
	look = SHEET if hollow else now
	_heap.hide()
	for i: int in 4:
		_looks[i].visible = i == look
		_looks[i].scale = Vector3.ONE
	_use.prompt = ["Lift the sheet", "Cover it up", "Cover it up", "Touch the dress form"][look]


func _stand(at: Node3D, with_body: bool) -> void:
	for i: int in 3:
		var way := Vector3(sin(TAU * i / 3.0), 0, cos(TAU * i / 3.0))
		tube([Vector3(0, 0.26, 0), way * 0.1 + Vector3(0, 0.2, 0), way * 0.2 + Vector3(0, 0.06, 0), way * 0.25 + Vector3(0, 0.015, 0)] as Array[Vector3], 0.014, "haunted_wood", at)
	lathe([Vector2(0.03, 0.22), Vector2(0.022, 0.3), Vector2(0.03, 0.42), Vector2(0.018, 0.5), Vector2(0.018, 0.86)] as Array[Vector2], Vector3.ZERO, "haunted_wood", at)
	if not with_body:
		return
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.82), Vector2(0.17, 0.83), Vector2(0.175, 0.9), Vector2(0.125, 1.08), Vector2(0.155, 1.24), Vector2(0.165, 1.32), Vector2(0.15, 1.4), Vector2(0.07, 1.46), Vector2(0.052, 1.5), Vector2(0.05, 1.55), Vector2(0, 1.555)]), Blocks.material("#a8987a r0.95"), 24, Vector2(1.0, 0.72)), Vector3.ZERO, at)
	lathe([Vector2(0.054, 1.545), Vector2(0.056, 1.56), Vector2(0.03, 1.575), Vector2(0.02, 1.6), Vector2(0.026, 1.625), Vector2(0, 1.64)] as Array[Vector2], Vector3.ZERO, "haunted_wood", at)
	tube([Vector3(0, 0.86, 0.128), Vector3(0, 1.08, 0.093), Vector3(0, 1.3, 0.122), Vector3(0, 1.42, 0.1)] as Array[Vector3], 0.0015, "#4a3a2c r1", at)


func _gown(at: Node3D, stuff: String, trimming: String) -> void:
	part(folded([Vector2(0.4, 0.02), Vector2(0.35, 0.25), Vector2(0.27, 0.6), Vector2(0.2, 0.9), Vector2(0.135, 1.08)] as Array[Vector2], Vector2(1.0, 1.0), 13, 0.09, cloth(stuff)), Vector3(0, 0, -0.02), at)
	part(HauntedShapes.lathe(PackedVector2Array([Vector2(0.138, 1.05), Vector2(0.132, 1.09), Vector2(0.165, 1.24), Vector2(0.172, 1.33), Vector2(0.158, 1.41), Vector2(0.076, 1.465), Vector2(0.062, 1.54), Vector2(0.055, 1.545)]), Blocks.material(stuff), 26, Vector2(1.0, 0.75)), Vector3.ZERO, at)
	lathe([Vector2(0.142, 1.045), Vector2(0.146, 1.06), Vector2(0.142, 1.085)] as Array[Vector2], Vector3.ZERO, trimming, at)
	for side: float in [-1.0, 1.0]: # Sleeves full at the shoulder, empty at the wrist.
		part(HauntedShapes.sphere(Vector3(0.17, 0.2, 0.17), Blocks.material(stuff), 14), Vector3(side * 0.2, 1.34, 0), at)
		tube([Vector3(side * 0.22, 1.3, 0), Vector3(side * 0.265, 1.1, 0.02), Vector3(side * 0.255, 0.9, 0.06)] as Array[Vector3], 0.042, stuff, at)
		tube([Vector3(side * 0.257, 0.92, 0.055), Vector3(side * 0.255, 0.885, 0.062)] as Array[Vector3], 0.047, trimming, at)
	for i: int in 9:
		ball(0.007, Vector3(0, 1.1 + 0.042 * i, 0.105 + 0.022 * sin(i * 0.42)), "#1a161c r0.1", at)
	for y: float in [0.07, 0.13]:
		part(folded([Vector2(0.402 - y * 0.08, y), Vector2(0.4 - y * 0.12, y + 0.03)] as Array[Vector2], Vector2.ONE, 13, 0.09, cloth(trimming)), Vector3(0, 0, -0.02), at)
