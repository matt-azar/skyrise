class_name Rome
extends Node
## What the parts of the Julius Caesar floor share: the words of the play, which of its
## scenes the player has been through, the weather, and news that one part has for
## another. It lives in floors/julius_caesar/floor.tscn.
##
## Nobody is here. The play goes on in voices, and the player does what the scenes leave
## to be done, in any order. Keep long-lived state in `memory`, which is saved. It is
## filled in after every prop's _ready, so wait for `restored` before relying on it.

## Something happened that other parts may care about, such as "speech" {"side": "antony"}.
signal news(what: StringName, about: Dictionary)
signal restored
## A scene was played, for the first time or again.
signal played(scene: String)
## The storm grew or died down. 0 is a clear night, 1 the night before the Ides.
signal weather_changed(storm: float)
## Lightning, `strength` from 0 to 1. The thunder comes by itself.
signal lightning(strength: float)

const GROUP := &"julius_caesar"
const FLOOR := "res://data/floors/julius_caesar.json"
const PLAY := "res://data/julius_caesar/play.json"
## The play's eighteen scenes, and what each is called on the playbill.
const SCENES: Dictionary[String, String] = {
	"1.1": "The Cobbler's Holiday",
	"1.2": "A Crown, Thrice",
	"1.3": "A Tempest Dropping Fire",
	"2.1": "Brutus in His Orchard",
	"2.2": "Calpurnia's Dream",
	"2.3": "Artemidorus Waits",
	"2.4": "Portia at the Door",
	"3.1": "The Capitol",
	"3.2": "Lend Me Your Ears",
	"3.3": "Cinna the Poet",
	"4.1": "These Many Shall Die",
	"4.2": "Outside the Tent",
	"4.3": "The Ghost",
	"5.1": "Words Before Blows",
	"5.2": "Ride, Messala",
	"5.3": "Pindarus on the Hill",
	"5.4": "I Am Brutus",
	"5.5": "The Rock",
}
const CALM := 0.25 # Below this there is no thunder.
const FLASH_LIGHT := 1.6

var memory: Dictionary = {}
var is_restored := false
var storm := 0.7

var _rooms: Array = []
var _skies: Array[ShaderMaterial] = []
var _bolt: OmniLight3D
var _next_bolt := 20.0
var _tween: Tween

static var _scenes: Dictionary[String, Dictionary] = {}


## The floor a node is part of, or null, such as in a test of one prop.
static func of(node: Node) -> Rome:
	return node.get_tree().get_first_node_in_group(GROUP) as Rome if node.is_inside_tree() else null


## Marks a scene of the play as played, once its activity is finished. `id` is a key of SCENES.
static func play(from: Node, id: String) -> void:
	var rome := of(from)
	if rome == null:
		return
	if not SCENES.has(id):
		push_error("The play has no scene " + id)
		return
	var first := not rome.has_played(id)
	var counts: Dictionary = rome.memory.get_or_add("scenes", {})
	counts[id] = int(counts.get(id, 0)) + 1
	if first:
		Captions.say(from, "Act %s, scene %s: %s. %d of 18." % [id[0], id[2], SCENES[id], rome.count_played()], 4.0)
	Facts.put("julius_caesar_scenes", rome.count_played())
	rome.played.emit(id)


## The speeches of a scene, each [who, words]. A stage direction has nobody. Verse
## keeps its lines apart with line breaks.
static func speeches(id: String) -> Array:
	if _scenes.is_empty():
		for scene: Dictionary in Building.read_json(PLAY).scenes:
			_scenes[scene.id] = scene
	return _scenes[id].speeches


func _enter_tree() -> void:
	add_to_group(GROUP)


func _ready() -> void:
	add_to_group(FloorManager.PERSIST)
	_rooms = Building.read_json(FLOOR).rooms
	for id: String in ["rome_sky", "rome_horizon"]:
		_skies.append(Blocks.material(id) as ShaderMaterial)
	_show_flash(0.0)
	_bolt = OmniLight3D.new()
	_bolt.light_color = Color("c4d4ff")
	_bolt.omni_range = 16.0
	_bolt.omni_attenuation = 0.7
	_bolt.light_specular = 0.1
	_bolt.light_bake_mode = Light3D.BAKE_DISABLED
	_bolt.visible = false
	add_child(_bolt)
	_show_weather()
	FloorManager.when_complete(_start)


