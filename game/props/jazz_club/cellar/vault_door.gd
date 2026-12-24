class_name LullCellarVaultDoor
extends Door
## Two tons of whitewashed brick on a hinge, and no handle. A meat skewer pushed into the
## one right crack lifts the latch. Anybody who leans on it for a while gets in too, since
## it was only ever meant to stop men in a hurry. Inside there is a bar to push.
##
## Its origin is the middle of the opening. The cellar is at +Z and it swings to -Z.

const DEEP := 0.26
const SWUNG := deg_to_rad(104.0)
const SWING := 3.4 # Seconds. It weighs two tons.
const LEAN := 3.0
## Cracks in the wall to try, from the middle of the opening. The first is the right one.
const CRACKS: Array[Vector2] = [Vector2(0.98, 1.27), Vector2(-1.45, 1.55), Vector2(-1.12, 0.94), Vector2(-0.42, 1.68), Vector2(0.21, 1.13), Vector2(0.4, 1.58), Vector2(1.32, 1.62), Vector2(1.5, 1.05), Vector2(1.14, 0.8), Vector2(-0.95, 1.36), Vector2(-0.2, 0.86)]
const WRONG: Array[String] = ["Brick.", "Mortar, and more brick.", "The skewer goes in an inch and stops.", "A spider, inconvenienced.", "Brick, all the way."]

var _front: Interactable
var _bar: Interactable
var _tries := 0
var _leaning := 0.0
var _watch: Timer
var _dust: GPUParticles3D


func _ready() -> void:
	_hinge = AnimatableBody3D.new()
	_hinge.sync_to_physics = false
	_hinge.position = Vector3(-width / 2.0, 0, -DEEP / 2.0)
	add_child(_hinge)
	var size := Vector3(width - 0.008, height - 0.012, DEEP - 0.012)
	var middle := Vector3(width / 2.0, height / 2.0 + 0.002, DEEP / 2.0 + 0.004)
	var leaf := Blocks.add_mesh(_hinge, "Leaf", Blocks.box_mesh(size, "jazz_cellar_white_loose"), middle)
	# The brick is set so that it runs on from the wall while the door is shut.
	var brick := Blocks.material("jazz_cellar_white_loose").duplicate() as StandardMaterial3D
	var home := _hinge.to_global(middle) * brick.uv1_scale
	brick.uv1_offset = Vector3(fposmod(home.x, 1.0), fposmod(home.y, 1.0), fposmod(home.z, 1.0))
	leaf.material_override = brick
	Blocks.add_shape(_hinge, "LeafShape", size, middle)
	_make_back(size)
	Blocks.light_from_probes(_hinge)
	add_to_group(FloorManager.PERSIST)
	add_to_group(&"jazz_cellar_vault_door")
	_front = _use_spot(_hinge, "Lean on the wall", Vector3(width - 0.3, 0.6, 0.1), Vector3(width / 2.0, 0.45, DEEP), _lean)
	_bar = _use_spot(_hinge, "Push the bar", Vector3(width - 0.2, 0.7, 0.16), Vector3(width / 2.0, 1.1, -0.06), func(_by: Player) -> void: _toggle())
	for i: int in CRACKS.size():
		var at := CRACKS[i]
		var on: Node3D = _hinge if absf(at.x) < width / 2.0 else self
		var spot := Vector3(at.x, at.y, DEEP / 2.0 + 0.02) - (_hinge.position if on == _hinge else Vector3.ZERO)
		_draw_crack(on, spot, i)
		_use_spot(on, "Look into the crack", Vector3(0.13, 0.13, 0.05), spot, _try.bind(i))
	_dust = RomeStreet.steam(self, Vector3(0, 0.1, 0.25), 0.3, 10, Color(0.85, 0.82, 0.76, 0.2))
	_dust.one_shot = true
	_dust.emitting = false
	_watch = Timer.new()
	_watch.wait_time = 0.25
	_watch.timeout.connect(_feel)
	_watch.autostart = true
	add_child(_watch)
	_show()


func _use_spot(on: Node3D, prompt: String, size: Vector3, at: Vector3, action: Callable) -> Interactable:
	var made := Interactable.new()
	made.prompt = prompt
	made.position = at
	on.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.used.connect(action)
	return made


## Tries a crack. Without the skewer there is only something to see.
func _try(_player: Player, which: int) -> void:
	var at := Vector3(CRACKS[which].x, CRACKS[which].y, DEEP / 2.0)
	if is_open:
		Captions.say(self, "It has done its work." if which == 0 else "Only a crack.")
		return
	if not Hands.has(self, String(LullCellarSkewer.ID)):
		Captions.say(self, "A crack in the whitewash, with a draft in it, and a shine on its edge." if which == 0 else "A crack in the whitewash. Old walls have them.")
		return
	var item := Hands.carried(self)
	var tween := item.create_tween()
	tween.tween_property(item, ^"rotation:x", item.pose.basis.get_euler().x + 0.18, 0.15)
	tween.tween_property(item, ^"rotation:x", item.pose.basis.get_euler().x, 0.25)
	if which == 0:
		Sounds.play(self, "jazz_cellar_latch", at, -2.0)
		Captions.say(self, "It goes in to the ring. Something heavy lifts.")
		await get_tree().create_timer(0.7).timeout
		if is_inside_tree() and not is_open:
			open()
		return
	Sounds.play(self, "jazz_cellar_scrape", at, -9.0, randf_range(0.9, 1.1))
	_tries += 1
	var away := CRACKS[0] - CRACKS[which]
	var hint := WRONG[_tries % WRONG.size()]
	if _tries % 2 == 0:
		hint += " There is a draft from the %s." % ("right" if away.x > 0.5 else "left" if away.x < -0.2 else "one above" if away.y > 0.0 else "one below")
	Captions.say(self, hint)


