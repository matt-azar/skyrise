class_name ArcadeStock
extends Prop
## Shelves of things to take down, look at and put back. All that is still there
## is drawn as one mesh, which is made again when something comes or goes.
##
## What was carried off is back in its place the next time the floor is visited,
## unless it is still in the player's hand.

class Piece:
	var id := &""
	var title := ""
	var at := Transform3D.IDENTITY # The middle of its underside.
	var size := Vector3.ONE
	var make := Callable() # Gets a ModelKit whose `place` is set.
	var verb := ""
	var on_use := Callable()
	var out := false
	var handle: Interactable

const GROUP := &"arcade_stock"

var pieces: Array[Piece] = []

var _drawn: MeshInstance3D


func add_piece(id: StringName, title: String, at: Transform3D, size: Vector3, make: Callable, verb := "", on_use := Callable()) -> Piece:
	var piece := Piece.new()
	piece.id = id
	piece.title = title
	piece.at = at
	piece.size = size
	piece.make = make
	piece.verb = verb
	piece.on_use = on_use
	piece.handle = handle("", size, Vector3.ZERO, _use.bind(piece))
	piece.handle.transform = at * Transform3D(Basis.IDENTITY, Vector3.UP * size.y / 2.0)
	pieces.append(piece)
	return piece


## Draws the pieces. Call once after adding them all.
func stack() -> void:
	add_to_group(GROUP)
	for piece: Piece in pieces:
		piece.out = Hands.has(self, piece.id)
	_draw_pieces()


func find_piece(id: StringName) -> Piece:
	for piece: Piece in pieces:
		if piece.id == id:
			return piece
	return null


## Puts a piece back in its place, wherever it was.
func bring_back(id: StringName) -> void:
	var piece := find_piece(id)
	if piece != null and piece.out:
		piece.out = false
		_draw_pieces()


## Leaves a piece's place empty, because it is in use somewhere else.
func mark_out(id: StringName) -> void:
	var piece := find_piece(id)
	if piece != null and not piece.out:
		piece.out = true
		_draw_pieces()


func take_out(piece: Piece) -> Held:
	piece.out = true
	_draw_pieces()
	return hold(piece)


## A copy of a piece for the hand.
static func hold(piece: Piece) -> Held:
	var item := Held.new(piece.id, piece.title, piece.size)
	item.verb = piece.verb
	item.on_use = piece.on_use
	item.pose = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-8), deg_to_rad(-14), 0)), Vector3(0.2, -0.17 - piece.size.y * 0.5, -0.5))
	var kit := ModelKit.new()
	piece.make.call(kit)
	kit.finish(item)
	return item


func _use(player: Player, piece: Piece) -> void:
	if not piece.out:
		var hands := Hands.of(player)
		if hands.item != null: # Something else from here goes back by itself.
			var other := find_piece(hands.item.id)
			if other != null:
				hands.discard()
				bring_back(other.id)
		hands.take(take_out(piece))
		sound("museum_small_tap", piece.at.origin, -10.0, 1.1)
		_taken(piece)
	elif Hands.has(self, piece.id):
		Hands.of(player).discard()
		bring_back(piece.id)
		sound("museum_small_tap", piece.at.origin, -8.0, 0.9)
	else:
		Captions.say(self, "%s goes here." % piece.title)


## Override to do something when a piece is taken.
func _taken(_piece: Piece) -> void:
	pass


func _draw_pieces() -> void:
	if _drawn != null:
		_drawn.queue_free()
	var kit := ModelKit.new()
	for piece: Piece in pieces:
		piece.handle.prompt = ("Put back " if piece.out else "Take ") + piece.title
		if not piece.out:
			kit.place = piece.at
			piece.make.call(kit)
	_drawn = kit.finish(self)
