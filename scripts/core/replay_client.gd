class_name ReplayClient
extends RefCounted

var socket: WebSocketPeer = null
var pending_request: Dictionary = {}

var _closed := false
var _close_code := -1
var _send_failed := false


func connect_to(url: String) -> Error:
	close()
	socket = WebSocketPeer.new()
	socket.inbound_buffer_size = 8 * 1024 * 1024
	socket.outbound_buffer_size = 8 * 1024 * 1024
	return socket.connect_to_url(url)


func request(payload: Dictionary) -> void:
	pending_request = payload.duplicate(true)


func clear_pending() -> void:
	pending_request = {}


func is_open() -> bool:
	return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func poll() -> Array[String]:
	_send_failed = false
	var messages: Array[String] = []
	if socket == null:
		return messages

	socket.poll()
	var ready := socket.get_ready_state()
	while socket.get_available_packet_count() > 0:
		var packet := socket.get_packet()
		if socket.was_string_packet():
			messages.append(packet.get_string_from_utf8())

	if ready == WebSocketPeer.STATE_OPEN and not pending_request.is_empty():
		var request := pending_request
		pending_request = {}
		if socket.send_text(JSON.stringify(request)) != OK:
			_send_failed = true
	elif ready == WebSocketPeer.STATE_CLOSED:
		_close_code = socket.get_close_code()
		socket = null
		_closed = true
	return messages


func take_send_failed() -> bool:
	var value := _send_failed
	_send_failed = false
	return value


func take_closed() -> int:
	if not _closed:
		return -1
	var code := _close_code
	_closed = false
	_close_code = -1
	return code


func close() -> void:
	pending_request = {}
	if socket != null:
		socket.close()
		socket = null
