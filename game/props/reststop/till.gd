extends Prop
## The store's register. It takes money for gasoline, and gives it back.

var _drawer: Node3D
var _busy := false


func _ready() -> void:
	_drawer = pivot(Vector3(0, 0.055, 0))
	rounded(Vector3(0.38, 0.09, 0.02), 0.005, Vector3(0, 0, 0.21), "#2a3032 r0.4 m0.5", _drawer)
	box(Vector3(0.35, 0.05, 0.32), Vector3(0, -0.01, 0.04), "#14181a r0.7", _drawer)
	var shown := words("NO SALE", 0.034, Vector3(0, 0.34, 0.012), Color("5affc8"), "terminal")
	handle("Pay for gas", Vector3(0.42, 0.4, 0.42), Vector3(0, 0.2, 0), func(_player: Player) -> void:
		if _busy:
			return
		var owed := 0.0
		for node: Node in get_tree().get_nodes_in_group(&"reststop_pump"):
			owed += (node as RestStopPump).sale
		if owed <= 0.0:
			sound("reststop_toggle", Vector3.UP * 0.2, -8.0)
			Captions.say(self, "NO SALE, it says. It sounds pleased.")
			return
		_busy = true
		shown.text = "$%.2f" % owed
		sound("reststop_ding", Vector3.UP * 0.2, -6.0)
		Captions.say(self, "$%.2f, it says, and then: PAID LAST TIME." % owed)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_drawer, "position:z", 0.2, 0.2)
		move.tween_interval(1.6)
		move.tween_property(_drawer, "position:z", 0.0, 0.25)
		move.tween_callback(func() -> void:
			_busy = false
			shown.text = "THANKS"))
