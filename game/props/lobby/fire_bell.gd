extends Prop
## A red gong with a strobe above it. The fire alarm rings it.

const FLASH_EVERY := 0.72 # Seconds. Slow enough to be safe to look at.
const FLASH := 0.09

## Only the sound and the flash, for an alarm without a bell of its own.
@export var hidden_bell := false
@export var volume_db := -7.0

var _speaker: AudioStreamPlayer3D
var _lamp: OmniLight3D
var _lens: MeshInstance3D
var _hammer: Node3D
var _clock := 0.0


func _ready() -> void:
	if not hidden_bell:
		add_to_group(&"fire_bell")
		_build()
	set_process(false)


func ring(now: bool) -> void:
	if _speaker == null: # Made the first time it is needed.
		_speaker = loop("loop_fire_bell", Vector3(0, 0, 0.05), volume_db, 45.0)
		_speaker.unit_size = 5.0
		_lamp = lamp(Vector3(0, 0.17, 0.35), Color("fff4e0"), 0.0, 11.0)
	_clock = 0.0
	set_process(now)
	if now:
		_speaker.play()
	else:
		_speaker.stop()
		_flash(false)
		if _hammer != null:
			_hammer.position.x = 0.0


func _process(delta: float) -> void:
	_clock += delta
	_flash(fmod(_clock, FLASH_EVERY) < FLASH)
	if _hammer != null:
		_hammer.position.x = 0.006 * signf(sin(_clock * 70.0))


func _flash(on: bool) -> void:
	_lamp.light_energy = 3.5 if on else 0.0
	if _lens != null:
		_lens.mesh.surface_set_material(0, Blocks.material("#ffffff g5" if on else "#e8e4dc r0.15"))


func _build() -> void:
	rounded(Vector3(0.13, 0.3, 0.035), 0.008, Vector3(0, 0.05, 0.0175), "#8e1c16 r0.4")
	var gong := lathe([Vector2(0, 0.06), Vector2(0.03, 0.058), Vector2(0.075, 0.045), Vector2(0.1, 0.022), Vector2(0.108, 0), Vector2(0.103, 0), Vector2(0, 0.03)], Vector3(0, -0.02, 0.035), "#a4201a r0.25")
	gong.rotation.x = PI / 2.0
	var bolt := cylinder(0.012, 0.012, Vector3(0, -0.02, 0.098), Lobby.STEEL)
	bolt.rotation.x = PI / 2.0
	Lobby.merge(self)
	_lens = rounded(Vector3(0.1, 0.07, 0.045), 0.012, Vector3(0, 0.155, 0.055), "#e8e4dc r0.15")
	words("FIRE", 0.022, Vector3(0, 0.106, 0.037), Color("f2ece0"), "bold")
	_hammer = pivot(Vector3.ZERO)
	ball(0.011, Vector3(0.112, -0.09, 0.045), Lobby.STEEL, _hammer)
