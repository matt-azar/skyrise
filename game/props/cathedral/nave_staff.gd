extends Prop
## The verger's staff on its pegs. The verger walks ahead of processions with it. Tapped on the
## floor, it can be heard from one end of the church to the other.

const REST := Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0.075))

var _here: Node3D
var _use: Interactable


func _ready() -> void:
	_here = pivot(REST.origin)
	part(_mesh(), Vector3.ZERO, _here)
	_use = handle("Take the verger's staff", Vector3(0.24, 1.3, 0.16), Vector3(0, 0.85, 0.08), _on_used)
	_show(not Hands.has(self, "cathedral_staff")) # They may have walked in with it.


func _mesh() -> Mesh:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0, 0), Vector2(0.014, 0), Vector2(0.016, 0.02), Vector2(0.012, 0.06), Vector2(0.013, 0.60), Vector2(0.017, 0.62), Vector2(0.017, 0.65), Vector2(0.013, 0.67), Vector2(0.012, 1.26), Vector2(0, 1.26)], Vector3.ZERO, "#1d1510 r0.35", Vector3.ZERO, 12)
	made.lathe([Vector2(0.012, 0), Vector2(0.026, 0.02), Vector2(0.018, 0.05), Vector2(0.034, 0.07), Vector2(0.034, 0.075), Vector2(0.014, 0.09), Vector2(0, 0.09)], Vector3(0, 1.24, 0), "#c9ccd2 r0.25 m0.95", Vector3.ZERO, 14)
	made.ball(Vector3(0.030, 0.030, 0.030), Vector3(0, 1.345, 0), "#c9ccd2 r0.25 m0.95", Vector3.ZERO, 12)
	made.prism(PackedVector2Array([Vector2(-0.008, 0), Vector2(0.008, 0), Vector2(0.006, 0.045), Vector2(0.036, 0.042), Vector2(0.036, 0.060), Vector2(0.006, 0.057), Vector2(0.009, 0.092), Vector2(-0.009, 0.092),
			Vector2(-0.006, 0.057), Vector2(-0.036, 0.060), Vector2(-0.036, 0.042), Vector2(-0.006, 0.045)]), 0.007, Vector3(0, 1.355, 0), "#c9ccd2 r0.25 m0.95") # A cross in silver
	return made.build()


func _on_used(player: Player) -> void:
	if not _here.visible:
		if Hands.has(self, "cathedral_staff"):
			Hands.of(player).discard()
			sound("cathedral_nave_latch", Vector3(0, 1.3, 0.1), -8.0, 1.2)
			_show(true)
		else:
			Captions.say(self, "The staff is not on its pegs.", 2.5)
		return
	var staff := Held.new(&"cathedral_staff", "Verger's staff", Vector3(0.07, 1.4, 0.07))
	staff.add_child(MeshInstance3D.new())
	(staff.get_child(0) as MeshInstance3D).mesh = _mesh()
	staff.pose = Transform3D(Basis.from_euler(Vector3(-0.10, 0, -0.10)), Vector3(0.30, -1.22, -0.62))
	staff.verb = "Tap the floor"
	staff.on_use = _tap
	sound("cathedral_nave_latch", Vector3(0, 1.3, 0.1), -8.0)
	Hands.of(player).take(staff)
	_show(false)


func _tap(player: Player) -> void:
	var staff := Hands.of(player).item
	if staff != null:
		var down := staff.create_tween()
		down.tween_property(staff.get_child(0), ^"position:y", 0.09, 0.12)
		down.tween_property(staff.get_child(0), ^"position:y", 0.0, 0.07)
	await get_tree().create_timer(0.18, false).timeout
	if not is_inside_tree() or not is_instance_valid(player):
		return
	Sounds.play(player, "cathedral_nave_staff", Vector3(0.3, 0.1, -0.6), 0.0)
	var here := Cathedral.of(self)
	if here != null:
		here.tell(&"tapped")
		await get_tree().create_timer(0.55, false).timeout
		if is_inside_tree() and is_instance_valid(player):
			Sounds.play(player, "cathedral_nave_echo", Vector3(0, 2, -14), -8.0, 0.8)


func _show(on_pegs: bool) -> void:
	_here.visible = on_pegs
	_use.prompt = "Take the verger's staff" if on_pegs else "Put the staff back"
