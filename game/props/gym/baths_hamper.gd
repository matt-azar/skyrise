extends Prop
## Towels go in here. Look at it and throw from a few steps away, or drop them in.

const RIM := 0.78
const HALF := 0.26

var baskets := 0

var _inside := 0
var _handle: Interactable


func _ready() -> void:
	_handle = handle("Look in the hamper", Vector3(0.62, 0.5, 0.62), Vector3(0, 0.62, 0), _use)


func _process(_delta: float) -> void:
	var held := Hands.carried(self)
	_handle.prompt = "Look in the hamper" if held == null or not _is_cloth(held) else "Drop in the " + held.title.to_lower()
	if held != null and _is_cloth(held) and not held.data.has("throws"):
		held.data["throws"] = true
		var before := held.on_use
		var verb := held.verb
		held.on_use = func(by: Player) -> void:
			if _aimed(by):
				_throw(by, held)
			elif before.is_valid():
				before.call(by)
		held.verb = verb + ", or throw at the hamper"
		Hands.of(GymBaths.player_of(self)).describe()


func _is_cloth(held: Held) -> bool:
	return String(held.id) in ["gym_towel", "gym_robe"]


func _aimed(by: Player) -> bool:
	var way := global_position + Vector3.UP * RIM - by.camera.global_position
	return way.length() < 7.0 and way.normalized().dot(-by.camera.global_basis.z) > 0.93


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if hands.item != null and _is_cloth(hands.item):
		hands.discard()
		_land(0.0)
		return
	Captions.say(self, "Nine towels. One of them is still warm." if _inside == 0 else "%d towels." % (_inside + 9))


## The throw always leaves well. Whether it lands depends on the aim.
func _throw(by: Player, held: Held) -> void:
	Hands.of(by).give()
	add_child(held)
	Blocks.light_from_probes(held)
	var from := to_local(by.camera.global_position + by.camera.global_basis * Vector3(0.15, -0.2, -0.4))
	var way := by.camera.global_position - (global_position + Vector3.UP * RIM)
	var flat := Vector2(way.x, way.z).length()
	var aim := -by.camera.global_basis.z
	var side := aim.cross(Vector3.UP).normalized().dot(-way) # Meters off to one side.
	var level := (global_position.y + RIM + 0.35 + flat * 0.05) - (by.camera.global_position.y + aim.y / maxf(Vector2(aim.x, aim.z).length(), 0.1) * flat)
	var good := absf(side) < HALF + 0.05 and absf(level) < 0.55
	var ends := Vector3(0, RIM - 0.25, 0) if good else to_local(global_position + Vector3(way.x, 0, way.z).normalized() * (0.55 if level > 0.0 else -0.6) + aim.cross(Vector3.UP).normalized() * -side)
	if not good:
		ends.y = 0.0
	sound("rustle", from, -8.0, 1.2)
	held.rotation = Vector3.ZERO
	var seconds := 0.45 + flat * 0.07
	var tween := create_tween()
	tween.tween_method(func(done: float) -> void:
		held.position = from.lerp(ends, done) + Vector3.UP * sin(done * PI) * (0.35 + flat * 0.1)
		held.rotation = Vector3(done * 5.0, done * 3.0, 0), 0.0, 1.0, seconds)
	await tween.finished
	if good:
		held.queue_free()
		_land(flat)
	else:
		held.rotation = Vector3.ZERO
		remove_child(held)
		var fell := Hands.Dropped.new(held)
		get_parent().add_child(fell)
		fell.global_position = to_global(ends) + Vector3.UP * 0.05
		held.data.erase("throws")
		Captions.say(self, "Missed.")


func _land(from: float) -> void:
	_inside += 1
	sound("thud", Vector3(0, 0.3, 0), -14.0, 1.6)
	if from > 2.5:
		baskets += 1
		Captions.say(self, "%d from outside." % baskets if baskets > 1 else "In, from %d feet." % roundi(from * 3.28))
