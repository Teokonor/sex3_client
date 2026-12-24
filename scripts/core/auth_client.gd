class_name AuthClient
extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"

var app: Control
var client_version := ""
var authenticated := false
var auth_token := ""
var auth_username := ""
var auth_rating := 1200
var auth_mode := "login"
var auth_loading := false
var auth_error := ""
var server_version := ""


func _init(host: Control, version: String) -> void:
	app = host
	client_version = version


func version_minor(value: String) -> String:
	var parts := value.strip_edges().trim_prefix("v").split(".")
	if parts.size() >= 2:
		return parts[0] + "." + parts[1]
	return value.strip_edges().trim_prefix("v")


func versions_compatible(server_value: String) -> bool:
	if server_value.strip_edges().is_empty():
		return false
	return version_minor(server_value) == version_minor(client_version)


func version_mismatch_text(server_value: String) -> String:
	var shown := server_value.strip_edges()
	if shown.is_empty():
		shown = "неизвестна"
	return "Версия сервера %s, версия клиента %s, невозможно подключиться." % [
		shown,
		client_version,
	]


func authenticated_ws_url(base: String) -> String:
	var separator := "&" if "?" in base else "?"
	var url := base
	if not auth_token.is_empty():
		url += separator + "token=" + auth_token.uri_encode()
		separator = "&"
	return url + separator + "version=" + client_version.uri_encode()


func auth_token_key(mode: String) -> String:
	return "token_" + mode


func load_auth_token_for_mode(mode: String) -> void:
	var config := ConfigFile.new()
	auth_token = ""
	if config.load(SETTINGS_PATH) == OK:
		auth_token = String(config.get_value("auth", auth_token_key(mode), ""))
	auth_username = ""


func save_auth_token_for_mode(mode: String, token: String) -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("auth", auth_token_key(mode), token)
	config.save(SETTINGS_PATH)


func restore() -> void:
	authenticated = false
	auth_username = ""
	auth_error = ""
	auth_loading = false
	load_auth_token_for_mode(String(app.server_mode))
	if auth_token.is_empty():
		app._render()
		return
	auth_loading = true
	_request_auth_me()


func _request_auth_me() -> void:
	var request := HTTPRequest.new()
	app.add_child(request)
	request.request_completed.connect(_on_auth_me_completed.bind(request))
	var headers := PackedStringArray(["Authorization: Bearer " + auth_token])
	var error := request.request(
		app._http_base() + "/auth/me", headers, HTTPClient.METHOD_GET
	)
	if error != OK:
		request.queue_free()
		auth_loading = false
		auth_error = "Не удалось подключиться к серверу авторизации."
		app._render()


func _on_auth_me_completed(
	result: int,
	code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	request: HTTPRequest
) -> void:
	request.queue_free()
	auth_loading = false
	if result != HTTPRequest.RESULT_SUCCESS:
		auth_error = "Сервер авторизации недоступен."
		app._render()
		return
	if code == 200:
		var payload := _parse_json_body(body)
		var server_value := String(payload.get("server_version", ""))
		server_version = server_value
		if not versions_compatible(server_value):
			auth_error = version_mismatch_text(server_value)
			app._render()
			return
		var user: Dictionary = payload.get("user", {})
		_apply_auth_success(
			auth_token,
			String(user.get("username", "")),
			int(user.get("rating", 1200)),
		)
		return
	if code == 401:
		auth_token = ""
		save_auth_token_for_mode(String(app.server_mode), "")
		auth_error = "Сессия истекла. Войдите снова."
	else:
		auth_error = "Не удалось проверить вход (%d)." % code
	app._render()


func _parse_json_body(body: PackedByteArray) -> Dictionary:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


func submit() -> void:
	if auth_loading:
		return
	var username: String = app.auth_username_input.text.strip_edges()
	var password: String = app.auth_password_input.text
	if username.is_empty() or password.is_empty():
		auth_error = "Введите никнейм и пароль."
		app._render()
		return
	auth_loading = true
	auth_error = ""
	app._render()
	var request := HTTPRequest.new()
	app.add_child(request)
	request.request_completed.connect(_on_auth_submit_completed.bind(request))
	var headers := PackedStringArray(["Content-Type: application/json"])
	var path := "/auth/login" if auth_mode == "login" else "/auth/register"
	var body := JSON.stringify({"username": username, "password": password})
	var error := request.request(
		app._http_base() + path, headers, HTTPClient.METHOD_POST, body
	)
	if error != OK:
		request.queue_free()
		auth_loading = false
		auth_error = "Не удалось отправить запрос авторизации."
		app._render()


func _on_auth_submit_completed(
	result: int,
	code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	request: HTTPRequest
) -> void:
	request.queue_free()
	auth_loading = false
	var payload := _parse_json_body(body)
	if result != HTTPRequest.RESULT_SUCCESS:
		auth_error = "Сервер авторизации недоступен."
		app._render()
		return
	if code == 200:
		var server_value := String(payload.get("server_version", ""))
		server_version = server_value
		if not versions_compatible(server_value):
			auth_error = version_mismatch_text(server_value)
			app._render()
			return
		var token := String(payload.get("token", ""))
		var user: Dictionary = payload.get("user", {})
		_apply_auth_success(
			token,
			String(user.get("username", "")),
			int(user.get("rating", 1200)),
		)
		return
	var detail := String(payload.get("detail", ""))
	if detail.is_empty():
		detail = "Ошибка авторизации (%d)." % code
	auth_error = detail
	app._render()


func _apply_auth_success(token: String, username: String, rating: int = 1200) -> void:
	auth_token = token
	auth_username = username
	auth_rating = rating
	app.nickname = username
	app.nickname_error = ""
	auth_loading = false
	auth_error = ""
	authenticated = true
	save_auth_token_for_mode(String(app.server_mode), token)
	if app.nickname_input != null:
		app.nickname_input.text = username
	if app.auth_password_input != null:
		app.auth_password_input.text = ""
	app._after_auth_success()


func logout() -> void:
	if not auth_token.is_empty():
		var request := HTTPRequest.new()
		app.add_child(request)
		request.request_completed.connect(_on_logout_completed.bind(request))
		var headers := PackedStringArray(["Authorization: Bearer " + auth_token])
		var error := request.request(
			app._http_base() + "/auth/logout", headers, HTTPClient.METHOD_POST
		)
		if error != OK:
			request.queue_free()
	logout_local()


func _on_logout_completed(
	_result: int,
	_code: int,
	_headers: PackedStringArray,
	_body: PackedByteArray,
	request: HTTPRequest
) -> void:
	request.queue_free()


func logout_local(message: String = "") -> void:
	app.network.close()
	app.replay_client.close()
	auth_token = ""
	auth_username = ""
	auth_rating = 1200
	authenticated = false
	auth_loading = false
	auth_error = message
	auth_mode = "login"
	app.nickname = ""
	app.match_state.reconnecting = false
	app.match_state.network_state = "idle"
	save_auth_token_for_mode(String(app.server_mode), "")
	if app.nickname_input != null:
		app.nickname_input.text = ""
	if app.auth_username_input != null:
		app.auth_username_input.text = ""
	if app.auth_password_input != null:
		app.auth_password_input.text = ""
	app._render()


func toggle_mode() -> void:
	auth_mode = "register" if auth_mode == "login" else "login"
	auth_error = ""
	app._render()
