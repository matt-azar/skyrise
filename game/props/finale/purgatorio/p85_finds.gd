class_name P85Finds
extends Prop
## Small things on the sixth terrace that nobody has to do: water to drink, bees in the old tree, a windfall
## that a bird comes for, a bench, and a hungry man whose hand can be given a fruit.

const BEAST := preload("res://game/props/finale/purgatorio/p85_bird.gdshader")
const BEES := 46
const PALM := Vector3(-0.205, 1.265, 0.60) ## Forese's open hand, from his feet.
const COMES := 9.0 ## The bird comes down when somebody is this near, but not very near.
const SHY := 2.6

enum Bird { AWAY, COMING, THERE, LEAVING }

var fed := false
var bird_has := false

var _data: Dictionary
var _gift: MeshInstance3D
var _give: Interactable
var _bees: ShaderMaterial
var _hum: AudioStreamPlayer3D
var _scatter := 0.0
var _bird: MeshInstance3D
var _feathers: ShaderMaterial
var _bird_is := Bird.AWAY
var _bird_waits := 3.0
var _windfall: MeshInstance3D
var _spot := Vector3.ZERO
var _hop := 0.0


func _ready() -> void:
	remember()
	_data = P85.data()
	for i: int in 2:
		var at := P85.place(_data.basins[i])
		handle("Drink", Vector3(1.0, 0.4, 1.0), at + Vector3.UP * 0.92, func(by: Player) -> void: _drink(i, by))
	var bench := P85.place(_data.bench)
	for side: float in [-0.45, 0.45]:
		var seat := Seat.new()
		seat.size = Vector3(0.8, 0.8, 0.6)
		seat.transform = P85.turned(bench, float(_data.bench[3])) * Transform3D(Basis.IDENTITY, Vector3(side, 0.46, 0))
		add_child(seat)
	_keep_bees()
	_stand_forese()
	_drop_windfall()
	_play_sounds()


func capture() -> Dictionary:
	return {"fed": fed}


func restore(state: Dictionary) -> void:
	fed = state.get("fed", false)
	if fed:
		_show_fed(1.0)


func _play_sounds() -> void:
	loop("loop_finale_purgatorio", Vector3(0, 3, 0), -17.0, 90.0)
	loop("loop_greenhouse_leaves", P85.place(_data.tree) + Vector3.UP * 6.0, -9.0, 34.0)
	loop("loop_finale_p85_rise", P85.place(_data.tree) + Vector3.UP * 2.0, -4.0, 26.0)
	for spot: Vector3 in [Vector3(-6, 3, -21), Vector3(-6, 3, 18)]:
		loop("loop_greenhouse_leaves", spot, -13.0, 22.0)
	_hum = loop("loop_rome_brutus_bees", _hive(), -9.0, 11.0)


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var at := to_local(player.global_position)
	_give.enabled = not fed and Hands.has(self, "p85_fruit")
	_give.collision_layer = Interactable.LAYER if _give.enabled else 0
	_scatter = move_toward(_scatter, 0.0, delta / 5.0)
	_bees.set_shader_parameter(&"scatter", _scatter)
	_mind_bird(at, delta)
	if randf() < delta / 11.0: # Birds of the evening, here and there.
		var a := randf() * TAU
		sound("greenhouse_tree_bird", at + Vector3(cos(a) * 14.0, 5.0, sin(a) * 14.0), -15.0, randf_range(0.85, 1.25))


func _drink(i: int, by: Player) -> void:
	var water := P85Orchard.of(self).basins[i]
	var at := P85.place(_data.basins[i])
	sound("slurp", at + Vector3.UP * 0.9, -8.0, 0.9)
	var from := to_local(by.global_position) - at
	from.y = 0.0
	water.set_shader_parameter(&"touch", at + from.normalized() * 0.28)
	create_tween().tween_method(func(much: float) -> void: water.set_shader_parameter(&"stirred", much), 1.0, 0.0, 3.2).set_ease(Tween.EASE_OUT)


# The old tree.

func _old() -> Transform3D:
	for tree: Array in _data.trees:
		if tree[0] == "old":
			return P85.turned(Vector3(tree[1], tree[2], tree[3]), tree[4], tree[5])
	return Transform3D.IDENTITY


func _hive() -> Vector3:
	return _old() * Vector3(0, 1.15, 0.12)


func _keep_bees() -> void:
	_bees = P85.material(BEAST, self, {"swarm": true, "beats": 26.0, "back": Color("#5a3a16"), "breast": Color("#d99a2b")})
	var buffer := PackedFloat32Array()
	for i: int in BEES:
		var size := randf_range(1.0, 1.35)
		buffer.append_array([size, 0, 0, 0, 0, size, 0, 0, 0, 0, size, 0, randf(), randf(), randf(), randf()])
	var swarm := P85.strew(P85.many(buffer, P85.mesh("beasts", "bee")), _bees, self, Transform3D(Basis.IDENTITY, _old() * Vector3(0, 1.2, 0.42)), 0.0, 14.0)
	swarm.custom_aabb = AABB(Vector3.ONE * -2.0, Vector3.ONE * 4.0)
	handle("Taste the honey", Vector3(0.5, 0.8, 0.5), _old() * Vector3(0, 1.15, 0.25), func(_by: Player) -> void: _taste())


func _taste() -> void:
	_scatter = 1.0
	sound("slurp", _hive(), -13.0, 1.4)
	create_tween().tween_property(_hum, "pitch_scale", 1.0, 5.0).from(1.35)


