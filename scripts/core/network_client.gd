class_name NetworkClient
extends RefCounted

enum RequestResult { SENT, CONNECTING, ERROR }

var socket: WebSocketPeer = null
var pending_request: Dictionary = {}

var _request_sent := false
var _request_failed := false
var _closed := false
var _close_code := -1


func request(payload: Dictionary, url: String) -> RequestResult:
	pending_request = payload.duplicate(true)
	if socket != null:
		var ready := socket.get_ready_state()
		if ready == WebSocketPeer.STATE_OPEN:
			return RequestResult.SENT if _send_pending() else RequestResult.ERROR
		if ready == WebSocketPeer.STATE_CONNECTING:
			return RequestResult.CONNECTING
		socket.close()
		socket = null

	_open_socket(url)
	if socket == null:
		pending_request = {}
		return RequestResult.ERROR
	return RequestResult.CONNECTING


func connect_to(url: String) -> bool:
	"""Открывает WebSocket без отложенной команды (для переподключения)."""
	pending_request = {}
	if socket != null:
		socket.close()
		socket = null
	return _open_socket(url)


func _open_socket(url: String) -> bool:
	_closed = false
	_close_code = -1
	_request_sent = false
	_request_failed = false
	var peer := WebSocketPeer.new()
	if peer.connect_to_url(url) != OK:
		socket = null
		return false
	socket = peer
	return true


func send(payload: Dictionary) -> bool:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	return socket.send_text(JSON.stringify(payload)) == OK


func is_open() -> bool:
	return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_OPEN


func is_connecting() -> bool:
	return socket != null and socket.get_ready_state() == WebSocketPeer.STATE_CONNECTING


func cancel() -> void:
	pending_request = {}
	if socket == null:
		return
	if socket.get_ready_state() == WebSocketPeer.STATE_OPEN:
		socket.send_text(JSON.stringify({"type": "cancel_search"}))
	else:
		socket.close()
		socket = null


func close() -> void:
	pending_request = {}
	if socket != null:
		socket.close()
		socket = null
	_closed = false
	_close_code = -1


func clear_pending() -> void:
	pending_request = {}


func poll() -> Array[String]:
	_request_sent = false
	_request_failed = false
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
		if _send_pending():
			_request_sent = true
		else:
			_request_failed = true
	elif ready == WebSocketPeer.STATE_CLOSED:
		_close_code = socket.get_close_code()
		socket = null
		_closed = true
	return messages


func take_request_sent() -> bool:
	var value := _request_sent
	_request_sent = false
	return value


func take_request_failed() -> bool:
	var value := _request_failed
	_request_failed = false
	return value


func take_closed() -> int:
	if not _closed:
		return -1
	var code := _close_code
	_closed = false
	_close_code = -1
	return code


func _send_pending() -> bool:
	if socket == null or socket.get_ready_state() != WebSocketPeer.STATE_OPEN:
		return false
	if pending_request.is_empty():
		return true
	var request := pending_request
	pending_request = {}
	return socket.send_text(JSON.stringify(request)) == OK
