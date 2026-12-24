class_name HauntedStudyFlier
extends HauntedProp
## A book that thinks it is a bat. While nobody looks it is somewhere else, and
## now and then it goes there in plain sight, slowly, beating its covers.
##
## Its perches are places on the plan: [x, height, z, yaw].

const PAGE := Vector2(0.075, 0.155)

@export var perches: Array = []

var perch := 0
var is_flying := false

var _covers: Array[Node3D] = []
var _handle: Interactable
var _wait := 25.0
var _count := 0


func _ready() -> void:
	for side: float in [-1.0, 1.0]:
		var half := pivot(Vector3.ZERO)
		rounded(Vector3(0.115, 0.004, 0.17), 0.0015, Vector3(side * 0.0575, 0.002, 0), "#2a1c30 r0.7", half)
		var leaves := box(Vector3(0.105, 0.012, 0.158), Vector3(side * 0.053, 0.01, 0), "#cdbd97 r0.9", half)
		leaves.rotation.z = side * 0.03
		for i: int in 7:
			box(Vector3(0.075, 0.0004, 0.0016), Vector3(side * 0.053, 0.0185 + 0.0007, -0.055 + i * 0.018), "#5a4c38 r0.9", half)
		_covers.append(half)
	_handle = handle("Pick up the book", Vector3(0.26, 0.09, 0.2), Vector3(0, 0.03, 0), func(_player: Player) -> void: _pick_up())
	_place(0)
	_open(0.12)


func _pick_up() -> void:
	if is_flying:
		return
	sound("page", Vector3.ZERO, -8.0)
	Captions.say(self, HauntedStudy.line("flier", _count), 3.5)
	_count += 1
	await get_tree().create_timer(2.4, false).timeout
	if is_inside_tree() and not is_flying:
		fly()


## Goes to the next perch in plain sight.
func fly() -> void:
	is_flying = true
	_handle.enabled = false
	var to := (perch + 1 + randi() % maxi(perches.size() - 1, 1)) % perches.size()
	var from := position
	var goal := _spot(to)
	var turned := rotation.y
	var way := atan2(goal.x - from.x, goal.z - from.z)
	var seconds := clampf(from.distance_to(goal) / 1.15, 2.5, 8.0)
	perch = to
	var tween := create_tween()
	tween.tween_method(func(part: float) -> void:
		var eased := smoothstep(0.0, 1.0, part)
		var height := sin(part * PI) * 0.75
		position = from.lerp(goal, eased) + Vector3(0, height + sin(part * seconds * 7.0) * 0.05 * sin(part * PI), 0)
		rotation.y = lerp_angle(lerp_angle(turned, way, minf(part * 6.0, 1.0)), deg_to_rad(float(perches[to][3])), smoothstep(0.85, 1.0, part))
		rotation.x = -0.25 * sin(part * PI)
		_open(0.45 + 0.5 * sin(part * seconds * 7.0) if part < 0.97 else 0.12), 0.0, 1.0, seconds)
	for beat: int in floori(seconds / 0.9):
		tween.parallel().tween_callback(func() -> void: sound("haunted_study_flap", Vector3.ZERO, -8.0, randf_range(0.85, 1.05))).set_delay(beat * 0.9)
	tween.tween_callback(func() -> void:
		is_flying = false
		_handle.enabled = true
		sound("thud", Vector3.ZERO, -20.0, 1.5)
		_place(to))


## Lifts both covers, in radians.
func _open(angle: float) -> void:
	_covers[0].rotation.z = -angle
	_covers[1].rotation.z = angle


func _spot(which: int) -> Vector3:
	var at: Array = perches[which]
	var ground := position.y - fposmod(position.y, 4.0) if perch == which else floorf(position.y / 4.0) * 4.0
	return Vector3(at[0], ground + float(at[1]), at[2])


func _place(which: int) -> void:
	if perches.is_empty():
		return
	position = _spot(which)
	perch = which
	rotation = Vector3(0, deg_to_rad(float(perches[which][3])), 0)
	_open(0.12)


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0 or is_flying or perches.size() < 2:
		return
	_wait = randf_range(20.0, 45.0)
	if not HauntedStudy.is_near(self, 11.0) or not HauntedStudy.may_startle(self):
		return
	if HauntedStudy.is_watched(self, global_position):
		if randf() < 0.5:
			fly()
		return
	var to := (perch + 1) % perches.size()
	if not HauntedStudy.is_watched(self, (get_parent() as Node3D).to_global(_spot(to))):
		_place(to)
		sound("thud", Vector3.ZERO, -16.0, 1.4)
