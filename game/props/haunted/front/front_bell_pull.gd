class_name HauntedFrontBellPull
extends HauntedProp
## A bell pull. The brass kind is a knob in a dish by the front door; the cloth
## kind is a sash in the hall. Both tell the house "bell" {"from": ...}.

@export var from := "front door"
@export var cloth := false

var _pull: Node3D
var _busy := false


func _ready() -> void:
	_pull = pivot(Vector3.ZERO)
	if cloth:
		var sash := "haunted_velvet_plum"
		box(Vector3(0.08, 1.35, 0.008), Vector3(0, 0.0, 0.012), sash, _pull)
		box(Vector3(0.014, 1.35, 0.01), Vector3(0, 0.0, 0.012), "haunted_brass", _pull)
		lathe([Vector2(0, 0), Vector2(0.02, 0.0), Vector2(0.03, 0.05), Vector2(0.022, 0.1), Vector2(0.012, 0.12), Vector2(0, 0.12)], Vector3(0, -0.79, 0.014), "haunted_brass", _pull)
		handle("Ring for somebody", Vector3(0.16, 0.7, 0.08), Vector3(0, -0.45, 0.03), _ring)
	else:
		lathe([Vector2(0, 0.004), Vector2(0.05, 0.006), Vector2(0.065, 0.022), Vector2(0.075, 0.02), Vector2(0.075, 0), Vector2(0, 0)], Vector3.ZERO, "haunted_brass").rotation.x = PI / 2.0
		lathe([Vector2(0, 0), Vector2(0.009, 0), Vector2(0.009, 0.035), Vector2(0.026, 0.045), Vector2(0.03, 0.06), Vector2(0.02, 0.075), Vector2(0, 0.078)], Vector3.ZERO, "haunted_brass", _pull).rotation.x = PI / 2.0
		words("PULL", 0.022, Vector3(0, 0.095, 0.004), Color("c9a258"), "serif").shaded = true
		handle("Pull the bell", Vector3(0.18, 0.22, 0.12), Vector3(0, 0, 0.05), _ring)


func _ring(_by: Player) -> void:
	if _busy:
		return
	_busy = true
	sound("haunted_front_creak", Vector3.ZERO, -16.0, 1.6)
	var way := Vector3(0, -0.07, 0) if cloth else Vector3(0, 0, 0.05)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_pull, ^"position", way, 0.25)
	tween.tween_callback(func() -> void:
		var house := HauntedHouse.of(self)
		if house != null:
			house.tell(&"bell", {"from": from, "at": global_position}))
	tween.tween_property(_pull, ^"position", Vector3.ZERO, 0.4).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(1.0)
	tween.tween_callback(func() -> void: _busy = false)
