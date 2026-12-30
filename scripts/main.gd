extends Control

## Клиент игры «Покерный дворф».
## Состояние матча приходит с FastAPI-сервера; клиент отправляет только команды ходов.

const LOCAL_SERVER_URL := "ws://127.0.0.1:3322/ws"
const GLOBAL_SERVER_URL := "ws://176.53.245.145:3322/ws"
# Формат: 0.x.y. Второе число меняется при изменениях сервера,
# третье — при изменениях только клиента.
const CLIENT_VERSION := "0.12.0"


const SETTINGS_PATH := "user://settings.cfg"
const GAME_SCREEN_SCENE := preload("res://scenes/screens/game_screen.tscn")
const AUTH_SCREEN := preload("res://scenes/screens/auth_screen.tscn")
const LOBBY_SCREEN := preload("res://scenes/screens/lobby_screen.tscn")
const TIMER_PANEL_SCREEN := preload("res://scenes/screens/timer_panel_screen.tscn")
const ARCHIVE_SETTINGS_SCREEN := preload("res://scenes/screens/archive_settings_screen.tscn")
const DEBUG_TAROT_SCREEN := preload("res://scenes/screens/debug_tarot_screen.tscn")
const CREATE_MATCH_SCREEN := preload("res://scenes/screens/create_match_screen.tscn")
const FIND_MATCH_SCREEN := preload("res://scenes/screens/find_match_screen.tscn")
const TAROT_PROBABILITY_SCREEN := preload("res://scenes/screens/tarot_probability_screen.tscn")
const REPLAY_BROWSER_SCREEN := preload("res://scenes/screens/replay_browser_screen.tscn")
const REPLAY_RULES_SCREEN := preload("res://scenes/screens/replay_rules_screen.tscn")
const REPLAY_CONTROLS_SCREEN := preload("res://scenes/screens/replay_controls_screen.tscn")

const EXIT_CONFIRM_OVERLAY := preload("res://scenes/overlays/exit_confirm.tscn")
const VERSION_HISTORY_OVERLAY := preload("res://scenes/overlays/version_history.tscn")
const COMBINATIONS_OVERLAY := preload("res://scenes/overlays/combinations.tscn")
const TAROT_HELP_OVERLAY := preload("res://scenes/overlays/tarot_help.tscn")
const NETWORK_STATUS_OVERLAY := preload("res://scenes/overlays/network_status.tscn")
const LEADERBOARD_OVERLAY := preload("res://scenes/overlays/leaderboard.tscn")
const GAME_OVER_OVERLAY := preload("res://scenes/overlays/game_over.tscn")
const EMPRESS_OVERLAY := preload("res://scenes/overlays/empress.tscn")
const DEVIL_OVERLAY := preload("res://scenes/overlays/devil.tscn")
const TOWER_OVERLAY := preload("res://scenes/overlays/tower.tscn")
const RECONNECT_OVERLAY := preload("res://scenes/overlays/reconnect.tscn")
const DECK_VIEWER_OVERLAY := preload("res://scenes/overlays/deck_viewer.tscn")
const SPECTATE_BROWSER_SCREEN := preload("res://scenes/overlays/spectate_browser.tscn")

const RANK_LABEL := {
	2: "2",
	3: "3",
	4: "4",
	5: "5",
	6: "6",
	7: "7",
	8: "8",
	9: "9",
	10: "10",
	11: "J",
	12: "Q",
	13: "K",
	14: "A",
}
const SUIT_SYMBOL := {"c": "♣", "d": "♦", "h": "♥", "s": "♠"}

const NICKNAME_FORBIDDEN := ",~/'\"\\:<>|?*"


const CASTLE_DIRECTION_VECTORS := {
	"ne": Vector2(0.70710678, -0.70710678),
	"se": Vector2(0.70710678, 0.70710678),
	"sw": Vector2(-0.70710678, 0.70710678),
	"nw": Vector2(-0.70710678, -0.70710678),
}


const BOARD_RECT := Rect2(332.0, 104.0, 360.0, 360.0)



const TEXT_MAIN := Color(0.95, 0.93, 0.84)
const TEXT_DIM := Color(0.74, 0.79, 0.70)
const GOLD := Color(0.95, 0.79, 0.38)

var tarot_devil_suit := ""
var tarot_devil_rank := 0
var tarot_tower_point := Vector2i(-1, -1)
var tarot_tower_orientation := "vertical"
var debug_tarot_mode := false
var debug_tarot_choice := ""
var debug_tarot_buttons: Dictionary = {}
var tarot_help_visible := false
var tarot_help_id := ""
var replay_browser_open := false
var replay_server_mode := ""
var replay_items: Array = []
var replay_loading := false
var replay_error := ""
var replay_year := ""
var replay_month := ""
var replay_day := ""
var replay_search := ""
var replay_client := ReplayClient.new()
var spectate_client := ReplayClient.new()
var spectate_browser_open := false
var spectate_loading := false
var spectate_error := ""
var spectate_matches: Array = []
var spectate_result_dismissed := false
var replay_data: Dictionary = {}
var replay_rules_visible := false
var replay_rules_text := ""
var replay_view_side := "white"
var replay_playing := false
var replay_speed := 0.5
var replay_autoplay_elapsed := 0.0
var replay_year_option: OptionButton
var replay_month_option: OptionButton
var replay_day_option: OptionButton
var result: Dictionary = {}

var auth_client: AuthClient
var network := NetworkClient.new()
var confirm_exit := false
var show_create_panel := false
var tarot_prob_tab := "start"
var show_timer_panel := false
var show_tarot_prob_panel := false
var show_version_history := false
var show_leaderboard := false
var show_combinations := false
var leaderboard_loading := false
var leaderboard_recalculating := false
var leaderboard_error := ""
var leaderboard_players: Array = []
var leaderboard_mode := ""
var show_deck_viewer := false
var deck_viewer_mode := ""
var reconnect_retry_delay := 0.0
var reconnect_resume_sent := false
var active_check_stage := ""
var resume_active_pending := false
var show_manual_settings := false
var show_archive_settings := false
var show_find_match_panel := false
var find_match_code := ""
var find_match_error := ""
var private_code_copied := false
var server_mode := "global"
var server_url := GLOBAL_SERVER_URL
var nickname := ""
var nickname_error := ""
var nickname_input: LineEdit
var auth_username_input: LineEdit
var auth_password_input: LineEdit
var replay_search_input: LineEdit
var front_layer: Control
var card_texture_cache: Dictionary = {}

var match_state := MatchState.new()
var settings_store := SettingsStore.new()
var overlay_layer: Control

var game_screen: GameScreen

var rules_expanded := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_load_server_setting()
	settings_store.load_game()
	_load_nickname()
	auth_client = AuthClient.new(self, CLIENT_VERSION)
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--server="):
			server_url = argument.substr("--server=".length())
			server_mode = "custom"
	_build_static_ui()
	_clear_game_view()
	_render()
	_center_window()
	auth_client.restore()


func _center_window() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var screen_size := DisplayServer.screen_get_size()
	var window_size := DisplayServer.window_get_size()
	DisplayServer.window_set_position(Vector2i(
		maxi(0, (screen_size.x - window_size.x) / 2),
		maxi(0, (screen_size.y - window_size.y) / 2)
	))


func _process(delta: float) -> void:
	_poll_network()
	_poll_replay_socket()
	_poll_spectate_socket()
	_update_reconnect(delta)
	_update_replay_autoplay(delta)
	game_screen.update(delta)


func _input(event: InputEvent) -> void:
	if not match_state.pieces_hidden:
		return
	if event is InputEventMouseButton and not event.pressed:
		match_state.pieces_hidden = false
		_render()
	elif event is InputEventScreenTouch and not event.pressed:
		match_state.pieces_hidden = false
		_render()


# ---------------------------------------------------------------------------
# Построение интерфейса
# ---------------------------------------------------------------------------

func _build_static_ui() -> void:
	var background := TextureRect.new()
	background.texture = load("res://sprites/table1.png")
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_SCALE
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)

	game_screen = GAME_SCREEN_SCENE.instantiate()
	add_child(game_screen)
	game_screen.setup(self, CLIENT_VERSION)

	overlay_layer = _make_full_layer("OverlayLayer")
	front_layer = _make_full_layer("FrontLayer")
	_build_profile_inputs()


func _make_full_layer(layer_name: String) -> Control:
	var layer := Control.new()
	layer.name = layer_name
	layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _build_profile_inputs() -> void:
	nickname_input = LineEdit.new()
	nickname_input.text = nickname
	nickname_input.placeholder_text = "Введите никнейм (1–20 символов)"
	nickname_input.max_length = 20
	nickname_input.editable = false
	nickname_input.size = Vector2(480, 32)
	nickname_input.mouse_filter = Control.MOUSE_FILTER_STOP
	nickname_input.add_theme_font_size_override("font_size", 14)
	nickname_input.add_theme_color_override("font_color", TEXT_MAIN)
	nickname_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	nickname_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	nickname_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	nickname_input.text_changed.connect(_on_nickname_changed)
	front_layer.add_child(nickname_input)

	auth_username_input = LineEdit.new()
	auth_username_input.placeholder_text = "Никнейм"
	auth_username_input.max_length = 20
	auth_username_input.size = Vector2(360, 32)
	auth_username_input.mouse_filter = Control.MOUSE_FILTER_STOP
	auth_username_input.add_theme_font_size_override("font_size", 14)
	auth_username_input.add_theme_color_override("font_color", TEXT_MAIN)
	auth_username_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	auth_username_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	auth_username_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	front_layer.add_child(auth_username_input)

	auth_password_input = LineEdit.new()
	auth_password_input.placeholder_text = "Пароль"
	auth_password_input.secret = true
	auth_password_input.max_length = 128
	auth_password_input.size = Vector2(360, 32)
	auth_password_input.mouse_filter = Control.MOUSE_FILTER_STOP
	auth_password_input.add_theme_font_size_override("font_size", 14)
	auth_password_input.add_theme_color_override("font_color", TEXT_MAIN)
	auth_password_input.add_theme_color_override("font_placeholder_color", Color(0.62, 0.68, 0.60, 0.65))
	auth_password_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	auth_password_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	front_layer.add_child(auth_password_input)

	replay_search_input = LineEdit.new()
	replay_search_input.placeholder_text = "Поиск по никнейму игрока"
	replay_search_input.max_length = 20
	replay_search_input.size = Vector2(420, 30)
	replay_search_input.mouse_filter = Control.MOUSE_FILTER_STOP
	replay_search_input.add_theme_font_size_override("font_size", 12)
	replay_search_input.add_theme_color_override("font_color", TEXT_MAIN)
	replay_search_input.add_theme_stylebox_override("normal", _input_style_box(Color(0.02, 0.06, 0.04, 0.96), Color(0.55, 0.49, 0.29, 0.8), 1, 6))
	replay_search_input.add_theme_stylebox_override("focus", _input_style_box(Color(0.035, 0.10, 0.065, 0.98), GOLD, 2, 6))
	replay_search_input.text_changed.connect(_on_replay_search_changed)
	front_layer.add_child(replay_search_input)


func _load_nickname() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		nickname = String(config.get_value("profile", "nickname", "")).strip_edges()
	if nickname.length() > 20:
		nickname = nickname.substr(0, 20)


func _save_nickname() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("profile", "nickname", nickname)
	config.save(SETTINGS_PATH)