func _start() -> void:
	if not is_restored: # Nothing was saved yet.
		is_restored = true
		restored.emit()


func _process(delta: float) -> void:
	_next_bolt -= delta
	if _next_bolt <= 0.0:
		_next_bolt = randf_range(22.0, 60.0) / maxf(storm, 0.3)
		if storm > CALM:
			strike(randf_range(0.3, 0.8) * storm)


func capture() -> Variant:
	memory["storm"] = storm
	return memory


func restore(state: Variant) -> void:
	memory = (state as Dictionary).duplicate(true)
	storm = clampf(float(memory.get("storm", storm)), 0.0, 1.0)
	_show_weather()
	is_restored = true
	restored.emit()
	weather_changed.emit(storm)


func tell(what: StringName, about: Dictionary = {}) -> void:
	news.emit(what, about)


func has_played(id: String) -> bool:
	return times_played(id) > 0


func times_played(id: String) -> int:
	return int((memory.get("scenes", {}) as Dictionary).get(id, 0))


func count_played() -> int:
	return (memory.get("scenes", {}) as Dictionary).size()


func set_storm(to: float) -> void:
	storm = clampf(to, 0.0, 1.0)
	_show_weather()
	weather_changed.emit(storm)


## One flash, and its thunder. Out of doors it lights the ground around the player.
func strike(strength: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var here := player.global_position
	var spot := Vector2(here.x, here.z) + Vector2.from_angle(randf() * TAU) * randf_range(2.0, 14.0)
	for sky: ShaderMaterial in _skies:
		sky.set_shader_parameter(&"flash_at", spot)
	_bolt.global_position = Vector3(here.x + (spot.x - here.x) * 0.3, here.y + 3.4, here.z + (spot.y - here.z) * 0.3)
	_bolt.visible = is_outdoors()
	if _tween != null:
		_tween.kill()
	_tween = create_tween() # One soft swell each time, never a flicker.
	_tween.tween_method(_show_flash, 0.0, strength, 0.12)
	_tween.tween_method(_show_flash, strength, 0.0, 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_callback(func() -> void: _bolt.visible = false)
	lightning.emit(strength)
	await get_tree().create_timer(lerpf(2.6, 0.25, strength), false).timeout
	if is_instance_valid(player) and player.is_inside_tree():
		Sounds.play(player, "rome_thunder_%d" % randi_range(1, 3), Vector3(randf_range(-6, 6), 4, randf_range(-6, 6)), lerpf(-20.0, -5.0, strength), randf_range(0.9, 1.1))


## The id of the room the player is in, from data/floors/julius_caesar.json, or "".
func player_place() -> String:
	return String(_room().get("id", ""))


## True under the painted sky.
func is_outdoors() -> bool:
	return String(_room().get("ceiling", "")) in ["rome_sky", "none"]


## True if the player could see a change at this point.
func is_watched(point: Vector3) -> bool:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not camera.is_position_in_frustum(point):
		return false
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, point, 1)
	var hit := camera.get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or (hit.position as Vector3).distance_to(point) < 0.8


## Calls `action` once, as soon as nobody could see `at`, a point from the prop.
func when_unseen(prop: Node3D, at: Vector3, action: Callable) -> void:
	while is_instance_valid(prop) and prop.is_inside_tree():
		if not is_watched(prop.to_global(at)):
			action.call()
			return
		await get_tree().create_timer(0.3, false).timeout


func _exit_tree() -> void:
	_show_flash(0.0) # The skies outlive this floor.


func _room() -> Dictionary:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return {}
	var at := (get_parent() as Node3D).to_local(player.global_position)
	for room: Dictionary in _rooms:
		var up := at.y - 4.0 * int(room.get("storey", 0))
		if up > -0.6 and up < 3.4 and Rect2(room.rect[0], room.rect[1], room.rect[2] - room.rect[0], room.rect[3] - room.rect[1]).has_point(Vector2(at.x, at.z)):
			return room
	return {}


func _show_weather() -> void:
	for sky: ShaderMaterial in _skies:
		sky.set_shader_parameter(&"storm", storm)


func _show_flash(amount: float) -> void:
	for sky: ShaderMaterial in _skies:
		sky.set_shader_parameter(&"flash", amount)
	if _bolt != null:
		_bolt.light_energy = amount * FLASH_LIGHT
