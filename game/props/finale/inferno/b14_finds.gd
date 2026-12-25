class_name B14Finds
extends Prop
## Small things on the near shore of the Styx, none of them needed: a silver horseshoe in the mud, a bell at the head
## of the jetty, a boat that was left behind, and water that answers a hand.

const SHOE := Vector3(0.7, 0, 16.6)
const BELL := Vector3(6.6, 0.25, 15.9)
const BOAT := Vector3(-1.6, 0.16, 13.3) ## Where the old boat lies, and how far it goes when pushed.
const SLIDE := 4.6
const TOUCH := Vector3(6.05, 0.2, 9.3)
const HOLDS := 4.5 ## Seconds that the hand stays.
const SHOD := 14.0 ## And before the marsh gives the horseshoe back.

var afloat := 0.0

var _marsh: B14Marsh
var _cup: Node3D
var _swing := 0.0
var _rung := 9.0
var _boat: Node3D
var _push: Interactable
var _pushing := false
var _hand: Node3D
var _reach := 0.0
var _time := 0.0
var _shoe: Node3D
var _pick: Interactable


func _ready() -> void:
	_marsh = B14Marsh.of(self)
	_marsh.carved("b14_bell", _marsh.stone(Color("#28241d")), BELL + Vector3.UP * 0.25)
	_cup = pivot(BELL + Vector3.UP * 2.02)
	var bronze := _marsh.iron()
	bronze.set_shader_parameter(&"color", Color("#3a2f1c"))
	bronze.set_shader_parameter(&"gloss", 1.6)
	_marsh.add_carved("b14_bell_cup", bronze, _cup)
	handle("Ring the bell", Vector3(0.55, 0.7, 0.55), BELL + Vector3.UP * 1.8, func(_player: Player) -> void: _ring())
	for side: float in [-0.4, 0.4]:
		var post := CollisionShape3D.new()
		var round_ := CylinderShape3D.new()
		round_.radius = 0.1
		round_.height = 2.2
		post.shape = round_
		post.position = BELL + Vector3(side, 1.1, 0)
		add_child(post)
	_boat = pivot(BOAT)
	var gray := _marsh.stone(Color("#2a2822"))
	gray.set_shader_parameter(&"clipped", 0.0)
	gray.set_shader_parameter(&"afloat", 1.0)
	gray.set_shader_parameter(&"wood", 1.0)
	gray.set_shader_parameter(&"dirty", 0.45)
	gray.set_shader_parameter(&"slimy", 0.35)
	_marsh.add_carved("b14_boat", gray, _boat)
	_marsh.follow(_boat)
	_push = handle("Push the boat", Vector3(1.5, 1.0, 3.6), Vector3(0, 0.45, 0), func(_player: Player) -> void: _shove(), _boat)
	_rock()
	_hand = _marsh.person("b14_arm", _marsh.stone(Color("#66685a"), Vector3(1, 0.7, 0.8)), TOUCH + Vector3(0.55, -1, 0.0), -PI / 2.0, 1.15)
	_marsh.follow(_hand)
	handle("Touch the water", Vector3(0.7, 0.35, 1.6), TOUCH, func(_player: Player) -> void: _touch())
	FloorManager.when_complete(_lay_shoe)


func _process(delta: float) -> void:
	_time += delta
	if _rung < 8.0:
		_rung += delta
		_cup.rotation.z = 0.55 * sin(_rung * 5.4) * exp(-_rung * 0.55)
	if afloat > 0.0:
		_rock()
	if _reach > 0.0 or _hand.position.y > -0.6:
		_reach = maxf(0.0, _reach - delta)
		_hand.position.y = move_toward(_hand.position.y, 0.06 + 0.02 * sin(_time * 1.3) if _reach > 0.0 else -0.65, delta * (0.55 if _reach > 0.0 else 0.3))
	_hand.visible = _hand.position.y > -0.55


func _ring() -> void:
	_rung = 0.0
	sound("b14_bell", _cup.position, 0.0, randf_range(0.98, 1.02))
	# It is felt in the water: rings run out from the shore.
	for i: int in 3:
		_marsh.ring(Vector3(7.0 - i * 2.6, 0, 9.5 - i * 1.8), 1.4)


func _shove() -> void:
	if _pushing:
		return
	_pushing = true
	_push.enabled = false
	var out := afloat < 0.5
	sound("b14_boat_slide", _boat.position, -2.0, 1.0 if out else 1.1)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		afloat = t
		_rock(), afloat, 1.0 if out else 0.0, 3.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await tween.finished
	_marsh.ring(Vector3(_boat.position.x, 0, _boat.position.z - 2.0), 1.3)
	_pushing = false
	_push.enabled = true
	_push.prompt = "Pull the boat ashore" if out else "Push the boat"