func _nickname_valid() -> bool:
	var value := nickname.strip_edges()
	if value.length() < 1 or value.length() > 20:
		return false
	for index in range(value.length()):
		var code := value.unicode_at(index)
		if code < 32:
			return false
		if NICKNAME_FORBIDDEN.find(value[index]) != -1:
			return false
	return true


func _on_nickname_changed(_text: String) -> void:
	nickname = nickname_input.text.strip_edges()
	nickname_error = ""
	if not _nickname_valid():
		nickname_error = "Ник: 1–20 символов без , ~ / ' \" \\ : < > | ? *"
	else:
		_save_nickname()
	_render()


func _update_front_controls() -> void:
	if nickname_input == null or replay_search_input == null:
		return
	var lobby_visible := (
		auth_client.authenticated
		and match_state.network_state == "idle"
		and not show_create_panel
		and not show_find_match_panel
		and not replay_browser_open
		and not match_state.replay_mode
		and not show_leaderboard
		and not show_version_history
	)
	nickname_input.visible = lobby_visible
	if lobby_visible:
		nickname_input.position = Vector2(272, 252)
		nickname_input.text = nickname
	var auth_visible := not auth_client.authenticated and not auth_client.auth_loading
	if auth_username_input != null:
		auth_username_input.visible = auth_visible
		auth_password_input.visible = auth_visible
		if auth_visible:
			auth_username_input.position = Vector2(332, 272)
			auth_password_input.position = Vector2(332, 334)
	replay_search_input.visible = replay_browser_open and not match_state.replay_mode
	if replay_search_input.visible:
		replay_search_input.position = Vector2(292, 146)


func _http_base_for_mode(mode: String) -> String:
	var url := server_url
	if mode == "local":
		url = LOCAL_SERVER_URL
	elif mode == "global":
		url = GLOBAL_SERVER_URL
	return _ws_url_to_http(url)


func _ws_url_to_http(url: String) -> String:
	var base := url
	if base.begins_with("wss://"):
		base = "https://" + base.substr(6)
	elif base.begins_with("ws://"):
		base = "http://" + base.substr(5)
	if base.ends_with("/ws"):
		base = base.substr(0, base.length() - 3)
	return base


func _http_base() -> String:
	return _http_base_for_mode(server_mode)


func _parse_json_body(body: PackedByteArray) -> Dictionary:
	var parsed = JSON.parse_string(body.get_string_from_utf8())
	return parsed if parsed is Dictionary else {}


# ---------------------------------------------------------------------------
# Сеть и состояние матча
# ---------------------------------------------------------------------------

func _load_server_setting() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := String(config.get_value("network", "mode", "global"))
		if saved == "local" or saved == "global":
			server_mode = saved
	server_url = LOCAL_SERVER_URL if server_mode == "local" else GLOBAL_SERVER_URL


func _save_server_setting() -> void:
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	config.set_value("network", "mode", server_mode)
	config.save(SETTINGS_PATH)


func _can_change_server() -> bool:
	return match_state.network_state == "idle"


func _select_server_mode(mode: String) -> void:
	if not _can_change_server():
		return
	if mode != "local" and mode != "global":
		return
	if mode == server_mode and auth_client.authenticated:
		return

	network.close()
	replay_client.close()
	active_check_stage = ""
	resume_active_pending = false
	match_state.reconnecting = false
	server_mode = mode
	server_url = LOCAL_SERVER_URL if mode == "local" else GLOBAL_SERVER_URL
	_save_server_setting()
	auth_client.load_auth_token_for_mode(mode)
	auth_client.restore()


func _style_server_button(button: Button, mode: String) -> void:
	var active := server_mode == mode
	var color := GOLD if active else TEXT_DIM
	var border := GOLD if active else Color(0.38, 0.34, 0.22, 0.55)
	var bg := Color(0.09, 0.22, 0.14, 0.96) if active else Color(0.035, 0.085, 0.06, 0.88)
	button.add_theme_color_override("font_color", color)
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.96, 0.78))
	button.add_theme_stylebox_override("normal", _style_box(bg, border, 1, 6))
	button.add_theme_stylebox_override("hover", _style_box(Color(0.10, 0.24, 0.15, 0.98), GOLD, 1, 6))
	button.add_theme_stylebox_override("pressed", _style_box(Color(0.05, 0.13, 0.08, 0.98), border, 1, 6))


func _start_matchmaking(request: Dictionary) -> void:
	if not auth_client.authenticated:
		_render()
		return
	match_state.server_error = ""
	match_state.pending_action = false
	confirm_exit = false
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	show_archive_settings = false
	show_find_match_panel = false
	find_match_error = ""
	private_code_copied = false
	match_state.search_role = ""
	match_state.private_room_code = ""
	match_state.game_over = false
	game_screen.collapse_rules()
	result = {}
	match_state.my_side = ""
	match_state.opponent_side = ""
	_clear_game_view()
	match_state.network_state = "connecting"
	var payload := request.duplicate(true)
	payload["nickname"] = nickname
	var request_type := String(payload.get("type", ""))
	if request_type == "create_private_match":
		match_state.search_role = "private_creator"
	elif request_type == "join_private":
		match_state.search_role = "private_join"
	var request_result := network.request(
		payload, auth_client.authenticated_ws_url(server_url)
	)
	if request_result == NetworkClient.RequestResult.ERROR:
		match_state.network_state = "error"
		match_state.server_error = "Не удалось подключиться к серверу."
	elif request_result == NetworkClient.RequestResult.SENT:
		match_state.network_state = "searching"
	_render()


func _cancel_search() -> void:
	network.cancel()
	match_state.pending_action = false
	confirm_exit = false
	show_create_panel = false
	show_find_match_panel = false
	find_match_error = ""
	private_code_copied = false
	match_state.network_state = "idle"
	match_state.search_role = ""
	match_state.private_room_code = ""
	match_state.my_side = ""
	match_state.opponent_side = ""
	_clear_game_view()
	_render()


func _poll_network() -> void:
	for server_text in network.poll():
		_handle_server_text(server_text)

	if network.take_request_sent():
		if match_state.network_state == "connecting":
			match_state.network_state = "searching"
			_render()
	elif network.take_request_failed():
		if match_state.reconnecting:
			reconnect_resume_sent = false
			reconnect_retry_delay = 0.8
		elif match_state.network_state != "playing":
			match_state.network_state = "error"
			match_state.server_error = "Не удалось отправить запрос на матч."
			_render()

	if (match_state.reconnecting or resume_active_pending) and network.is_open() and not reconnect_resume_sent:
		reconnect_resume_sent = true
		_send_json({"type": "resume_match"})

	var close_code := network.take_closed()
	if close_code < 0:
		return
	if close_code == 4401:
		_logout_local("Сессия истекла. Войдите снова.")
		return
	if match_state.reconnecting:
		reconnect_resume_sent = false
		reconnect_retry_delay = 0.8
		return
	if close_code == 4402 and match_state.network_state == "error":
		return
	if match_state.network_state == "playing" and match_state.my_side != "" and not match_state.replay_mode:
		_begin_reconnect()
		return
	if match_state.network_state != "idle" and match_state.network_state != "error":
		match_state.network_state = "error"
		match_state.server_error = "Соединение с сервером потеряно."
		match_state.pending_action = false
		_render()


func _begin_reconnect() -> void:
	if match_state.replay_mode or match_state.my_side == "" or match_state.game_over:
		return
	network.close()
	confirm_exit = false
	match_state.reconnecting = true
	match_state.pending_action = false
	match_state.server_error = ""
	match_state.selected_piece_id = ""
	match_state.special_mode = ""
	match_state.special_from_hand = false
	reconnect_retry_delay = 0.0
	reconnect_resume_sent = false
	_render()
	_start_reconnect_attempt()


func _start_reconnect_attempt() -> void:
	if not match_state.reconnecting:
		return
	reconnect_resume_sent = false
	if not network.connect_to(auth_client.authenticated_ws_url(server_url)):
		reconnect_retry_delay = 0.8


func _update_reconnect(delta: float) -> void:
	if not match_state.reconnecting:
		return
	if not match_state.game_over:
		if match_state.phase == "draw":
			match_state.draw_remaining = maxf(0.0, match_state.draw_remaining - delta)
		elif match_state.clock_current in ["white", "black"]:
			var current_side := String(match_state.clock_current)
			match_state.clock_remaining[current_side] = maxf(
				0.0,
				float(match_state.clock_remaining.get(current_side, 0.0)) - delta
			)
		game_screen.update_clock_labels()
	if network.socket == null:
		reconnect_retry_delay -= delta
		if reconnect_retry_delay <= 0.0:
			_start_reconnect_attempt()


func _connection_lost_for_match() -> bool:
	if (
		match_state.network_state == "playing"
		and match_state.my_side != ""
		and not match_state.replay_mode
		and not match_state.game_over
	):
		_begin_reconnect()
		return true
	return false


func _handle_server_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return

	var message: Dictionary = parsed
	var message_type := String(message.get("type", ""))
	match message_type:
		"hello":
			auth_client.server_version = String(message.get("server_version", ""))
			if not auth_client.versions_compatible(auth_client.server_version):
				match_state.server_error = auth_client.version_mismatch_text(auth_client.server_version)
				match_state.network_state = "error"
				match_state.pending_action = false
				match_state.reconnecting = false
				resume_active_pending = false
				network.clear_pending()
				network.close()
				_render()
		"pong":
			pass
		"version_mismatch":
			auth_client.server_version = String(message.get("server_version", ""))
			match_state.server_error = String(message.get("message", auth_client.version_mismatch_text(auth_client.server_version)))
			match_state.network_state = "error"
			match_state.pending_action = false
			match_state.reconnecting = false
			resume_active_pending = false
			network.clear_pending()
			_render()
		"reconnected":
			var reconnected_state = message.get("state")
			if reconnected_state is Dictionary:
				_handle_reconnected(reconnected_state)
		"searching":
			match_state.network_state = "searching"
			match_state.search_role = String(message.get("role", match_state.search_role))
			match_state.pending_action = false
			_render()
		"private_room_created":
			match_state.network_state = "searching"
			match_state.search_role = "private_creator"
			match_state.private_room_code = String(message.get("code", ""))
			match_state.pending_action = false
			private_code_copied = false
			_render()
		"clock":
			var clock_value = message.get("clock")
			if clock_value is Dictionary:
				match_state.clock_remaining = {
					"white": float(clock_value.get("white", 0.0)),
					"black": float(clock_value.get("black", 0.0)),
				}
				match_state.clock_current = String(clock_value.get("current", ""))
				var counts_value = clock_value.get("move_counts", {})
				match_state.clock_move_counts = {
					"white": int(counts_value.get("white", 0)) if counts_value is Dictionary else 0,
					"black": int(counts_value.get("black", 0)) if counts_value is Dictionary else 0,
				}
				match_state.draw_remaining = float(clock_value.get("draw_remaining", match_state.draw_remaining))
				var extra_value = clock_value.get("extra_clock")
				match_state.extra_clock = extra_value.duplicate(true) if extra_value is Dictionary else {}
				game_screen.sync_from(self)
				game_screen.update_clock_labels()
		"match_found", "state":
			var state_value = message.get("state")
			if state_value is Dictionary:
				if message_type == "match_found":
					match_state.private_room_code = ""
					match_state.search_role = ""
					private_code_copied = false
				match_state.reconnecting = false
				resume_active_pending = false
				match_state.network_state = "playing"
				_apply_server_state(state_value)
				match_state.network_state = "playing"
				match_state.pending_action = false
				match_state.server_error = ""
				_render()
		"error":
			var error_text := String(message.get("message", "Ошибка сервера."))
			if match_state.reconnecting or resume_active_pending:
				resume_active_pending = false
				match_state.reconnecting = false
				network.close()
				match_state.network_state = "error"
				match_state.server_error = error_text
				match_state.pending_action = false
				_render()
				return
			match_state.server_error = error_text
			match_state.pending_action = false
			show_find_match_panel = false
			find_match_error = ""
			match_state.private_room_code = ""
			private_code_copied = false
			if match_state.network_state != "playing":
				match_state.network_state = "error"
			_render()
		"opponent_left":
			if match_state.game_over and not result.is_empty():
				return
			match_state.network_state = "opponent_left"
			match_state.pending_action = false
			confirm_exit = false
			match_state.selected_piece_id = ""
			_render()
		"resigned":
			auth_client.auth_rating = int(message.get("rating", auth_client.auth_rating))
			match_state.reconnecting = false
			resume_active_pending = false
			_enter_lobby()


