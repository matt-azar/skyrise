class_name CasinoSlotsCounter
extends Prop
## The coin counting machine. Pour a cup of coins in the hopper and it counts them out loud.
## The chips were the player's all along, but a full cup earns a little extra.

const BONUS := 10

var counted := 0 # Coins it has counted in all.
var counting := false

var _dial: Label3D
var _drum: Node3D
var _left := 0.0
var _seconds := 1.0
var _cup := 0
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	_drum = pivot(Vector3(0, 1.36, 0.0))
	var plate := cylinder(0.15, 0.012, Vector3.ZERO, "chrome", _drum)
	plate.position.y = 0.0
	for i: int in 6:
		var way := Vector2.from_angle(TAU * i / 6.0) * 0.095
		cylinder(0.026, 0.004, Vector3(way.x, 0.007, way.y), "#17130f r0.5", _drum)
	_dial = words("0", 0.085, Vector3(0, 1.115, 0.2035), Color("ffd68a"), "sign")
	_hum = loop("loop_casino_slots_count", Vector3(0, 1.3, 0), -4.0)
	handle("Pour in the coins", Vector3(0.5, 0.55, 0.42), Vector3(0, 1.2, 0.02), _pour)
	remember()
	set_process(false)


func _pour(_player: Player) -> void:
	if counting:
		return
	var cup := Hands.carried(self) as CasinoSlotsCup
	if cup == null:
		Captions.say(self, "It counts coins. The cups are at the change booth.")
		return
	if cup.coins == 0:
		Captions.say(self, "The cup is empty. The machines have a cure for that.")
		return
	_cup = cup.pour_out()
	counting = true
	_seconds = clampf(_cup / 30.0, 1.2, 5.0)
	_left = _seconds
	sound("casino_slots_payout", Vector3(0, 1.35, 0), -4.0, 1.1)
	_hum.play()
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	_drum.rotate_y(delta * 9.0)
	_dial.text = str(roundi(_cup * (1.0 - maxf(_left, 0.0) / _seconds)))
	if _left > 0.0:
		return
	set_process(false)
	counting = false
	_hum.stop()
	counted += _cup
	sound("desk_bell", Vector3(0, 1.2, 0), -10.0, 1.2)
	fact("casino_slots_counter")
	if _cup >= CasinoSlotsCup.FULL:
		Casino.pay(self, BONUS)
		Captions.say(self, "%d coins, all yours already. A full cup earns %d chips more." % [_cup, BONUS], 5.0)
	else:
		Captions.say(self, "%d coin%s, already on your side of the book. A full cup is %d." % [_cup, "" if _cup == 1 else "s", CasinoSlotsCup.FULL], 5.0)


func capture() -> Dictionary:
	return {"counted": counted}


func restore(state: Dictionary) -> void:
	counted = int(state.get("counted", 0))