## On the shore it lies on one side. On the water it floats.
func _rock() -> void:
	var free := smoothstep(0.35, 1.0, afloat)
	_boat.position = BOAT + Vector3(0, -BOAT.y * free + sin(_time * 0.9) * 0.02 * free, -SLIDE * afloat)
	_boat.rotation = Vector3(lerpf(-0.07, 0.0, free) + sin(_time * 0.7) * 0.012 * free, PI - 0.25 + 0.12 * free, lerpf(0.24, 0.0, free) + sin(_time * 1.1) * 0.03 * free)


func _touch() -> void:
	sound("b14_touch", TOUCH, -3.0)
	_marsh.ring(TOUCH + Vector3(0.45, 0, 0), 1.2)
	await get_tree().create_timer(1.1).timeout
	if _reach <= 0.0:
		_marsh.ring(_hand.position, 0.7)
	_reach = HOLDS


func _silver() -> ShaderMaterial:
	var silver := FinaleFigures.stone(Color("#b9c0b8"), 0.3, 0.6, 0.0)
	silver.set_shader_parameter(&"shine", 1.4)
	return silver


func _lay_shoe() -> void:
	for i: int in 3: # Until the ground is there to be felt.
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var there := to_global(SHOE)
	var query := PhysicsRayQueryParameters3D.create(there + Vector3.UP * 4.0, there + Vector3.DOWN * 2.0)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var at := to_local(hit.position as Vector3) if not hit.is_empty() else SHOE
	_shoe = pivot(at + Vector3.UP * 0.018)
	_shoe.rotation = Vector3(0.35, 0.6, 0.12)
	_shoe.scale = Vector3.ONE * 1.25
	_marsh.add_carved("b14_shoe", _silver(), _shoe)
	_pick = handle("Pick up the horseshoe", Vector3(0.4, 0.3, 0.4), at + Vector3.UP * 0.08, _take_shoe)


func _take_shoe(player: Player) -> void:
	_shoe.visible = false
	_pick.enabled = false
	_pick.collision_layer = 0
	var held := Held.new(&"horseshoe", "Silver horseshoe", Vector3(0.14, 0.03, 0.16))
	held.verb = "Throw"
	held.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0.3, 0.0)), Vector3(0.2, -0.2, -0.45))
	_marsh.add_carved("b14_shoe", _silver(), held)
	held.on_use = _throw
	sound("b14_touch", _shoe.position, -12.0, 1.6)
	Hands.of(player).take(held)


## It flies where the player looks. If it falls into the marsh, a hand comes up where it went down.
func _throw(player: Player) -> void:
	var held := Hands.of(player).give()
	var from := to_local(player.camera.global_position)
	var speed := -(player.camera.global_basis.z) * 8.5 + Vector3.UP * 1.8
	add_child(held)
	held.position = from
	var space := get_world_3d().direct_space_state
	while is_inside_tree() and held.position.y > 0.0:
		var delta := get_physics_process_delta_time()
		speed.y -= 9.8 * delta
		var to := held.position + speed * delta
		var query := PhysicsRayQueryParameters3D.create(to_global(held.position), to_global(to), 1)
		query.exclude = [player.get_rid()]
		var hit := space.intersect_ray(query)
		if not hit.is_empty(): # On land it stays where it falls.
			held.position = to_local(hit.position as Vector3) + (hit.normal as Vector3) * 0.02
			if (hit.normal as Vector3).y > 0.5:
				break
			speed = speed.bounce(hit.normal as Vector3) * 0.3
			to = held.position
		held.position = to
		held.rotation += Vector3(9, 5, 0) * delta
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	var fell := held.position
	held.queue_free()
	if fell.y > 0.02:
		_show_shoe(fell)
		return
	fell.y = 0.0
	sound("b14_touch", fell, 0.0, 0.9)
	_marsh.ring(fell, 1.5)
	await get_tree().create_timer(1.6).timeout
	var catcher := _marsh.person("b14_arm", _marsh.stone(Color("#66685a"), Vector3(1, 0.7, 0.8)), fell - Vector3.UP * 0.6, atan2(from.x - fell.x, from.z - fell.z), 1.15)
	var copy := _marsh.follow(catcher)
	_marsh.ring(fell, 0.8)
	var tween := create_tween()
	tween.tween_property(catcher, "position:y", 0.05, 1.4).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(2.6)
	tween.tween_property(catcher, "position:y", -0.65, 1.8).set_trans(Tween.TRANS_SINE)
	await tween.finished
	_marsh.forget(catcher)
	catcher.queue_free()
	copy.queue_free()
	await get_tree().create_timer(SHOD).timeout
	_show_shoe(SHOE)


func _show_shoe(at: Vector3) -> void:
	if at != SHOE:
		_shoe.position = at + Vector3.UP * 0.018
		_pick.position = at + Vector3.UP * 0.08
	else:
		_shoe.position = Vector3(SHOE.x, _shoe.position.y if _shoe.position.distance_to(SHOE) < 1.5 else 0.7, SHOE.z)
		_pick.position = _shoe.position
	_shoe.visible = true
	_pick.enabled = true
	_pick.collision_layer = Interactable.LAYER
