class_name RomeCapitolCapsa
extends Prop
## A round leather case for scrolls, with a lid. One has something else in it.

@export_enum("scroll", "dagger") var holds := "scroll"
## What the top scroll says, as "file/id" in data/documents.
@export var text := ""

var is_open := false
var taken := false

var _lid: Node3D
var _dagger: MeshInstance3D
var _take: Interactable
var _scroll: Document
var _tween: Tween


func _ready() -> void:
	_lid = pivot(Vector3(0, 0.36, -0.15))
	var top: Array[Vector2] = [Vector2(0, 0.004), Vector2(0.15, 0.004), Vector2(0.156, 0), Vector2(0.158, 0.035), Vector2(0.14, 0.05), Vector2(0.03, 0.055), Vector2(0.03, 0.075), Vector2(0, 0.08)]
	lathe(top, Vector3(0, 0, 0.15), "#5a3a22 r0.75", _lid)
	cylinder(0.135, 0.006, Vector3(0, 0.355, 0), "#241811 r1")
	var rolls: Array = []
	for i: int in 7:
		var way := TAU * i / 6.0
		var at := Vector3(cos(way), 0, sin(way)) * (0.078 if i < 6 else 0.0) + Vector3(0, 0.25, 0)
		rolls.append([Blocks.cylinder_mesh(Vector3(0.06, 0.25 + 0.012 * (i % 3), 0.06), ["#d9c79c r0.95", "#cdb888 r0.95"][i % 2]), Transform3D(Basis.IDENTITY, at)])
	part(RomeCapitol.joined(rolls), Vector3.ZERO)
	handle("Open the scroll case", Vector3(0.34, 0.2, 0.34), Vector3(0, 0.33, 0), func(_player: Player) -> void: _swing(true)).name = "Lid"
	handle("Close the scroll case", Vector3(0.34, 0.34, 0.1), Vector3(0, 0.52, -0.2), func(_player: Player) -> void: _swing(false)).name = "Shut"
	if holds == "dagger":
		_dagger = part(RomeCapitol.dagger(), Vector3(0.05, 0.47, 0.03))
		_dagger.rotation_degrees = Vector3(16, 30, 14)
		_take = handle("Take the dagger", Vector3(0.2, 0.24, 0.2), Vector3(0.02, 0.5, 0.02), func(player: Player) -> void:
			taken = true
			_show()
			sound("rome_capitol_dagger", Vector3(0, 0.5, 0), -5.0)
			Hands.of(player).take(RomeCapitol.held_dagger())
			Captions.say(self, "Somebody has scratched “seventeen” on the guard, and then tried to scratch it off.", 4.5))
	elif not text.is_empty():
		_scroll = Document.new()
		_scroll.name = "Scroll"
		_scroll.text = text
		_scroll.position = Vector3(0, 0.392, 0.03)
		add_child(_scroll)
	remember()
	_show()


func _swing(open: bool) -> void:
	is_open = open
	sound("lid", Vector3(0, 0.4, 0), -8.0)
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_lid, ^"rotation:x", deg_to_rad(-108.0) if open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	_show(false)


func _show(at_once := true) -> void:
	if at_once:
		_lid.rotation.x = deg_to_rad(-108.0) if is_open else 0.0
	if _dagger != null:
		_dagger.visible = is_open and not taken
		RomeCapitol.allow(_take, is_open and not taken)
	if _scroll != null:
		_scroll.visible = is_open
		RomeCapitol.allow(_scroll, is_open)
	RomeCapitol.allow(get_node(^"Lid") as Interactable, not is_open)
	RomeCapitol.allow(get_node(^"Shut") as Interactable, is_open)


func capture() -> Dictionary:
	return {"open": is_open, "taken": taken}


func restore(state: Dictionary) -> void:
	is_open = bool(state.get("open", false))
	taken = bool(state.get("taken", false))
	_show()
	FloorManager.when_complete(_check)


## A dagger that was put down somewhere and forgotten finds its way back here.
func _check() -> void:
	var board := RomeCapitol.other(self, "CapitolRest") as RomeCapitolRest
	if holds == "dagger" and taken and board != null and not board.full and not Hands.has(self, "rome_dagger"):
		taken = false
		is_open = false
		_show()
