class_name SettingsStore
extends RefCounted

const SETTINGS_PATH := "user://settings.cfg"

var game_settings := {"refill_mode": "immediate"}
var refill_mode := "immediate"
var refill_delay_choice := 4
var damage_mode := "action"
var board_size_choice := 5
var community_slots_choice := 5
var cannon_range_choice := 2
var tarot_enabled := true
var tarot_probabilities: Array[int] = [37, 10, 3, 0, 0]
var tarot_refill_probabilities: Array[int] = [37, 10, 3, 0, 0]
var tarot_spawn_mode := "count"
var tarot_cell_probability := 30
var clock_start_minutes := 3
var clock_increment := 10
var clock_control_enabled := false
var clock_control_move := 40
var clock_control_bonus := 400
var eliminate_count_choice := 8
var protect_count_choice := 8
var king_hp_choice := 2
var castle_hp_choice := -1
var lunar_cards_mode := "deck"
var lunar_energy := 4
var hand_mode := "holdem"
var draw_choice_count := 6


func load_game() -> void:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		var saved := String(config.get_value("game", "refill_mode", "immediate"))
		if saved in ["immediate", "after_three"]:
			game_settings["refill_mode"] = saved
		var saved_delay := int(config.get_value("game", "refill_delay", 1))
		saved_delay = clamp(saved_delay, 1, 10)
		game_settings["refill_delay"] = saved_delay
		var saved_king := int(config.get_value("game", "king_hp", 2))
		if saved_king != -1 and (saved_king < 1 or saved_king > 10):
			saved_king = 2
		var saved_castle := int(config.get_value("game", "castle_hp", -1))
		if saved_castle != -1 and (saved_castle < 1 or saved_castle > 10):
			saved_castle = -1
		var saved_damage := String(config.get_value("game", "damage_mode", "action"))
		if saved_damage in ["move", "action", "both"]:
			game_settings["damage_mode"] = saved_damage
		var saved_board := int(config.get_value("game", "board_size", 5))
		if saved_board not in [5, 6, 7]:
			saved_board = 5
		var saved_slots := int(config.get_value("game", "community_slots", 5))
		if saved_slots not in [5, 6, 7]:
			saved_slots = 5
		var saved_range := int(config.get_value("game", "cannon_range", 2))
		if saved_range not in [2, 3]:
			saved_range = 2
		var saved_eliminate := int(config.get_value("game", "eliminate_count", 8))
		saved_eliminate = clamp(saved_eliminate, 0, 15)
		var saved_protect := int(config.get_value("game", "protect_count", 8))
		saved_protect = clamp(saved_protect, 0, 15)
		var saved_probs = config.get_value("game", "tarot_probabilities", [37, 10, 3, 0, 0])
		var probs := normalize_prob_array(saved_probs)
		var saved_refill_probs = config.get_value("game", "tarot_refill_probabilities", probs)
		var refill_probs := normalize_prob_array(saved_refill_probs)
		var saved_spawn_mode := String(config.get_value("game", "tarot_spawn_mode", "count"))
		if saved_spawn_mode not in ["count", "per_cell"]:
			saved_spawn_mode = "count"
		var saved_cell_prob := int(config.get_value("game", "tarot_cell_probability", 30))
		saved_cell_prob = clamp(saved_cell_prob, 0, 100)
		var saved_start := int(config.get_value("game", "clock_start_minutes", 3))
		saved_start = clamp(saved_start, 1, 60)
		var saved_inc := int(config.get_value("game", "clock_increment", 10))
		saved_inc = clamp(saved_inc, 0, 300)
		var saved_control := bool(config.get_value("game", "clock_control_enabled", false))
		var saved_control_move := int(config.get_value("game", "clock_control_move", 40))
		saved_control_move = clamp(saved_control_move, 1, 100)
		var saved_control_bonus := int(config.get_value("game", "clock_control_bonus", 400))
		saved_control_bonus = clamp(saved_control_bonus, 0, 3600)
		var saved_lunar_mode := String(config.get_value("game", "lunar_cards_mode", "deck"))
		if saved_lunar_mode not in ["deck", "hand"]:
			saved_lunar_mode = "deck"
		var saved_lunar_energy := int(config.get_value("game", "lunar_energy", 4))
		saved_lunar_energy = clampi(saved_lunar_energy, 0, 20)
		var saved_hand_mode := String(config.get_value("game", "hand_mode", "holdem"))
		if saved_hand_mode not in ["holdem", "draw"]:
			saved_hand_mode = "holdem"
		var saved_draw_count := int(config.get_value("game", "draw_choice_count", 6))
		if saved_draw_count < 3 or saved_draw_count > 8:
			saved_draw_count = 6
		game_settings["king_hp"] = saved_king
		game_settings["castle_hp"] = saved_castle
		game_settings["board_size"] = saved_board
		game_settings["community_slots"] = saved_slots
		game_settings["cannon_range"] = saved_range
		game_settings["tarot_enabled"] = bool(config.get_value("game", "tarot_enabled", true))
		game_settings["eliminate_count"] = saved_eliminate
		game_settings["protect_count"] = saved_protect
		game_settings["tarot_probabilities"] = probs
		game_settings["tarot_refill_probabilities"] = refill_probs
		game_settings["tarot_spawn_mode"] = saved_spawn_mode
		game_settings["tarot_cell_probability"] = saved_cell_prob
		game_settings["clock_start_minutes"] = saved_start
		game_settings["clock_increment"] = saved_inc
		game_settings["clock_control_enabled"] = saved_control
		game_settings["clock_control_move"] = saved_control_move
		game_settings["clock_control_bonus"] = saved_control_bonus
		game_settings["lunar_cards_mode"] = saved_lunar_mode
		game_settings["lunar_energy"] = saved_lunar_energy
		game_settings["hand_mode"] = saved_hand_mode
		game_settings["draw_choice_count"] = saved_draw_count

	refill_mode = String(game_settings["refill_mode"])
	refill_delay_choice = int(game_settings.get("refill_delay", 4))
	king_hp_choice = int(game_settings.get("king_hp", 2))
	castle_hp_choice = int(game_settings.get("castle_hp", -1))
	damage_mode = String(game_settings.get("damage_mode", "action"))
	board_size_choice = int(game_settings.get("board_size", 5))
	community_slots_choice = int(game_settings.get("community_slots", 5))
	cannon_range_choice = int(game_settings.get("cannon_range", 2))
	tarot_enabled = bool(game_settings.get("tarot_enabled", true))
	eliminate_count_choice = int(game_settings.get("eliminate_count", 8))
	protect_count_choice = int(game_settings.get("protect_count", 8))
	tarot_probabilities = normalize_prob_array(
		game_settings.get("tarot_probabilities", [37, 10, 3, 0, 0])
	)
	tarot_refill_probabilities = normalize_prob_array(
		game_settings.get("tarot_refill_probabilities", tarot_probabilities)
	)
	tarot_spawn_mode = String(game_settings.get("tarot_spawn_mode", "count"))
	if tarot_spawn_mode not in ["count", "per_cell"]:
		tarot_spawn_mode = "count"
	tarot_cell_probability = clampi(
		int(game_settings.get("tarot_cell_probability", 30)), 0, 100
	)
	clock_start_minutes = int(game_settings.get("clock_start_minutes", 3))
	clock_increment = int(game_settings.get("clock_increment", 10))
	clock_control_enabled = bool(game_settings.get("clock_control_enabled", false))
	clock_control_move = int(game_settings.get("clock_control_move", 40))
	clock_control_bonus = int(game_settings.get("clock_control_bonus", 400))
	lunar_cards_mode = String(game_settings.get("lunar_cards_mode", "deck"))
	if lunar_cards_mode not in ["deck", "hand"]:
		lunar_cards_mode = "deck"
	lunar_energy = clampi(int(game_settings.get("lunar_energy", 4)), 0, 20)
	hand_mode = String(game_settings.get("hand_mode", "holdem"))
	if hand_mode not in ["holdem", "draw"]:
		hand_mode = "holdem"
	draw_choice_count = int(game_settings.get("draw_choice_count", 6))
	if draw_choice_count < 3 or draw_choice_count > 8:
		draw_choice_count = 6


