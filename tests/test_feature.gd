extends TestSuite
## The feature film: ordering it, the locker it arrives in, and running it.
## Nothing here goes on the internet. A small server on this computer hands out
## one of the short films in its place.

const FLOOR := 10
const FILM := "bat_whispers"
const STAND_IN := "res://art/films/skyscrapers.ogv"

var shop: Shop
var _entry: Dictionary = {}


## Hands out pieces of a file. `spoil` breaks the bytes, `shut` drops every caller.
class Shop:
	extends Node

	var data: PackedByteArray
	var spoil := false
	var shut := false
	var asked: Array[int] = [] # Where each piece began.
	var port := 0
	var _server := TCPServer.new()
	var _callers: Array[StreamPeerTCP] = []

	func _ready() -> void:
		_server.listen(0, "127.0.0.1")
		port = _server.get_local_port()

	func _process(_delta: float) -> void:
		while _server.is_connection_available():
			_callers.append(_server.take_connection())
		for caller: StreamPeerTCP in _callers.duplicate():
			caller.poll()
			if caller.get_status() != StreamPeerTCP.STATUS_CONNECTED:
				_callers.erase(caller)
			elif shut:
				caller.disconnect_from_host()
			elif caller.get_available_bytes() > 0:
				_answer(caller, caller.get_utf8_string(caller.get_available_bytes()))

	func _answer(caller: StreamPeerTCP, words: String) -> void:
		var wanted := words.get_slice("bytes=", 1).get_slice("\r", 0).split("-")
		var from := int(wanted[0])
		asked.append(from)
		var piece := data.slice(from, int(wanted[1]) + 1)
		if spoil:
			piece[0] = piece[0] ^ 255
		caller.put_data(("HTTP/1.1 206 Partial Content\r\nContent-Length: %d\r\nConnection: close\r\n\r\n" % piece.size()).to_ascii_buffer())
		caller.put_data(piece)


func _open_shop() -> void:
	shop = Shop.new()
	shop.data = FileAccess.get_file_as_bytes(STAND_IN)
	add_child(shop)
	var hash := HashingContext.new()
	hash.start(HashingContext.HASH_SHA256)
	hash.update(shop.data)
	var films := FilmPrint.films()
	if _entry.is_empty():
		_entry = films[FILM]
	var fake := _entry.duplicate()
	fake.merge({"url": "http://127.0.0.1:%d/film" % shop.port, "bytes": shop.data.size(),
			"sha256": hash.finish().hex_encode(), "seconds": films["skyscrapers"].seconds}, true)
	films[FILM] = fake
	for file: String in [Feature.path(FILM), Feature.path(FILM) + ".part"]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)


func _put_film_here() -> void:
	_open_shop()
	DirAccess.make_dir_recursive_absolute(Feature.path(FILM).get_base_dir())
	var file := FileAccess.open(Feature.path(FILM), FileAccess.WRITE)
	file.store_buffer(shop.data)


func _order() -> Feature:
	var order := Feature.order(FILM)
	order.start()
	await wait_until(func() -> bool: return not order.is_busy(), 20.0, "the order")
	return order


func _locker() -> FeatureLocker:
	var made := Building.read_json("res://data/props/theater_feature.json")
	check(made.props.has("feature_locker"), "the locker has no data")
	var locker := FeatureLocker.new()
	game.floors.floor_root.add_child(locker)
	return locker


func test_the_feature_entry_is_whole() -> void:
	var entry := Feature.entry(FILM)
	check(String(entry.url).begins_with("https://github.com/matt-azar/skyrise/releases/download/"), "the film comes from somewhere else")
	equal(String(entry.url).get_file(), String(entry.file), "the file's name")
	equal(String(entry.sha256).length(), 64, "the length of the hash")
	check(int(entry.bytes) > 100000000, "the feature is too small to be whole")
	check(absf(String(entry.light).length() / 2.0 - float(entry.seconds)) < 3.0, "the light doesn't last as long as the film")
	check(FILM not in FilmPrint.short_films(), "the feature is on the cutting bench")


