class_name GymOffer
extends Interactable
## Something to use whose words depend on what the player carries, such as a rack
## that says "Take" or "Put back". `ask` returns the prompt, or "" for nothing.

const NEAR := 4.0

var ask: Callable


static func add(parent: Node3D, size: Vector3, at: Vector3, ask_for: Callable, action: Callable) -> GymOffer:
	var made := GymOffer.new()
	made.ask = ask_for
	made.position = at
	parent.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.used.connect(func(player: Player) -> void:
		action.call(player)
		made.refresh())
	return made


func _ready() -> void:
	var timer := Timer.new()
	timer.wait_time = 0.15
	timer.timeout.connect(_look)
	add_child(timer)
	timer.start(randf_range(0.05, 0.15))
	refresh()


func refresh() -> void:
	prompt = String(ask.call())
	enabled = not prompt.is_empty()


func use(player: Player) -> void:
	refresh()
	super(player)


func _look() -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player != null and player.global_position.distance_squared_to(global_position) < NEAR * NEAR:
		refresh()
