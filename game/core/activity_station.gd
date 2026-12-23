class_name ActivityStation
extends Interactable
## A place where the player stops and does something: a computer, an arcade
## cabinet, a projector, a piano.
##
## Using it moves the camera to `view` and sends input here until the player
## leaves. Subclasses override `_begin`, `_finish` and `_station_input`.

signal began
signal finished

## The camera follows this while the station is in use, so it may move.
@export var view: Marker3D
## Degrees, or 0 for the player's own setting. May change while in use.
@export_range(0.0, 120.0) var field_of_view := 0.0
@export var wants_mouse := false
## Shown while the station is in use, such as which keys turn a page.
@export var hint := ""
## The event announced to Facts on use.
@export var event_name: StringName = &"device_used"

var player: Player


func use(by: Player) -> void:
	if not enabled or player != null:
		return
	super(by)
	player = by
	player.enter_station(self)
	Facts.announce(event_name, station_key())
	_begin()
	began.emit()


func leave() -> void:
	if player == null:
		return
	_finish()
	var leaving := player
	player = null
	leaving.exit_station()
	finished.emit()


## Identifies this station in saves and facts, such as "30/ReceptionPC".
func station_key() -> String:
	var floors := FloorManager.containing(self)
	if floors == null:
		return String(name)
	return "%d/%s" % [floors.level, floors.floor_root.get_path_to(self)]


func _exit_tree() -> void:
	leave()


func _begin() -> void:
	pass


func _finish() -> void:
	pass


func _station_input(_event: InputEvent) -> void:
	pass