func _handle_reconnected(state_value: Dictionary) -> void:
	if match_state.replay_mode:
		return
	if match_state.my_side == "":
		_clear_game_view()
	game_screen.collapse_rules()
	show_leaderboard = false
	show_combinations = false
	show_version_history = false
	show_deck_viewer = false
	replay_browser_open = false
	confirm_exit = false
	match_state.reconnecting = false
	resume_active_pending = false
	reconnect_resume_sent = false
	match_state.network_state = "playing"
	_apply_server_state(state_value)
	match_state.network_state = "playing"
	match_state.reconnecting = false
	match_state.pending_action = false
	match_state.server_error = ""
	_render()


func _apply_server_state(state: Dictionary) -> void:
	var previous_player := match_state.current_player
	var previous_pieces: Dictionary = match_state.pieces.duplicate(true)
	var was_pending_action := bool(match_state.pending_action)
	var previous_log_size := match_state.move_log.size()
	var world_reveal := bool(state.get("world_reveal", false))
	var world_reveal_move := bool(state.get("world_reveal_move", false))
	match_state.my_side = String(state.get("you", ""))
	match_state.opponent_side = String(state.get("opponent", match_state._other_player(match_state.my_side)))
	match_state.my_nickname = String(state.get("nickname", match_state.my_side))
	match_state.opponent_nickname = String(state.get("opponent_nickname", match_state.opponent_side))
	match_state.nicknames = {"white": "", "black": ""}
	var nicknames_payload = state.get("nicknames", {})
	if nicknames_payload is Dictionary:
		for nick_side in ["white", "black"]:
			if nicknames_payload.has(nick_side):
				match_state.nicknames[nick_side] = String(nicknames_payload[nick_side])
	if match_state.my_side in ["white", "black"]:
		if String(match_state.nicknames.get(match_state.my_side, "")).is_empty():
			match_state.nicknames[match_state.my_side] = match_state.my_nickname
		var other_nick_side := "black" if match_state.my_side == "white" else "white"
		if String(match_state.nicknames.get(other_nick_side, "")).is_empty():
			match_state.nicknames[other_nick_side] = match_state.opponent_nickname
	match_state.my_rating = int(state.get("rating", 1200))
	match_state.opponent_rating = int(state.get("opponent_rating", 1200))
	var rating_changes = state.get("rating_changes", {})
	if rating_changes is Dictionary:
		match_state.my_rating_change = int(rating_changes.get(match_state.my_side, 0))
		match_state.opponent_rating_change = int(rating_changes.get(match_state.opponent_side, 0))
	else:
		match_state.my_rating_change = 0
		match_state.opponent_rating_change = 0
	if not match_state.replay_mode:
		auth_client.auth_rating = match_state.my_rating
	var settings_payload = state.get("settings", {})
	if settings_payload is Dictionary:
		match_state.match_cannon_range = int(settings_payload.get("cannon_range", 2))
		if match_state.match_cannon_range not in [2, 3]:
			match_state.match_cannon_range = 2
		match_state.refill_mode = String(settings_payload.get("refill_mode", "immediate"))
		if match_state.refill_mode not in ["immediate", "after_three"]:
			match_state.refill_mode = "immediate"
		match_state.refill_delay = clampi(int(settings_payload.get("refill_delay", 4)), 1, 10)
	match_state.lunar_mode = String(state.get("lunar_mode", match_state.lunar_mode))
	var lunar_payload = state.get("lunar_energy", {})
	if lunar_payload is Dictionary:
		match_state.lunar_energy = {
			"white": int(lunar_payload.get("white", 0)),
			"black": int(lunar_payload.get("black", 0)),
		}
	match_state.phase = String(state.get("phase", "play"))
	if match_state.phase not in ["draw", "play"]:
		match_state.phase = "play"
	match_state.hand_mode = String(state.get("hand_mode", match_state.hand_mode))
	if match_state.hand_mode not in ["holdem", "draw"]:
		match_state.hand_mode = "holdem"
	match_state.draw_choice_count = int(state.get("draw_choice_count", match_state.draw_choice_count))
	match_state.draw_options = {"white": [], "black": []}
	var draw_options_payload = state.get("draw_options", {})
	if draw_options_payload is Dictionary:
		for draw_side in ["white", "black"]:
			var side_options = draw_options_payload.get(draw_side, [])
			if side_options is Array:
				for card_payload in side_options:
					match_state.draw_options[draw_side].append(_card_from_network(card_payload))
	match_state.draw_selected.clear()
	var draw_selected_payload = state.get("draw_selected", [])
	if draw_selected_payload is Array:
		for item in draw_selected_payload:
			match_state.draw_selected.append(int(item))
	match_state.draw_confirmed = bool(state.get("draw_confirmed", false))
	match_state.draw_remaining = float(state.get("draw_remaining", 0.0))
	match_state.draw_selected_by_side = {}
	var selected_sides_payload = state.get("draw_selected_by_side", {})
	if selected_sides_payload is Dictionary:
		for draw_side in ["white", "black"]:
			if selected_sides_payload.has(draw_side) and selected_sides_payload[draw_side] is Array:
				var side_selected: Array[int] = []
				for item in selected_sides_payload[draw_side]:
					side_selected.append(int(item))
				match_state.draw_selected_by_side[draw_side] = side_selected
	match_state.draw_confirmed_by_side = {}
	var confirmed_sides_payload = state.get("draw_confirmed_by_side", {})
	if confirmed_sides_payload is Dictionary:
		for draw_side in ["white", "black"]:
			if confirmed_sides_payload.has(draw_side):
				match_state.draw_confirmed_by_side[draw_side] = bool(confirmed_sides_payload[draw_side])

	var pending_raw = state.get("tarot_pending")
	var new_pending: Dictionary = pending_raw if pending_raw is Dictionary else {}
	var old_effect := String(match_state.tarot_pending.get("effect", ""))
	var new_effect := String(new_pending.get("effect", ""))
	if new_effect != old_effect:
		match_state.tarot_wheel_index = -1
		match_state.tarot_strength_delta = 0
		match_state.tarot_sun_suit = ""
		tarot_devil_suit = ""
		tarot_devil_rank = 0
		tarot_tower_point = Vector2i(-1, -1)
		tarot_tower_orientation = "vertical"
	match_state.tarot_pending = new_pending

	var empress_raw = state.get("empress")
	match_state.empress = empress_raw if empress_raw is Dictionary else {}
	var world_hidden_raw = state.get("world_hidden")
	match_state.world_hidden = world_hidden_raw if world_hidden_raw is Dictionary else {}
	var walls_raw = state.get("walls", [])
	match_state.walls = []
	if walls_raw is Array:
		for segment in walls_raw:
			if segment is Array and segment.size() >= 3:
				match_state.walls.append([String(segment[0]), int(segment[1]), int(segment[2])])
	match_state.board_size = int(state.get("board_size", 5))
	if match_state.board_size not in [5, 6, 7]:
		match_state.board_size = 5
	var board_payload = state.get("board", [])
	match_state.board = []
	if board_payload is Array:
		for card_payload in board_payload:
			match_state.board.append(_card_from_network(card_payload))
	while match_state.board.size() < match_state.board_size * match_state.board_size:
		match_state.board.append(null)

	match_state.pending_refills = {}
	var pending_refills_payload = state.get("pending_refills", {})
	if pending_refills_payload is Dictionary:
		for key in pending_refills_payload.keys():
			match_state.pending_refills[int(String(key))] = int(pending_refills_payload[key])

	var community_payload = state.get("community", [])
	match_state.community_slots = int(state.get("community_size", 5))
	if match_state.community_slots not in [5, 6, 7]:
		match_state.community_slots = 5
	match_state.community = []
	if community_payload is Array:
		for card_payload in community_payload:
			match_state.community.append(_card_from_network(card_payload))
	while match_state.community.size() < match_state.community_slots:
		match_state.community.append(null)

	match_state.pieces = {}
	var pieces_payload = state.get("pieces", {})
	if pieces_payload is Dictionary:
		for piece_id in pieces_payload.keys():
			var cell = pieces_payload[piece_id]
			if cell is Array and cell.size() >= 2:
				match_state.pieces[String(piece_id)] = Vector2i(int(cell[0]), int(cell[1]))

	match_state.castle_directions = {}
	var directions_payload = state.get("castle_directions", {})
	if directions_payload is Dictionary:
		for castle_id in directions_payload.keys():
			match_state.castle_directions[String(castle_id)] = String(directions_payload[castle_id])

	match_state.community_auras.clear()
	var auras_payload = state.get("community_auras", [])
	if auras_payload is Array:
		for slot in auras_payload:
			match_state.community_auras.append(int(slot))

	match_state.board_auras.clear()
	var board_auras_payload = state.get("board_auras", [])
	if board_auras_payload is Array:
		for index in board_auras_payload:
			match_state.board_auras.append(int(index))

	match_state.active_tarots.clear()
	var active_payload = state.get("active_tarots", [])
	if active_payload is Array:
		for tarot_id in active_payload:
			var value := String(tarot_id)
			if not value.is_empty() and value not in match_state.active_tarots:
				match_state.active_tarots.append(value)
	if match_state.active_tarots.is_empty():
		if bool(state.get("fool_active", false)):
			match_state.active_tarots.append("tarot_fool")
		if bool(state.get("temperance_active", false)):
			match_state.active_tarots.append("tarot_temperance")
		if bool(state.get("justice_active", false)):
			match_state.active_tarots.append("tarot_justice")
		if bool(state.get("hermit_active", false)):
			match_state.active_tarots.append("tarot_hermit")
		if bool(state.get("magician_active", false)):
			match_state.active_tarots.append("tarot_magician")

	var hp_payload = state.get("hp", {})
	match_state.king_hp = {
		"white": _hp_value(hp_payload.get("white", 0) if hp_payload is Dictionary else 0, 0),
		"black": _hp_value(hp_payload.get("black", 0) if hp_payload is Dictionary else 0, 0),
	}
	var castle_hp_payload = state.get("castle_hp", {})
	match_state.castle_hp = {
		"white": _hp_value(castle_hp_payload.get("white", 0) if castle_hp_payload is Dictionary else 0, 0),
		"black": _hp_value(castle_hp_payload.get("black", 0) if castle_hp_payload is Dictionary else 0, 0),
	}
	var hp_max_payload = state.get("hp_max", {})
	if hp_max_payload is Dictionary:
		match_state.hp_max = {
			"king": _hp_value(hp_max_payload.get("king", 2), 2),
			"castle": _hp_value(hp_max_payload.get("castle", 5), 5),
		}

	match_state.hands = {"white": [], "black": []}
	var hand_payload = state.get("hand", [])
	if match_state.my_side != "" and hand_payload is Array:
		for card_payload in hand_payload:
			match_state.hands[match_state.my_side].append(_card_from_network(card_payload))

	var opponent_hand_payload = state.get("opponent_hand")
	if match_state.my_side != "" and match_state.opponent_side != "" and opponent_hand_payload is Array:
		for card_payload in opponent_hand_payload:
			match_state.hands[match_state.opponent_side].append(_card_from_network(card_payload))

	match_state.current_player = String(state.get("current_player", ""))
	match_state.deck_count = int(state.get("deck_count", 0))
	match_state.discard_count = int(state.get("discard_count", 0))
	match_state.deck_cards = []
	var deck_cards_payload = state.get("deck_cards", [])
	if deck_cards_payload is Array:
		for card_payload in deck_cards_payload:
			var deck_card = _card_from_network(card_payload)
			if deck_card != null:
				match_state.deck_cards.append(deck_card)
	match_state.discard_cards = []
	var discard_cards_payload = state.get("discard_cards", [])
	if discard_cards_payload is Array:
		for card_payload in discard_cards_payload:
			var discard_card = _card_from_network(card_payload)
			if discard_card != null:
				match_state.discard_cards.append(discard_card)
	match_state.move_log = []
	var move_log_payload = state.get("move_log", [])
	if move_log_payload is Array:
		for entry in move_log_payload:
			if entry is Dictionary:
				match_state.move_log.append(entry.duplicate(true))
	var clock_value = state.get("clock")
	if clock_value is Dictionary:
		match_state.clock_remaining = {
			"white": float(clock_value.get("white", 0.0)),
			"black": float(clock_value.get("black", 0.0)),
		}
		match_state.clock_current = String(clock_value.get("current", ""))
		var counts_value = clock_value.get("move_counts", {})
		match_state.clock_move_counts = {
			"white": int(counts_value.get("white", 0)) if counts_value is Dictionary else 0,
			"black": int(counts_value.get("black", 0)) if counts_value is Dictionary else 0,
		}
	match_state.extra_clock = {}
	var extra_clock_raw = state.get("extra_clock")
	if not (extra_clock_raw is Dictionary) and clock_value is Dictionary:
		extra_clock_raw = clock_value.get("extra_clock")
	if extra_clock_raw is Dictionary:
		match_state.extra_clock = extra_clock_raw.duplicate(true)
	match_state.game_over = bool(state.get("game_over", false))
	if match_state.game_over:
		confirm_exit = false
	var result_value = state.get("result")
	result = result_value if result_value is Dictionary else {}

	game_screen.clear_pending_moves()
	if (
		not match_state.replay_mode
		and match_state.network_state == "playing"
		and not match_state.game_over
		and not previous_pieces.is_empty()
	):
		var moved: Array = []
		for piece_id in match_state.pieces.keys():
			if previous_pieces.has(piece_id):
				var old_cell: Vector2i = previous_pieces[piece_id]
				var new_cell: Vector2i = match_state.pieces[piece_id]
				if old_cell != new_cell:
					moved.append({
						"piece_id": String(piece_id),
						"from": old_cell,
						"to": new_cell,
					})
		if moved.size() == 1:
			game_screen.queue_moves(moved)

	if (
		not match_state.replay_mode
		and not match_state.spectating
		and not world_reveal
		and match_state.my_side != ""
		and previous_player != ""
		and previous_player != match_state.my_side
		and match_state.current_player == match_state.my_side
		and not match_state.game_over
	):
		game_screen.play_turn_sound()

	# Звук своего хода — тот же, что и у хода соперника.
	var own_move_finished := (
		was_pending_action
		and not world_reveal
		and not match_state.replay_mode
		and not match_state.spectating
		and match_state.my_side != ""
		and previous_player == match_state.my_side
		and (
			match_state.current_player != match_state.my_side
			or match_state.game_over
			or match_state.move_log.size() > previous_log_size
		)
		and match_state.tarot_pending.is_empty()
	)
	if own_move_finished:
		game_screen.play_turn_sound()

	# Каждый показанный скрытый ход The World сопровождается звуком хода.
	if (
		world_reveal
		and world_reveal_move
		and not match_state.replay_mode
		and not match_state.spectating
	):
		game_screen.play_turn_sound()

	match_state.selected_piece_id = ""
	match_state.special_mode = ""
	match_state.special_from_hand = false
	match_state.empress_square = -1
	match_state.empress_promotion_from = -1
	match_state.empress_promotion_to = -1


