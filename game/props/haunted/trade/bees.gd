extends HauntedCasket
## The coffin that hums. Adelaide keeps bees in it, and bees must be told when
## somebody in the family is at rest. It is locked until Josiah is.

const HUM := -19.0

var _hum: AudioStreamPlayer3D
var _bees: Array[Node3D] = []
var _clock := 0.0


func _ready() -> void:
	super()
	var hive := pivot(Vector3(0, 0.13, 0.05), coffin)
	hive.rotation.x = -PI / 2.0 # Upright, as the coffin stands.
	hive.position = Vector3(0, 0.2, 0.42)
	for i: int in 9: # A straw skep.
		var t := i / 8.0
		var wide := 0.16 * sqrt(maxf(1.0 - pow(t, 2.4), 0.03))
		var ring: Array[Vector3] = []
		for k: int in 17:
			ring.append(Vector3(cos(TAU * k / 16.0) * wide, i * 0.036, sin(TAU * k / 16.0) * wide * 0.8))
		tube(ring, 0.022, "#a98c4e r0.95", hive)
	cylinder(0.022, 0.01, Vector3(0, 0.05, 0.145), "#120d08 r1", hive).rotation.x = PI / 2.0
	HauntedJoin.merge(hive)
	handle("Tell the bees", Vector3(0.5, 0.2, 0.6), Vector3(0, 0.25, 0.35), func(_by: Player) -> void: tell_bees(), coffin)
	for i: int in 7:
		var bee := ball(0.006, Vector3.ZERO, "#1c1408 r0.6", coffin)
		bee.visibility_range_end = 5.0
		_bees.append(bee)
	_hum = loop("loop_haunted_trade_bees", Vector3(0, 1.0, 0.2), HUM, 9.0)
	_hum.play()
	set_process(true)


func is_unlocked() -> bool:
	var house := HauntedHouse.of(self)
	return house != null and house.is_rested("josiah")


func swing(now: bool, heard := true) -> void:
	if now and not is_unlocked() and heard:
		sound("haunted_trade_locked", Vector3(0, 1.1, 0.3), -6.0)
		Captions.say(self, "Locked. The humming stops to listen, and goes on.")
		_pause(1.5)
		return
	super(now, heard)


func _refuse() -> void:
	tell_bees()


## Tells them about someone they have not heard about yet.
func tell_bees() -> void:
	var house := HauntedHouse.of(self)
	if house == null or not is_open:
		return
	var told: Array = house.memory.get_or_add("bees_told", [])
	for id: String in house.memory.get("rested", []):
		if id in told:
			continue
		told.append(id)
		Captions.say(self, "You tell the bees that %s is at rest. They are quiet for a moment. Then they go on, a little lower." % HauntedHouse.spirit(id).name, 6.0)
		_pause(3.5)
		house.tell(&"bees", {"spirit": id})
		return
	Captions.say(self, "You have nothing new to tell them. They are polite about it.")


func _pause(seconds: float) -> void:
	var tween := create_tween()
	tween.tween_property(_hum, ^"volume_db", -60.0, 0.25)
	tween.tween_interval(seconds)
	tween.tween_property(_hum, ^"volume_db", HUM, 1.8)


func _process(delta: float) -> void:
	_clock += delta
	var is_shown := _open > 0.05
	for i: int in _bees.size():
		_bees[i].visible = is_shown
		if is_shown:
			var t := _clock * (1.1 + i * 0.17) + i * 2.0
			_bees[i].position = Vector3(sin(t * 1.3) * 0.2, 0.34 + sin(t * 2.1) * 0.08, 0.3 + cos(t * 0.9) * 0.3)
