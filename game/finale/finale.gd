class_name Finale
extends Node
## The end of the game: 25 levels after Dante's Divine Comedy. The Inferno goes down
## from B10 to B18, an elevator with one stop rises to Purgatorio on 80, and Paradiso
## is 87 to 95, with an elevator to the lobby. `Finale.of(node)` finds it.
##
## Each level is a floor of its own and asks for one act (FinaleAct) before its way on
## opens (FinaleGate). The gates swap the floors behind a veil of darkness, mist or
## light. Once every other floor has been visited, the question mark in the main elevator
## goes to B10. The button for B10 works from then on, and those of the other two
## entrances after the first time through. The rest never do.
##
## This is the only part of the building where story decides where the player can go.
## `./play --finale` tries it out at once, with a save of its own.

## Something happened that others may care about: &"act_done", &"lamp_out".
signal news(what: StringName)

const FIRST := -10
const BOTTOM := -18
const SHORE := 80
const MOON := 87
const LAST := 95
const ASCENT_SECONDS := 24.0 ## From the bottom of the Inferno to Purgatorio.
const VEIL_SECONDS := 0.7
const VEILS := {"inferno": Color.BLACK, "purgatorio": Color(0.66, 0.68, 0.7), "paradiso": Color(1.0, 0.97, 0.9)}
const VEIL_PITCHES := {"inferno": 0.8, "purgatorio": 1.0, "paradiso": 1.25}
const WORDS := "res://data/finale/crossings.json"
const READING_SECONDS := 2.8 # At least this long for the words between two levels.
const SAVE_TIME_EVERY := 10.0
const HEAVY := 0.62 ## How fast the player walks on the first terrace, compared to usual.
const LIGHT := 1.2 ## And once all seven marks are gone.
const LEAP := 4.2
const LEFT_BEHIND := 8.0 ## Meters to a lamp that comes back by itself once the act is done.

const OPEN := "finale:open"
const DONE := "finale:done"
const LAMP := "finale:lamp"
const LAMP_OUT := "finale:lamp_out"
const GIVEN := "finale:given_up"
const SECONDS := "floor_seconds:"

var crossing := false

var _game: Game
var _veil := ColorRect.new()
var _words := Label.new()
var _layer := CanvasLayer.new()
var _on_the_way := false # The floor that is loaded belongs to the finale.
var _spent := 0.0
var _lamp: FinaleLamp


static func of(node: Node) -> Finale:
	return node.get_tree().get_first_node_in_group(&"finale") as Finale


## The levels in the order they are walked.
static func levels() -> Array[int]:
	var result: Array[int] = []
	for entry: Dictionary in Building.finale():
		result.append(int(entry.level))
	return result


static func includes(level: int) -> bool:
	return Building.stop_at(level).has("up")


## "inferno", "purgatorio" or "paradiso", or nothing for the rest of the building.
static func realm_of(level: int) -> String:
	return String(Building.stop_at(level).floor).get_slice("_", 0) if includes(level) else ""


## Whether the main elevator stops at a level now. It always does outside the finale.
static func is_served(level: int) -> bool:
	return not includes(level) or (level == FIRST and Visited.has(FIRST)) or (level in [FIRST, SHORE, MOON] and is_done())


## Opens once every floor has been visited, on any of its storeys, and stays open even
## if the building gets new ones.
static func is_open() -> bool:
	return Facts.has(OPEN) or Building.stops().all(func(stop: Dictionary) -> bool: return Visited.has_floor(stop.floor))


## Whether the finale is the next new place, once no other floor is left.
static func is_next() -> bool:
	return Building.with_finale and is_open() and not Visited.has(FIRST)


## True from the first time the player sat down in the rose.
static func is_done() -> bool:
	return Facts.has(DONE)


static func act_is_done(level: int) -> bool:
	return is_walk(level) or Facts.has("finale:act:%d" % level)