func _card_from_network(payload):
	if payload == null or not payload is Dictionary:
		return null

	var card_id := String(payload.get("id", ""))
	var rank := int(payload.get("rank", 0))
	var suit := String(payload.get("suit", ""))
	var kind := String(payload.get("kind", "card"))
	if card_id.is_empty():
		return null

	return {
		"id": card_id,
		"rank": rank,
		"suit": suit,
		"kind": kind,
		"texture": _texture_for_card(card_id),
	}


func _texture_for_card(card_id: String) -> Texture2D:
	if not card_texture_cache.has(card_id):
		card_texture_cache[card_id] = load("res://sprites/cards/%s.png" % card_id)
	return card_texture_cache[card_id]


func _clear_game_view() -> void:
	game_screen.cancel_moves()
	
	match_state.board_size = 5
	match_state.my_nickname = ""
	match_state.opponent_nickname = ""
	match_state.my_rating = 1200
	match_state.opponent_rating = 1200
	match_state.my_rating_change = 0
	match_state.opponent_rating_change = 0
	match_state.board = []
	for _i in range(match_state.board_size * match_state.board_size):
		match_state.board.append(null)
	match_state.community_slots = 5
	match_state.community = [null, null, null, null, null]
	match_state.hands = {"white": [], "black": []}
	match_state.pieces = {}
	match_state.king_hp = {"white": 0, "black": 0}
	match_state.castle_hp = {"white": 0, "black": 0}
	match_state.hp_max = {"king": 2, "castle": 5}
	match_state.castle_directions = {}
	match_state.community_auras.clear()
	match_state.board_auras.clear()
	match_state.pending_refills.clear()
	match_state.refill_mode = "immediate"
	match_state.refill_delay = 4
	match_state.active_tarots.clear()
	match_state.current_player = ""
	match_state.match_cannon_range = 2
	match_state.clock_remaining = {"white": 0.0, "black": 0.0}
	match_state.clock_current = ""
	match_state.clock_move_counts = {"white": 0, "black": 0}
	match_state.tarot_pending = {}
	match_state.tarot_wheel_index = -1
	match_state.tarot_strength_delta = 0
	match_state.tarot_sun_suit = ""
	match_state.lunar_mode = "deck"
	match_state.lunar_energy = {"white": 0, "black": 0}
	match_state.phase = "play"
	match_state.hand_mode = "holdem"
	match_state.draw_choice_count = 6
	match_state.draw_options = {"white": [], "black": []}
	match_state.draw_selected.clear()
	match_state.draw_confirmed = false
	match_state.draw_remaining = 0.0
	match_state.draw_selected_by_side = {}
	match_state.draw_confirmed_by_side = {}
	tarot_devil_suit = ""
	tarot_devil_rank = 0
	tarot_tower_point = Vector2i(-1, -1)
	tarot_tower_orientation = "vertical"
	match_state.empress = {}
	match_state.empress_square = -1
	match_state.empress_promotion_from = -1
	match_state.empress_promotion_to = -1
	match_state.world_hidden = {}
	match_state.extra_clock = {}
	match_state.walls = []
	debug_tarot_mode = false
	debug_tarot_choice = ""
	tarot_help_visible = false
	tarot_help_id = ""
	match_state.selected_piece_id = ""
	match_state.special_mode = ""
	match_state.special_from_hand = false
	match_state.pieces_hidden = false
	match_state.game_over = false
	match_state.private_room_code = ""
	private_code_copied = false
	result = {}
	match_state.deck_count = 0
	match_state.discard_count = 0
	match_state.deck_cards = []
	match_state.discard_cards = []
	match_state.move_log = []
	match_state.spectating = false
	match_state.nicknames = {"white": "", "black": ""}
	match_state.reconnecting = false
	resume_active_pending = false
	reconnect_resume_sent = false
	show_deck_viewer = false
	deck_viewer_mode = ""


func _send_json(payload: Dictionary) -> bool:
	return network.send(payload)


func _send_action(action: String, extra: Dictionary = {}) -> bool:
	if not match_state._can_interact():
		return false

	var payload := {"type": "action", "action": action}
	for key in extra.keys():
		payload[key] = extra[key]

	if not _send_json(payload):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return false

	match_state.pending_action = true
	match_state.selected_piece_id = ""
	match_state.special_mode = ""
	match_state.special_from_hand = false
	match_state.server_error = ""
	_render()
	return true


func _send_tarot_choice(extra: Dictionary) -> void:
	if not match_state._can_choose_tarot():
		return
	var payload := {"type": "action", "action": "tarot_choice"}
	for key in extra.keys():
		payload[key] = extra[key]
	if not _send_json(payload):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return
	match_state.pending_action = true
	match_state.server_error = ""
	_render()


# ---------------------------------------------------------------------------
# Ходы
# ---------------------------------------------------------------------------

func _on_piece_pressed(piece_id: String) -> void:
	if not match_state.tarot_pending.is_empty():
		if match_state._can_choose_tarot() and match_state.pieces.has(piece_id):
			var tarot_cell: Vector2i = match_state.pieces[piece_id]
			_handle_tarot_board_cell(tarot_cell)
		return
	if not match_state._can_interact():
		return
	if not match_state.special_mode.is_empty():
		var target_cell: Vector2i = match_state.pieces[piece_id]
		_try_special_board_target(target_cell)
		return
	if not piece_id.begins_with(match_state.my_side + "_"):
		return

	match_state.server_error = ""
	match_state.selected_piece_id = "" if match_state.selected_piece_id == piece_id else piece_id
	_render()


func _on_board_cell_pressed(cell: Vector2i) -> void:
	if debug_tarot_mode:
		if debug_tarot_choice.is_empty():
			return
		if _send_action("debug_tarot", {"cell": [cell.x, cell.y], "tarot": debug_tarot_choice}):
			debug_tarot_mode = false
			debug_tarot_choice = ""
			_render()
		return

	if not match_state.tarot_pending.is_empty():
		if match_state._can_choose_tarot():
			_handle_tarot_board_cell(cell)
		return

	if not match_state._can_interact():
		return

	if not match_state.special_mode.is_empty():
		_try_special_board_target(cell)
		return

	if match_state.selected_piece_id.is_empty():
		return
	if match_state._is_occupied(cell):
		return
	if not match_state._is_move_target(cell):
		return

	_send_action("move", {
		"piece": match_state.selected_piece_id,
		"to": [cell.x, cell.y],
	})


