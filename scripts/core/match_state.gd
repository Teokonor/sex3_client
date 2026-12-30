class_name MatchState
extends RefCounted

const ADJACENT_OFFSETS := [
	Vector2i(-1, -1), Vector2i(0, -1), Vector2i(1, -1),
	Vector2i(-1, 0), Vector2i(1, 0),
	Vector2i(-1, 1), Vector2i(0, 1), Vector2i(1, 1),
]
const KNIGHT_OFFSETS := [
	Vector2i(1, -2), Vector2i(2, -1), Vector2i(2, 1), Vector2i(1, 2),
	Vector2i(-1, 2), Vector2i(-2, 1), Vector2i(-2, -1), Vector2i(-1, -2),
]
const ROOK_DIRECTIONS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
]
const BISHOP_DIRECTIONS := [
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
const QUEEN_DIRECTIONS := [
	Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1),
	Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1),
]
const CASTLE_DIRECTION_CELLS := {
	"ne": Vector2i(1, -1),
	"se": Vector2i(1, 1),
	"sw": Vector2i(-1, 1),
	"nw": Vector2i(-1, -1),
}

const PERSISTENT_TAROT_IDS := [
	"tarot_fool", "tarot_justice", "tarot_hermit", "tarot_temperance",
]

var deck_count := 0
var discard_count := 0
var deck_cards: Array = []
var discard_cards: Array = []
var move_log: Array = []
var board_size := 5
var community_slots := 5
var board: Array = []
var community: Array = [null, null, null, null, null]
var hands: Dictionary = {"white": [], "black": []}
var pieces: Dictionary = {}
var king_hp := {"white": 0, "black": 0}
var castle_hp := {"white": 0, "black": 0}
var hp_max := {"king": 2, "castle": 5}
var castle_directions := {}
var community_auras: Array[int] = []
var board_auras: Array[int] = []
var pending_refills: Dictionary = {}
var refill_mode := "immediate"
var refill_delay := 4
var active_tarots: Array[String] = []
var current_player := ""
var match_cannon_range := 2
var tarot_pending: Dictionary = {}
var tarot_wheel_index := -1
var tarot_strength_delta := 0
var tarot_sun_suit := ""
var lunar_mode := "deck"
var lunar_energy := {"white": 0, "black": 0}
var special_from_hand := false
var phase := "play"
var hand_mode := "holdem"
var draw_choice_count := 6
var draw_options := {"white": [], "black": []}
var draw_selected: Array[int] = []
var draw_confirmed := false
var draw_remaining := 0.0
var draw_selected_by_side: Dictionary = {}
var draw_confirmed_by_side: Dictionary = {}
var empress: Dictionary = {}
var empress_square := -1
var empress_promotion_from := -1
var empress_promotion_to := -1
var world_hidden: Dictionary = {}
var extra_clock: Dictionary = {}
var walls: Array = []
var game_over := false
var spectating := false
var nicknames := {"white": "", "black": ""}
var my_side := ""
var opponent_side := ""
var network_state := "idle"
var server_error := ""
var reconnecting := false
var pending_action := false
var search_role := ""
var private_room_code := ""
var clock_remaining := {"white": 0.0, "black": 0.0}
var clock_current := ""
var clock_move_counts := {"white": 0, "black": 0}
var my_nickname := ""
var opponent_nickname := ""
var my_rating := 1200
var opponent_rating := 1200
var my_rating_change := 0
var opponent_rating_change := 0
var selected_piece_id := ""
var special_mode := ""
var pieces_hidden := false
var replay_mode := false
var replay_index := 0
var replay_states: Array = []


func _can_interact() -> bool:
	return (
		network_state == "playing"
		and not reconnecting
		and not game_over
		and not pending_action
		and not replay_mode
		and my_side != ""
		and phase == "play"
		and current_player == my_side
		and tarot_pending.is_empty()
	)



func _can_choose_tarot() -> bool:
	return (
		network_state == "playing"
		and not reconnecting
		and not game_over
		and not pending_action
		and not replay_mode
		and my_side != ""
		and phase == "play"
		and current_player == my_side
		and not tarot_pending.is_empty()
	)


