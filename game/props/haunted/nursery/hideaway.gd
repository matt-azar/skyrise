class_name HauntedHideaway
extends HauntedNursery
## Somewhere a small girl can hide: under a bed, in a trunk, behind a curtain.
## Looking there always works, and HauntedHideSeek listens for it.

signal looked_in

const GROUP := &"haunted_hideaways"
const RIBBON := "#8c1822 r0.55"

## Its name in the game, such as "bed".
@export var spot := ""
## The room it is in, as she would say it.
@export var room := "nursery"
## "flap" is cloth that lifts, "lid" a hinged lid, "doors" a pair of them, and
## "curtain" a drape drawn aside.
@export var style := "flap"
@export var title := "Look under the bed"
## The moving part, and where its middle is when shut.
@export var size := Vector3(1.0, 0.3, 0.02)
@export var at := Vector3(0, 0.2, 0.3)
@export var material := "haunted_wood"
## Where she sits, and which way she faces, from the prop.
@export var ghost_at := Vector3.ZERO
@export var ghost_yaw := 0.0
## Where a little of her ribbon shows.
@export var peep := Vector3(0.3, 0.02, 0.4)
## What is said when nobody is there.
@export var line := "Dust, and one marble."

var is_open := false

var _movers: Array[Node3D] = []
var _ribbon: Node3D
var _tween: Tween
var _handle: Interactable
var _told := false


func _ready() -> void:
	add_to_group(GROUP)
	var cloth_of := cloth(material) if not material.begins_with("#") else dress_cloth("plain", Color(material.get_slice(" ", 0)), 5.0)
	match style:
		"flap":
			var top := pivot(at + Vector3(0, size.y / 2.0, 0))
			part(pleated(size.x, size.y, maxi(roundi(size.x / 0.11), 3), 0.018, cloth_of), Vector3(-size.x / 2.0, 0, 0), top)
			_movers.append(top)
		"curtain":
			var rail := pivot(at + Vector3(-size.x / 2.0, size.y / 2.0, 0))
			part(pleated(size.x, size.y, maxi(roundi(size.x / 0.14), 4), 0.035, cloth_of), Vector3.ZERO, rail)
			_movers.append(rail)
		"lid":
			var hinge := pivot(at + Vector3(0, 0, -size.z / 2.0))
			rounded(size, 0.012, Vector3(0, 0, size.z / 2.0), material, hinge)
			rounded(Vector3(size.x + 0.03, 0.02, size.z + 0.02), 0.008, Vector3(0, -size.y / 2.0, size.z / 2.0), material, hinge)
			for side: float in [-1.0, 1.0]:
				rounded(Vector3(0.035, size.y + 0.006, size.z + 0.006), 0.004, Vector3(side * size.x * 0.32, 0.002, size.z / 2.0), "haunted_brass", hinge)
			rounded(Vector3(0.06, 0.05, 0.012), 0.004, Vector3(0, -0.01, size.z + 0.006), "haunted_brass", hinge)
			fuse(hinge)
			_movers.append(hinge)
		"doors":
			for side: float in [-1.0, 1.0]:
				var hinge := pivot(at + Vector3(side * size.x / 2.0, 0, 0))
				var wide := size.x / 2.0 - 0.004
				rounded(Vector3(wide, size.y, size.z), 0.006, Vector3(-side * wide / 2.0, 0, 0), material, hinge)
				var panels := 1 if size.y < 0.7 else 2
				for i: int in panels:
					var tall := (size.y - 0.09 * (panels + 1)) / panels
					rounded(Vector3(wide - 0.12, tall, 0.016), 0.008, Vector3(-side * wide / 2.0, -size.y / 2.0 + 0.09 + tall / 2.0 + i * (tall + 0.09), size.z / 2.0), material, hinge)
				ball(0.014, Vector3(-side * (wide - 0.035), 0, size.z / 2.0 + 0.012), "haunted_brass", hinge)
				fuse(hinge)
				_movers.append(hinge)
	_handle = handle(title, Vector3(size.x, size.y, maxf(size.z, 0.12)), at + Vector3(0, 0, 0.02), func(_by: Player) -> void: look())
	_ribbon = pivot(peep)
	var tail: Array[Vector3] = []
	var widths: Array[Vector2] = []
	for i: int in 15:
		tail.append(Vector3(sin(i * 0.9) * 0.022, 0.006 + 0.012 * absf(sin(i * 0.62)), i * 0.022))
		widths.append(Vector2(0.013, 0.0012))
	part(loft(tail, widths, Blocks.material(RIBBON), 6), Vector3.ZERO, _ribbon)
	_ribbon.hide()


## Opens it for a moment, or draws a curtain and leaves it so.
func look() -> void:
	if style in ["curtain", "doors", "lid"] and is_open:
		_open(false)
		return
	_open(true)
	looked_in.emit()
	if style == "flap":
		if await pause(3.0):
			_open(false)


## Closes it if it was left open, so that she can hide here again.
func shut() -> void:
	if is_open:
		_open(false)


## She is here, or no longer is.
func hide_her(now: bool) -> void:
	_told = now
	_ribbon.hide()


func show_ribbon() -> void:
	_ribbon.show()


## Something small knocks against the inside.
func rattle() -> void:
	sound("hotel_knock_back", at, -20.0, randf_range(1.5, 1.9))
	if _movers.is_empty() or is_open:
		return
	var shake := create_tween()
	for i: int in 3:
		shake.tween_property(_movers[0], ^"rotation:z", 0.012 * (1.0 if i % 2 == 0 else -1.0), 0.06)
	shake.tween_property(_movers[0], ^"rotation:z", 0.0, 0.08)


func empty_line() -> void:
	say(line)


func _open(now: bool) -> void:
	is_open = now
	if style != "flap":
		_handle.prompt = {"curtain": "Draw the curtain", "lid": "Close the lid", "doors": "Close the doors"}[style] if now else title
	sound({"flap": "hotel_sheet", "curtain": "hotel_curtain", "lid": "creak", "doors": "door_open" if now else "door_close"}[style], at, -12.0, 1.2)
	if _tween != null:
		_tween.kill()
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	match style:
		"flap":
			_tween.tween_property(_movers[0], ^"rotation:x", -1.9 if now else 0.0, 0.45)
		"curtain":
			_tween.tween_property(_movers[0], ^"scale:x", 0.2 if now else 1.0, 0.9)
		"lid":
			_tween.tween_property(_movers[0], ^"rotation:x", -1.75 if now else 0.0, 0.7)
		"doors":
			for i: int in 2:
				_tween.tween_property(_movers[i], ^"rotation:y", (-1.8 if i == 0 else 1.8) if now else 0.0, 0.7)
