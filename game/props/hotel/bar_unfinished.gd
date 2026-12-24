extends Prop
## A drink somebody has started, in front of the warm stool. The ice never
## melts, and it is never quite the same drink.

const DRINKS: Array[Dictionary] = [
	{"name": "Somebody's drink", "color": "#8a3a14", "level": 0.45, "line": "Rye, sweet vermouth. Whoever it is, you would get along."},
	{"name": "Somebody's drink", "color": "#8a3a14", "level": 0.3, "line": "The same again. A little less of it this time."},
	{"name": "Somebody's drink", "color": "#8a3a14", "level": 0.62, "line": "Poured a moment ago."},
]

var _glass: HotelGlass
var _handle: Interactable
var _times := 0
var _waiting := false


func _ready() -> void:
	cylinder(0.047, 0.003, Vector3(0, 0.0015, 0), "#e8dcc0 r0.9")
	_handle = handle("Take somebody's drink", Vector3(0.1, 0.14, 0.1), Vector3(0, 0.07, 0), _take)
	_set_down()


func _set_down() -> void:
	var facts := DRINKS[mini(_times, DRINKS.size() - 1)]
	_glass = HotelGlass.new("rocks")
	add_child(_glass)
	_glass.position.y = 0.003
	_glass.set_ice(2)
	_glass.fill(facts.level, Color(String(facts.color)))
	_handle.enabled = true
	Blocks.light_from_probes(self)


func _take(player: Player) -> void:
	var facts := DRINKS[mini(_times, DRINKS.size() - 1)]
	_times += 1
	_handle.enabled = false
	remove_child(_glass)
	_glass.transform = Transform3D.IDENTITY
	HotelGlass.hand_over(player, _glass, facts.name, facts.line, Color(String(facts.color)), 0.4)
	_glass = null
	if not _waiting:
		_replace_unseen()


## Another one stands there once the player has looked away for a while.
func _replace_unseen() -> void:
	_waiting = true
	var away := 0.0
	while away < 6.0:
		await get_tree().create_timer(0.5, false).timeout
		if not is_inside_tree():
			return
		var hotel := Hotel.of(self)
		away = 0.0 if hotel != null and hotel.is_watched(global_position + Vector3.UP * 0.06) else away + 0.5
	_waiting = false
	_set_down()
	sound("ice_drop", Vector3.ZERO, -26.0)
