class_name MobyDeepAnchor
extends Prop
## The Pequod's anchor on the bed, and its chain going up to her bow. A haul on
## it is felt aboard, and sometimes something aboard hauls back.

const LINK := 0.148
const TOP := Vector3(-0.75, 5.62, -0.45) # Where the chain comes through, from the anchor's ring

var hauls := 0

var _chain: ShaderMaterial
var _links: Node3D
var _tween: Tween


func _ready() -> void:
	MobyDeep.add(self, "anchor", MobyDeep.thing(0.15))
	_chain = MobyDeep.water("thing", {&"shine": 0.2})
	var path := Curve3D.new()
	path.add_point(Vector3(-0.36, 0.26, 0.02), Vector3.ZERO, Vector3(-0.5, -0.05, 0.25))
	path.add_point(Vector3(-0.95, 0.12, 0.42), Vector3(0.3, 0, 0.1), Vector3(-0.35, 0, -0.1))
	path.add_point(Vector3(-0.95, 1.5, -0.25), Vector3(-0.1, -0.9, 0.12), Vector3(0.05, 0.9, -0.05))
	path.add_point(TOP, Vector3(-0.02, -1.0, 0))
	var places: Array[Transform3D] = []
	var luck: Array[Color] = []
	for i: int in floori(path.get_baked_length() / LINK) + 1:
		var at := path.sample_baked(i * LINK)
		var way := (path.sample_baked(i * LINK + 0.05) - path.sample_baked(maxf(i * LINK - 0.05, 0.0))).normalized()
		var side := way.cross(Vector3.FORWARD if absf(way.z) < 0.9 else Vector3.RIGHT).normalized()
		var basis_here := Basis(side, way, side.cross(way)).rotated(way, PI / 2.0 * (i % 2))
		places.append(Transform3D(basis_here, at))
		luck.append(Color(9, 0, 0, 0))
	_links = MobyDeep.many(self, MobyDeep.mesh("link"), _chain, places, luck, AABB(Vector3(-2, -0.2, -1.5), Vector3(3, 6, 3)))
	handle("Haul on the anchor chain", Vector3(0.4, 1.0, 0.4), Vector3(-0.98, 1.3, -0.2), func(_player: Player) -> void: haul())
	remember()


func haul() -> void:
	hauls += 1
	sound("moby_deep_chain", Vector3(-0.95, 1.4, -0.2))
	_shake(0.045, 1.3)
	var ship := Pequod.of(self)
	if ship != null:
		ship.tell(&"chain", {"hauls": hauls})
	await get_tree().create_timer(1.5).timeout
	if not is_inside_tree():
		return
	if hauls % 3 == 0: # Overhead, somebody takes up the slack.
		sound("moby_deep_windlass", TOP + Vector3(0, 1.5, 0), 3.0)
		_shake(0.02, 2.4)
		create_tween().set_trans(Tween.TRANS_SINE).tween_property(_links, ^"position:y", 0.0, 2.2).from(-0.09)
	else:
		sound("moby_deep_hull", TOP + Vector3(-4, 0.8, 0), 0.0)


func _shake(amount: float, seconds: float) -> void:
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(now: float) -> void: _chain.set_shader_parameter(&"jerk", now), amount, 0.0, seconds)


func capture() -> Dictionary:
	return {"hauls": hauls}


func restore(state: Dictionary) -> void:
	hauls = int(state.get("hauls", 0))
