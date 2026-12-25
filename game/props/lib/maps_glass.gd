class_name LibMapsBarometer
extends Prop
## A barometer that keeps to a slow weather of its own, and a tide clock for the
## harbor beside it. The clock is reckoned the way almanacs did it: high water at
## Governors Island comes 8 hours and 13 minutes after the moon crosses the sky's
## middle, and the moon is 50 minutes later every day. The back is at z = 0.

const FACE := 0.15
const NEW_MOON := 947182440.0 ## One of them, in January 2000, in seconds since 1970.
const MONTH := 29.530588853 ## Days from one new moon to the next.
const PORT := 8.0 + 13.0 / 60.0 ## Hours from the moon's crossing to high water.
const TIDE := 12.4206 ## Hours from one high water to the next.
const LONGITUDE := -74.0
const LOWEST := 28.0
const HIGHEST := 31.0

var _needle: Node3D
var _set_hand: Node3D
var _tide: Node3D
var _tick: Timer


func _ready() -> void:
	remember()
	var rim: Array[Vector2] = [Vector2(0, 0), Vector2(FACE + 0.03, 0), Vector2(FACE + 0.035, 0.012), Vector2(FACE + 0.02, 0.03), Vector2(FACE + 0.008, 0.032), Vector2(FACE, 0.02), Vector2(0, 0.02)]
	for y: float in [0.24, -0.24]:
		part(Ironwork.join([
			[Ironwork.spun(rim, Ironwork.BRASS, 40), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)],
			[Ironwork.spun([Vector2(0, 0.0205), Vector2(FACE - 0.003, 0.0205), Vector2(FACE - 0.003, 0.021), Vector2(0, 0.021)], "#efe6cc r0.6", 40), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)]]), Vector3(0, y, 0.02))
	part(Blocks.rounded_mesh(Vector3(0.4, 0.98, 0.024), 0.01, "lib_oak_loose"), Vector3(0, 0, 0.012))
	_mark_barometer()
	_mark_tides()
	handle("Tap the barometer", Vector3(0.36, 0.38, 0.07), Vector3(0, 0.24, 0.035), func(_player: Player) -> void: tap())
	handle("Read the tide clock", Vector3(0.36, 0.38, 0.07), Vector3(0, -0.24, 0.035), func(_player: Player) -> void: Captions.say(self, tide_words(hours_now()), 4.5))
	_tick = Timer.new()
	_tick.wait_time = 20.0
	_tick.autostart = true
	_tick.timeout.connect(_show_hands)
	add_child(_tick)
	_show_hands()


func _hand(at: Vector3, long: float, color: String) -> Node3D:
	var hand := pivot(at)
	part(Ironwork.join([
		[Shapes.prism(PackedVector2Array([Vector2(-0.003, -0.03), Vector2(0.003, -0.03), Vector2(0.0045, 0.01), Vector2(0, long), Vector2(-0.0045, 0.01)]), 0.0015, Blocks.material(color)), Vector3.ZERO],
		[Ironwork.spun([Vector2(0, 0), Vector2(0.008, 0), Vector2(0.007, 0.004), Vector2(0, 0.005)], Ironwork.BRASS, 14), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)]]), Vector3.ZERO, hand)
	return hand


func _mark_barometer() -> void:
	var middle := Vector3(0, 0.24, 0.0425)
	for i: int in 31:
		var angle := _angle(LOWEST + i * 0.1)
		var way := Vector3(sin(angle), cos(angle), 0)
		if i % 10 == 0:
			words("%d" % int(LOWEST + i / 10.0), 0.02, middle + way * 0.108, LibMaps.INK, "serif_bold")
	part(_ticks(31, func(i: int) -> float: return _angle(LOWEST + i * 0.1), 10), middle)
	for place: Array in [["STORMY", 28.4], ["RAIN", 29.05], ["CHANGE", 29.5], ["FAIR", 30.0], ["VERY DRY", 30.65]]:
		var angle := _angle(place[1])
		words(place[0], 0.0105, middle + Vector3(sin(angle), cos(angle), 0) * 0.082, LibMaps.INK, "serif").rotation.z = -angle
	words("inches", 0.012, middle + Vector3(0, -0.06, 0), LibMaps.FADED, "serif_italic")
	_set_hand = _hand(middle + Vector3(0, 0, 0.002), 0.09, "#c39a4a r0.35 m0.85")
	_needle = _hand(middle + Vector3(0, 0, 0.005), 0.115, "#20304f r0.35 m0.5")


