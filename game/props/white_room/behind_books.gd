extends Prop
## A shelf of books that are only covers. Each can be taken and opened.

const TITLES: Array[Array] = [
	["A Book", "#7a2f2a", "Two covers, meeting."],
	["The Other Book", "#2f4a66", "Nothing. It feels as if it was just about to say something."],
	["Volume Two", "#4b5a3a", "There is no page one in Volume Two either."],
	["Volume Two", "#4b5a3a", "The same as Volume Two."],
	["How It Ends", "#23272c", "It ends at once."],
	["Red", "#a8402c", "Red, all the way through."],
	["Letters to Nobody", "#b59a68", "They are not in here. They must have been sent."],
	["Book, With Sea", "#3f7a86", "Held to the ear, it makes a sound."],
	["Quiet Stories", "#5a4a66", "Very."],
	["The Middle Part", "#7d7a6c", "Missing."],
	["What People Say", "#8a5a34", "\"Hello,\" probably."],
	["Index", "#39424a", "It lists one thing, and the thing is this book."],
]


func _ready() -> void:
	var shelf := Node3D.new()
	add_child(shelf)
	for row: int in 2:
		for i: int in TITLES.size() * 2:
			var k := (i * 5 + row * 7) % TITLES.size()
			var tall := 0.22 + 0.05 * fmod(k * 0.37, 1.0)
			var at := Vector3((i - TITLES.size() + 0.5) * 0.043, [0.92, 1.38][row] + tall / 2.0, 0.03)
			box(Vector3(0.038, tall, 0.17), at, TITLES[k][1] + " r0.7", shelf)
			box(Vector3(0.0385, 0.003, 0.1702), at + Vector3(0, tall * 0.36, 0), WhiteRoomKit.GOLD, shelf)
			box(Vector3(0.0385, 0.003, 0.1702), at - Vector3(0, tall * 0.36, 0), WhiteRoomKit.GOLD, shelf)
			var title := words(String(TITLES[k][0]).to_upper(), 0.017, at + Vector3(0, 0, 0.0865), Color("ecdcb4"), "serif_bold")
			title.rotation.z = -PI / 2.0
			title.visibility_range_end = 5.0
	part(WhiteRoomKit.join(shelf), Vector3.ZERO)
	for row: int in 2:
		handle("Take a book", Vector3(1.06, 0.32, 0.24), Vector3(0, [1.06, 1.52][row], 0.04), func(player: Player) -> void:
			sound("page", Vector3(0, 1.2, 0), -12.0, 0.8)
			var next := int(Facts.value("white_room_books", 0))
			Facts.put("white_room_books", next + 1)
			Hands.of(player).take(hold(next % TITLES.size())))


static func hold(i: int) -> Held:
	var item := Held.new(&"empty_book", TITLES[i][0], Vector3(0.17, 0.03, 0.23))
	var paint := String(TITLES[i][1]) + " r0.7"
	for lid: int in 2:
		var hinge := Node3D.new()
		hinge.name = ["Back", "Front"][lid]
		hinge.position = Vector3(-0.08, 0.004 + lid * 0.02, 0)
		item.add_child(hinge)
		var cover := MeshInstance3D.new()
		cover.mesh = Blocks.box_mesh(Vector3(0.16, 0.005, 0.22), paint)
		cover.position.x = 0.08
		hinge.add_child(cover)
	var spine := MeshInstance3D.new()
	spine.mesh = Blocks.box_mesh(Vector3(0.004, 0.026, 0.22), paint)
	spine.position = Vector3(-0.081, 0.014, 0)
	item.add_child(spine)
	var title := Label3D.new()
	title.text = TITLES[i][0]
	title.font = Lettering.font("serif_bold")
	title.font_size = 64
	title.pixel_size = 0.0003
	title.modulate = Color("ecdcb4")
	title.outline_size = 0
	title.position = Vector3(0.08, 0.0032, -0.03)
	title.rotation.x = -PI / 2.0
	title.width = 480.0
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.get_node(^"Front").add_child(title)
	item.pose = Transform3D(Basis(Vector3.RIGHT, 0.95) * Basis(Vector3.UP, 0.1), Vector3(0.12, -0.2, -0.45))
	item.verb = "Open"
	item.on_use = func(player: Player) -> void:
		var held := Hands.of(player).item
		var front := held.get_node(^"Front") as Node3D
		var opening := held.verb == "Open"
		front.create_tween().tween_property(front, "rotation:z", 2.3 if opening else 0.0, 0.35).set_trans(Tween.TRANS_SINE)
		Sounds.play(player.camera, "page", Vector3.ZERO, -8.0, 0.8 if opening else 0.7)
		if opening:
			Captions.say(player, TITLES[i][2], 4.0)
		held.verb = "Close" if opening else "Open"
		Hands.of(player).describe()
	return item
