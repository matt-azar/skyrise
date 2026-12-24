class_name HotelSteamMirror
extends HotelStory
## A bathroom mirror with a note written on the steam, which can be wiped off.
## In 2504 the same note runs from right to left.

const NOTE := "You left the bath running."

@export var size := Vector2(0.64, 0.76)
@export var backward := false
## Without this it only adds steam and words over a mirror that is already there.
@export var framed := true

var _writing: Node3D
var _steam: StandardMaterial3D
var _handle: Interactable


func _ready() -> void:
	if framed:
		rounded(Vector3(size.x + 0.06, size.y + 0.06, 0.02), 0.008, Vector3(0, 0, 0.01), "hotel_brass")
		sheet(size, Blocks.material("#8c9698 r0.06 m1"), Vector3(0, 0, 0.0205))
	_steam = StandardMaterial3D.new()
	_steam.albedo_color = Color(0.78, 0.82, 0.83, 0.72)
	_steam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_steam.roughness = 0.95
	sheet(size, _steam, Vector3(0, 0, 0.022))
	_writing = pivot(Vector3(0, 0, 0.0235))
	_handle = handle("Wipe the mirror", Vector3(size.x, size.y, 0.04), Vector3(0, 0, 0.03), func(_by: Player) -> void: _wipe())
	begin_story()
	_write()
	_show_kept()


func _show_kept() -> void:
	var wiped := count("wiped") > 0
	_writing.visible = not wiped
	_steam.albedo_color.a = 0.06 if wiped else 0.72
	_handle.enabled = not wiped


func _write() -> void:
	var ink := Color(0.13, 0.17, 0.19, 0.9)
	var label := words(NOTE, 0.082, Vector3(0, 0.06, 0), ink, "hand", _writing)
	label.width = size.x * 0.9 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -10
	label.rotation.z = 0.05
	words("H.", 0.08, Vector3(size.x * 0.27, -size.y * 0.33, 0), ink, "hand", _writing).rotation.z = 0.05
	_writing.scale.x = -1.0 if backward else 1.0


func _wipe() -> void:
	kept["wiped"] = 1
	_handle.enabled = false
	sound("hotel_slosh", Vector3.ZERO, -20.0, 1.7)
	create_tween().tween_property(_steam, "albedo_color:a", 0.06, 0.5)
	_writing.hide()
