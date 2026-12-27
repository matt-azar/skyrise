extends Prop
## A boulder that weighs nothing. Pick it up, and throw it.

@export var size := 0.5


func _ready() -> void:
	add_child(_rock(size))
	handle("Lift the boulder", Vector3.ONE * size, Vector3(0, size * 0.45, 0), func(player: Player) -> void:
		var held := Held.new(&"foam_boulder", "Boulder", Vector3(size, size * 0.8, size) * 0.9)
		held.add_child(_rock(size))
		held.pose = Transform3D(Basis.IDENTITY, Vector3(0.0, -0.25 - size * 0.62, -0.55 - size * 0.5))
		held.mass = 0.4
		held.verb = "Throw"
		held.own_throw = true
		held.made_of = &"soft"
		held.on_use = func(by: Player) -> void: _throw(by)
		Hands.of(player).take(held)
		if not Facts.has("tv.boulder"):
			Facts.put("tv.boulder")
			Captions.say(player, "Painted foam.")
		queue_free()).name = "Lift"


static func _throw(by: Player) -> void:
	var rock := Hands.of(by).put_down()
	if rock == null:
		return
	rock.gravity_scale = 0.75
	rock.linear_velocity = -by.camera.global_basis.z * 6.5 + Vector3.UP * 2.2
	rock.angular_velocity = by.camera.global_basis.x * -3.0
	rock.physics_material_override = PhysicsMaterial.new()
	rock.physics_material_override.bounce = 0.45
	rock.contact_monitor = true
	rock.max_contacts_reported = 2
	rock.body_entered.connect(func(_hit: Node) -> void:
		if rock.linear_velocity.length() > 0.8:
			Sounds.play(rock, "tv_attic_foam", Vector3.ZERO, -4.0, randf_range(0.6, 0.75)))
	Sounds.play(by.camera, "tv_attic_curtain", Vector3(0, 0, -0.5), -14.0, 2.0)


## A sculpted stone, with one chipped corner showing yellow foam.
static func _rock(wide: float) -> Node3D:
	var root := Node3D.new()
	MadeModel.add(root, "res://art/models/studio_things/studio_things.glb", "boulder", Vector3.ZERO, Vector3.ZERO, wide)
	return root
