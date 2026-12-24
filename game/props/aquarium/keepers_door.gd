extends "res://game/props/hinged.gd"
## A cupboard door with a name on it, louvers or a porthole. `set_open` lets the
## cupboard behind it know.

signal moved(open: bool)

@export var label := ""
@export var porthole := false
@export var louvers := false
@export var brass_handle := false


func _ready() -> void:
	super()
	var side := 1.0 if right else -1.0
	var front := door.z / 2.0
	var middle := -side * door.x / 2.0
	var parts: Array[Array] = []
	if porthole:
		var ring := KeepersKit.lathe([Vector2(0.118, 0), Vector2(0.118, 0.012), Vector2(0.128, 0.022), Vector2(0.15, 0.02), Vector2(0.16, 0)], "aq_brass", 28)
		parts.append([ring, KeepersKit.turned(Vector3(90, 0, 0), Vector3(middle, door.y * 0.22, front))])
		parts.append([KeepersKit.lathe([Vector2(0, 0.004), Vector2(0.119, 0.004)], "#16262a r0.05 m0.3", 32), KeepersKit.turned(Vector3(90, 0, 0), Vector3(middle, door.y * 0.22, front))])
	if louvers:
		for i: int in 5:
			for y: float in [door.y * 0.36, -door.y * 0.4]:
				parts.append([Blocks.box_mesh(Vector3(door.x * 0.5, 0.012, 0.014), "#1b2725 r0.6"), KeepersKit.turned(Vector3(35, 0, 0), Vector3(middle, y + i * 0.024, front))])
	if not label.is_empty():
		parts.append([Blocks.rounded_mesh(Vector3(0.16, 0.045, 0.008), 0.003, "aq_brass"), Vector3(middle, door.y * 0.27, front + 0.003)])
		words(label, 0.026, Vector3(middle, door.y * 0.27, front + 0.0085), Color("2a2418"), "sign", _hinge)
	if not parts.is_empty():
		part(KeepersKit.join(parts), Vector3.ZERO, _hinge)


func _swing(now: bool, instant := false) -> void:
	super(now, instant)
	moved.emit(now)