func save_game() -> void:
	update_game_settings()
	var config := ConfigFile.new()
	config.load(SETTINGS_PATH)
	for key in game_settings:
		config.set_value("game", key, game_settings[key])
	config.save(SETTINGS_PATH)


func normalize_prob_array(raw) -> Array[int]:
	var result: Array[int] = [37, 10, 3, 0, 0]
	if raw is Array and raw.size() == 5:
		for i in range(5):
			result[i] = clampi(int(raw[i]), 0, 100)
		for i in range(1, 5):
			result[i] = mini(result[i], result[i - 1])
		var remaining := 100
		for i in range(5):
			result[i] = mini(result[i], remaining)
			remaining -= result[i]
	return result


func set_preset_probabilities(values: Array) -> void:
	tarot_probabilities = normalize_prob_array(values)
	tarot_refill_probabilities = normalize_prob_array(values)


func update_game_settings() -> void:
	game_settings["refill_mode"] = refill_mode
	game_settings["refill_delay"] = refill_delay_choice
	game_settings["damage_mode"] = damage_mode
	game_settings["board_size"] = board_size_choice
	game_settings["community_slots"] = community_slots_choice
	game_settings["cannon_range"] = cannon_range_choice
	game_settings["tarot_enabled"] = tarot_enabled
	game_settings["tarot_probabilities"] = tarot_probabilities
	game_settings["tarot_refill_probabilities"] = tarot_refill_probabilities
	game_settings["tarot_spawn_mode"] = tarot_spawn_mode
	game_settings["tarot_cell_probability"] = tarot_cell_probability
	game_settings["clock_start_minutes"] = clock_start_minutes
	game_settings["clock_increment"] = clock_increment
	game_settings["clock_control_enabled"] = clock_control_enabled
	game_settings["clock_control_move"] = clock_control_move
	game_settings["clock_control_bonus"] = clock_control_bonus
	game_settings["eliminate_count"] = eliminate_count_choice
	game_settings["protect_count"] = protect_count_choice
	game_settings["king_hp"] = king_hp_choice
	game_settings["castle_hp"] = castle_hp_choice
	game_settings["lunar_cards_mode"] = lunar_cards_mode
	game_settings["lunar_energy"] = lunar_energy
	game_settings["hand_mode"] = hand_mode
	game_settings["draw_choice_count"] = draw_choice_count