# Forese, who was thin enough that his friend knew him only by his voice.

func _stand_forese() -> void:
	var his := P85.turned(P85.place(_data.forese), _data.forese[3])
	_gift = P85.shown(P85.mesh("fruit", "apple"), P85.fruit(self, "dante", {"alone": true, "gold": 0.14}), self, his * Transform3D(Basis(Vector3.BACK, 0.2), PALM))
	_gift.hide()
	_give = handle("Give him the fruit", Vector3(0.9, 1.7, 0.9), his * Vector3(0, 0.95, 0.15), func(by: Player) -> void: _feed(by))
	_give.enabled = false


func _feed(by: Player) -> void:
	if fed or not Hands.has(self, "p85_fruit"):
		return
	fed = true
	Hands.of(by).discard()
	sound("greenhouse_rustle", _gift.position, -14.0, 1.3)
	create_tween().tween_method(_show_fed, 0.0, 1.0, 4.0).set_trans(Tween.TRANS_SINE)


## The marble of him takes on a little of the color of the living.
func _show_fed(share: float) -> void:
	_gift.show()
	_show_warm.call_deferred(share)


func _show_warm(share: float) -> void:
	var orchard := P85Orchard.of(self)
	if orchard != null and orchard.forese != null:
		(orchard.forese.material_override as ShaderMaterial).set_shader_parameter(&"warmth", share)


# The windfall.

func _drop_windfall() -> void:
	_spot = P85.place(_data.fallen)
	var skin := P85.fruit(self, "orange", {"alone": true})
	for i: int in 4:
		var a := i * 2.1
		var at := _spot + (Vector3(cos(a), 0, sin(a)) * (0.35 + 0.22 * i) if i > 0 else Vector3.ZERO)
		var one := P85.shown(P85.mesh("fruit", "orange"), skin, self, Transform3D(Basis(Vector3.RIGHT, i * 1.3), at + Vector3.UP * 0.035))
		if i == 0:
			_windfall = one
			one.scale = Vector3.ONE * 0.62
	_feathers = P85.material(BEAST, self)
	_bird = P85.shown(P85.mesh("beasts", "bird"), _feathers, self)
	_bird.hide()


func _mind_bird(at: Vector3, delta: float) -> void:
	var far := Vector2(at.x - _spot.x, at.z - _spot.z).length()
	match _bird_is:
		Bird.AWAY:
			if far < COMES and far > SHY:
				_bird_waits -= delta
				if _bird_waits <= 0.0:
					_fly_in()
		Bird.THERE:
			_bird_waits -= delta
			_hop += delta
			# It looks about, goes a hop nearer, and pecks.
			var beat := fposmod(_hop, 1.6)
			_bird.rotation.x = 0.55 * maxf(0.0, sin(beat * 12.0)) if beat < 0.26 else 0.0
			_bird.position.y = _spot.y + 0.045 + 0.05 * maxf(0.0, sin((beat - 0.8) * 14.0)) * float(beat > 0.8 and beat < 1.02)
			if beat > 1.3 and beat - delta <= 1.3:
				_bird.rotation.y += randf_range(-0.5, 0.5)
			if far < SHY or _bird_waits < 0.0:
				_fly_off()


func _fly_in() -> void:
	_bird_is = Bird.COMING
	_bird.show()
	_feathers.set_shader_parameter(&"flap", 1.0)
	var from := _spot + Vector3(3.6, 3.4, 5.6)
	var to := _spot + Vector3(0.10, 0.045, 0.17)
	sound("moby_bower_wing", _spot + Vector3.UP, -16.0, 1.5)
	var down := create_tween()
	down.tween_method(func(t: float) -> void: _along(from, to, t, 0.7), 0.0, 1.0, 1.9).set_trans(Tween.TRANS_SINE)
	down.tween_callback(func() -> void:
		_feathers.set_shader_parameter(&"flap", 0.0)
		_bird.rotation = Vector3(0, atan2(-0.10, -0.17), 0)
		_bird_is = Bird.THERE
		_bird_waits = 14.0
		sound("greenhouse_tree_bird", _spot, -15.0, 1.4))


## Off it goes with the smallest of them.
func _fly_off() -> void:
	_bird_is = Bird.LEAVING
	_feathers.set_shader_parameter(&"flap", 1.0)
	sound("moby_bower_wing", _spot, -11.0, 1.3)
	var from := _bird.position
	var to := _spot + Vector3(-13.0, 7.5, 9.0)
	var takes := not bird_has
	bird_has = true
	var off := create_tween()
	off.tween_method(func(t: float) -> void:
		_along(from, to, t, -0.8)
		if takes:
			_windfall.position = _bird.position + Vector3.DOWN * 0.055, 0.0, 1.0, 3.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	off.tween_callback(func() -> void:
		_bird.hide()
		_windfall.visible = not takes and _windfall.visible
		_bird_is = Bird.AWAY
		_bird_waits = 40.0)


func _along(from: Vector3, to: Vector3, t: float, bow: float) -> void:
	var side := (to - from).cross(Vector3.UP).normalized() * bow
	var here := func(k: float) -> Vector3: return from.lerp(to, k) + side * sin(k * PI) + Vector3.UP * sin(k * TAU * 1.5) * 0.12
	var at: Vector3 = here.call(t)
	var next: Vector3 = here.call(minf(t + 0.02, 1.02))
	if at.distance_to(next) > 0.001:
		_bird.transform = Transform3D(Basis.looking_at(next - at, Vector3.UP, true), at)
