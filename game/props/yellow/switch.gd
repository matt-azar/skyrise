extends YellowProp
## A light switch for one bay of the ceiling.

@export var bay := "hall"

var _lever: Node3D
var _handle: Interactable


func _ready() -> void:
	piece("walls/switch")
	_lever = pivot(Vector3(0, 0, 0.006))
	piece("walls/toggle", Vector3.ZERO, _lever)
	_handle = handle("", Vector3(0.12, 0.17, 0.06), Vector3(0, 0, 0.02), func(_by: Player) -> void: flip())
	FloorManager.when_complete(_show)
	var whole := yellow()
	if whole != null:
		whole.news.connect(func(_what: StringName) -> void: _show())


func flip() -> void:
	var light := yellow().light
	light.switch(bay, not light.is_on(bay))
	sound("yellow_switch", Vector3.ZERO, -8.0, randf_range(0.96, 1.04))
	if light.is_on(bay): # Tubes catch one after another.
		sound("yellow_tubes_on", Vector3(0, 1.0, 0.8), -10.0)
	yellow().tell(&"switched")


func _show() -> void:
	if not is_inside_tree():
		return
	var on := yellow().light.is_on(bay)
	_lever.rotation.x = -0.45 if on else 0.45
	_handle.prompt = "Lights off" if on else "Lights on"