func test_a_feature_is_ordered_in_pieces() -> void:
	_open_shop()
	var order := await _order()
	equal(order.stage, Feature.DONE, "the order, which says '%s'" % order.trouble)
	check(Feature.is_here(FILM), "the film did not arrive")
	check(not FileAccess.file_exists(Feature.path(FILM) + ".part"), "the part file was left behind")
	equal(FileAccess.get_file_as_bytes(Feature.path(FILM)) == shop.data, true, "the film is the same")


func test_an_order_goes_on_where_it_stopped() -> void:
	_open_shop()
	DirAccess.make_dir_recursive_absolute(Feature.path(FILM).get_base_dir())
	var some := FileAccess.open(Feature.path(FILM) + ".part", FileAccess.WRITE)
	some.store_buffer(shop.data.slice(0, 1000))
	some.close()
	var order := await _order()
	equal(shop.asked[0], 1000, "where the order went on")
	equal(order.stage, Feature.DONE, "the order")


func test_a_damaged_film_is_thrown_away() -> void:
	_open_shop()
	shop.spoil = true
	var order := await _order()
	equal(order.trouble, Feature.DAMAGED, "the trouble")
	check(not Feature.is_here(FILM), "a damaged film was kept")
	equal(order.progress(), 0.0, "progress after damage")


func test_no_connection_is_explained() -> void:
	_open_shop()
	shop.shut = true
	var order := await _order()
	equal(order.stage, Feature.STOPPED, "the order")
	equal(order.trouble, Feature.OFFLINE, "the trouble")
	order.start()
	order.cancel()
	equal(order.stage, Feature.IDLE, "a canceled order")


func test_the_locker_asks_once_and_hands_over_the_can() -> void:
	_open_shop()
	await start_game()
	await ride_to(FLOOR)
	var locker := _locker()
	check(not locker._slot.enabled, "the empty locker opens")
	check(locker._phone.prompt.begins_with("Order The Bat Whispers"), "the phone says " + locker._phone.prompt)
	locker._phone.use(game.player)
	check(not locker._feature.is_busy(), "the order began without a yes")
	check(shop.asked.is_empty(), "something was asked for without a yes")
	locker._phone.use(game.player)
	check(locker._feature.is_busy(), "the order did not begin")
	await wait_until(func() -> bool: return locker._slot.enabled, 20.0, "the can")
	locker._slot.use(game.player)
	equal(Reels.carried(self), FILM, "the can in hand")
	locker._slot.use(game.player)
	equal(Reels.carried(self), "", "hands after putting it back")


func test_the_feature_runs_with_sound_and_keeps_its_place() -> void:
	_put_film_here()
	await start_game()
	await ride_to(FLOOR)
	var theater := Theater.of(self)
	theater.mount(FILM)
	theater.thread()
	theater.set_lamp(true)
	theater.start()
	check(theater.wind(60.0), "the film would not wind")
	await wait_until(func() -> bool: return theater.film.at > 61.0, 6.0, "the feature to run")
	check(theater.film.at < 70.0, "winding went too far")
	check(theater.film.has_sound(), "the feature is silent")
	equal(theater.film._player.bus, FeatureSound.BUS, "where its sound goes")
	equal(AudioServer.get_bus_send(AudioServer.get_bus_index(FeatureSound.BUS)), Sounds.ROOM_BUS, "the echo")
	check(not theater._accompanies, "the piano plays over the feature")
	check(theater.wind(-500.0) and theater.film.at == 0.0, "the film would not wind back")
	theater.wind(80.0)
	theater.stop()
	var kept: Dictionary = JSON.parse_string(JSON.stringify(theater.capture()))
	theater.unmount()
	theater.restore(kept)
	equal(theater.reel, FILM, "the reel")
	check(absf(theater.film.at - 80.0) < 1.5, "the place in the film was lost: %f" % theater.film.at)
	DirAccess.remove_absolute(Feature.path(FILM))
	theater.restore(kept)
	equal(theater.reel, "", "a reel whose film is gone")
