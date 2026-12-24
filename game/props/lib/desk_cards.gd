class_name LibDeskCards
extends RefCounted
## The cards of one bank of the catalog, by "author", "title" or "subject", in order, and how
## they are dealt out over its drawers. Every card stands for a real book, the player's own
## included, or refers to another heading.
##
## A card is {"head", "sort", "entry"} or {"head", "sort", "see": heading}.

const EACH := 5 ## About how many cards to a drawer.

var by: String
var cards: Array[Dictionary] = []
var starts: PackedInt32Array = [] ## The first card of every drawer in use.


func _init(kind: String, from: Node) -> void:
	by = kind
	var books: Array = LibBooks.all().values() + LibBooks.own(from).values()
	var heads: Dictionary[String, bool] = {}
	for book: Dictionary in books:
		var under: Array = [book.get("author", "")] if by == "author" else [book.get("title", "")] if by == "title" else book.get("subjects", [])
		for head: String in under:
			if head.is_empty():
				head = "Anonymous"
			heads[head] = true
			cards.append({"head": head, "sort": sorted_as(head) + "\t" + sorted_as(String(book.get("title", ""))), "entry": book})
	if by != "title":
		var see: Dictionary = (LibDeskWords.all().see as Dictionary)[by]
		for head: String in see:
			if heads.has(String(see[head])) and not heads.has(head):
				cards.append({"head": head, "sort": sorted_as(head), "see": see[head]})
	cards.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return String(a.sort) < String(b.sort))


## Deals the cards over at most `most` drawers, breaking between headings where it can.
func deal(most: int) -> void:
	starts = []
	if cards.is_empty():
		return
	var drawers := clampi(ceili(cards.size() / float(EACH)), 1, most)
	var each := cards.size() / float(drawers)
	for i: int in drawers:
		var at := roundi(i * each)
		if i > 0:
			for off: int in [0, 1, -1, 2, -2]:
				if at + off > starts[-1] and at + off < cards.size() and cards[at + off].head != cards[at + off - 1].head:
					at += off
					break
			if at <= starts[-1]:
				continue
		starts.append(at)


## The cards in one drawer, which may be none.
func in_drawer(drawer: int) -> Array[Dictionary]:
	if drawer >= starts.size():
		return []
	return cards.slice(starts[drawer], starts[drawer + 1] if drawer + 1 < starts.size() else cards.size())


## "Aus – Bro".
func label(drawer: int) -> String:
	var held := in_drawer(drawer)
	if held.is_empty():
		return ""
	var first := short(held[0].head)
	var last := short(held[-1].head)
	return first if first == last else "%s – %s" % [first, last]


func short(head: String) -> String:
	return plain(head).left(4).strip_edges()


## The first card whose heading starts with these letters, or the one after which it would be: [drawer, card].
func find(letters: String) -> Vector2i:
	var wanted := sorted_as(letters)
	var at := cards.size() - 1
	for i: int in cards.size():
		if String(cards[i].sort) >= wanted:
			at = i
			break
	return place_of(at)


func place_of(at: int) -> Vector2i:
	for drawer: int in range(starts.size() - 1, -1, -1):
		if at >= starts[drawer]:
			return Vector2i(drawer, at - starts[drawer])
	return Vector2i.ZERO


## Without a leading article.
func plain(head: String) -> String:
	if by == "title":
		for article: String in ["The ", "A ", "An "]:
			if head.begins_with(article):
				return head.substr(article.length())
	return head


## As it is filed: small letters only, without the marks over them.
func sorted_as(head: String) -> String:
	const FROM := "àáâäãåçèéêëìíîïñòóôöõøùúûüýœæčšžř"
	const TO := "aaaaaaceeeeiiiinoooooouuuuyoaczsr"
	var text := plain(head).to_lower()
	var filed := ""
	for letter: String in text:
		var i := FROM.find(letter)
		if i >= 0:
			letter = TO[i]
		if letter >= "a" and letter <= "z" or letter >= "0" and letter <= "9":
			filed += letter
		elif letter in " ,-—" and not filed.ends_with(" "):
			filed += " "
	return filed
