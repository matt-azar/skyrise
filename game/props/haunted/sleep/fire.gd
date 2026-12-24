class_name HauntedSleepFire
extends HauntedSleep
## Coals in the grate, to light and to put out. They burn low and blue while
## Adelaide is in the room. The chimneypiece is data; the grate is at the origin.

const GROUP := &"haunted_sleep_fire"

@export var lit := true

var _low := false
var _flames: Array[HauntedFlame] = []
var _glow: OmniLight3D
var _coals: MeshInstance3D
var _noise: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	add_to_group(GROUP)
	remember()
	var heap := pivot(Vector3.ZERO)
	for i: int in 26:
		var lump := part(HauntedShapes.sphere(Vector3(0.07, 0.05, 0.06) * (0.75 + 0.5 * fposmod(i * 0.37, 1.0)), Blocks.material("#1a1512 r0.95"), 7),
				Vector3(sin(i * 2.4) * 0.018 * i * 0.45, 0.2 + 0.055 * exp(-i * 0.09), 0.2 + cos(i * 2.4) * 0.006 * i * 0.5), heap)
		lump.rotation = Vector3(i, i * 1.7, 0)
	fuse(heap)
	var hot := pivot(Vector3(0, 0.188, 0.2))
	part(HauntedShapes.sphere(Vector3(0.42, 0.06, 0.2), Blocks.material("#ff5a1c g1.6"), 14), Vector3.ZERO, hot)
	_coals = hot.get_child(0) as MeshInstance3D
	for i: int in 7:
		_flames.append(HauntedFlame.add_to(self, Vector3((i - 3) * 0.055, 0.225 + 0.015 * (i % 2), 0.2 + 0.025 * sin(i * 2.1)), 3.4 + 1.5 * sin(i * 1.9 + 1.0) + (2.0 if i == 3 else 0.0)))
	_glow = lamp(Vector3(0, 0.45, 0.62), Color(1, 0.52, 0.22), 1.1, 4.6)
	_noise = loop("loop_fire", Vector3(0, 0.3, 0.2), -16.0, 8.0)
	_handle = handle("", Vector3(0.62, 0.5, 0.12), Vector3(0, 0.36, 0.34), func(_player: Player) -> void:
		_set_lit(not lit)
		sound("hotel_match" if lit else "hotel_snuff", Vector3(0, 0.3, 0.3), -10.0))
	_set_lit(lit)
	tend(10.0)


func capture() -> Variant:
	return lit


func restore(state: Variant) -> void:
	_set_lit(bool(state))


func burn_low(now: bool) -> void:
	_low = now
	for flame: HauntedFlame in _flames:
		flame.cold = now
	_glow.light_color = HauntedFlame.COLD if now else Color(1, 0.52, 0.22)


func _set_lit(now: bool) -> void:
	lit = now
	_handle.prompt = "Put out the fire" if now else "Light the fire"
	_coals.visible = now
	_glow.visible = now
	for flame: HauntedFlame in _flames:
		flame.lit = now
	if now:
		FloorManager.when_complete(_noise.play)
	else:
		_noise.stop()


func _process(_delta: float) -> void:
	if lit:
		var t := Time.get_ticks_msec() / 1000.0
		_glow.light_energy = (0.5 if _low else 1.1) * (0.88 + 0.08 * sin(t * 7.3) + 0.07 * sin(t * 3.1 + 2.0))
