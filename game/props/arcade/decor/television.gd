extends ArcadeStock
## The collector's own set. Take a cartridge from the rack, push it into the
## Halfmoon, and play it on the television. The cartridge left in it is saved.

const TUBE := Vector3(-0.505, 0.77, 0.234) # The middle of the picture.
const PICTURE := Vector2(0.44, 0.33)
const CONSOLE := Vector3(0.31, 0.462, 0.03)
const RACK := Vector3(0.71, 0.462, 0.0)
const SPOTS := 6
const DEAD_SECONDS := 2.4

## The game in the slot, or "".
var inside := "night_watch"
var is_on := true
var screen: TVScreen

var _slot: Interactable
var _power: Interactable
var _plugged: Node3D
var _knob: Node3D
var _eye: MeshInstance3D
var _glow: OmniLight3D
var _roll: MeshInstance3D
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in ArcadeMemories.PLAYABLE.size():
		var at := RACK + Vector3(-0.063 + (i % 2) * 0.126, 0.02 + (i / 2) * 0.1, 0.075 - (i / 2) * 0.062)
		Cartridges.add_to(self, ArcadeMemories.PLAYABLE[i], Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-10)), at))
	stack()
	_model()
	await FloorManager.breathe(self)
	_knob = pivot(Vector3(-0.158, 0.905, 0.202))
	var kit := ModelKit.new()
	kit.rod(0.021, 0.02, Vector3.ZERO, "#c3c0b4", Vector3(90, 0, 0), ModelKit.Look.METAL, 0.019, 20)
	kit.box(Vector3(0.007, 0.04, 0.012), Vector3(0, 0, 0.014), "#2a241c", 0.003)
	kit.finish(_knob, 12.0)
	_glow = lamp(TUBE + Vector3(0, -0.05, 0.4), Color("9fc4ff"), 0.0, 2.6)
	kit = ModelKit.new()
	kit.ball(Vector3.ONE * 0.008, Vector3.ZERO, "#ff5a30", Vector3.ZERO, ModelKit.Look.GLOW, 8)
	_eye = kit.finish(self, 12.0)
	_eye.position = CONSOLE + Vector3(0.16, 0.036, 0.139)
	_slot = handle("", Vector3(0.36, 0.13, 0.27), CONSOLE + Vector3(0, 0.07, 0), _use_slot)
	_power = handle("", Vector3(0.09, 0.09, 0.06), _knob.position + Vector3(0, 0, 0.01), _use_power)
	_settle()


func capture() -> Dictionary:
	return {"inside": inside, "on": is_on}


func restore(state: Dictionary) -> void:
	var game := String(state.get("inside", inside))
	inside = game if ArcadeMemories.games().has(game) else ""
	is_on = bool(state.get("on", is_on))
	_settle()


## Pushes a game in and starts it.
func insert(game: String) -> void:
	inside = game
	sound("museum_press_click", CONSOLE, -2.0, 0.8)
	_settle()
	_plugged.position.y += 0.1
	_restart_tween()
	_tween.tween_property(_plugged, "position:y", CONSOLE.y + HomeSystems.HALFMOON_SLOT.y, 0.22).set_trans(Tween.TRANS_BACK)
	if is_on and screen == null:
		_fail_to_start()


## Takes the cartridge out, or nothing if the slot is empty.
func eject() -> String:
	var game := inside
	inside = ""
	_settle()
	sound("museum_press_click", CONSOLE, -4.0, 1.2)
	return game


func _use_slot(player: Player) -> void:
	var hands := Hands.of(player)
	var wanted := Cartridges.carried(self)
	if wanted.is_empty():
		if inside.is_empty():
			Captions.say(self, "It wants a cartridge.")
		else:
			var game := eject()
			hands.take(hold(_piece_for(game)))
		return
	hands.discard()
	if not inside.is_empty():
		_return(eject())
	insert(wanted)


func _use_power(_player: Player) -> void:
	is_on = not is_on
	sound("switch", _knob.position, -6.0)
	_settle()


## Cartridges from the big shelves are not in this rack, so one is made for the hand.
func _piece_for(game: String) -> Piece:
	var known := find_piece(StringName(Cartridges.ID + game))
	if known != null:
		return known
	var piece := Piece.new()
	piece.id = StringName(Cartridges.ID + game)
	piece.title = ArcadeMemories.title(game) + " cartridge"
	piece.size = HomeSystems.CART
	piece.make = func(kit: ModelKit) -> void: HomeSystems.cartridge(kit, game)
	return piece


## Puts a cartridge back in whichever rack on this floor it came from.
func _return(game: String) -> void:
	for node: Node in get_tree().get_nodes_in_group(GROUP):
		(node as ArcadeStock).bring_back(StringName(Cartridges.ID + game))


