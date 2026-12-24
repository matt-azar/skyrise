class_name SkyProgram
extends Control
## Base for the programs in SkyOS. Each is one script in game/skyos/programs/
## and one entry in data/skyos/programs.json, which gives its name, icon and size.

var os: SkyOS
var id := ""
var window: SkyWindow


## What this program keeps in the save on this computer. Change it in place.
func memory() -> Dictionary:
	return os.memory(id)


## Override to make the interface. Runs once.
func _build() -> void:
	pass


## Override to show something, such as a photo opened from Files.
func _show(_what: Dictionary) -> void:
	pass


## Override to put the keyboard where it belongs when the window comes forward.
func _take_keys() -> void:
	pass


## Override to start work that only makes sense while somebody is looking.
## It also runs when the player sits down again or the window is restored.
func _wake() -> void:
	pass


## The other half of `_wake`: the player left, or the window was closed or hidden.
func _rest() -> void:
	pass


## Adds a child that fills the window.
func fill(child: Control, margin := 0) -> Control:
	add_child(child)
	child.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, margin)
	return child


## A strip of buttons and labels along the top of a program.
func strip() -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", 8)
	return made