## Whether a level is a storey of one of the new floors, which ask for nothing: the player walks
## through them by the stairs. Their elevator only waits at the far end.
static func is_walk(level: int) -> bool:
	return includes(level) and Building.stop_at(level).has("storey") or level == BOTTOM and Building.with_next


static func is_ascent(from: int, to: int) -> bool:
	return from == BOTTOM and to == SHORE


## How many of the seven marks are left on the player's hand.
static func marks() -> int:
	var left := 7
	for level: int in range(SHORE, MOON):
		if act_is_done(level):
			left -= 1
	return left


## The floors where the player has spent the most time, by id. Time was not always
## counted, so those with the most to remember come next.
static func favorites(count: int) -> Array[String]:
	var ids: Array[String] = []
	var size: Dictionary[String, int] = {}
	var floors := Save.section("floors")
	for stop: Dictionary in Building.stops():
		var id := String(stop.floor)
		if id not in ids and Visited.has_floor(id):
			ids.append(id)
			size[id] = JSON.stringify(floors.get(str(int(stop.level) - int(stop.get("storey", 0))), {})).length()
	ids.sort_custom(func(one: String, other: String) -> bool:
		var here := float(Facts.value(SECONDS + one, 0.0))
		var there := float(Facts.value(SECONDS + other, 0.0))
		return here > there if here != there else size[one] > size[other])
	return ids.slice(0, count)


## The floor given up on 84, or nothing.
static func given_up() -> String:
	return String(Facts.value(GIVEN, ""))


static func give_up(floor_id: String) -> void:
	Facts.put(GIVEN, floor_id, ["finale"])


## Someone trying out the finale has the visits and the time spent of the real game.
static func borrow_visits() -> void:
	var saved := Building.read_json("user://save.json") if FileAccess.file_exists("user://save.json") else {}
	Save.data["floors"] = saved.get("floors", {})
	var facts: Dictionary = saved.get("facts", {})
	if facts.is_empty():
		for stop: Dictionary in Building.stops():
			facts["floor_entered:%d" % int(stop.level)] = {"value": 1, "tags": ["floor_entered"]}
	Save.data["facts"] = facts
	Facts.restore(facts)
	Facts.put(OPEN, true, ["finale"])


## For pictures and frame times: a player who has been on every floor before this one, and gave one
## up if this is after 84.
static func pretend(level: int) -> void:
	var before := levels()
	for stop: Dictionary in Building.stops():
		Facts.put("floor_entered:%d" % int(stop.level), 1, ["floor_entered"])
	for one: int in before.slice(0, maxi(before.find(level), 0)):
		Facts.put("floor_entered:%d" % one, 1, ["floor_entered"])
	if level > 84 and given_up() == "":
		give_up("arcade")


func _init() -> void:
	name = "Finale"


func _ready() -> void:
	add_to_group(&"finale")
	_game = get_parent() as Game
	_layer.layer = 5
	add_child(_layer)
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.color = Color(0, 0, 0, 0)
	_veil.visible = false
	_layer.add_child(_veil)
	_words.set_anchors_preset(Control.PRESET_FULL_RECT)
	_words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_words.modulate.a = 0.0
	Lettering.apply(_words, "garamond_italic", 30, Color.WHITE)
	_layer.add_child(_words)
	_game.floors.floor_entered.connect(_on_floor_entered)
	_game.floors.changed.connect(_on_floor_changed)


func _physics_process(delta: float) -> void:
	if not _game.playing or not _game.floors.is_complete:
		return
	if _on_the_way and not is_instance_valid(_lamp) and Facts.has(LAMP) and not Facts.has(LAMP_OUT): # What it stood on is gone.
		_show_lamp()
	_spent += delta
	if _spent >= SAVE_TIME_EVERY and _game.elevator.destination == 0 and not includes(_game.floors.level):
		var id := SECONDS + String(Building.stop_at(_game.floors.level).floor)
		Facts.put(id, float(Facts.value(id, 0.0)) + _spent, ["floor_seconds"])
		_spent = 0.0
	if _on_the_way and not crossing and not _game.elevator.held and _game.elevator.visible and _is_held_at(_game.floors.level) \
			and _game.elevator.destination == 0 and not _game.elevator.passenger_in_cab() and not _game.elevator.passenger_in_doorway():
		_game.elevator.held = true


