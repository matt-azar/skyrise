class_name HauntedNurseryFire
extends HauntedNursery
## A small coal fire behind a fender. The surround is the prop's boxes; the
## grate's middle is at `grate`.

@export var grate := Vector3(0, 0.24, 0.02)

var lit := true

var _flames: Array[HauntedFlame] = []
var _coals: MeshInstance3D
var _sound: AudioStreamPlayer3D
var _handle: Interactable


func _ready() -> void:
	remember()
	var heap := pivot(grate)
	for i: int in 26:
		var paint := "#e8501c r0.9 g2.2" if i % 3 == 0 else ("#7a2410 r0.9 g0.7" if i % 3 == 1 else "#1a1514 r0.9")
		var large := 0.045 + 0.02 * absf(sin(i * 3.3))
		part(HauntedShapes.sphere(Vector3(large, large * 0.8, large * 1.1), Blocks.material(paint), 7), Vector3(sin(i * 5.1) * 0.13, 0.01 + 0.012 * (i % 4), cos(i * 2.9) * 0.05), heap)
	_coals = fuse(heap)
	for i: int in 5:
		_flames.append(HauntedFlame.add_to(self, grate + Vector3(-0.1 + i * 0.05, 0.045, 0.012 * (i % 2)), [3.2, 4.6, 5.6, 4.2, 3.0][i], 1.5 if i == 2 else 0.0, 5.5))
	_sound = loop("loop_hotel_lib_fire", grate, -14.0, 9.0)
	_handle = handle("", Vector3(0.6, 0.5, 0.3), grate + Vector3(0, 0.1, 0.1), func(_by: Player) -> void:
		set_lit(not lit)
		sound("hotel_match" if lit else "hotel_lib_steam", grate, -12.0))
	set_lit(true)


func more() -> Variant:
	return lit


func restore_more(saved: Variant) -> void:
	set_lit(bool(saved))


func set_lit(now: bool) -> void:
	lit = now
	_handle.prompt = "Put out the fire" if now else "Light the fire"
	for flame: HauntedFlame in _flames:
		flame.lit = now
	_coals.transparency = 0.0
	_coals.material_override = null if now else Blocks.material("#1c1817 r0.95")
	if now:
		FloorManager.when_complete(_sound.play)
	else:
		_sound.stop()