## Makes everything match `inside` and `is_on`.
func _settle() -> void:
	_restart_tween()
	if screen != null:
		remove_child(screen) # At once, so that the next one can have its name, which its scores are saved under.
		screen.queue_free()
		screen = null
	if _plugged != null:
		_plugged.queue_free()
		_plugged = null
	if _roll != null:
		_roll.queue_free()
		_roll = null
	if not inside.is_empty():
		for node: Node in get_tree().get_nodes_in_group(GROUP):
			(node as ArcadeStock).mark_out(StringName(Cartridges.ID + inside))
		_plugged = pivot(CONSOLE + HomeSystems.HALFMOON_SLOT)
		var kit := ModelKit.new()
		HomeSystems.cartridge(kit, inside)
		kit.finish(_plugged)
		Blocks.light_from_probes(_plugged)
	if is_on and inside in ArcadeMemories.PLAYABLE:
		screen = TVScreen.new()
		screen.name = "Screen"
		screen.machine = inside
		var shape := _shape_of(inside)
		screen.screen_size = Vector2(PICTURE.x, PICTURE.x / shape) if shape > PICTURE.aspect() else Vector2(PICTURE.y * shape, PICTURE.y)
		screen.position = TUBE + Vector3(0, 0, 0.003)
		add_child(screen)
	_slot.prompt = "Push in a cartridge" if inside.is_empty() else "Take out " + ArcadeMemories.title(inside)
	_power.prompt = "Turn off the television" if is_on else "Turn on the television"
	_knob.rotation.z = 0.0 if is_on else deg_to_rad(-70)
	_eye.visible = is_on
	_glow.visible = screen != null
	_glow.light_energy = 0.9


func _shape_of(game_id: String) -> float:
	var game := ArcadeMachines.make_game(game_id)
	game._setup()
	var shape := float(game.size.x) / game.size.y
	game.free()
	return shape


## A cartridge from the shelves shows its title, rolls over and dies. One made
## for another machine does not get that far.
func _fail_to_start() -> void:
	var made_for: String = {"Tin Robot": "TR-8", "Kestrel": "Kestrel 16"}.get(ArcadeMemories.game(inside).get("maker", ""), "")
	if not made_for.is_empty():
		Captions.say(self, "It fits, and nothing happens. That one was made for the %s." % made_for)
		return
	var kit := ModelKit.new()
	kit.art("label/" + inside, PICTURE.y * 0.96, Vector3.ZERO, Vector3.ZERO, 1.0)
	_roll = kit.finish(self)
	_roll.position = TUBE + Vector3(0, 0, 0.003)
	_glow.visible = true
	_tween.tween_interval(DEAD_SECONDS)
	_tween.tween_property(_roll, "scale:y", 0.01, 0.12)
	_tween.tween_callback(func() -> void:
		_roll.hide()
		_glow.hide()
		sound("click", TUBE, -8.0)
		Captions.say(self, "The title comes up, and the picture folds. That one is only for the shelf."))


func _restart_tween() -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(0.01) # A tween may not be empty.