## Whether the player stands on the level that is loaded, and isn't still on the way to it.
func player_is_here() -> bool:
	return _game.playing and not crossing and _game.elevator.destination == 0


func elevator() -> Elevator:
	return _game.elevator


## The act of a level is done, so its way on opens.
func finish(level: int) -> void:
	if act_is_done(level):
		return
	Facts.put("finale:act:%d" % level, true, ["finale"])
	if level >= SHORE and level < MOON:
		_sound("finale_mark", -12.0)
	_carry_weight()
	_arrange()
	if is_instance_valid(_lamp) and _lamp.is_down() and _lamp.global_position.distance_to(_game.player.global_position) > LEFT_BEHIND:
		bring_lamp() # Many acts take the player where they can't go back from.
	news.emit(&"act_done")
	_game.store()


## The player sat down in the rose. Everything after this is as before, but for the
## three stops of the main elevator and the windows of the city.
func end() -> void:
	Facts.put(DONE, true, ["finale"])
	_arrange()


func take_lamp() -> void:
	if not Facts.has(LAMP):
		_sound("finale_lamp", -12.0)
	Facts.put(LAMP, true, ["finale"])
	_show_lamp()


## Puts the lamp back in the player's hand, wherever it stands.
func bring_lamp() -> void:
	if is_instance_valid(_lamp) and _lamp.is_down() and not _lamp.is_going_out:
		_lamp.queue_free()
		_lamp = null
		_show_lamp()


func put_out_lamp() -> void:
	Facts.put(LAMP_OUT, true, ["finale"])
	if is_instance_valid(_lamp):
		_lamp.go_out()
	news.emit(&"lamp_out")


## What the player should turn to now, or Vector3.INF. The lamp's flame leans toward it.
func focus() -> Vector3:
	var act := FinaleAct.here(self)
	if act != null and not act_is_done(_game.floors.level):
		return act.focus()
	if is_walk(_game.floors.level) and _game.floors.level != BOTTOM:
		return Vector3.INF # The stairs are in sight.
	for node: Node in get_tree().get_nodes_in_group(&"finale_gates"):
		var gate := node as FinaleGate
		if gate.is_way_on():
			return gate.global_position + Vector3.UP * 1.2
	return _game.elevator.global_position + Vector3.UP * 1.2 if _game.elevator.visible else Vector3.INF


## Takes the player to another level of the finale behind a veil. They come out of the
## gate there that leads back here.
func cross(to: int) -> void:
	if crossing:
		return
	crossing = true
	var player := _game.player
	var from := _game.floors.level
	if player.station != null:
		player.station.leave()
	player.stand()
	player.frozen = true
	_sound("finale_veil", -15.0, VEIL_PITCHES[realm_of(to)])
	await veil(1.0, VEILS[realm_of(to)])
	var since := Time.get_ticks_msec()
	_show_words(to)
	if await _game.floors.load_floor(to):
		_game.elevator.place_at(to)
		_arrange()
		_place_player(from, to)
		_game.floors.announce()
	if _words.text != "" and not Game.is_automated():
		await get_tree().create_timer(maxf(READING_SECONDS - (Time.get_ticks_msec() - since) / 1000.0, 0.01)).timeout
	create_tween().tween_property(_words, "modulate:a", 0.0, 0.4)
	player.frozen = false
	crossing = false
	await veil(0.0, _veil.color)
	_game.store()


## A sound at the player, which a change of floors does not cut off.
func _sound(id: String, volume_db: float, pitch := 1.0) -> void:
	var speaker := AudioStreamPlayer.new()
	speaker.stream = Sounds.stream(id)
	speaker.volume_db = volume_db
	speaker.pitch_scale = pitch
	speaker.finished.connect(speaker.queue_free)
	add_child(speaker)
	speaker.play()


