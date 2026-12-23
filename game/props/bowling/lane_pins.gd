class_name BowlingPins
extends Node3D
## Ten pins. They stand frozen, which costs nothing, until a ball comes near.

signal knocked(at: Vector3, speed: float)

const STANDING := 0.9 # How upright a pin is that still counts.

## By pin number, counting from 0. Null where the pin is off the deck.
var pins: Array[BowlingPin] = []
var awake := false


func _init() -> void:
	name = "Pins"
	for i: int in 10:
		var pin := BowlingPin.new()
		pin.number = i + 1
		pin.name = "Pin%d" % pin.number
		pins.append(pin)
		add_child(pin)
		pin.position = BowlingPlay.spot(pin.number)
		pin.knocked.connect(knocked.emit)


## Stands the given pins on their spots and takes the others away.
func rack(numbers: Array[int]) -> void:
	awake = false
	for pin: BowlingPin in pins:
		pin.freeze = true
		pin.transform = Transform3D(Basis.IDENTITY, BowlingPlay.spot(pin.number))
		pin.set_out(pin.number in numbers)


func wake() -> void:
	if awake:
		return
	awake = true
	for pin: BowlingPin in pins:
		if pin.out:
			pin.contact_monitor = true
			pin.freeze = false
			pin.linear_velocity = Vector3.ZERO
			pin.angular_velocity = Vector3.ZERO


func settle() -> void:
	awake = false
	for pin: BowlingPin in pins:
		pin.freeze = true
		pin.contact_monitor = false


func is_still() -> bool:
	for pin: BowlingPin in pins:
		if pin.out and not pin.sleeping and pin.position.z > BowlingPlay.DECK_END - 0.1 \
				and (pin.linear_velocity.length() > 0.05 or pin.angular_velocity.length() > 0.4):
			return false
	return true


func standing() -> Array[int]:
	var found: Array[int] = []
	for pin: BowlingPin in pins:
		if pin.out and pin.basis.y.y > STANDING and pin.position.y > BowlingPlay.TOP - 0.02 \
				and pin.position.y < BowlingPlay.TOP + 0.05 and pin.position.z > BowlingPlay.DECK_END - 0.03:
			found.append(pin.number)
	return found


static func everyone() -> Array[int]:
	return [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]
