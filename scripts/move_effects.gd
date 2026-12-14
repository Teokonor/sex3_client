class_name MoveEffects
extends RefCounted

const MOVE_DURATION := 0.16

var host: Control
var pending_move_animations: Array = []
var move_animations: Array = []
var animated_piece_ids: Dictionary = {}
var turn_sound_player: AudioStreamPlayer
var clock_tick_player: AudioStreamPlayer


func _init(host_node: Control) -> void:
	host = host_node


func ensure_turn_sound() -> void:
	if turn_sound_player != null:
		return
	turn_sound_player = AudioStreamPlayer.new()
	turn_sound_player.stream = make_turn_sound()
	turn_sound_player.volume_db = -10.0
	host.add_child(turn_sound_player)


func make_turn_sound() -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.13
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var envelope := exp(-t * 38.0)
		var tone := sin(TAU * 150.0 * t) * 0.70 + sin(TAU * 300.0 * t) * 0.20
		var noise := (randf() * 2.0 - 1.0) * 0.12 * exp(-t * 90.0)
		var sample := int(clamp((tone + noise) * envelope, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func play_turn_sound() -> void:
	if DisplayServer.get_name() == "headless":
		return
	ensure_turn_sound()
	if turn_sound_player != null:
		turn_sound_player.play()


func ensure_clock_tick() -> void:
	if clock_tick_player != null:
		return
	clock_tick_player = AudioStreamPlayer.new()
	clock_tick_player.stream = make_clock_tick()
	clock_tick_player.volume_db = -14.0
	host.add_child(clock_tick_player)


func make_clock_tick() -> AudioStreamWAV:
	var rate := 22050
	var duration := 0.055
	var count := int(rate * duration)
	var data := PackedByteArray()
	data.resize(count * 2)
	for i in range(count):
		var t := float(i) / float(rate)
		var envelope := exp(-t * 70.0)
		var tone := sin(TAU * 1500.0 * t) * 0.75 + sin(TAU * 2400.0 * t) * 0.20
		var sample := int(clamp(tone * envelope, -1.0, 1.0) * 32767.0)
		data.encode_s16(i * 2, sample)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.stereo = false
	stream.data = data
	return stream


func play_clock_tick() -> void:
	if DisplayServer.get_name() == "headless":
		return
	ensure_clock_tick()
	if clock_tick_player != null:
		clock_tick_player.play()


func is_piece_animating(piece_id: String) -> bool:
	return animated_piece_ids.has(piece_id)


func queue_moves(moves: Array) -> void:
	pending_move_animations = moves
	for entry in moves:
		var piece_id := String(entry.get("piece_id", ""))
		if not piece_id.is_empty():
			animated_piece_ids[piece_id] = true


func start_pending() -> void:
	if pending_move_animations.is_empty():
		return
	var entries := pending_move_animations
	pending_move_animations = []
	cancel()
	for entry in entries:
		var piece_id := String(entry.get("piece_id", ""))
		if piece_id.is_empty() or not host.pieces.has(piece_id):
			continue
		var from_cell: Vector2i = entry["from"]
		var to_cell: Vector2i = entry["to"]
		var is_cannon := piece_id.ends_with("_castle")
		var piece_size := Vector2(38, 38) if is_cannon else Vector2(30, 47)
		var from_position: Vector2 = host._board_cell_center(from_cell) - piece_size * 0.5 + Vector2(0, -2)
		var to_position: Vector2 = host._board_cell_center(to_cell) - piece_size * 0.5 + Vector2(0, -2)

		var sprite := TextureRect.new()
		sprite.texture = host.PIECE_TEXTURES.get(piece_id)
		sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sprite.material = host.piece_material
		sprite.position = from_position
		sprite.size = piece_size
		sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if is_cannon and host.match_cannon_range == 2:
			var direction_key := String(host.castle_directions.get(piece_id, "ne"))
			var direction: Vector2 = host._display_direction_vector(direction_key)
			sprite.pivot_offset = piece_size * 0.5
			sprite.rotation = atan2(direction.y, direction.x) + PI / 4.0
		host.animation_layer.add_child(sprite)
		animated_piece_ids[piece_id] = true
		move_animations.append({
			"piece_id": piece_id,
			"sprite": sprite,
			"from": from_position,
			"to": to_position,
			"elapsed": 0.0,
			"duration": MOVE_DURATION,
		})


func update(delta: float) -> void:
	if move_animations.is_empty():
		return
	var finished: Array = []
	for animation in move_animations:
		animation["elapsed"] = float(animation["elapsed"]) + delta
		var duration := maxf(0.01, float(animation["duration"]))
		var progress := clampf(float(animation["elapsed"]) / duration, 0.0, 1.0)
		var eased := 1.0 - pow(1.0 - progress, 2.0)
		var sprite = animation["sprite"]
		if is_instance_valid(sprite):
			var from_pos: Vector2 = animation["from"]
			var to_pos: Vector2 = animation["to"]
			sprite.position = from_pos.lerp(to_pos, eased)
		if progress >= 1.0:
			finished.append(animation)
	for animation in finished:
		var sprite = animation["sprite"]
		if is_instance_valid(sprite):
			sprite.queue_free()
		var piece_id := String(animation["piece_id"])
		animated_piece_ids.erase(piece_id)
		move_animations.erase(animation)
	if not finished.is_empty():
		host._render_pieces()


func cancel() -> void:
	for animation in move_animations:
		var sprite = animation.get("sprite")
		if is_instance_valid(sprite):
			sprite.queue_free()
	move_animations.clear()
	animated_piece_ids.clear()
