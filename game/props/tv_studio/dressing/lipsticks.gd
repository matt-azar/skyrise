extends Prop
## A stand of five lipsticks. Take one and draw on any mirror with it.

const TITLES: Array[String] = ["Curtain red lipstick", "Evening orange lipstick", "Rose lipstick", "Plum lipstick", "Bare lipstick"]


func _ready() -> void:
	for i: int in 5:
		var at := Vector3((i - 2) * 0.042, 0.03, 0)
		var stick := pivot(at)
		_build(stick, i)
		TvWeld.all(stick)
		var place := handle("Take the " + TITLES[i].to_lower(), Vector3(0.04, 0.12, 0.08), at + Vector3(0, 0.05, 0), func(player: Player) -> void:
			var held := Hands.of(player).item
			if held != null and held.id == StringName("lipstick:%d" % i):
				Hands.of(player).discard()
			elif stick.visible:
				_take(player, i)
			else:
				return
			FloorManager.when_complete(_refresh.bind(player)))
		place.set_meta(&"stick", stick)
		place.set_meta(&"shade", i)


func _refresh(player: Player) -> void:
	var held := Hands.of(player).item
	for node: Node in find_children("*", "Interactable", false, false):
		var place := node as Interactable
		var shade: int = place.get_meta(&"shade")
		var out: bool = held != null and held.id == StringName("lipstick:%d" % shade) and held.get_meta(&"stand", null) == self
		(place.get_meta(&"stick") as Node3D).visible = not out
		place.prompt = ("Put back the " if out else "Take the ") + TITLES[shade].to_lower()


func _take(player: Player, shade: int) -> void:
	var held := Held.new(StringName("lipstick:%d" % shade), TITLES[shade], Vector3(0.025, 0.085, 0.025))
	_build(held, shade)
	held.data = {"shade": shade}
	held.set_meta(&"stand", self)
	held.pose = Transform3D(Basis.from_euler(Vector3(-0.5, 0, 0.35)), Vector3(0.13, -0.17, -0.36))
	Hands.of(player).take(held)
	held.tree_exited.connect(func() -> void: # Put down somewhere: the stand finds another.
		if is_inside_tree():
			_refresh.call_deferred(player))
	sound("click", Vector3.ZERO, -14.0, 1.5)


func _build(parent: Node3D, shade: int) -> void:
	cylinder(0.0105, 0.05, Vector3(0, 0.025, 0), "#b08a45 r0.3 m1", parent)
	cylinder(0.009, 0.016, Vector3(0, 0.056, 0), "#e2d8c2 r0.3", parent)
	var bullet := "#" + TvMirror.SHADES[shade].to_html(false) + " r0.35"
	lathe([Vector2(0.0078, 0), Vector2(0.0078, 0.016), Vector2(0.004, 0.024), Vector2(0, 0.026)], Vector3(0, 0.062, 0), bullet, parent)