func _is_draw_phase() -> bool:
	return phase == "draw"


func _draw_selection_for(side: String) -> Array:
	if replay_mode and draw_selected_by_side.has(side):
		return draw_selected_by_side[side]
	if side == my_side:
		return draw_selected
	return []


func _is_draw_selected(side: String, index: int) -> bool:
	return _draw_selection_for(side).has(index)


func _draw_confirmed_for(side: String) -> bool:
	if replay_mode and draw_confirmed_by_side.has(side):
		return bool(draw_confirmed_by_side[side])
	return side == my_side and draw_confirmed


func _can_select_draw() -> bool:
	return (
		network_state == "playing"
		and not reconnecting
		and not replay_mode
		and not game_over
		and not pending_action
		and my_side != ""
		and phase == "draw"
		and not draw_confirmed
	)


func _can_confirm_draw() -> bool:
	return _can_select_draw() and draw_selected.size() == 2



func _can_collect_for(player: String) -> bool:
	if not pieces.has(player + "_king"):
		return false
	var king_cell: Vector2i = pieces[player + "_king"]
	var card = board[_cell_index(king_cell)]
	if card == null:
		return false
	if String(card.get("kind", "card")) == "tarot":
		return _is_tarot_playable(String(card.get("id", "")), player, _cell_index(king_cell))
	if _all_slots_filled():
		return false

	for slot in community:
		if slot == null:
			return true
	return false



func _has_any_action(player: String) -> bool:
	if not _player_has_pieces(player):
		return false

	# Пушку 2×2 всегда можно повернуть — это тоже ход.
	if pieces.has(player + "_castle") and match_cannon_range == 2:
		return true

	if _can_collect_for(player):
		return true

	if lunar_mode == "hand" and int(lunar_energy.get(player, 0)) > 0:
		for card in board:
			if card != null:
				return true
		for card in community:
			if card != null:
				return true

	for piece_id in [player + "_king", player + "_castle"]:
		if not pieces.has(piece_id):
			continue
		if not _movement_targets(piece_id).is_empty():
			return true
	return false



func _card_under_piece(piece_id: String):
	if not pieces.has(piece_id):
		return null
	var cell: Vector2i = pieces[piece_id]
	return board[_cell_index(cell)]



func _movement_mode(piece_id: String) -> String:
	var card = _card_under_piece(piece_id)
	if card == null:
		return "adjacent"

	match int(card["rank"]):
		11:
			return "knight"
		12:
			return "queen"
		13:
			return "bishop"
		14:
			return "rook"
		_:
			return "adjacent"



func _movement_targets(piece_id: String) -> Array[Vector2i]:
	var targets: Array[Vector2i] = []
	if not pieces.has(piece_id):
		return targets

	var origin: Vector2i = pieces[piece_id]
	var mode := _movement_mode(piece_id)
	match mode:
		"knight":
			for offset in KNIGHT_OFFSETS:
				var target: Vector2i = origin + offset
				if _in_bounds(target) and not _is_occupied(target, piece_id):
					targets.append(target)
		"bishop", "rook", "queen":
			var directions: Array = BISHOP_DIRECTIONS
			if mode == "rook":
				directions = ROOK_DIRECTIONS
			elif mode == "queen":
				directions = QUEEN_DIRECTIONS

			for direction in directions:
				var target: Vector2i = origin + direction
				while _in_bounds(target):
					if _is_occupied(target, piece_id):
						break
					targets.append(target)
					target += direction
		_:
			for offset in ADJACENT_OFFSETS:
				var target: Vector2i = origin + offset
				if _in_bounds(target) and not _is_occupied(target, piece_id):
					targets.append(target)

	if mode == "knight":
		return targets
	var filtered: Array[Vector2i] = []
	for target in targets:
		if _wall_path_clear(origin, target):
			filtered.append(target)
	return filtered



func _has_wall(orient: String, x: int, y: int) -> bool:
	for segment in walls:
		if String(segment[0]) == orient and int(segment[1]) == x and int(segment[2]) == y:
			return true
	return false



