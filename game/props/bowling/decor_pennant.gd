extends Prop
## A felt pennant. The letters shrink toward the tip.

const LENGTH := 0.92
const HEIGHT := 0.38

@export var team := "Pin Pals"
@export var felt := "#d4622a"
@export var trim := "#efe2c6"
@export var says := ""


func _ready() -> void:
	var made := BowlingAssembly.new()
	var left := -LENGTH / 2.0
	var middle := HEIGHT / 2.0
	made.prism(PackedVector2Array([Vector2(left, 0), Vector2(-left, middle), Vector2(left, HEIGHT)]), 0.006, Vector3(0, 0, 0.004), felt + " r0.95")
	made.box(Vector3(0.05, HEIGHT + 0.012, 0.009), Vector3(left, middle, 0.006), trim + " r0.95")
	for side: float in [-1.0, 1.0]: # Ties
		made.box(Vector3(0.09, 0.012, 0.004), Vector3(left - 0.05, middle + side * (middle - 0.03), 0.006), trim + " r0.95", Vector3(0, 0, side * 24.0))
	made.cylinder(0.008, 0.008, Vector3(-left - 0.02, middle, 0.01), "#b08a3c r0.28 m1", Vector3(90, 0, 0), 10)
	# Each letter takes room in step with its height.
	var name_ := team.to_upper()
	var x := left + 0.06
	var step := (LENGTH * 0.72) / name_.length()
	for i: int in name_.length():
		var share := lerpf(1.35, 0.65, float(i) / maxf(name_.length() - 1, 1.0))
		x += step * share / 2.0
		var room := HEIGHT * (0.5 - x / LENGTH) # How tall the felt is here
		if name_[i] != " ":
			made.text(name_[i], minf(room * 0.56, step * share * 1.75), Vector3(x, middle, 0.0085), trim + " r0.95", "bold")
		x += step * share / 2.0
	part(made.build(), Vector3.ZERO)
	if not says.is_empty():
		handle("Read the pennant", Vector3(LENGTH, HEIGHT, 0.03), Vector3(0, middle, 0.015), func(_player: Player) -> void: Captions.say(self, says))
