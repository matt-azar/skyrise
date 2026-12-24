class_name MobyDeepHat
extends Prop
## Ahab's slouched hat, last seen as "a minute black spot" falling into the sea.
## It is never quite where it was. There is a reason, and it has claws.

const SPOTS: Array[Vector3] = [Vector3(3.0, 0, 9.1), Vector3(10.4, 0, 7.4), Vector3(-9.6, 0, 7.2), Vector3(15.6, 0, 5.4), Vector3(-1.6, 0, 9.0)]
const EVERY := 35.0

var spot := 0

var _hat: Node3D
var _crab: Node3D
var _lift: Interactable
var _wait := EVERY
var _busy := false


func _ready() -> void:
	_hat = pivot(Vector3(0, 0.06, 0))
	MobyDeep.add(_hat, "hat", MobyDeep.thing(0.05))
	_crab = pivot(Vector3(0, 0.075, 0))
	MobyDeep.add(_crab, "crab", MobyDeep.thing(0.3))
	_crab.scale = Vector3.ONE * 0.9
	_crab.visible = false
	_lift = handle("Lift the hat", Vector3(0.5, 0.36, 0.5), Vector3(0, 0.18, 0), func(_player: Player) -> void: lift())
	remember()


func lift() -> void:
	if _busy:
		return
	_busy = true
	_crab.visible = true
	var player := MobyDeep.player_near(self)
	if player != null: # It faces whoever it is.
		var to := to_local(player.global_position)
		_crab.rotation.y = atan2(to.x, to.z)
	sound("moby_deep_crab", Vector3(0, 0.1, 0), -2.0)
	var tween := create_tween().set_trans(Tween.TRANS_BACK)
	tween.tween_property(_hat, ^"position", Vector3(-0.16, 0.42, -0.12), 0.55)
	tween.parallel().tween_property(_hat, ^"rotation:x", -0.7, 0.55)
	tween.set_trans(Tween.TRANS_SINE)
	for i: int in 3: # It does not care for this.
		tween.tween_property(_crab, ^"position:y", 0.105, 0.14)
		tween.tween_property(_crab, ^"position:y", 0.075, 0.14)
	tween.tween_interval(0.9)
	tween.tween_property(_hat, ^"position", Vector3(0, 0.06, 0), 0.4)
	tween.parallel().tween_property(_hat, ^"rotation:x", 0.0, 0.4)
	tween.tween_callback(func() -> void:
		_busy = false
		_crab.visible = false
		_wait = minf(_wait, 8.0))


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or _busy:
		return
	_wait = 3.0
	wander()


## Goes somewhere else, if nobody could see it leave or arrive.
func wander() -> bool:
	var ship := Pequod.of(self)
	var player := MobyDeep.player_near(self)
	if ship == null or player == null:
		return false
	var next := (spot + 1 + randi() % (SPOTS.size() - 1)) % SPOTS.size()
	var there := (get_parent() as Node3D).to_global(SPOTS[next])
	if there.distance_to(player.global_position) < 2.5 or ship.is_watched(global_position + Vector3.UP * 0.15) or ship.is_watched(there + Vector3.UP * 0.15):
		return false
	_go(next)
	_wait = EVERY * randf_range(0.8, 1.6)
	return true


func _go(to: int) -> void:
	spot = to
	position = SPOTS[to]
	rotation.y = to * 2.1


func capture() -> Dictionary:
	return {"spot": spot}


func restore(state: Dictionary) -> void:
	_go(clampi(int(state.get("spot", 0)), 0, SPOTS.size() - 1))
