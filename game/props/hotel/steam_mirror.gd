class_name HotelSteamMirror
extends HotelStory
## A bathroom mirror where two people argue by writing on the steam. Wipe it,
## look away, and somebody has answered. The Harrows' neighbours write the same
## notes from right to left.

const NOTES: Array[Array] = [
	["You left the bath running.", "H."],
	["You left the bath running.", "W."],
	["I have not been in there.", "H."],
	["Then who is in there?", "W."],
	["There is a piece missing.", "H."],
	["Look in your pockets.", "W."],
	["Which of us is this?", "H."],
	["Same as last time.", "W."],
]

@export var size := Vector2(0.64, 0.76)
@export var backward := false
## Without this it only adds steam and words over a mirror that is already there.
@export var framed := true

var _writing: Node3D
var _steam: StandardMaterial3D
var _wiped := false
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


func _show_kept() -> void:
	_write()


func _entered(_visit: bool) -> void:
	if _wiped:
		_answer()


func note() -> Array:
	return NOTES[count("note") % NOTES.size()]


func _write() -> void:
	for old: Node in _writing.get_children():
		old.queue_free()
	var ink := Color(0.13, 0.17, 0.19, 0.9)
	var lines := String(note()[0])
	var label := words(lines, 0.082, Vector3(0, 0.06, 0), ink, "hand", _writing)
	label.width = size.x * 0.9 / label.pixel_size
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.line_spacing = -10
	label.rotation.z = 0.05
	words(note()[1], 0.08, Vector3(size.x * 0.27, -size.y * 0.33, 0), ink, "hand", _writing).rotation.z = 0.05
	_writing.scale.x = -1.0 if backward else 1.0
	_writing.show()
	_wiped = false
	_steam.albedo_color.a = 0.72
	_handle.enabled = true


func _wipe() -> void:
	if _wiped:
		return
	_wiped = true
	_handle.enabled = false
	sound("hotel_slosh", Vector3.ZERO, -20.0, 1.7)
	create_tween().tween_property(_steam, "albedo_color:a", 0.06, 0.5)
	_writing.hide()
	while _wiped and is_inside_tree(): # The answer comes when nobody sees it written.
		await pause(2.5)
		if is_inside_tree() and _wiped and not watched():
			_answer()


func _answer() -> void:
	tally("note")
	_write()
	if inside:
		sound("hotel_scribble", Vector3.ZERO, -24.0, 0.6)
