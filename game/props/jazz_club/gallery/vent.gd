extends Prop
## A vent into the ducts over the hall. The band comes through it, small and warm.

var open := true

var _slats: Array[Node3D] = []
var _music: AudioStreamPlayer3D
var _lever: Interactable


func _ready() -> void:
	remember()
	for i: int in 6:
		var slat := pivot(Vector3(0, 0.05 + i * 0.045, 0.02))
		box(Vector3(0.4, 0.04, 0.004), Vector3.ZERO, "#b8924e r0.32 m0.9", slat)
		_slats.append(slat)
	_music = loop("loop_jazz_gallery_vent", Vector3(0, 0.16, 0.1), -12.0, 6.0)
	_lever = handle("", Vector3(0.5, 0.4, 0.12), Vector3(0, 0.16, 0.05), func(_by: Player) -> void:
		sound("click", Vector3(0, 0.16, 0.05), -14.0, 0.6)
		_put(not open))
	_put(true)


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	_put(bool(state))


func _put(now: bool) -> void:
	open = now
	_lever.prompt = "Close the vent" if now else "Open the vent"
	for slat: Node3D in _slats:
		slat.rotation.x = 0.9 if now else 0.1
	_music.volume_db = -12.0 if now else -30.0
	if not _music.playing:
		_music.play()