func match_request() -> Dictionary:
	return {
		"type": "create_match",
		"settings": {
			"refill_mode": refill_mode,
			"refill_delay": refill_delay_choice,
			"damage_mode": damage_mode,
			"board_size": board_size_choice,
			"community_slots": community_slots_choice,
			"cannon_range": cannon_range_choice,
			"tarot_enabled": tarot_enabled,
			"tarot_probabilities": tarot_probabilities,
			"tarot_refill_probabilities": tarot_refill_probabilities,
			"tarot_spawn_mode": tarot_spawn_mode,
			"tarot_cell_probability": tarot_cell_probability,
			"clock_start": clock_start_minutes * 60,
			"clock_increment": clock_increment,
			"clock_control_enabled": clock_control_enabled,
			"clock_control_move": clock_control_move,
			"clock_control_bonus": clock_control_bonus,
			"eliminate_count": eliminate_count_choice,
			"protect_count": protect_count_choice,
			"king_hp": null if king_hp_choice == -1 else king_hp_choice,
			"castle_hp": null if castle_hp_choice == -1 else castle_hp_choice,
			"lunar_cards_mode": lunar_cards_mode,
			"lunar_energy": lunar_energy,
			"hand_mode": hand_mode,
			"draw_choice_count": draw_choice_count,
		},
	}


func main_deck_count() -> int:
	if lunar_cards_mode == "hand":
		return 52
	return 52 + eliminate_count_choice + protect_count_choice


func required_main_deck_count() -> int:
	if hand_mode == "draw":
		return board_size_choice * board_size_choice - 4 + 2 * draw_choice_count
	return board_size_choice * board_size_choice + 8


func settings_error() -> String:
	var available := main_deck_count()
	var required := required_main_deck_count()
	if available < required:
		return (
			"Некорректные настройки: для поля %d×%d нужно минимум %d карт в основной колоде, сейчас %d."
			% [board_size_choice, board_size_choice, required, available]
		)
	return ""