func _on_slot_pressed(index: int) -> void:
	if not match_state.tarot_pending.is_empty():
		return

	if not match_state._can_interact() or match_state.special_mode.is_empty():
		return
	if not match_state._is_special_target_slot(index):
		return
	_send_action("special", {
		"slot": index,
		"kind": match_state.special_mode,
	})


func _rotate_castle(step: int) -> void:
	if not match_state._can_interact():
		return

	var castle_id := match_state.my_side + "_castle"
	if match_state.selected_piece_id != castle_id or not match_state.pieces.has(castle_id):
		return

	_send_action("rotate", {"step": step})


func _on_collect_pressed() -> void:
	if not match_state._can_interact():
		return

	if not match_state.special_mode.is_empty():
		match_state.special_mode = ""
		match_state.special_from_hand = false
		_render()
		return

	if not match_state._can_collect_for(match_state.my_side):
		return

	var card = match_state._card_under_piece(match_state.my_side + "_king")
	if card != null:
		var kind := String(card.get("kind", "card"))
		if kind == "eliminate" or kind == "protect":
			match_state.special_mode = kind
			match_state.special_from_hand = false
			match_state.selected_piece_id = ""
			match_state.server_error = ""
			_render()
			return

	_send_action("collect")


func _on_lunar_card_pressed(kind: String) -> void:
	if kind != "eliminate" and kind != "protect":
		return
	if match_state.lunar_mode != "hand" or not match_state._can_interact():
		return
	var energy := int(match_state.lunar_energy.get(match_state.my_side, 0))
	if energy <= 0:
		return
	if match_state.special_from_hand and match_state.special_mode == kind:
		match_state.special_mode = ""
		match_state.special_from_hand = false
		_render()
		return
	match_state.special_mode = kind
	match_state.special_from_hand = true
	match_state.selected_piece_id = ""
	match_state.server_error = ""
	_render()


func _on_hide_pieces_down() -> void:
	match_state.pieces_hidden = true
	_render()


func _on_hide_pieces_up() -> void:
	if match_state.pieces_hidden:
		match_state.pieces_hidden = false
		_render()


func _on_main_action_pressed() -> void:
	if match_state.network_state == "playing" and not match_state.game_over:
		_request_exit()
	else:
		_on_new_game_pressed()


func _on_new_game_pressed() -> void:
	_enter_lobby()


func _on_debug_tarot_pressed() -> void:
	if match_state.network_state != "playing" or match_state.game_over:
		return
	debug_tarot_mode = not debug_tarot_mode
	debug_tarot_choice = ""
	_render()


func _on_create_match_pressed() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	match_state.network_state = "idle"
	show_create_panel = true
	show_manual_settings = false
	show_archive_settings = false
	show_find_match_panel = false
	find_match_error = ""
	settings_store.refill_mode = String(settings_store.game_settings.get("refill_mode", "immediate"))
	settings_store.refill_delay_choice = int(settings_store.game_settings.get("refill_delay", 4))
	settings_store.damage_mode = String(settings_store.game_settings.get("damage_mode", "action"))
	settings_store.board_size_choice = int(settings_store.game_settings.get("board_size", 5))
	settings_store.community_slots_choice = int(settings_store.game_settings.get("community_slots", 5))
	settings_store.cannon_range_choice = int(settings_store.game_settings.get("cannon_range", 2))
	settings_store.tarot_enabled = bool(settings_store.game_settings.get("tarot_enabled", true))
	settings_store.tarot_probabilities = settings_store.normalize_prob_array(settings_store.game_settings.get("tarot_probabilities", [37, 10, 3, 0, 0]))
	settings_store.tarot_refill_probabilities = settings_store.normalize_prob_array(
		settings_store.game_settings.get("tarot_refill_probabilities", settings_store.tarot_probabilities)
	)
	settings_store.tarot_spawn_mode = String(settings_store.game_settings.get("tarot_spawn_mode", "count"))
	if settings_store.tarot_spawn_mode not in ["count", "per_cell"]:
		settings_store.tarot_spawn_mode = "count"
	settings_store.tarot_cell_probability = clampi(
		int(settings_store.game_settings.get("tarot_cell_probability", 30)),
		0,
		100
	)
	settings_store.clock_start_minutes = int(settings_store.game_settings.get("clock_start_minutes", 3))
	settings_store.clock_increment = int(settings_store.game_settings.get("clock_increment", 10))
	settings_store.clock_control_enabled = bool(settings_store.game_settings.get("clock_control_enabled", false))
	settings_store.clock_control_move = int(settings_store.game_settings.get("clock_control_move", 40))
	settings_store.clock_control_bonus = int(settings_store.game_settings.get("clock_control_bonus", 400))
	settings_store.eliminate_count_choice = int(settings_store.game_settings.get("eliminate_count", 8))
	settings_store.protect_count_choice = int(settings_store.game_settings.get("protect_count", 8))
	settings_store.king_hp_choice = int(settings_store.game_settings.get("king_hp", 2))
	settings_store.castle_hp_choice = int(settings_store.game_settings.get("castle_hp", -1))
	settings_store.lunar_cards_mode = String(settings_store.game_settings.get("lunar_cards_mode", "deck"))
	if settings_store.lunar_cards_mode not in ["deck", "hand"]:
		settings_store.lunar_cards_mode = "deck"
	settings_store.lunar_energy = clampi(
		int(settings_store.game_settings.get("lunar_energy", 4)),
		0,
		20
	)
	settings_store.hand_mode = String(settings_store.game_settings.get("hand_mode", "holdem"))
	if settings_store.hand_mode not in ["holdem", "draw"]:
		settings_store.hand_mode = "holdem"
	settings_store.draw_choice_count = int(settings_store.game_settings.get("draw_choice_count", 6))
	if settings_store.draw_choice_count < 3 or settings_store.draw_choice_count > 8:
		settings_store.draw_choice_count = 6
	game_screen.collapse_rules()
	_render()


func _on_find_match_pressed() -> void:
	_open_find_match_panel()


func _open_find_match_panel() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	show_find_match_panel = true
	find_match_code = ""
	find_match_error = ""
	_render()


func _close_find_match_panel() -> void:
	show_find_match_panel = false
	find_match_error = ""
	_render()


func _on_find_match_code_changed(text: String) -> void:
	find_match_code = text
	find_match_error = ""


func _paste_find_match_code() -> void:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		find_match_error = "Буфер обмена недоступен."
		_render()
		return
	find_match_code = DisplayServer.clipboard_get().strip_edges()
	if find_match_code.length() > 6:
		find_match_code = find_match_code.substr(0, 6)
	find_match_error = ""
	_render()


func _valid_room_code(code: String) -> bool:
	if code.length() != 6:
		return false
	for index in range(code.length()):
		if "0123456789".find(code[index]) == -1:
			return false
	return true


func _on_find_open_match_pressed() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	show_find_match_panel = false
	find_match_error = ""
	_start_matchmaking({"type": "find_match"})


func _on_find_private_match_pressed() -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	var code := find_match_code.strip_edges()
	if not _valid_room_code(code):
		find_match_error = "Введите шестизначный номер комнаты."
		_render()
		return
	show_find_match_panel = false
	find_match_error = ""
	find_match_code = ""
	_start_matchmaking({"type": "join_private", "code": code})


func _copy_private_room_code() -> void:
	var code := String(match_state.private_room_code)
	if code.is_empty():
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		DisplayServer.clipboard_set(code)
	private_code_copied = true
	_render()


func _on_cancel_create_pressed() -> void:
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	show_archive_settings = false
	show_find_match_panel = false
	find_match_error = ""
	_render()


func _select_refill_mode(mode: String) -> void:
	if mode != "immediate" and mode != "after_three":
		return
	settings_store.refill_mode = mode
	settings_store.game_settings["refill_mode"] = mode
	settings_store.save_game()
	_render()


func _select_king_hp(value: int) -> void:
	if value != -1 and (value < 1 or value > 10):
		return
	settings_store.king_hp_choice = value
	settings_store.game_settings["king_hp"] = value
	settings_store.save_game()
	_render()


func _select_castle_hp(value: int) -> void:
	if value != -1 and (value < 1 or value > 10):
		return
	settings_store.castle_hp_choice = value
	settings_store.game_settings["castle_hp"] = value
	settings_store.save_game()
	_render()


func _select_damage_mode(mode: String) -> void:
	if mode not in ["move", "action", "both"]:
		return
	settings_store.damage_mode = mode
	settings_store.game_settings["damage_mode"] = mode
	settings_store.save_game()
	_render()


func _select_board_size(value: int) -> void:
	if value not in [5, 6, 7]:
		return
	settings_store.board_size_choice = value
	settings_store.game_settings["board_size"] = value
	settings_store.save_game()
	_render()


func _select_community_slots(value: int) -> void:
	if value not in [5, 6, 7]:
		return
	settings_store.community_slots_choice = value
	settings_store.game_settings["community_slots"] = value
	settings_store.save_game()
	_render()


func _select_cannon_range(value: int) -> void:
	if value not in [2, 3]:
		return
	settings_store.cannon_range_choice = value
	settings_store.game_settings["cannon_range"] = value
	settings_store.save_game()
	_render()


func _select_tarot(value: bool) -> void:
	settings_store.tarot_enabled = value
	settings_store.game_settings["tarot_enabled"] = value
	settings_store.save_game()
	_render()


func _select_eliminate_count(value: int) -> void:
	if value < 0 or value > 15:
		return
	settings_store.eliminate_count_choice = value
	settings_store.game_settings["eliminate_count"] = value
	settings_store.save_game()
	_render()


func _select_protect_count(value: int) -> void:
	if value < 0 or value > 15:
		return
	settings_store.protect_count_choice = value
	settings_store.game_settings["protect_count"] = value
	settings_store.save_game()
	_render()


func _adjust_clock_start(delta: int) -> void:
	settings_store.clock_start_minutes = clampi(settings_store.clock_start_minutes + delta, 1, 60)
	settings_store.game_settings["clock_start_minutes"] = settings_store.clock_start_minutes
	settings_store.save_game()
	_render()


func _adjust_clock_increment(delta: int) -> void:
	settings_store.clock_increment = clampi(settings_store.clock_increment + delta, 0, 300)
	settings_store.game_settings["clock_increment"] = settings_store.clock_increment
	settings_store.save_game()
	_render()


func _after_auth_success() -> void:
	_enter_lobby()
	active_check_stage = "global"
	_request_active_match_stage()


func _saved_auth_token(mode: String) -> String:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		return String(config.get_value("auth", "token_" + mode, ""))
	return ""


func _request_active_match_stage() -> void:
	var mode := active_check_stage
	if mode != "global" and mode != "local":
		active_check_stage = ""
		_render()
		return
	var token := _saved_auth_token(mode)
	if token.is_empty():
		_advance_active_check_stage()
		return
	var request := HTTPRequest.new()
	request.timeout = 6.0
	add_child(request)
	request.request_completed.connect(_on_active_match_completed.bind(request, mode, token))
	var headers := PackedStringArray(["Authorization: Bearer " + token])
	var error := request.request(
		_http_base_for_mode(mode) + "/auth/active_match",
		headers,
		HTTPClient.METHOD_GET
	)
	if error != OK:
		request.queue_free()
		_advance_active_check_stage()


func _advance_active_check_stage() -> void:
	if active_check_stage == "global":
		active_check_stage = "local"
		_request_active_match_stage()
	else:
		active_check_stage = ""
		_render()


