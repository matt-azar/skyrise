class_name HauntedFrontMirror
extends Prop
## A hall mirror hung with black crepe, as is proper after a death. Under the
## cloth it shows the hall, and somebody in it who isn't there. Each time the
## cloth is lifted they stand nearer. The origin is the middle of the glass.

@export var size := Vector2(0.56, 0.98)

var covered := true
var lifts := 0

var _cloth: Node3D
var _use: Interactable
var _ghost: HauntedGhost
var _glass: HotelBallMirror
var _tween: Tween


func _ready() -> void:
	part(HauntedFrontKit.frame(size, "haunted_brass", 0.9), Vector3.ZERO)
	_glass = HotelBallMirror.new()
	_glass.wide = size.x
	_glass.high = size.y
	_glass.position.z = 0.016
	_glass.reach = 2.6
	add_child(_glass)
	_cloth = pivot(Vector3(0, size.y / 2.0 + 0.13, 0.075))
	var crepe := StandardMaterial3D.new()
	crepe.albedo_color = Color(0.055, 0.05, 0.06)
	crepe.roughness = 0.95
	crepe.cull_mode = BaseMaterial3D.CULL_DISABLED
	part(HauntedFrontKit.drape(size.x + 0.26, size.y + 0.34, 7, 0.045, crepe), Vector3.ZERO, _cloth)
	_use = handle("", Vector3(size.x + 0.2, size.y + 0.2, 0.1), Vector3(0, 0, 0.08), func(_by: Player) -> void: cover(not covered))
	_use.prompt = "Lift the cloth"
	_ghost = HauntedGhost.add_to(self, "stranger", Vector3(0, -1.55, 5.0))
	FloorManager.when_complete(_only_in_mirrors)
	HauntedHouse.behind_back(self, 30.0, Vector3.ZERO, func() -> void:
		if not covered and HauntedHouse.of(self).distance(global_position) > 3.0:
			cover(true, true))


func cover(now: bool, instant := false) -> void:
	covered = now
	_use.prompt = "Lift the cloth" if now else "Cover the mirror"
	if _tween != null:
		_tween.kill()
	var folded := Vector3(1.0, 1.0 if now else 0.13, 1.0 if now else 1.7)
	if instant:
		_cloth.scale = folded
	else:
		sound("haunted_front_cloth", Vector3.ZERO, -8.0)
		_tween = create_tween()
		_tween.tween_property(_cloth, ^"scale", folded, 0.9).set_trans(Tween.TRANS_SINE)
	if now:
		_ghost.fade(0.0)
		return
	lifts += 1
	fact("haunted_front_mirror")
	var house := HauntedHouse.of(self)
	if house != null and house.is_at_peace():
		_ghost.position = Vector3(0.5, -1.55, 5.4)
		_ghost.appear(1.5, 0.55)
		Captions.say(self, "Somebody at the back of the hall raises a glass to you.")
		return
	var steps := mini(lifts - 1, 3) if house != null and house.is_restless() else 0
	_ghost.position = Vector3(0.75 - 0.12 * steps, -1.55, 5.2 - 1.15 * steps)
	_ghost.rotation.y = PI
	_ghost.appear(2.4, 0.85)


## The player's own eyes never see the figure, however they turn.
func _only_in_mirrors() -> void:
	for piece: Node in _ghost.find_children("*", "VisualInstance3D", true, false):
		(piece as VisualInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
	var house := HauntedHouse.of(self)
	if house != null and house.player() != null:
		house.player().camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
