class_name RomeCampWatch
extends Prop
## Where the watch is posted. The player chooses tonight's word, takes the lantern and
## gives the word to the four posts round the camp. It does not come back quite the same.

const WORDS: Array[String] = ["Liberty", "Philippi", "Ides of March", "Cato"]
## What the last post heard.
const HEARD: Dictionary[String, String] = {"Liberty": "“Library”", "Philippi": "“Philippa”", "Ides of March": "“Hides and starch”", "Cato": "“Potato”"}
const HINT := "[1]–[4]  Choose the word      [Esc]  Leave it"
const LANTERN := &"rome_lantern"
const HOOK := Vector3(0.5, 1.72, 0.17)

var word := ""
var posts: Array[int] = []
var rounds := 0

var _station: PropStation
var _written: Label3D
var _lantern: Node3D
var _take: Interactable


func _ready() -> void:
	add_to_group(&"rome_camp_watch")
	box(Vector3(0.62, 0.4, 0.02), Vector3(-0.17, 1.5, 0.03), RomeCampKit.DARKWOOD)
	box(Vector3(0.55, 0.33, 0.022), Vector3(-0.17, 1.5, 0.031), "#2c211a r0.45")
	words("THE WORD", 0.045, Vector3(-0.17, 1.612, 0.044), Color("b79a68"), "serif_bold")
	_written = words("", 0.088, Vector3(-0.17, 1.49, 0.044), Color("d9c79c"), "hand")
	tube([Vector3(0.5, 1.95, 0.02), Vector3(0.5, 1.99, 0.12), Vector3(0.5, 1.94, 0.18)], 0.008, RomeCampKit.IRON)
	_lantern = lantern(self)
	_lantern.position = HOOK - Vector3(0, 0.1, 0)
	_station = station("Choose the word for tonight", HINT, Vector3(0.62, 0.44, 0.14), Vector3(-0.17, 1.5, 0.07), Vector3(-0.05, 1.6, 0.95), Vector3(-0.05, 1.5, 0))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: Captions.offer(self, WORDS))
	_station.finished.connect(func() -> void: Captions.offer(self, []))
	_take = handle("Take the lantern", Vector3(0.24, 0.36, 0.24), HOOK + Vector3(0, 0.03, 0.02), _take_lantern)
	KeptPlace.of(_take, [_lantern], LANTERN)
	remember()
	_show()


## A horn lantern: a frame, thin panes and a flame.
static func lantern(parent: Node3D) -> Node3D:
	var made := Node3D.new()
	parent.add_child(made)
	var iron := Blocks.material(RomeCampKit.IRON)
	var parts: Array = [[Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.06, 0), Vector2(0.062, 0.012), Vector2(0, 0.014)]), iron, 12), RomeCampKit.put(Vector3.ZERO)],
			[Shapes.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0.05, 0.03), Vector2(0.015, 0.05), Vector2(0, 0.052)]), iron, 12), RomeCampKit.put(Vector3(0, 0.16, 0))],
			[Shapes.tube(PackedVector3Array([Vector3(-0.045, 0.18, 0), Vector3(-0.035, 0.25, 0), Vector3(0, 0.27, 0), Vector3(0.035, 0.25, 0), Vector3(0.045, 0.18, 0)]), 0.004, iron, 5), RomeCampKit.put(Vector3.ZERO)]]
	for i: int in 4:
		var a := TAU * (i + 0.5) / 4.0
		parts.append([Blocks.box_mesh(Vector3(0.006, 0.15, 0.006), RomeCampKit.IRON), RomeCampKit.put(Vector3(cos(a) * 0.052, 0.085, sin(a) * 0.052))])
	var frame := MeshInstance3D.new()
	frame.mesh = RomeCampKit.merge(parts)
	made.add_child(frame)
	var pane := MeshInstance3D.new()
	pane.mesh = Shapes.lathe(PackedVector2Array([Vector2(0.046, 0), Vector2(0.046, 0.145)]), Blocks.material("#ffb45e a0.35 g0.7"), 12)
	pane.position.y = 0.013
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.add_child(pane)
	RomeFlame.add(made, Vector3(0, 0.05, 0), 0.07)
	return made


func _on_pressed(event: InputEvent) -> void:
	var picked := Captions.picked(event)
	if picked < 0 or picked >= WORDS.size():
		return
	word = WORDS[picked]
	posts.clear()
	get_tree().call_group(&"rome_camp_post", &"put_out")
	sound("rome_camp_scratch", Vector3(0, 1.5, 0), -4.0)
	var rome := Rome.of(self)
	if rome != null:
		rome.memory["word"] = word
		rome.tell(&"password", {"word": word})
	_show()
	Captions.offer(self, [])
	Captions.say(self, "The word is %s. Take the lantern, and give it to the four posts." % word)
	_station.leave()


func _take_lantern(player: Player) -> void:
	if word.is_empty():
		Captions.say(self, "Choose the word at the board first.")
		return
	var held := Held.new(LANTERN, "Lantern", Vector3(0.14, 0.27, 0.14))
	lantern(held)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 0.12, 0)
	light.light_color = Color("ffb066")
	light.light_energy = 0.9
	light.omni_range = 5.5
	light.light_bake_mode = Light3D.BAKE_DISABLED
	held.add_child(light)
	held.pose = Transform3D(Basis.IDENTITY, Vector3(-0.3, -0.42, -0.55))
	held.data["word"] = word
	Hands.of(player).take(held)
	sound("rome_camp_leather", HOOK, -6.0)


## A post tells it that the word has come. Returns how many have it.
func report(number: int) -> int:
	if not posts.has(number):
		posts.append(number)
	if posts.size() == 4:
		rounds += 1
		_finish.call_deferred()
	_show()
	return posts.size()


func _finish() -> void:
	await get_tree().create_timer(3.2, false).timeout
	Captions.say(self, "All four posts have the word. The last one heard it as %s." % HEARD.get(word, "something else"), 5.0)
	Rome.play(self, "4.2")


func _show() -> void:
	_written.text = word
	_station.prompt = "Choose the word for tonight" if word.is_empty() else "Change the word"


func capture() -> Dictionary:
	return {"word": word, "posts": posts, "rounds": rounds}


func restore(state: Dictionary) -> void:
	word = String(state.get("word", ""))
	rounds = int(state.get("rounds", 0))
	posts.clear()
	for number: Variant in state.get("posts", []):
		posts.append(int(number))
	_show()