func _wall_blocks_step(start: Vector2i, end: Vector2i) -> bool:
	var dx := end.x - start.x
	var dy := end.y - start.y
	if dx != 0 and dy != 0:
		var vx := maxi(start.x, end.x)
		var vy := maxi(start.y, end.y)
		var north := _has_wall("h", vx - 1, vy)
		var south := _has_wall("h", vx, vy)
		var west := _has_wall("v", vx, vy - 1)
		var east := _has_wall("v", vx, vy)
		if dx * dy > 0:
			return (north or east) and (south or west)
		return (north or west) and (south or east)
	if dx != 0:
		return _has_wall("v", maxi(start.x, end.x), start.y)
	return _has_wall("h", start.x, maxi(start.y, end.y))



func _wall_path_clear(origin: Vector2i, target: Vector2i) -> bool:
	var dx := 0 if target.x == origin.x else (1 if target.x > origin.x else -1)
	var dy := 0 if target.y == origin.y else (1 if target.y > origin.y else -1)
	var current := origin
	while current != target:
		var next := current + Vector2i(dx, dy)
		if _wall_blocks_step(current, next):
			return false
		current = next
	return true



func _player_has_pieces(player: String) -> bool:
	return pieces.has(player + "_king") or pieces.has(player + "_castle")



func _other_player(player: String) -> String:
	return "black" if player == "white" else "white"



func _protected_cells(player: String) -> Array[Vector2i]:
	var result: Array[Vector2i] = []
	var castle_id := player + "_castle"
	if not pieces.has(castle_id):
		return result

	var castle_cell: Vector2i = pieces[castle_id]
	var direction_key := String(castle_directions.get(castle_id, "nw"))
	if not CASTLE_DIRECTION_CELLS.has(direction_key):
		direction_key = "nw"
	var direction: Vector2i = CASTLE_DIRECTION_CELLS[direction_key]

	# 2×2 — пушка в углу и стреляет по диагонали; 3×3 — пушка в центре.
	if match_cannon_range == 3:
		for dx in [-1, 0, 1]:
			for dy in [-1, 0, 1]:
				if dx == 0 and dy == 0:
					continue
				var target: Vector2i = castle_cell + Vector2i(dx, dy)
				if _in_bounds(target):
					result.append(target)
	else:
		for dx in range(match_cannon_range):
			for dy in range(match_cannon_range):
				if dx == 0 and dy == 0:
					continue
				var target: Vector2i = castle_cell + Vector2i(direction.x * dx, direction.y * dy)
				if _in_bounds(target):
					result.append(target)

	var filtered: Array[Vector2i] = []
	for target in result:
		if _wall_path_clear(castle_cell, target):
			filtered.append(target)
	return filtered



func _is_move_target(cell: Vector2i) -> bool:
	if selected_piece_id.is_empty() or not pieces.has(selected_piece_id):
		return false
	return _movement_targets(selected_piece_id).has(cell)



func _is_special_target_slot(index: int) -> bool:
	if special_mode.is_empty() or my_side.is_empty():
		return false
	if index < 0 or index >= community.size():
		return false
	if community[index] == null:
		return false
	if special_mode == "protect" and community_auras.has(index):
		return false
	return true



func _source_special_index() -> int:
	var king_id := my_side + "_king"
	if not pieces.has(king_id):
		return -1
	var cell: Vector2i = pieces[king_id]
	return _cell_index(cell)



func _is_special_target_board_cell(cell: Vector2i) -> bool:
	if special_mode.is_empty() or my_side.is_empty():
		return false
	if not _in_bounds(cell):
		return false
	var index := _cell_index(cell)
	if board[index] == null:
		return false
	if not special_from_hand and index == _source_special_index():
		return false
	if special_mode == "protect":
		return not board_auras.has(index)
	if special_mode == "eliminate":
		return board_auras.has(index)
	return false



func _has_random_field_targets() -> bool:
	var source_index := -1 if special_from_hand else _source_special_index()
	var occupied: Dictionary = {}
	for cell in pieces.values():
		occupied[_cell_index(cell)] = true
	for index in range(board.size()):
		if (
			board[index] != null
			and index != source_index
			and not board_auras.has(index)
			and not occupied.has(index)
		):
			return true
	return false



func _tarot_effect() -> String:
	return String(tarot_pending.get("effect", ""))



