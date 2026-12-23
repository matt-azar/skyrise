class_name GreenhouseThirst
extends Interactable
## Something that can be watered with the can, and does something else when the
## player is not carrying one with water in it. Give it a collision shape.
##
##   var touch := GreenhouseThirst.new("fern", "Read label", _read)
##   touch.watered.connect(_perk_up)

signal watered

const SIP := 0.2

## What it is called: "Water the fern".
var noun := ""
## Times it was watered since the player came to this floor.
var waterings := 0
## How often it can be watered before it has had its fill.
var enough := 3

var _otherwise := ""
var _action: Callable


func _init(new_noun: String, otherwise: String, action: Callable) -> void:
	super()
	noun = new_noun
	_otherwise = otherwise
	_action = action
	prompt = otherwise
	used.connect(_touched)


func _ready() -> void:
	add_to_group(&"greenhouse_thirsty")
	var watch := GreenhouseCanWatch.of(self)
	watch.changed.connect(_describe)
	_describe(watch.pouring)


func _describe(pouring: bool) -> void:
	var thirsty := pouring and waterings < enough
	prompt = "Water the " + noun if thirsty else _otherwise
	# The can looks for this when F is pressed. See GreenhouseCan.
	if thirsty:
		set_meta(&"greenhouse_water", water)
	elif has_meta(&"greenhouse_water"):
		remove_meta(&"greenhouse_water")


func _touched(player: Player) -> void:
	var can := GreenhouseCanWatch.can(self)
	if can == null or waterings >= enough:
		_action.call(player)
	elif can.on_use.is_valid() and player != null and player.target == self and has_meta(&"greenhouse_water"):
		can.on_use.call(player) # It tips, pours and calls water().
	else:
		can.data["water"] = maxf(float(can.data["water"]) - SIP, 0.0)
		water(player)


## Water has reached the roots.
func water(player: Player) -> void:
	if waterings >= enough:
		return
	waterings += 1
	var garden := Garden.of(self)
	garden.put(&"watered", int(garden.value(&"watered", 0)) + 1)
	Sounds.play(self, "greenhouse_plant_drops", Vector3.ZERO, -6.0, randf_range(0.92, 1.08))
	if player != null:
		Hands.of(player).describe()
	if waterings >= enough:
		Captions.say(self, "The %s has had enough." % noun)
	var watch := GreenhouseCanWatch.of(self)
	watch.look()
	_describe(watch.pouring)
	watered.emit()