func _model() -> void:
	var kit := ModelKit.new()
	const WOOD := "#5a3a22"
	kit.place = Transform3D(Basis.IDENTITY, Vector3(-0.42, 0.462, 0))
	kit.box(Vector3(0.76, 0.5, 0.36), Vector3(0, 0.29, 0.0), WOOD, 0.022, Vector3.ZERO, ModelKit.Look.GLOSS)
	kit.box(Vector3(0.52, 0.36, 0.14), Vector3(-0.03, 0.28, -0.2), "#1b1815", 0.05) # The tube's back.
	kit.box(Vector3(0.716, 0.456, 0.03), Vector3(0, 0.29, 0.172), "#24211d", 0.012)
	for x: float in [-0.31, 0.31]:
		kit.rod(0.014, 0.05, Vector3(x, 0.02, 0.12), "#1b1815", Vector3.ZERO, ModelKit.Look.MATTE, 0.02)
		kit.rod(0.014, 0.05, Vector3(x, 0.02, -0.12), "#1b1815", Vector3.ZERO, ModelKit.Look.MATTE, 0.02)
	# The picture sits in a deep bright lip.
	var middle := Vector3(-0.085, 0.308, 0.0)
	kit.box(Vector3(PICTURE.x + 0.06, PICTURE.y + 0.06, 0.03), middle + Vector3(0, 0, 0.18), "#b8b3a6", 0.014, Vector3.ZERO, ModelKit.Look.METAL)
	kit.box(Vector3(PICTURE.x + 0.045, PICTURE.y + 0.045, 0.03), middle + Vector3(0, 0, 0.183), "#100f0e", 0.012)
	kit.box(Vector3(PICTURE.x + 0.02, PICTURE.y + 0.02, 0.05), middle + Vector3(0, 0, 0.2085), "#0b0e10", 0.024, Vector3.ZERO, ModelKit.Look.GLOSS)
	var panel := Vector3(0.262, 0.29, 0.0) # Knobs above, speaker below.
	kit.box(Vector3(0.15, 0.42, 0.01), panel + Vector3(0, 0, 0.188), "#b8b3a6", 0.004, Vector3.ZERO, ModelKit.Look.METAL)
	for y: float in [0.443, 0.346]:
		kit.rod(0.038, 0.008, Vector3(0.262, y, 0.194), "#1b1815", Vector3(90, 0, 0), ModelKit.Look.GLOSS, -1.0, 28)
	for i: int in 12:
		var turn := TAU * i / 12.0
		kit.box(Vector3(0.002, 0.007, 0.001), Vector3(0.262 + sin(turn) * 0.032, 0.346 + cos(turn) * 0.032, 0.1985), "#e6dfcb", 0.0, Vector3(0, 0, -rad_to_deg(turn)))
	kit.rod(0.02, 0.022, Vector3(0.262, 0.346, 0.206), "#c3c0b4", Vector3(90, 0, 0), ModelKit.Look.METAL, 0.018, 20)
	kit.box(Vector3(0.006, 0.036, 0.008), Vector3(0.262, 0.346, 0.219), "#2a241c", 0.002, Vector3(0, 0, 40))
	for i: int in 11:
		kit.box(Vector3(0.118, 0.006, 0.006), Vector3(0.262, 0.115 + i * 0.0145, 0.195), "#24211d", 0.002)
	# Rabbit ears, one with foil on it.
	kit.lathe([Vector2(0.06, 0), Vector2(0.055, 0.012), Vector2(0.03, 0.026), Vector2(0, 0.03)], Vector3(0.05, 0.54, -0.04), "#24211d", Vector3.ZERO, ModelKit.Look.GLOSS)
	for ear: Vector3 in [Vector3(-0.17, 1.0, -0.06), Vector3(0.24, 0.94, -0.02)]:
		kit.tube([Vector3(0.05, 0.56, -0.04), ear], 0.0028, "#d5d8dc", ModelKit.Look.METAL)
		kit.ball(Vector3.ONE * 0.011, ear, "#d5d8dc", Vector3.ZERO, ModelKit.Look.METAL, 8)
	kit.ball(Vector3(0.03, 0.05, 0.026), Vector3(0.212, 0.885, -0.023), "#dfe3e6", Vector3(0, 0, -27), ModelKit.Look.METAL, 6)
	kit.place = Transform3D(Basis.IDENTITY, CONSOLE)
	HomeSystems.halfmoon(kit)
	# A stepped wooden rack for the cartridges.
	kit.place = Transform3D(Basis.IDENTITY, RACK)
	for row: int in 3:
		kit.box(Vector3(0.27, 0.02 + row * 0.1, 0.06), Vector3(0, 0.01 + row * 0.05, 0.075 - row * 0.062), WOOD, 0.003)
		kit.box(Vector3(0.27, 0.012, 0.006), Vector3(0, 0.024 + row * 0.1, 0.102 - row * 0.062), WOOD, 0.002)
	kit.box(Vector3(0.27, 0.33, 0.012), Vector3(0, 0.165, -0.086), WOOD, 0.003)
	# One stick on the rug, the other wound up beside the set.
	kit.place = Transform3D(Basis(Vector3.UP, deg_to_rad(-18)), Vector3(-0.1, 0.012, 1.15))
	HomeSystems.halfmoon_stick(kit)
	kit.place = Transform3D.IDENTITY
	kit.cable([CONSOLE + Vector3(-0.13, 0.021, 0.153), CONSOLE + Vector3(-0.14, 0.004, 0.2), Vector3(0.155, 0.4, 0.268), Vector3(0.12, 0.16, 0.285), Vector3(0.1, 0.014, 0.38),
			Vector3(0.24, 0.014, 0.6), Vector3(0.05, 0.014, 0.8), Vector3(-0.12, 0.014, 0.95), Vector3(-0.115, 0.022, 1.095)], 0.0035, "#16130f")
	kit.cable([CONSOLE + Vector3(-0.1, 0.03, -0.15), CONSOLE + Vector3(-0.2, 0.006, -0.19), Vector3(-0.1, 0.5, -0.2), Vector3(-0.2, 0.6, -0.2)], 0.0035, "#16130f")
	kit.finish(self)
	words("Halfmoon", 0.03, CONSOLE + Vector3(0, 0.0352, 0.1335), Color("4a2f1e"), "script").rotation_degrees = Vector3(-74, 0, 0)