## Leaning needs a moment. The wall complains twice first.
func _lean(_player: Player) -> void:
	if is_open or _leaning > 0.0:
		return
	Captions.say(self, "You lean on the wall. The wall considers it.")
	for i: int in 2:
		_leaning = 1.0
		Sounds.play(self, "jazz_cellar_stone", Vector3(0, 0.2, 0.1), -14.0, 1.3 - i * 0.2)
		await get_tree().create_timer(1.2).timeout
		if not is_inside_tree():
			return
	_leaning = 0.0
	if not is_open:
		open()


## Walking into it for long enough does the same.
func _feel() -> void:
	if is_open or _leaning >= 1.0:
		return
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null or player.station != null:
		return
	var at := to_local(player.global_position)
	var pushing := absf(at.x) < width / 2.0 and absf(at.y) < 1.0 and at.z > 0.0 and at.z < DEEP / 2.0 + Player.RADIUS + 0.12 and Input.get_vector(&"left", &"right", &"forward", &"back").length() > 0.5
	_leaning = _leaning + _watch.wait_time / LEAN if pushing else 0.0
	if _leaning >= 1.0:
		_leaning = 0.0
		open()


func _toggle() -> void:
	if is_open:
		close()
	else:
		open()


## Always inward.
func open(_from: Variant = null, instant := false) -> void:
	_swing(true, SWUNG, instant)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_swing(bool(state), SWUNG if bool(state) else 0.0, true)


func _swing(opening: bool, angle: float, instant: bool) -> void:
	is_open = opening
	_show()
	if _tween != null:
		_tween.kill()
	_hinge.collision_layer = 0 # It passes through the player instead of crushing them.
	if instant:
		_hinge.rotation.y = angle
		_settle()
		return
	Sounds.play(self, "jazz_cellar_stone", Vector3(0, 0.3, 0), 0.0, 1.0 if opening else 0.94)
	_dust.restart()
	_tween = create_tween()
	_tween.tween_property(_hinge, ^"rotation:y", angle, SWING).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	if not opening:
		_tween.tween_callback(func() -> void: Sounds.play(self, "jazz_cellar_latch", Vector3(0.6, 1.2, 0), -4.0, 0.8))
	_tween.tween_callback(_settle)


func _blocked() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := _hinge.to_local(player.global_position)
	return at.z > -0.36 and at.z < DEEP + 0.36 and at.x > -0.36 and at.x < width + 0.36 and absf(at.y) < 2.0


func _show() -> void:
	if _front == null:
		return
	_front.enabled = not is_open
	_front.collision_layer = 0 if is_open else Interactable.LAYER
	_bar.prompt = "Pull it shut" if is_open else "Push the bar"


## What nobody in the cellar sees: an iron tray full of brick, straps, a latch and its rod.
func _make_back(size: Vector3) -> void:
	var iron := "#2f3032 r0.5 m0.6"
	var steel := "#9a9c9e r0.35 m0.85"
	var weld := BowlingAssembly.new()
	weld.box(Vector3(size.x, size.y, 0.006), Vector3(width / 2.0, height / 2.0, 0.006), iron)
	for y: float in [0.3, 1.05, 1.8]:
		weld.box(Vector3(size.x, 0.1, 0.014), Vector3(width / 2.0, y, -0.002), iron)
		for i: int in 7:
			weld.ball(Vector3(0.022, 0.022, 0.014), Vector3(0.09 + i * (width - 0.18) / 6.0, y, -0.01), steel, Vector3.ZERO, 8)
		weld.cylinder(0.03, 0.18, Vector3(-0.005, y, -0.02), steel, Vector3.ZERO, 12)
	weld.box(Vector3(0.07, 1.7, 0.012), Vector3(width - 0.1, 1.05, -0.002), iron)
	weld.tube([Vector3(width - 0.1, 0.5, -0.03), Vector3(width - 0.1, 1.95, -0.03)], 0.011, steel)
	weld.box(Vector3(0.12, 0.09, 0.05), Vector3(width - 0.1, 1.27, -0.025), "#b8924e r0.35 m0.85")
	weld.tube([Vector3(0.22, 1.1, -0.005), Vector3(0.22, 1.1, -0.075), Vector3(width - 0.24, 1.1, -0.075), Vector3(width - 0.24, 1.1, -0.005)], 0.017, "#b8924e r0.28 m0.9", 10)
	Blocks.add_mesh(_hinge, "Back", weld.build(), Vector3.ZERO)


func _draw_crack(on: Node3D, at: Vector3, seed_: int) -> void:
	var weld := BowlingAssembly.new()
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_ * 7 + 3
	var from := Vector3(-0.012, -0.004, 0)
	for way: float in [-1.0, 1.0]:
		var end := from
		for i: int in 4:
			var next := end + Vector3(way * dice.randf_range(0.012, 0.04), dice.randf_range(-0.026, 0.026), 0)
			var mid := (end + next) / 2.0
			var along := next - end
			weld.box(Vector3(along.length() + 0.002, 0.0036 - i * 0.0007, 0.0016), mid, "#1d1a18 r1", Vector3(0, 0, rad_to_deg(atan2(along.y, along.x))))
			end = next
	weld.cylinder(0.0065, 0.002, from, "#0a0908 r1", Vector3(90, 0, 0), 9)
	if seed_ == 0: # Worn bright by the skewer.
		weld.lathe([Vector2(0.0066, 0), Vector2(0.0098, 0), Vector2(0.0098, 0.001), Vector2(0.0066, 0.001)], from, "#d8d2c4 r0.3", Vector3(90, 0, 0), 12)
	Blocks.add_mesh(on, "Crack", weld.build(), at - Vector3(0, 0, 0.0195)).visibility_range_end = 8.0
