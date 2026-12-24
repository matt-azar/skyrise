class_name HauntedChalk
extends Prop
## A stub of chalk to number the walls with. After a few numbers, somebody else
## joins in, and is ahead of you.

const ID := &"chalk"
const MOST := 40
const REACH := 2.4
const TOP := 0.92

## Each is {"at": [x, y, z], "yaw": radians, "text": String, "theirs": bool}.
var marks: Array[Dictionary] = []
var count := 0

var _drawn: Array[Node3D] = []


func _ready() -> void:
	remember()
	for i: int in 4:
		var stub := cylinder(0.008, 0.05 + 0.012 * i, Vector3(-0.09 + i * 0.045, TOP + 0.01, 0.2), "#ece8dc r0.95")
		stub.rotation = Vector3(PI / 2.0, 0.5 * i, 0)
	handle("Take some chalk", Vector3(0.4, 0.14, 0.3), Vector3(0, TOP + 0.05, 0.2), func(player: Player) -> void:
		Hands.of(player).take(_stub()))
	var timer := Timer.new()
	timer.wait_time = 6.0
	timer.autostart = true
	timer.timeout.connect(_join_in)
	add_child(timer)


func capture() -> Variant:
	return {"marks": marks, "count": count}


func restore(state: Variant) -> void:
	for old: Node3D in _drawn:
		old.queue_free()
	_drawn.clear()
	marks.clear()
	count = int(state.count)
	for mark: Dictionary in state.marks:
		_add(mark)


## Writes the next number on whatever wall the player looks at.
func write(player: Player) -> bool:
	var eye := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(eye, eye - player.camera.global_basis.z * REACH, 1, [player.get_rid()])
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty() or absf((hit.normal as Vector3).y) > 0.3:
		return false
	count += 1
	_put(hit.position, hit.normal, str(count), false)
	sound("haunted_under_chalk", to_local(hit.position), -8.0, randf_range(0.95, 1.1))
	return true


func _stub() -> Held:
	var held := Held.new(ID, "Chalk", Vector3(0.03, 0.03, 0.08))
	held.verb = "Number the wall"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.5, 0.3, 0)), Vector3(0.16, -0.18, -0.4))
	Blocks.add_mesh(held, "Stick", Blocks.cylinder_mesh(Vector3(0.016, 0.075, 0.016), "#ece8dc r0.95"), Vector3(0, 0.01, 0)).rotation.x = PI / 2.0
	held.on_use = func(player: Player) -> void: write(player)
	return held


func _join_in() -> void:
	var house := HauntedHouse.of(self)
	if house == null or house.player_place() != "catacombs":
		return
	var theirs := marks.filter(func(mark: Dictionary) -> bool: return mark.theirs).size()
	if (marks.size() - theirs) < 3 * (theirs + 1) or house.is_at_peace():
		return
	# Onto a wall behind the player, at arm's length from where they are.
	var eye := house.player().camera.global_position
	var space := get_world_3d().direct_space_state
	for i: int in 8:
		var way := Vector3.FORWARD.rotated(Vector3.UP, i * TAU / 8.0)
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + way * 3.0, 1, [house.player().get_rid()]))
		if hit.is_empty() or house.is_watched((hit.position as Vector3) + (hit.normal as Vector3) * 0.05) or eye.distance_to(hit.position) < 0.7:
			continue
		var said: Array = HauntedTomb.written().chalk
		_put(hit.position, hit.normal, str(count + 1) if theirs % 2 == 0 else String(said[(theirs / 2) % said.size()]), true)
		if theirs % 2 == 0:
			count += 1
		sound("haunted_under_chalk", to_local(hit.position), -13.0, 0.75)
		return


func _put(at: Vector3, normal: Vector3, text: String, theirs: bool) -> void:
	var place := to_local(at)
	_add({"at": [place.x, place.y, place.z], "yaw": atan2(normal.x, normal.z) - global_rotation.y, "text": text, "theirs": theirs})
	if marks.size() > MOST:
		marks.remove_at(0)
		(_drawn.pop_front() as Node3D).queue_free()


func _add(mark: Dictionary) -> void:
	marks.append(mark)
	var holder := pivot(Vector3(mark.at[0], mark.at[1], mark.at[2]))
	holder.rotation.y = mark.yaw
	var made := words(mark.text, 0.17 if not mark.theirs else 0.14, Vector3(0, 0, 0.012), Color(0.93, 0.91, 0.85, 0.85) if not mark.theirs else Color(0.85, 0.9, 0.93, 0.8), "hand" if not mark.theirs else "script", holder)
	made.rotation.z = randf_range(-0.12, 0.12)
	made.shaded = true
	_drawn.append(holder)