func _mark_tides() -> void:
	var middle := Vector3(0, -0.24, 0.0425)
	part(_ticks(12, func(i: int) -> float: return i * TAU / 12.0, 3), middle)
	for i: int in 12:
		var angle := i * TAU / 12.0
		var label := "HIGH" if i == 0 else "LOW" if i == 6 else str(6 - i % 6)
		words(label, 0.017 if i % 6 == 0 else 0.015, middle + Vector3(sin(angle), cos(angle), 0) * 0.108, LibMaps.INK, "serif_bold" if i % 6 == 0 else "serif")
	words("FALLING", 0.0105, middle + Vector3(0.05, 0, 0), LibMaps.FADED, "serif")
	words("RISING", 0.0105, middle + Vector3(-0.05, 0, 0), LibMaps.FADED, "serif")
	words("Hours to the next tide", 0.0095, middle + Vector3(0, -0.055, 0), LibMaps.FADED, "serif_italic")
	_tide = _hand(middle + Vector3(0, 0, 0.005), 0.115, "#20304f r0.35 m0.5")


func _ticks(count: int, angle_of: Callable, heavy: int) -> ArrayMesh:
	var pieces: Array[Array] = []
	for i: int in count:
		var angle: float = angle_of.call(i)
		var way := Vector3(sin(angle), cos(angle), 0)
		pieces.append([Ironwork.rod(way * (0.122 if i % heavy == 0 else 0.13), way * 0.139, 0.0009, "#33291f r0.7", 4), Vector3.ZERO])
	return Ironwork.join(pieces)


func _angle(inches: float) -> float:
	return (inches - (LOWEST + HIGHEST) / 2.0) / (HIGHEST - LOWEST) * 4.6


func capture() -> Variant:
	return rad_to_deg(_set_hand.rotation.z)


func restore(state: Variant) -> void:
	_set_hand.rotation.z = deg_to_rad(float(state))


## Inches of mercury, for a time in days. It wanders over a week or so.
static func pressure(days: float) -> float:
	return 29.85 + 0.34 * sin(days * TAU / 6.7) + 0.2 * sin(days * TAU / 3.1 + 1.3) + 0.09 * sin(days * TAU / 1.3 + 0.4)


## Taps the glass. The needle jumps the way it means to go, and the brass hand is
## set to where it stood, for next time.
func tap() -> void:
	var days := Time.get_unix_time_from_system() / 86400.0
	var now := pressure(days)
	var change := pressure(days + 0.25) - now
	var angle := -_angle(now)
	sound("lib_maps_tap", Vector3(0, 0.24, 0.04), -6.0)
	_set_hand.rotation.z = angle
	var shake := create_tween()
	shake.tween_property(_needle, "rotation:z", angle - signf(change) * 0.16, 0.05)
	shake.tween_property(_needle, "rotation:z", angle + 0.04, 0.12)
	shake.tween_property(_needle, "rotation:z", angle, 0.25)
	var means := "It is falling." if change < -0.05 else "It is rising." if change > 0.05 else "It is steady."
	Captions.say(self, "The pressure is %.2f inches. %s" % [now, means], 3.5)


## Hours since 1970.
func hours_now() -> float:
	return Time.get_unix_time_from_system() / 3600.0


## How far through the tide it is, from 0 at high water to 1 at the next.
static func tide(hours: float) -> float:
	var age := fposmod(hours / 24.0 - NEW_MOON / 86400.0, MONTH)
	var solar := hours + LONGITUDE / 15.0 # By the sun over the harbor.
	var moon_crossed := 12.0 + age * 24.0 / MONTH
	# The hours of a moon day, which is as long as two tides, not 24 hours.
	var since := fposmod(solar - moon_crossed, 24.0) * TIDE * 2.0 / 24.0
	return fposmod(since - PORT, TIDE) / TIDE


static func tide_words(hours: float) -> String:
	var at := tide(hours)
	var is_falling := at < 0.5
	var left := (0.5 - at if is_falling else 1.0 - at) * TIDE
	return "The tide is %s. %s water at Governors Island is in about %d hours %02d minutes." % ["going out" if is_falling else "coming in", "Low" if is_falling else "High", int(left), int(fmod(left, 1.0) * 60.0)]


func _show_hands() -> void:
	_needle.rotation.z = -_angle(pressure(Time.get_unix_time_from_system() / 86400.0))
	_tide.rotation.z = -tide(hours_now()) * TAU
