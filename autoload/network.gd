extends Node
## Autoload ("Network"). Owns the connection: hosting, joining and leaving.
## One player is both host and server. The other three connect to them.

signal session_started
signal session_ended(reason: String)

const DEFAULT_PORT := 7777
const MAX_PLAYERS := 4
const JOIN_TIMEOUT := 8.0

var in_session := false
var _attempt := 0


func _ready() -> void:
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(func() -> void: _end("Could not connect to the host."))
	multiplayer.server_disconnected.connect(func() -> void: _end("The host closed the game."))


func host(port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	# The host takes one of the four slots, so only three others can join.
	var error := peer.create_server(port, MAX_PLAYERS - 1)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	in_session = true
	session_started.emit()
	return OK


func join(address: String, port := DEFAULT_PORT) -> Error:
	var peer := ENetMultiplayerPeer.new()
	var error := peer.create_client(address, port)
	if error != OK:
		return error
	multiplayer.multiplayer_peer = peer
	_attempt += 1
	_watch_for_timeout(_attempt)
	return OK


func leave() -> void:
	_end("")


## Addresses that friends on the same network can type in to join.
func local_addresses() -> PackedStringArray:
	var found := PackedStringArray()
	for address in IP.get_local_addresses():
		var is_private_172 := address.begins_with("172.") \
				and int(address.get_slice(".", 1)) in range(16, 32)
		if address.begins_with("192.168.") or address.begins_with("10.") or is_private_172:
			found.append(address)
	return found


func _on_connected() -> void:
	in_session = true
	session_started.emit()


func _watch_for_timeout(attempt: int) -> void:
	await get_tree().create_timer(JOIN_TIMEOUT).timeout
	if attempt == _attempt and not in_session and multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		_end("No answer. Check the address, or the game may be full.")


func _end(reason: String) -> void:
	_attempt += 1
	in_session = false
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	session_ended.emit(reason)
