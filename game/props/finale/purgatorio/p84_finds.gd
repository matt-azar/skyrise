class_name P84Finds
extends Prop
## Small things that lie in the dust of 84: the pope's crown and keys, a purse with nothing in it but dust,
## and coins that don't last in the hand.

const PURSE := Vector3(-10.9, 0, -4.3)
const KEYS := Vector3(-1.45, 0, -5.75)
const TIARA := Vector3(-1.5, 0, -7.05)
const COINS: Array[Vector2] = [Vector2(-13.3, -3.5), Vector2(4.1, 4.5), Vector2(12.9, -8.7), Vector2(17.3, 1.4)]
const LASTS := 3.5 ## Seconds that gold stays gold in the hand.
const POURS := 3.2

var purse_is_full := true

var _full: MeshInstance3D
var _empty: MeshInstance3D
var _use: Interactable
var _gold: ShaderMaterial
var _keys: Node3D
var _keys_use: Interactable
var _keys_at := Vector3.ZERO


func _ready() -> void:
	var scenery := P84Scenery.of(self)
	_gold = scenery.paint("figure", {"color": Color("#e8b85c"), "metal": 0.85, "roughness": 0.35, "dusty": 0.2, "lies_low": 0.0, "seen": Vector2(0.8, 1.0), "rim": 0.5})
	var ground := P84Ground.of()
	var silk := scenery.paint("figure", {"color": Color("#efe6d6"), "seen": Vector2(0.8, 1.0), "rim": 0.5, "dusty": 0.3, "lies_low": 0.3})
	for part: String in ["tiara", "tiara_gold"]:
		var laid := scenery.put(part, silk if part == "tiara" else _gold, to_local(scenery.to_global(ground.on(TIARA.x, TIARA.z, 0.0))), self)
		laid.rotation.y = 2.2
		laid.scale = Vector3.ONE * 1.12
	_lay_keys(scenery, ground.on(KEYS.x, KEYS.z, 0.045))
	_lay_purse(scenery, ground.on(PURSE.x, PURSE.z, 0.0))
	for i: int in COINS.size():
		_lay_coin(scenery, ground.on(COINS[i].x, COINS[i].y, 0.012), i)
	remember()


func capture() -> Dictionary:
	return {"purse": purse_is_full}


func restore(state: Dictionary) -> void:
	purse_is_full = state.get("purse", true)
	_show_purse()


func _lay_keys(scenery: P84Scenery, at: Vector3) -> void:
	_keys_at = at
	_keys = pivot(at)
	scenery.put("keys", _gold, Vector3.ZERO, _keys)
	_keys.rotation.y = 0.5
	_keys_use = handle("Pick up the keys", Vector3(0.5, 0.25, 0.4), at + Vector3.UP * 0.08, func(who: Player) -> void:
		_keys.visible = false
		_keys_use.enabled = false
		var held := Held.new(&"popes_keys", "The keys of Peter", Vector3(0.3, 0.08, 0.16))
		held.mass = 1.2
		held.verb = "Lay down"
		var pair := scenery.put("keys", _gold, Vector3(-0.1, 0.03, 0), held)
		pair.rotation = Vector3(0.9, 0.5, 0)
		pair.position = Vector3(0, 0.05, 0)
		held.on_use = func(by: Player) -> void: Hands.of(by).discard()
		held.tree_exiting.connect(_keys_return.bind(held), CONNECT_ONE_SHOT)
		Hands.of(who).take(held)
		sound("p84_keys", at, -4.0))


## They lie beside him again, wherever they were left.
func _keys_return(held: Held) -> void:
	if not is_inside_tree() or is_queued_for_deletion():
		return
	(func() -> void:
		if is_inside_tree() and not Hands.has(self, "popes_keys"):
			_take_away(held)
			_keys.visible = true
			_keys_use.enabled = true
			sound("p84_keys", _keys_at, -8.0, 0.9)).call_deferred()


## Something that was put down is gone from there too.
static func _take_away(held: Held) -> void:
	if not is_instance_valid(held) or not held.is_inside_tree():
		return
	var there: Node = held
	while there != null and not there is Hands.Dropped:
		there = there.get_parent()
	if there != null:
		there.queue_free()


func _lay_purse(scenery: P84Scenery, at: Vector3) -> void:
	var leather := scenery.paint("figure", {"color": Color("#6b4a30"), "dusty": 0.55, "roughness": 0.75, "rim": 0.2})
	_full = scenery.put("purse", leather, at, self)
	_empty = scenery.put("purse_empty", leather, at + Vector3.UP * 0.03, self)
	_use = handle("Empty the purse", Vector3(0.45, 0.4, 0.45), at + Vector3.UP * 0.14, func(_who: Player) -> void: _pour(at))
	_show_purse()


func _show_purse() -> void:
	_full.visible = purse_is_full
	_empty.visible = not purse_is_full
	_use.enabled = purse_is_full


func _pour(at: Vector3) -> void:
	_use.enabled = false
	sound("p84_pour", at, -3.0)
	var tip := create_tween()
	tip.tween_property(_full, "position", at + Vector3(0, 0.34, 0), 0.6).set_trans(Tween.TRANS_SINE)
	tip.parallel().tween_property(_full, "rotation:z", deg_to_rad(128), 0.8).set_trans(Tween.TRANS_SINE)
	tip.tween_callback(func() -> void: P84Dust.fall(self, at + Vector3(-0.12, 0.27, 0), POURS, 0.05))
	tip.tween_interval(POURS - 0.6)
	tip.tween_callback(func() -> void:
		purse_is_full = false
		_full.transform = Transform3D(Basis.IDENTITY, at)
		_show_purse())


func _lay_coin(scenery: P84Scenery, at: Vector3, i: int) -> void:
	var coin := scenery.put("coin", _gold, at, self)
	coin.rotation = Vector3(0.35, i * 1.3, 0.2)
	coin.scale = Vector3.ONE * 1.6
	coin.visibility_range_end = 22.0
	var pick := handle("Pick up the coin", Vector3.ONE * 0.24, at + Vector3.UP * 0.04, func(who: Player) -> void:
		coin.visible = false
		var held := Held.new(&"dust_coin", "Gold coin", Vector3.ONE * 0.05)
		held.pose.origin = Vector3(0.05, -0.13, -0.32)
		var gold := scenery.put("coin", _gold, Vector3.ZERO, held)
		gold.rotation = Vector3(1.1, 0.3, 0)
		gold.scale = Vector3.ONE * 1.4
		Hands.of(who).take(held)
		sound("p84_coin", at, -4.0)
		var fade := held.create_tween()
		fade.tween_interval(LASTS)
		fade.tween_callback(func() -> void:
			P84Dust.fall(self, to_local(gold.global_position), 0.9, 0.018)
			sound("p84_crumble", to_local(gold.global_position), -3.0))
		fade.tween_property(gold, "scale", Vector3(1.4, 0.02, 1.4), 0.7)
		fade.tween_callback(func() -> void:
			if Hands.of(who).item == held:
				Hands.of(who).discard()
			else:
				_take_away(held)))
	pick.used.connect(func(_who: Player) -> void:
		if not coin.visible:
			pick.enabled = false)