func _has_moon_field_target(exclude_index: int = -1) -> bool:
	for index in range(board.size()):
		if index == exclude_index:
			continue
		if board[index] == null or board_auras.has(index):
			continue
		return true
	return false


func _has_active_persistent_tarot() -> bool:
	for tarot_id in PERSISTENT_TAROT_IDS:
		if active_tarots.has(tarot_id):
			return true
	return false


func _is_tarot_playable(tarot_id: String, side: String, exclude_index: int = -1) -> bool:
	var effect := tarot_id.trim_prefix("tarot_")
	if effect == "sun" or effect == "star":
		for index in range(community.size()):
			var card = community[index]
			if (
				card != null
				and String(card.get("kind", "card")) == "card"
				and not community_auras.has(index)
			):
				return true
		return false
	if effect == "moon":
		return _has_moon_field_target(exclude_index)
	if effect == "death":
		return _player_has_pieces(_other_player(side))
	if effect == "judgement":
		return _has_active_persistent_tarot()
	return true


func _is_board_tarot_playable(tarot_id: String, cell: Vector2i) -> bool:
	var cell_index := _cell_index(cell)
	for piece_id in pieces.keys():
		if pieces[piece_id] == cell:
			var side := "white" if String(piece_id).begins_with("white_") else "black"
			return _is_tarot_playable(tarot_id, side, cell_index)
	return (
		_is_tarot_playable(tarot_id, "white", cell_index)
		and _is_tarot_playable(tarot_id, "black", cell_index)
	)


func _is_tarot_board_target(cell: Vector2i) -> bool:
	if not _can_choose_tarot() or not _in_bounds(cell):
		return false
	var effect := _tarot_effect()
	if effect == "chariot":
		return not _is_occupied(cell)
	if effect == "moon":
		var moon_index := _cell_index(cell)
		if board[moon_index] == null or board_auras.has(moon_index):
			return false
		return true
	if effect == "wheel":
		if tarot_wheel_index < 0:
			return false
		var wheel_index := _cell_index(cell)
		if board_auras.has(wheel_index):
			return false
		var card = board[wheel_index]
		return card != null and String(card.get("kind", "card")) == "card"
	return false



func _is_tarot_slot_target(index: int) -> bool:
	if not _can_choose_tarot():
		return false
	var effect := _tarot_effect()
	if effect != "star" and effect != "sun":
		return false
	if index < 0 or index >= community.size():
		return false
	if community_auras.has(index):
		return false
	var card = community[index]
	return card != null and String(card.get("kind", "card")) == "card"



func _is_tarot_hand_target(index: int) -> bool:
	if not _can_choose_tarot():
		return false
	var effect := _tarot_effect()
	if effect != "wheel":
		return false
	return index >= 0 and index < hands.get(my_side, []).size()



func _is_occupied(cell: Vector2i, except_piece_id := "") -> bool:
	for piece_id in pieces.keys():
		if piece_id == except_piece_id:
			continue
		if pieces[piece_id] == cell:
			return true
	return false



func _in_bounds(cell: Vector2i) -> bool:
	return cell.x >= 0 and cell.x < board_size and cell.y >= 0 and cell.y < board_size



func _cell_index(cell: Vector2i) -> int:
	return cell.y * board_size + cell.x



func _all_slots_filled() -> bool:
	for card in community:
		if card == null:
			return false
	return true



func _display_cell(cell: Vector2i) -> Vector2i:
	if my_side == "black":
		return Vector2i(board_size - 1 - cell.x, board_size - 1 - cell.y)
	return cell



func _empress_active() -> bool:
	return bool(empress.get("active", false)) and not game_over


func _empress_visible() -> bool:
	if empress.is_empty():
		return false
	if replay_mode or spectating:
		return not empress.get("board", []).is_empty()
	return bool(empress.get("active", false)) and not game_over


func _can_empress_act() -> bool:
	return (
		network_state == "playing"
		and not reconnecting
		and not game_over
		and not pending_action
		and not replay_mode
		and not spectating
		and my_side != ""
		and not empress.is_empty()
		and bool(empress.get("active", false))
		and String(empress.get("turn", "")) == my_side
	)


