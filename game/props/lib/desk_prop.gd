class_name LibDeskProp
extends Prop
## Base for the things on the circulation desk. A live handle's words follow what
## the player carries.

const REFRESH := 0.2
const NEAR := 4.0

var _live: Array[Array] = [] # Pairs of a handle and what tells its prompt.


## A handle whose prompt is asked for while the player is near. An empty one switches it off.
func live(prompt: Callable, size: Vector3, at: Vector3, action: Callable, parent: Node3D = self) -> Interactable:
	var made := handle("", size, at, func(player: Player) -> void:
		action.call(player)
		look_again(), parent)
	if _live.is_empty():
		var clock := Timer.new()
		clock.wait_time = REFRESH
		clock.autostart = true
		clock.timeout.connect(_look_around)
		add_child(clock)
		FloorManager.when_complete(look_again)
	_live.append([made, prompt])
	return made


func look_again() -> void:
	if not is_inside_tree():
		return
	for pair: Array in _live:
		var prompt := String((pair[1] as Callable).call())
		var made := pair[0] as Interactable
		made.enabled = not prompt.is_empty()
		made.collision_layer = Interactable.LAYER if made.enabled else 0
		if made.enabled:
			made.prompt = prompt


func _look_around() -> void:
	var player := the_player()
	if player != null and player.global_position.distance_squared_to(global_position) < NEAR * NEAR:
		look_again()


func the_player() -> Player:
	return get_tree().get_first_node_in_group(&"player") as Player


## The library's book in the player's hands, or null.
func carried_book() -> LibVolume:
	return Hands.carried(self) as LibVolume if is_inside_tree() else null


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout


## What the desk remembers, by thing: {"rings": 3, ...}. Saved with the library.
func kept() -> Dictionary:
	var library := Lanthorn.of(self)
	return library.memory.get_or_add("desk", {}) if library != null else {}


## A flat drawing, such as a card or a page, as a picture on a thing. `face` draws it.
func drawing(face: Control, size: Vector2i, parent: Node = self) -> SubViewport:
	var sheet := SubViewport.new()
	sheet.size = size
	sheet.disable_3d = true
	sheet.transparent_bg = false
	sheet.render_target_update_mode = SubViewport.UPDATE_ONCE
	face.size = size
	sheet.add_child(face)
	parent.add_child(sheet)
	return sheet


## A sheet of paper showing a drawing, facing +Z.
func sheet_of(sheet: SubViewport, size: Vector2, at: Vector3, parent: Node3D = self, glow := 0.22) -> MeshInstance3D:
	return part(LibDeskPaper.quad(sheet, size, glow), at, parent)
