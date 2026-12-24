class_name HauntedDiningChair
extends Prop
## One of the thirteen chairs. It can be sat in, draws itself out for a guest,
## and is not always quite where it was left.

const OUT := 0.3

@export var place := 0
@export var who := ""
@export var says := ""

var seat: Seat
var is_out := false

var _home := Vector3.ZERO
var _tween: Tween


func _ready() -> void:
	remember()
	_home = position
	seat = Seat.new()
	seat.name = "Seat"
	seat.position = Vector3(0, 0.51, 0.0)
	seat.size = Vector3(0.46, 1.1, 0.46)
	seat.prompt = "Sit in %s place" % ("your" if who == "You" else who.get_slice(",", 0) + "'s")
	add_child(seat)
	seat.used.connect(func(_by: Player) -> void: Captions.say(self, says))
	HauntedSupper.hear(self, _on_news)
	HauntedHouse.behind_back(self, 23.0 + place * 1.7, Vector3(0, 0.6, 0), _fidget)


func capture() -> Variant:
	return is_out


func restore(state: Variant) -> void:
	is_out = bool(state)
	position = _home + (basis * Vector3.BACK * -OUT if is_out else Vector3.ZERO)


## Slides out from the table, or back in. It waits if somebody is in the way.
func draw_out(now: bool, seconds := 1.1) -> void:
	var house := HauntedHouse.of(self)
	if now == is_out or seat.sitter != null or (house != null and house.distance(global_position) < 0.95):
		return
	is_out = now
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, ^"position", _home + (basis * Vector3.BACK * -OUT if now else Vector3.ZERO), seconds).set_trans(Tween.TRANS_SINE)
	sound("haunted_table_chair", Vector3.ZERO, -13.0, randf_range(0.88, 1.12))


func _on_news(what: StringName, _about: Dictionary) -> void:
	if what == &"table_served":
		create_tween().tween_callback(draw_out.bind(true)).set_delay(1.5 + place * 0.32)
	elif what == &"table_done":
		create_tween().tween_callback(draw_out.bind(false)).set_delay(3.0 + place * 0.25)
	elif what == &"table_gong":
		create_tween().tween_callback(draw_out.bind(not is_out)).set_delay(0.6 + randf() * 1.6)


func _fidget() -> void:
	var house := HauntedHouse.of(self)
	if house.is_at_peace() or house.distance(global_position) > 14.0 or randf() > 0.25:
		return
	draw_out(not is_out, 0.7)
