extends PenthouseTerraceProp
## The watering can's place. It holds five pours and fills at the tap.


func _ready() -> void:
	var stand := model("watering_can_metal_01", Vector3.ZERO)
	stand.rotation.y = 0.7
	var take := handle("Take the watering can", Vector3(0.32, 0.26, 0.32), Vector3(0, 0.12, 0), func(_player: Player) -> void: pass)
	take.used.connect(func(player: Player) -> void:
		if stand.visible:
			stand.hide()
			take.prompt = "Put the watering can back"
			Hands.of(player).take(_can())
			sound("ice_drop", Vector3.ZERO, -16.0, 0.6)
		elif Hands.has(self, "watering_can"):
			Hands.of(player).discard()
			stand.show()
			take.prompt = "Take the watering can"
			sound("ice_drop", Vector3.ZERO, -14.0, 0.5))


func _can() -> Held:
	var held := Held.new(&"watering_can", "Watering can", Vector3(0.22, 0.2, 0.4))
	held.pose = Transform3D(Basis(Vector3.UP, PI * 0.93), Vector3(0.26, -0.42, -0.62))
	held.mass = 1.2
	held.data = {"water": 0.0}
	model("watering_can_metal_01", Vector3.ZERO, held)
	return held


## Pours once if the player carries a can with water in it. Everything that
## grows here asks this first.
static func pour(from: PenthouseTerraceProp, at: Vector3) -> bool:
	var held := Hands.carried(from)
	if held == null or held.id != &"watering_can":
		return false
	if float(held.data.water) < 0.1:
		Captions.say(from, "The can is empty. The tap is by the bench.")
		return false
	held.data["water"] = float(held.data.water) - 0.2
	from.sound("penthouse_terrace_pour", at, -4.0)
	var tilt := held.create_tween().set_trans(Tween.TRANS_SINE)
	tilt.tween_property(held, "rotation:x", held.pose.basis.get_euler().x + 0.55, 0.3)
	tilt.tween_interval(1.0)
	tilt.tween_property(held, "rotation:x", held.pose.basis.get_euler().x, 0.3)
	return true