func _on_active_match_completed(
	result: int,
	code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	request: HTTPRequest,
	mode: String,
	token: String
) -> void:
	request.queue_free()
	if active_check_stage != mode:
		return
	if result == HTTPRequest.RESULT_SUCCESS and code == 200:
		var payload := _parse_json_body(body)
		if bool(payload.get("active", false)):
			var server_value := String(payload.get("server_version", ""))
			var state_value = payload.get("state")
			if auth_client.versions_compatible(server_value) and state_value is Dictionary:
				active_check_stage = ""
				_activate_server_for_mode(mode, token, String(payload.get("username", "")))
				_resume_active_match_into_game(state_value)
				return
	_advance_active_check_stage()


func _activate_server_for_mode(mode: String, token: String, username: String) -> void:
	if mode != server_mode:
		network.close()
		replay_client.close()
		server_mode = mode
		server_url = LOCAL_SERVER_URL if mode == "local" else GLOBAL_SERVER_URL
		_save_server_setting()
	server_url = LOCAL_SERVER_URL if server_mode == "local" else GLOBAL_SERVER_URL
	auth_client.auth_token = token
	auth_client.authenticated = true
	if not username.is_empty():
		auth_client.auth_username = username
		nickname = username
	auth_client.save_auth_token_for_mode(mode, token)


func _resume_active_match_into_game(state_value: Dictionary) -> void:
	network.close()
	replay_client.close()
	replay_browser_open = false
	match_state.replay_mode = false
	_enter_lobby()
	game_screen.collapse_rules()
	match_state.network_state = "playing"
	match_state.pending_action = false
	match_state.server_error = ""
	_apply_server_state(state_value)
	match_state.network_state = "playing"
	match_state.reconnecting = false
	match_state.pending_action = false
	resume_active_pending = true
	reconnect_resume_sent = false
	reconnect_retry_delay = 0.0
	_render()
	if not network.connect_to(auth_client.authenticated_ws_url(server_url)):
		resume_active_pending = false
		if not match_state.game_over:
			_begin_reconnect()


func _submit_auth() -> void:
	auth_client.submit()


func _logout() -> void:
	auth_client.logout()


func _logout_local(message: String = "") -> void:
	auth_client.logout_local(message)


func _toggle_auth_mode() -> void:
	auth_client.toggle_mode()


func _toggle_clock_control() -> void:
	settings_store.clock_control_enabled = not settings_store.clock_control_enabled
	settings_store.game_settings["clock_control_enabled"] = settings_store.clock_control_enabled
	settings_store.save_game()
	_render()


func _adjust_clock_control_move(delta: int) -> void:
	settings_store.clock_control_move = clampi(settings_store.clock_control_move + delta, 1, 100)
	settings_store.game_settings["clock_control_move"] = settings_store.clock_control_move
	settings_store.save_game()
	_render()


func _adjust_clock_control_bonus(delta: int) -> void:
	settings_store.clock_control_bonus = clampi(settings_store.clock_control_bonus + delta, 0, 3600)
	settings_store.game_settings["clock_control_bonus"] = settings_store.clock_control_bonus
	settings_store.save_game()
	_render()


func _confirm_create_match(private_room: bool = false) -> void:
	if not _nickname_valid():
		nickname_error = "Сначала введите корректный никнейм."
		_render()
		return
	if not settings_store.settings_error().is_empty():
		return
	settings_store.save_game()
	var request := settings_store.match_request()
	if private_room:
		request["type"] = "create_private_match"
	_start_matchmaking(request)


func _request_exit() -> void:
	if match_state.network_state != "playing" or match_state.game_over:
		return
	confirm_exit = true
	_render()


func _cancel_exit() -> void:
	confirm_exit = false
	_render()


func _confirm_exit() -> void:
	confirm_exit = false
	if _send_json({"type": "resign"}):
		_enter_lobby()
	elif not _connection_lost_for_match():
		match_state.network_state = "error"
		match_state.server_error = "Не удалось выйти из игры: соединение потеряно."
		_render()


func _enter_lobby() -> void:
	if network.is_open() and not match_state.replay_mode and match_state.my_side != "":
		_send_json({"type": "leave_match"})
	spectate_client.close()
	spectate_browser_open = false
	spectate_loading = false
	spectate_error = ""
	spectate_matches = []
	spectate_result_dismissed = false
	match_state.spectating = false
	active_check_stage = ""
	resume_active_pending = false
	match_state.reconnecting = false
	match_state.pending_action = false
	network.clear_pending()
	confirm_exit = false
	show_create_panel = false
	show_timer_panel = false
	show_tarot_prob_panel = false
	show_archive_settings = false
	show_find_match_panel = false
	find_match_error = ""
	show_version_history = false
	show_leaderboard = false
	show_combinations = false
	game_screen.collapse_rules()
	match_state.network_state = "idle"
	match_state.search_role = ""
	match_state.my_side = ""
	match_state.opponent_side = ""
	_clear_game_view()
	_render()


func _try_special_board_target(cell: Vector2i) -> void:
	if not match_state._can_interact() or not match_state._is_special_target_board_cell(cell):
		return
	_send_action("special", {
		"cell": [cell.x, cell.y],
		"kind": match_state.special_mode,
	})


func _on_random_field_pressed() -> void:
	if not match_state._can_interact() or match_state.special_mode != "eliminate":
		return
	if not match_state._has_random_field_targets():
		return
	_send_action("special", {
		"random_field": true,
		"kind": match_state.special_mode,
	})


func _handle_tarot_board_cell(cell: Vector2i) -> void:
	if not match_state._is_tarot_board_target(cell):
		return
	var effect := match_state._tarot_effect()
	if effect == "chariot":
		_send_tarot_choice({"cell": [cell.x, cell.y]})
	elif effect == "moon":
		_send_tarot_choice({"cell": [cell.x, cell.y]})
	elif effect == "wheel" and match_state.tarot_wheel_index >= 0:
		_send_tarot_choice({
			"index": match_state.tarot_wheel_index,
			"cell": [cell.x, cell.y],
		})


func _on_strength_adjust(delta: int, target_kind: String, value) -> void:
	if delta != 1 and delta != -1:
		return
	if match_state.tarot_pending.is_empty() or match_state._tarot_effect() != "star":
		return
	if target_kind == "community":
		_send_tarot_choice({
			"target": "community",
			"slot": int(value),
			"delta": delta,
		})


func _on_active_tarot_pressed(tarot_id: String) -> void:
	if tarot_id.is_empty():
		return
	if match_state.tarot_pending.is_empty() or match_state._tarot_effect() != "judgement":
		return
	_send_tarot_choice({"tarot_id": tarot_id})


func _on_sun_card_suit_pressed(index: int, suit: String) -> void:
	if suit not in ["c", "d", "h", "s"]:
		return
	if match_state.tarot_pending.is_empty() or match_state._tarot_effect() != "sun":
		return
	_send_tarot_choice({
		"slot": index,
		"suit": suit,
	})


func _on_hand_card_pressed(index: int) -> void:
	if match_state.phase == "draw":
		return
	if not match_state._is_tarot_hand_target(index):
		return
	match_state.tarot_wheel_index = index
	_render()


func _on_draw_card_pressed(index: int) -> void:
	if not match_state._can_select_draw():
		return
	var my_options: Array = match_state.draw_options.get(match_state.my_side, [])
	if index < 0 or index >= my_options.size():
		return
	if not match_state.draw_selected.has(index) and match_state.draw_selected.size() >= 2:
		return
	if not _send_json({"type": "action", "action": "draw_toggle", "index": index}):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return
	match_state.server_error = ""


func _on_draw_confirm_pressed() -> void:
	if not match_state._can_confirm_draw():
		return
	if not _send_json({"type": "action", "action": "draw_confirm"}):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return
	match_state.pending_action = true
	match_state.server_error = ""
	_render()


func _board_cell_size() -> float:
	return BOARD_RECT.size.x / float(match_state.board_size)


func _board_cell_center(cell: Vector2i) -> Vector2:
	var shown := match_state._display_cell(cell)
	var cell_size := _board_cell_size()
	return BOARD_RECT.position + Vector2(
		(shown.x + 0.5) * cell_size,
		(shown.y + 0.5) * cell_size
	)


func _display_direction_vector(direction_key: String) -> Vector2:
	var direction: Vector2 = CASTLE_DIRECTION_VECTORS.get(direction_key, CASTLE_DIRECTION_VECTORS["nw"])
	if match_state.my_side == "black":
		return -direction
	return direction


# ---------------------------------------------------------------------------
# Отрисовка игрового состояния
# ---------------------------------------------------------------------------

func _render() -> void:
	if match_state._empress_visible():
		game_screen.clear_layers()
		_clear(overlay_layer)
		game_screen.sync_from(self)
		_show_overlay(EMPRESS_OVERLAY)
		if match_state.replay_mode:
			if replay_rules_visible:
				_show_overlay(REPLAY_RULES_SCREEN)
			elif _spectate_result_visible():
				_show_overlay(REPLAY_CONTROLS_SCREEN)
				_show_overlay(GAME_OVER_OVERLAY)
			else:
				_show_overlay(REPLAY_CONTROLS_SCREEN)
		_update_front_controls()
		return
	game_screen.sync_from(self)
	game_screen.render()
	_render_overlay()
	_update_front_controls()


func _on_empress_cell(index: int) -> void:
	if not match_state._can_empress_act():
		return
	var game_type := String(match_state.empress.get("game", "tictactoe"))
	if game_type == "tictactoe":
		_send_tic_tac_toe(index)
		return
	_on_empress_board_square(index)


func _on_empress_board_square(index: int) -> void:
	if not match_state._can_empress_act():
		return
	match_state.empress_promotion_from = -1
	match_state.empress_promotion_to = -1
	var selected := int(match_state.empress_square)
	var legal_moves: Dictionary = match_state.empress.get("legal_moves", {})
	if selected >= 0:
		var key := str(selected)
		var targets: Array = legal_moves.get(key, [])
		if targets.has(index):
			if String(match_state.empress.get("game", "tictactoe")) == "chess":
				var board: Array = match_state.empress.get("board", [])
				if selected < board.size() and board[selected] is Dictionary:
					var piece: Dictionary = board[selected]
					if String(piece.get("piece", "")) == "p":
						var target_row := int(index / 8.0)
						var piece_color := String(piece.get("color", "w"))
						if (piece_color == "w" and target_row == 0) or (piece_color == "b" and target_row == 7):
							match_state.empress_promotion_from = selected
							match_state.empress_promotion_to = index
							_render()
							return
			_send_empress_move(selected, index)
			return
	if legal_moves.has(str(index)):
		match_state.empress_square = index
		_render()
		return
	match_state.empress_square = -1
	_render()


func _on_empress_promotion(choice: String) -> void:
	if not match_state._can_empress_act():
		return
	var from_index := int(match_state.empress_promotion_from)
	var to_index := int(match_state.empress_promotion_to)
	if from_index < 0 or to_index < 0:
		return
	_send_empress_move(from_index, to_index, choice)


func _send_tic_tac_toe(index: int) -> void:
	if not _send_json({"type": "action", "action": "tic_tac_toe", "cell": index}):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return
	match_state.pending_action = true
	_render()