## Fades to a color, or back from it with 0.
func veil(cover: float, color: Color, seconds := VEIL_SECONDS) -> void:
	_veil.visible = true
	_veil.color = Color(color, _veil.color.a)
	var tween := create_tween()
	tween.tween_property(_veil, "color:a", cover, seconds)
	await tween.finished
	_veil.visible = cover > 0.0


## Lines of the poem about the level ahead, while it loads. Only on the way there first.
func _show_words(level: int) -> void:
	_words.text = "" if Visited.has(level) else "\n".join(Building.read_json(WORDS).get(str(level), []))
	_words.add_theme_color_override("font_color", Color("#e9dcc6") if realm_of(level) == "inferno" else Color("#2c2a30"))
	create_tween().tween_property(_words, "modulate:a", 1.0, 0.6)


func _place_player(from: int, to: int) -> void:
	if not _has_elevator(to) and absi(levels().find(from) - levels().find(to)) != 1: # Only when trying things out.
		from = levels()[levels().find(to) - 1]
	for node: Node in get_tree().get_nodes_in_group(&"finale_gates"):
		var gate := node as FinaleGate
		if gate.leads_to == from:
			gate.receive(_game.player)
			return
	_game.player.place(Vector3(0, Building.elevation(to) + 0.03, 3.0), PI, 0.0)


## Whether the elevator's doors stay shut on a level.
func _is_held_at(level: int) -> bool:
	if not includes(level) or is_done():
		return false
	return level in [FIRST, SHORE, MOON] or not act_is_done(level) or (is_walk(level) and level != BOTTOM)


func _has_elevator(level: int) -> bool:
	return not includes(level) or is_walk(level) or level in [FIRST, BOTTOM, SHORE, MOON, LAST]


## Sets the elevator up for the level that is loaded.
func _arrange() -> void:
	var elevator := _game.elevator
	var level := _game.floors.level
	if elevator.destination != 0:
		return
	if not _has_elevator(level):
		elevator.put_away()
		return
	if not elevator.visible or (is_walk(level) and level == BOTTOM):
		elevator.place_at(level)
	var only := 0
	if level == BOTTOM or (level == SHORE and not is_done()):
		only = SHORE
	elif level == LAST:
		only = 1
	elevator.offer_only(only)
	elevator.held = _is_held_at(level) and not elevator.passenger_in_cab()
	if level in [BOTTOM, LAST] and not elevator.held:
		elevator.open_doors()


func _on_floor_entered(level: int) -> void:
	if not Building.with_finale:
		return
	_arrange()
	if is_open() and not Facts.has(OPEN):
		Facts.put(OPEN, true, ["finale"])
	if includes(level):
		_show_lamp()


func _on_floor_changed() -> void:
	_spent = 0.0
	if _game.floors.level == 0:
		return
	var was := _on_the_way
	_on_the_way = includes(_game.floors.level)
	if was or _on_the_way:
		_carry_weight()
		bring_lamp() # It doesn't stay behind on the level before.
		_show_lamp()


## The marks weigh on whoever has them, and those who lost them walk lightly.
func _carry_weight() -> void:
	var player := _game.player
	var realm := realm_of(_game.floors.level)
	var freed := 1.0 - marks() / 7.0
	player.gravity = Player.GRAVITY
	player.pace = 1.0
	player.hop = 0.0
	if realm == "purgatorio" or realm == "paradiso":
		player.pace = lerpf(HEAVY, LIGHT, freed)
		player.hop = LEAP * freed


func _show_lamp() -> void:
	var wanted := _on_the_way and Facts.has(LAMP) and not Facts.has(LAMP_OUT)
	if not is_instance_valid(_lamp):
		_lamp = null
	if wanted and _lamp == null:
		_lamp = FinaleLamp.new()
		_game.player.camera.add_child(_lamp)
	elif not wanted and _lamp != null and not _lamp.is_going_out:
		_lamp.forget()
		_lamp.queue_free()
		_lamp = null
	if _lamp != null:
		_lamp.weaken(levels().find(_game.floors.level))
