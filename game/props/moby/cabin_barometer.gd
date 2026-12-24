class_name MobyCabinBarometer
extends Prop
## The cabin's stick barometer. It hangs in gimbals and falls a little each time
## somebody taps it. The origin is on the ground, and it hangs on the wall behind.

const TOP := 1.93
const WORDS: Array[String] = ["Fair.", "Fair, falling.", "Change.", "Rain, or snow. Snow.", "Much rain.", "Stormy.", "Below Stormy there is a pencil mark, and no word beside it."]

var fallen := 0

var _tube: Node3D
var _mercury: Node3D


func _ready() -> void:
	remember()
	_tube = pivot(Vector3(0, TOP - 0.28, 0.07))
	part(HotelParts.shared("moby_barometer", func() -> Array:
		const BRASS := "#a8874a r0.35 m0.9"
		return [HotelParts.box(0.055, 0.72, 0.03, 0, -0.6, 0, "#3a2014 r0.4", 0.008), HotelParts.box(0.075, 0.2, 0.034, 0, 0.1, 0, "#3a2014 r0.4", 0.012),
			HotelParts.box(0.058, 0.165, 0.002, 0, 0.115, 0.018, "#ddd2b8 r0.5 g0.08"), HotelParts.lathe([Vector2(0, -0.71), Vector2(0.026, -0.7), Vector2(0.034, -0.66), Vector2(0.03, -0.61), Vector2(0, -0.6)], 0, 0, 0, BRASS),
			HotelParts.cylinder(0.014, 0.75, 0, -0.5, 0.017, "#a9b2b4 r0.15 m0.2"), HotelParts.lathe([Vector2(0.03, 0.3), Vector2(0.026, 0.33), Vector2(0.008, 0.345), Vector2(0.012, 0.36), Vector2(0, 0.37)], 0, 0, 0, BRASS),
			HotelParts.box(0.1, 0.012, 0.012, 0, -0.006, 0, BRASS), HotelParts.box(0.014, 0.014, 0.08, -0.05, -0.007, -0.035, BRASS), HotelParts.box(0.014, 0.014, 0.08, 0.05, -0.007, -0.035, BRASS)]), Vector3.ZERO, _tube)
	_mercury = pivot(Vector3(0, -0.5, 0.0185), _tube)
	cylinder(0.0048, 1.0, Vector3(0, 0.5, 0), "#d5dadd r0.1 m0.9", _mercury)
	for i: int in 5:
		words(["FAIR", "CHANGE", "RAIN", "MUCH RAIN", "STORMY"][i], 0.011, Vector3(-0.0, 0.262 - i * 0.03, 0.0201), Color("2a2230"), "serif_bold", _tube).visibility_range_end = 3.0
	handle("Tap the barometer", Vector3(0.16, 1.1, 0.14), Vector3(0, TOP - 0.42, 0.07), func(_player: Player) -> void:
		sound("moby_cabin_glass_tap", Vector3(0, TOP, 0.07), -6.0)
		fallen = fallen + 1 if fallen < WORDS.size() - 1 else 0
		_show(false)
		Captions.say(self, WORDS[fallen] if fallen > 0 else "Fair again. It gave up."))
	_show(true)


func capture() -> Variant:
	return fallen


func restore(state: Variant) -> void:
	fallen = clampi(int(state), 0, WORDS.size() - 1)
	_show(true)


func _show(instant: bool) -> void:
	var high := 0.765 - 0.03 * fallen
	if instant:
		_mercury.scale.y = high
		return
	var tween := create_tween()
	tween.tween_property(_mercury, "scale:y", high, 0.5).set_trans(Tween.TRANS_SINE)
	tween.parallel().tween_property(_tube, "rotation:z", 0.03, 0.08)
	tween.tween_property(_tube, "rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