func _send_empress_move(from_index: int, to_index: int, promotion: String = "q") -> void:
	var payload := {
		"type": "action",
		"action": "empress_move",
		"from": from_index,
		"to": to_index,
		"promotion": promotion,
	}
	if not _send_json(payload):
		if not _connection_lost_for_match():
			match_state.network_state = "error"
			match_state.server_error = "Соединение с сервером потеряно."
			_render()
		return
	match_state.pending_action = true
	match_state.empress_square = -1
	match_state.empress_promotion_from = -1
	match_state.empress_promotion_to = -1
	_render()


# ---------------------------------------------------------------------------
# Вспомогательные элементы интерфейса
# ---------------------------------------------------------------------------

func _render_overlay() -> void:
	_clear(overlay_layer)

	if confirm_exit:
		_show_overlay(EXIT_CONFIRM_OVERLAY)
		return

	if not auth_client.authenticated:
		_show_overlay(AUTH_SCREEN)
		return

	if match_state.reconnecting:
		_show_overlay(RECONNECT_OVERLAY)
		return

	if show_deck_viewer:
		_show_overlay(DECK_VIEWER_OVERLAY)
		return

	if tarot_help_visible:
		_show_overlay(TAROT_HELP_OVERLAY)
		return

	if show_version_history:
		_show_overlay(VERSION_HISTORY_OVERLAY)
		return

	if show_leaderboard:
		_show_overlay(LEADERBOARD_OVERLAY)
		return

	if show_combinations:
		_show_overlay(COMBINATIONS_OVERLAY)
		return

	if match_state.replay_mode:
		if replay_rules_visible:
			_show_overlay(REPLAY_RULES_SCREEN)
		elif _spectate_result_visible():
			_show_overlay(GAME_OVER_OVERLAY)
		else:
			_show_overlay(REPLAY_CONTROLS_SCREEN)
		return

	if replay_browser_open:
		_show_overlay(REPLAY_BROWSER_SCREEN)
		return

	if spectate_browser_open:
		_show_overlay(SPECTATE_BROWSER_SCREEN)
		return

	if rules_expanded:
		return

	if debug_tarot_mode:
		_show_overlay(DEBUG_TAROT_SCREEN)
		return

	if not match_state.tarot_pending.is_empty() and match_state._tarot_effect() == "devil":
		_show_overlay(DEVIL_OVERLAY)
		return

	if not match_state.tarot_pending.is_empty() and match_state._tarot_effect() in ["tower", "hanged_man"]:
		_show_overlay(TOWER_OVERLAY)
		return

	if show_timer_panel:
		_show_overlay(TIMER_PANEL_SCREEN)
		return

	if show_tarot_prob_panel:
		_show_overlay(TAROT_PROBABILITY_SCREEN)
		return

	if show_archive_settings:
		_show_overlay(ARCHIVE_SETTINGS_SCREEN)
		return

	if show_find_match_panel:
		_show_overlay(FIND_MATCH_SCREEN)
		return

	if show_create_panel:
		_show_overlay(CREATE_MATCH_SCREEN)
		return

	if match_state.network_state in ["connecting", "searching", "error", "opponent_left"]:
		_show_overlay(NETWORK_STATUS_OVERLAY)
		return

	if match_state.network_state == "idle":
		_show_overlay(LOBBY_SCREEN)
		return

	if match_state.game_over and not result.is_empty():
		_show_overlay(GAME_OVER_OVERLAY)


func _show_overlay(scene: PackedScene) -> void:
	var overlay = scene.instantiate()
	overlay_layer.add_child(overlay)
	overlay.setup(self, CLIENT_VERSION)


func _open_version_history() -> void:
	show_version_history = true
	show_leaderboard = false
	show_combinations = false
	_render()


func _close_version_history() -> void:
	show_version_history = false
	_render()


func _open_combinations() -> void:
	show_combinations = true
	show_version_history = false
	show_leaderboard = false
	_render()


func _close_combinations() -> void:
	show_combinations = false
	_render()


func _open_leaderboard() -> void:
	show_leaderboard = true
	show_version_history = false
	show_combinations = false
	leaderboard_players = []
	leaderboard_error = ""
	leaderboard_mode = server_mode
	leaderboard_loading = true
	leaderboard_recalculating = false
	_render()
	_request_leaderboard()


func _close_leaderboard() -> void:
	show_leaderboard = false
	leaderboard_loading = false
	leaderboard_recalculating = false
	_render()


func _request_leaderboard(recalculate: bool = false) -> void:
	var request := HTTPRequest.new()
	add_child(request)
	request.request_completed.connect(_on_leaderboard_completed.bind(request))
	var method := HTTPClient.METHOD_POST if recalculate else HTTPClient.METHOD_GET
	var path := "/leaderboard/recalculate" if recalculate else "/leaderboard"
	var error := request.request(
		_http_base_for_mode(leaderboard_mode) + path,
		PackedStringArray(),
		method
	)
	if error != OK:
		request.queue_free()
		leaderboard_loading = false
		leaderboard_recalculating = false
		leaderboard_error = "Не удалось подключиться к серверу."
		_render()


func _refresh_leaderboard_from_replays() -> void:
	if leaderboard_loading:
		return
	leaderboard_recalculating = true
	leaderboard_loading = true
	leaderboard_error = ""
	_render()
	_request_leaderboard(true)


func _on_leaderboard_completed(
	result: int,
	code: int,
	_headers: PackedStringArray,
	body: PackedByteArray,
	request: HTTPRequest
) -> void:
	request.queue_free()
	leaderboard_loading = false
	leaderboard_recalculating = false
	if result != HTTPRequest.RESULT_SUCCESS:
		leaderboard_error = "Сервер недоступен."
		_render()
		return
	var payload := _parse_json_body(body)
	if code != 200:
		var detail := String(payload.get("detail", ""))
		leaderboard_error = detail if not detail.is_empty() else "Не удалось загрузить таблицу (%d)." % code
		_render()
		return
	var server_value := String(payload.get("server_version", ""))
	if not auth_client.versions_compatible(server_value):
		leaderboard_error = auth_client.version_mismatch_text(server_value)
		_render()
		return
	var players = payload.get("players", [])
	leaderboard_players = players if players is Array else []
	_render()


func _open_deck_viewer(mode: String) -> void:
	if mode != "deck" and mode != "discard":
		return
	deck_viewer_mode = mode
	show_deck_viewer = true
	_render()


func _close_deck_viewer() -> void:
	show_deck_viewer = false
	deck_viewer_mode = ""
	_render()


func _open_timer_panel() -> void:
	show_timer_panel = true
	show_tarot_prob_panel = false
	show_archive_settings = false
	_render()


func _close_timer_panel() -> void:
	show_timer_panel = false
	_render()


func _open_tarot_prob_panel() -> void:
	show_tarot_prob_panel = true
	show_timer_panel = false
	show_archive_settings = false
	_render()


func _close_tarot_prob_panel() -> void:
	show_tarot_prob_panel = false
	_render()


func _open_archive_settings() -> void:
	show_archive_settings = true
	show_timer_panel = false
	show_tarot_prob_panel = false
	_render()


func _close_archive_settings() -> void:
	show_archive_settings = false
	_render()


func _style_choice_buttons(buttons: Dictionary, selected) -> void:
	UiFactory.style_choice_buttons(buttons, selected, GOLD)


func _tarot_label(tarot_id: String) -> String:
	return tarot_id.trim_prefix("tarot_").replace("_", " ")


func _on_debug_tarot_choice(tarot_id: String) -> void:
	debug_tarot_choice = tarot_id
	_render()


func _on_devil_suit(suit: String) -> void:
	tarot_devil_suit = suit
	_render()


func _on_devil_rank(rank: int) -> void:
	tarot_devil_rank = rank
	_render()


func _confirm_devil() -> void:
	if tarot_devil_suit.is_empty() or tarot_devil_rank == 0:
		return
	_send_tarot_choice({"suit": tarot_devil_suit, "rank": tarot_devil_rank})


func _display_grid_point(point: Vector2i) -> Vector2i:
	if match_state.my_side == "black":
		return Vector2i(match_state.board_size - point.x, match_state.board_size - point.y)
	return point


func _on_tower_point_pressed(point: Vector2i) -> void:
	tarot_tower_point = point
	tarot_tower_orientation = "vertical"
	_render()


func _on_tower_rotate_pressed() -> void:
	if match_state._tarot_effect() == "hanged_man":
		return
	tarot_tower_orientation = (
		"horizontal" if tarot_tower_orientation == "vertical" else "vertical"
	)
	_render()


func _on_tower_confirm_pressed() -> void:
	if tarot_tower_point.x < 0:
		return
	if match_state._tarot_effect() == "hanged_man":
		_send_tarot_choice({
			"point": [tarot_tower_point.x, tarot_tower_point.y],
		})
		return
	_send_tarot_choice({
		"point": [tarot_tower_point.x, tarot_tower_point.y],
		"orientation": tarot_tower_orientation,
	})


func _open_spectate_browser() -> void:
	if not auth_client.authenticated:
		_render()
		return
	network.close()
	replay_client.close()
	spectate_client.close()
	replay_browser_open = false
	match_state.replay_mode = false
	match_state.spectating = false
	match_state.network_state = "idle"
	show_create_panel = false
	spectate_browser_open = true
	spectate_loading = true
	spectate_error = ""
	spectate_matches = []
	var error := spectate_client.connect_to(auth_client.authenticated_ws_url(server_url))
	if error != OK:
		spectate_loading = false
		spectate_error = "Не удалось подключиться к серверу."
	else:
		spectate_client.request({"type": "list_active_matches"})
	_render()


func _close_spectate_browser() -> void:
	spectate_client.close()
	spectate_browser_open = false
	spectate_loading = false
	spectate_error = ""
	spectate_matches = []
	_enter_lobby()


func _poll_spectate_socket() -> void:
	for server_text in spectate_client.poll():
		_handle_spectate_text(server_text)

	if spectate_client.take_send_failed():
		spectate_loading = false
		if spectate_browser_open:
			spectate_error = "Не удалось отправить запрос на сервер."
		_render()

	var close_code := spectate_client.take_closed()
	if close_code < 0:
		return
	if close_code == 4401:
		_logout_local("Сессия истекла. Войдите снова.")
		return
	if match_state.spectating:
		_abort_spectate("Соединение с сервером потеряно.")
	elif spectate_browser_open:
		spectate_loading = false
		spectate_error = "Соединение с сервером потеряно."
		_render()


func _handle_spectate_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var message: Dictionary = parsed
	match String(message.get("type", "")):
		"active_matches":
			var items = message.get("matches", [])
			spectate_matches = items if items is Array else []
			spectate_loading = false
			spectate_error = ""
			_render()
		"spectate_started":
			spectate_loading = false
			var data = message.get("replay")
			if data is Dictionary:
				_begin_spectate(data)
			else:
				spectate_error = "Некорректные данные матча."
				_render()
		"spectate_update":
			var state_value = message.get("state")
			if state_value is Dictionary:
				_spectate_live_update(state_value)
		"error":
			var error_text := String(message.get("message", "Ошибка сервера."))
			if match_state.spectating:
				_abort_spectate(error_text)
			elif spectate_browser_open:
				spectate_loading = false
				spectate_error = error_text
				_render()
			else:
				spectate_error = error_text
				_render()


