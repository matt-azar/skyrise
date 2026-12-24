class_name Office80PaperProp
extends Prop
## Base for the machines and trays that hold sheets of paper. Its handles change
## their words with what the player is carrying.

const REFRESH := 0.15

## Pairs of a handle and what tells its prompt. An empty prompt switches it off.
var _live: Array[Array] = []
var _clock: Timer


## A handle whose prompt is asked for as the player comes near.
func live_handle(prompt: Callable, size: Vector3, at: Vector3, action: Callable, parent: Node3D = self) -> Interactable:
	var made := handle("", size, at, func(player: Player) -> void:
		action.call(player)
		refresh(), parent)
	_live.append([made, prompt])
	if _clock == null:
		_clock = Timer.new()
		_clock.wait_time = REFRESH
		_clock.autostart = true
		_clock.timeout.connect(_look_around)
		add_child(_clock)
		FloorManager.when_complete(refresh)
	return made


func refresh() -> void:
	for pair: Array in _live:
		var prompt := String((pair[1] as Callable).call())
		var made := pair[0] as Interactable
		made.enabled = not prompt.is_empty()
		if made.enabled:
			made.prompt = prompt


func _look_around() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player != null and player.global_position.distance_squared_to(global_position) < Office80Sheets.NEAR * Office80Sheets.NEAR:
		refresh()


## The sheet in the player's hands, or an empty dictionary.
func carried_sheet() -> Dictionary:
	return OfficePaper.sheet_of(Hands.carried(self)) if is_inside_tree() else {}


func has_sheet() -> bool:
	return not carried_sheet().is_empty()


## Takes the sheet out of the player's hands.
func take_from(player: Player) -> Dictionary:
	var sheet := OfficePaper.sheet_of(Hands.of(player).item)
	if not sheet.is_empty():
		Hands.of(player).discard()
	return sheet


func give_to(player: Player, sheet: Dictionary) -> void:
	Hands.of(player).take(Office80Sheets.hold(sheet))
	sound("page", Vector3.ZERO, -8.0, randf_range(0.95, 1.1))


func pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, false).timeout
