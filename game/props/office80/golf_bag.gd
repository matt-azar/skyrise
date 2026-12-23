extends Prop
## Brandt's clubs. Take one and swing it. The office has a high enough ceiling.

const CLUBS: Array[Dictionary] = [
	{"name": "Driver", "kind": "wood", "color": "#5a1c10 r0.15", "remark": "Straight down the hall. In spirit."},
	{"name": "Seven iron", "kind": "iron", "loft": 0.55, "remark": "The one from the seventh hole."},
	{"name": "Sand wedge", "kind": "iron", "loft": 0.95, "remark": "There is still sand on it."},
	{"name": "Umbrella", "kind": "umbrella", "remark": "Bad luck, apparently. You feel fine."}]

var _next := 0
var _shown: Array[Node3D] = []
var _handle: Interactable


func _ready() -> void:
	var tilt := Basis(Vector3.RIGHT, -0.16)
	for i: int in CLUBS.size():
		var club := pivot(tilt * Vector3(-0.055 + (i % 2) * 0.1, 0.13, -0.045 + (i / 2) * 0.075))
		club.basis = tilt * Basis(Vector3.UP, i * 1.3) * Basis(Vector3.RIGHT, 0.03)
		_club(club, CLUBS[i])
		_shown.append(club)
	_handle = handle("Take a club", Vector3(0.36, 0.55, 0.36), Vector3(0, 1.0, -0.12), _take)


## Grip down, head up, the way clubs stand in a bag.
static func _club(home: Node3D, club: Dictionary) -> void:
	var maker := Prop.new()
	home.add_child(maker)
	maker.collision_layer = 0
	if club.kind == "umbrella":
		maker.lathe([Vector2(0, 0.0), Vector2(0.004, 0.02), Vector2(0.02, 0.12), Vector2(0.026, 0.62), Vector2(0.012, 0.72), Vector2(0.006, 0.74)], Vector3(0, 0.1, 0), "#2f6a66 r0.8", maker)
		maker.tube([Vector3(0, 0.8, 0), Vector3(0, 0.93, 0), Vector3(0.012, 0.965, 0), Vector3(0.04, 0.975, 0), Vector3(0.062, 0.955, 0), Vector3(0.066, 0.93, 0)], 0.009, "#5a3018 r0.4", maker)
		Office80Brandt.fuse(maker)
		return
	maker.cylinder(0.0125, 0.26, Vector3(0, 0.13, 0), "#1d1a18 r0.85", maker)
	maker.cylinder(0.0048, 0.68, Vector3(0, 0.6, 0), "chrome", maker)
	maker.cylinder(0.0068, 0.05, Vector3(0, 0.93, 0), "#1c1a18 r0.45", maker)
	if club.kind == "wood":
		maker.part(Shapes.sphere(Vector3(0.115, 0.062, 0.095), Blocks.material(club.color)), Vector3(0.045, 0.975, 0), maker)
		maker.rounded(Vector3(0.05, 0.035, 0.004), 0.0015, Vector3(0.045, 0.972, 0.044), Office80Brandt.IVORY, maker)
	else:
		var blade := maker.part(Shapes.prism(PackedVector2Array([Vector2(-0.008, -0.012), Vector2(0.01, -0.018), Vector2(0.085, 0.0), Vector2(0.09, 0.03), Vector2(0.075, 0.052), Vector2(0.006, 0.022), Vector2(-0.008, 0.012)]), 0.009, Blocks.material("#b8bcc0 r0.25 m1")), Vector3(0, 0.965, 0), maker)
		blade.rotation.x = club.loft
	Office80Brandt.fuse(maker)


func _process(_delta: float) -> void:
	var mine := Hands.has(self, "office80_club")
	_handle.prompt = "Put the club back" if mine else "Take a club"


func _take(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "office80_club"):
		_shown[int(hands.item.data.club)].show()
		hands.discard()
		sound("office80_steel_tick", Vector3(0, 0.9, -0.1), -4.0, 0.6)
		return
	var which := _next
	_next = (_next + 1) % CLUBS.size()
	for one: Node3D in _shown: # A club left lying somewhere is replaced.
		one.show()
	_shown[which].hide()
	var club := CLUBS[which]
	var held := Held.new(StringName("office80_club:%d" % which), club.name, Vector3(0.1, 0.06, 0.9))
	held.data["club"] = which
	held.mass = 0.5
	var swing := Node3D.new()
	held.add_child(swing)
	_club(swing, club)
	swing.position.y = 0.03
	swing.rotation.x = -PI / 2.0
	held.pose = Transform3D(Basis.from_euler(Vector3(0.75, 0.2, 0.0)), Vector3(0.2, -0.34, -0.3))
	held.verb = "Open" if club.kind == "umbrella" else "Swing"
	held.on_use = func(by: Player) -> void:
		if held.get_meta(&"busy", false):
			return
		held.set_meta(&"busy", true)
		var tween := held.create_tween().set_trans(Tween.TRANS_SINE)
		if club.kind == "umbrella":
			tween.tween_property(swing, "rotation:x", -0.4, 0.3)
			Captions.say(by, "It opens halfway and thinks better of it." if randf() < 0.5 else String(club.remark))
		else:
			tween.tween_property(swing, "rotation", Vector3(0.7, 0.9, 0), 0.55)
			tween.tween_interval(0.12)
			tween.tween_callback(func() -> void: Sounds.play(by.camera, "office80_club_swing", Vector3(0, -0.4, -0.5), -4.0, 1.0 + which * 0.08))
			tween.tween_property(swing, "rotation", Vector3(-2.7, 0.2, 0), 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tween.tween_property(swing, "rotation", Vector3(-4.2, -0.9, 0), 0.28).set_ease(Tween.EASE_OUT)
			tween.tween_interval(0.25)
			tween.tween_callback(func() -> void:
				swing.rotation.x += TAU
				if not held.has_meta(&"swung"):
					held.set_meta(&"swung", true)
					Captions.say(by, club.remark))
		tween.tween_property(swing, "rotation", Vector3(-PI / 2.0, 0, 0), 0.45)
		tween.tween_callback(held.set_meta.bind(&"busy", false))
	sound("office80_steel_tick", Vector3(0, 0.9, -0.1), -4.0, 0.7)
	hands.take(held)