func _request_spectate_match(match_id: String) -> void:
	if match_id.is_empty():
		return
	if not spectate_client.is_open():
		spectate_error = "Нет соединения с сервером."
		_render()
		return
	spectate_client.request({"type": "spectate_match", "match_id": match_id})
	spectate_loading = true
	spectate_error = ""
	_render()


func _begin_spectate(data: Dictionary) -> void:
	var states = data.get("states", [])
	if not states is Array or states.is_empty():
		spectate_loading = false
		spectate_error = "В матче нет состояний партии."
		_render()
		return
	replay_client.close()
	network.close()
	show_deck_viewer = false
	deck_viewer_mode = ""
	confirm_exit = false
	replay_data = data
	match_state.replay_states = states
	match_state.replay_index = 0
	replay_view_side = "white"
	replay_playing = false
	replay_speed = 0.5
	replay_autoplay_elapsed = 0.0
	replay_rules_text = String(data.get("rules_text", "Правила партии не сохранены."))
	spectate_browser_open = false
	spectate_loading = false
	spectate_error = ""
	spectate_result_dismissed = false
	match_state.spectating = true
	match_state.replay_mode = true
	replay_rules_visible = true
	_apply_replay_state(0)


func _spectate_live_update(state_value: Dictionary) -> void:
	if not match_state.spectating or not match_state.replay_mode:
		return
	if match_state.replay_states.is_empty():
		match_state.replay_states = [state_value.duplicate(true)]
		_apply_replay_state(0)
		return
	var was_at_last := match_state.replay_index >= match_state.replay_states.size() - 1
	match_state.replay_states.append(state_value.duplicate(true))
	if was_at_last:
		replay_playing = false
		spectate_result_dismissed = false
		_apply_replay_state(match_state.replay_states.size() - 1)
	else:
		_render()


func _abort_spectate(message: String) -> void:
	spectate_client.close()
	match_state.spectating = false
	match_state.replay_mode = false
	replay_playing = false
	replay_rules_visible = false
	replay_view_side = "white"
	replay_data = {}
	match_state.replay_states = []
	match_state.replay_index = 0
	replay_rules_text = ""
	spectate_browser_open = false
	spectate_loading = false
	_enter_lobby()
	match_state.network_state = "error"
	match_state.server_error = message
	_render()


func _spectate_result_visible() -> bool:
	if not match_state.spectating or spectate_result_dismissed:
		return false
	if not match_state.replay_mode or replay_rules_visible:
		return false
	if match_state.replay_index < match_state.replay_states.size() - 1:
		return false
	return bool(match_state.game_over) and not result.is_empty()


func _dismiss_spectate_result() -> void:
	spectate_result_dismissed = true
	_render()


func _open_replay_browser() -> void:
	if not auth_client.authenticated:
		_render()
		return
	network.close()
	replay_client.close()
	replay_browser_open = true
	match_state.replay_mode = false
	replay_server_mode = server_mode
	replay_items = []
	replay_loading = false
	replay_error = ""
	replay_year = ""
	replay_month = ""
	replay_day = ""
	replay_search = ""
	if replay_search_input != null:
		replay_search_input.text = ""
	match_state.network_state = "idle"
	show_create_panel = false
	_replay_connect(server_mode)


func _close_replay_browser() -> void:
	replay_client.close()
	replay_browser_open = false
	replay_loading = false
	replay_error = ""
	replay_server_mode = ""
	replay_items = []
	if replay_search_input != null:
		replay_search_input.text = ""
	replay_search = ""
	_render()


func _replay_connect(mode: String) -> void:
	if mode != "local" and mode != "global":
		return
	replay_client.close()
	replay_server_mode = mode
	replay_items = []
	replay_loading = true
	replay_error = ""
	replay_year = ""
	replay_month = ""
	replay_day = ""
	var url := LOCAL_SERVER_URL if mode == "local" else GLOBAL_SERVER_URL
	var error := replay_client.connect_to(auth_client.authenticated_ws_url(url))
	if error != OK:
		replay_loading = false
		replay_error = "Не удалось подключиться к серверу повторов."
	else:
		replay_client.request({"type": "list_replays"})
	_render()


func _poll_replay_socket() -> void:
	for server_text in replay_client.poll():
		_handle_replay_text(server_text)

	if replay_client.take_send_failed():
		replay_loading = false
		replay_error = "Не удалось отправить запрос повторов."
		_render()

	var close_code := replay_client.take_closed()
	if close_code < 0:
		return
	if close_code == 4401:
		_logout_local("Сессия истекла. Войдите снова.")
		return
	if replay_loading:
		replay_loading = false
		replay_error = "Соединение с сервером повторов потеряно."
		_render()


func _handle_replay_text(text: String) -> void:
	var parsed = JSON.parse_string(text)
	if not parsed is Dictionary:
		return
	var message: Dictionary = parsed
	match String(message.get("type", "")):
		"replays":
			var items = message.get("items", [])
			replay_items = items if items is Array else []
			replay_loading = false
			replay_error = ""
			_render()
		"replay":
			var data = message.get("replay")
			if data is Dictionary:
				_begin_replay(data)
			else:
				replay_loading = false
				replay_error = "Некорректный файл повтора."
				_render()
		"error":
			replay_loading = false
			replay_error = String(message.get("message", "Ошибка сервера повторов."))
			_render()


func _request_replay(replay_id: String) -> void:
	if not replay_client.is_open():
		replay_error = "Нет соединения с сервером повторов."
		_render()
		return
	replay_client.request({"type": "get_replay", "id": replay_id})
	replay_loading = true
	_render()


func _begin_replay(data: Dictionary) -> void:
	var states = data.get("states", [])
	if not states is Array or states.is_empty():
		replay_loading = false
		replay_error = "В повторе нет состояний партии."
		_render()
		return
	replay_client.close()
	network.close()
	replay_data = data
	match_state.spectating = false
	spectate_result_dismissed = false
	match_state.replay_states = states
	match_state.replay_index = 0
	replay_view_side = "white"
	replay_playing = false
	replay_speed = 0.5
	replay_autoplay_elapsed = 0.0
	replay_rules_text = String(data.get("rules_text", "Правила партии не сохранены."))
	replay_browser_open = false
	match_state.replay_mode = true
	replay_rules_visible = true
	replay_loading = false
	replay_error = ""
	_apply_replay_state(0)


func _apply_replay_state(index: int) -> void:
	if match_state.replay_states.is_empty():
		return
	var previous_index := match_state.replay_index
	match_state.replay_index = clampi(index, 0, match_state.replay_states.size() - 1)
	if match_state.replay_index != previous_index:
		spectate_result_dismissed = false
	var state_value = match_state.replay_states[match_state.replay_index]
	if not state_value is Dictionary:
		return
	_apply_server_state(state_value)
	match_state.my_side = replay_view_side
	match_state.opponent_side = match_state._other_player(match_state.my_side)
	if replay_view_side == "black":
		match_state.my_nickname = String(state_value.get("opponent_nickname", ""))
		match_state.opponent_nickname = String(state_value.get("nickname", ""))
	else:
		match_state.my_nickname = String(state_value.get("nickname", ""))
		match_state.opponent_nickname = String(state_value.get("opponent_nickname", ""))
	match_state.network_state = "playing"
	match_state.pending_action = false
	match_state.selected_piece_id = ""
	match_state.special_mode = ""
	match_state.special_from_hand = false
	match_state.tarot_pending = {}
	_render()


func _replay_step(step: int) -> void:
	if match_state.replay_states.is_empty():
		return
	var last_index := match_state.replay_states.size() - 1
	var next_index := clampi(match_state.replay_index + step, 0, last_index)
	replay_autoplay_elapsed = 0.0
	if next_index >= last_index:
		replay_playing = false
	_apply_replay_state(next_index)


func _toggle_replay_autoplay() -> void:
	if match_state.replay_states.is_empty():
		return
	if replay_playing:
		replay_playing = false
		replay_autoplay_elapsed = 0.0
		_render()
		return
	var last_index := match_state.replay_states.size() - 1
	replay_autoplay_elapsed = 0.0
	replay_playing = true
	if match_state.replay_index >= last_index:
		_apply_replay_state(0)
	else:
		_render()


func _update_replay_autoplay(delta: float) -> void:
	if not match_state.replay_mode or not replay_playing:
		return
	if replay_rules_visible or match_state.replay_states.is_empty():
		return
	replay_autoplay_elapsed += delta
	if replay_autoplay_elapsed < replay_speed:
		return
	var last_index := match_state.replay_states.size() - 1
	var next_index := mini(match_state.replay_index + 1, last_index)
	replay_autoplay_elapsed = 0.0
	if next_index >= last_index:
		replay_playing = false
	_apply_replay_state(next_index)


func _toggle_replay_side() -> void:
	replay_view_side = "black" if replay_view_side == "white" else "white"
	replay_autoplay_elapsed = 0.0
	_apply_replay_state(match_state.replay_index)


func _close_replay() -> void:
	spectate_client.close()
	match_state.spectating = false
	spectate_result_dismissed = false
	match_state.replay_mode = false
	replay_playing = false
	replay_autoplay_elapsed = 0.0
	replay_speed = 0.5
	replay_rules_visible = false
	replay_view_side = "white"
	replay_data = {}
	match_state.replay_states = []
	match_state.replay_index = 0
	replay_rules_text = ""
	_enter_lobby()


func _dismiss_replay_rules() -> void:
	replay_rules_visible = false
	_render()


func _replay_years() -> Array:
	return ReplayFilters.years(replay_items)


func _replay_months() -> Array:
	return ReplayFilters.months(replay_items, replay_year)


func _replay_days() -> Array:
	return ReplayFilters.days(replay_items, replay_year, replay_month)


func _filtered_replays() -> Array:
	return ReplayFilters.filter(replay_items, replay_year, replay_month, replay_day, replay_search)


func _on_replay_search_changed(text: String) -> void:
	replay_search = text
	_render()


func _on_replay_year_selected(index: int) -> void:
	replay_year = String(replay_year_option.get_item_metadata(index))
	replay_month = ""
	replay_day = ""
	_render()


func _on_replay_month_selected(index: int) -> void:
	replay_month = String(replay_month_option.get_item_metadata(index))
	replay_day = ""
	_render()


func _on_replay_day_selected(index: int) -> void:
	replay_day = String(replay_day_option.get_item_metadata(index))
	_render()


func _show_tarot_help(tarot_id: String) -> void:
	tarot_help_id = tarot_id
	tarot_help_visible = true
	_render()


func _close_tarot_help() -> void:
	tarot_help_visible = false
	tarot_help_id = ""
	_render()


func _hp_value(value, default_value):
	if value == null:
		return null
	return int(value)


func _cards_text(cards: Array) -> String:
	var sorted := cards.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["rank"]) > int(b["rank"])
	)

	var parts: Array = []
	for card in sorted:
		parts.append(_card_label(card))
	return ", ".join(PackedStringArray(parts))


func _card_label(card: Dictionary) -> String:
	if String(card.get("kind", "card")) != "card":
		return String(card.get("id", "?"))
	return String(RANK_LABEL[int(card["rank"])]) + String(SUIT_SYMBOL[String(card["suit"])])


func _style_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	return UiFactory.style_box(bg, border, border_width, radius)


func _input_style_box(bg: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	return UiFactory.input_style_box(bg, border, border_width, radius)


func _clear(layer: Node) -> void:
	UiFactory.clear(layer)
