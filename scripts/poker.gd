class_name Poker
extends RefCounted

## Оценка покерных рук.
## Карта — словарь с полями rank (2..14) и suit ("c", "d", "h", "s").
## Возвращаемое значение best_hand():
## {
##     "score": Array[int],       # [категория, кикеры...], сравнение лексикографическое
##     "name": String,            # название комбинации по-русски
##     "cards": Array[Dictionary] # пять лучших карт
## }

const HAND_NAMES := [
	"Старшая карта",
	"Пара",
	"Две пары",
	"Сет",
	"Стрит",
	"Флеш",
	"Фулл-хаус",
	"Каре",
	"Стрит-флеш",
]


static func best_hand(cards: Array) -> Dictionary:
	if cards.size() < 5:
		return {
			"score": [],
			"name": "Нет комбинации",
			"cards": cards.duplicate(),
		}

	var best_score: Array = []
	var best_cards: Array = []

	for combo in _combinations(cards, 5):
		var score := _score_five(combo)
		if best_score.is_empty() or compare_scores(score, best_score) > 0:
			best_score = score
			best_cards = combo

	return {
		"score": best_score,
		"name": _hand_name(best_score),
		"cards": best_cards,
	}


static func compare_scores(a: Array, b: Array) -> int:
	var count := mini(a.size(), b.size())
	for i in range(count):
		var left := int(a[i])
		var right := int(b[i])
		if left > right:
			return 1
		if left < right:
			return -1
	if a.size() > b.size():
		return 1
	if a.size() < b.size():
		return -1
	return 0


## Победа определяется кикером (старшей картой), а не самим набором комбинации.
## Например, у обоих одинаковая пара, но у победителя выше кикер.
static func is_decided_by_kicker(winner_score: Array, loser_score: Array) -> bool:
	if winner_score.is_empty() or loser_score.is_empty():
		return false
	if int(winner_score[0]) != int(loser_score[0]):
		return false

	var category := int(winner_score[0])
	var main_parts := 0
	match category:
		1: # пара: [категория, ранг пары, кикеры...]
			main_parts = 1
		2: # две пары: [категория, старшая пара, младшая пара, кикер]
			main_parts = 2
		3: # сет: [категория, ранг сета, кикеры...]
			main_parts = 1
		7: # каре: [категория, ранг каре, кикер]
			main_parts = 1
		_:
			return false

	for i in range(1, 1 + main_parts):
		if int(winner_score[i]) != int(loser_score[i]):
			return false

	return compare_scores(winner_score, loser_score) > 0


## Карты, которые непосредственно образуют комбинацию, без кикеров.
## Пара — 2 карты, две пары — 4, сет — 3, каре — 4, стрит/флеш/фулл-хаус — 5.
static func combination_cards(cards: Array, score: Array) -> Array:
	if score.is_empty():
		return cards.duplicate()

	var category := int(score[0])
	var core: Array = []

	match category:
		0: # старшая карта
			var best_rank := -1
			for card in cards:
				best_rank = maxi(best_rank, int(card["rank"]))
			for card in cards:
				if int(card["rank"]) == best_rank:
					core.append(card)
					break
			return core
		1, 3, 7: # пара, сет, каре
			var target_rank := int(score[1])
			for card in cards:
				if int(card["rank"]) == target_rank:
					core.append(card)
			return core
		2: # две пары
			var first_rank := int(score[1])
			var second_rank := int(score[2])
			for card in cards:
				var rank := int(card["rank"])
				if rank == first_rank or rank == second_rank:
					core.append(card)
			return core
		_: # стрит, флеш, фулл-хаус, стрит-флеш — все пять карт
			return cards.duplicate()



static func _hand_name(score: Array) -> String:
	if score.is_empty():
		return "Нет комбинации"
	var category := int(score[0])
	if category == 8 and int(score[1]) == 14:
		return "Роял-флеш"
	return HAND_NAMES[category]


static func _combinations(cards: Array, take: int) -> Array:
	var result: Array = []
	_combine(cards, take, 0, [], result)
	return result


static func _combine(cards: Array, take: int, start: int, current: Array, result: Array) -> void:
	if current.size() == take:
		result.append(current.duplicate())
		return

	var last_start := cards.size() - (take - current.size())
	for i in range(start, last_start + 1):
		current.append(cards[i])
		_combine(cards, take, i + 1, current, result)
		current.pop_back()


static func _score_five(cards: Array) -> Array:
	var ranks: Array = []
	var suits: Array = []
	for card in cards:
		ranks.append(int(card["rank"]))
		suits.append(String(card["suit"]))

	ranks.sort()
	ranks.reverse()

	var flush := true
	for i in range(1, suits.size()):
		if suits[i] != suits[0]:
			flush = false
			break

	var unique_ranks: Array = []
	for rank in ranks:
		if not unique_ranks.has(rank):
			unique_ranks.append(rank)

	var straight_high := 0
	if unique_ranks.size() == 5:
		if int(unique_ranks[0]) - int(unique_ranks[4]) == 4:
			straight_high = int(unique_ranks[0])
		elif unique_ranks == [14, 5, 4, 3, 2]:
			straight_high = 5

	var counts := {}
	for rank in ranks:
		counts[rank] = int(counts.get(rank, 0)) + 1

	var groups: Array = []
	for rank in counts.keys():
		groups.append({"rank": int(rank), "count": int(counts[rank])})

	groups.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["count"]) != int(b["count"]):
			return int(a["count"]) > int(b["count"])
		return int(a["rank"]) > int(b["rank"])
	)

	if straight_high > 0 and flush:
		return [8, straight_high]

	if int(groups[0]["count"]) == 4:
		return [7, int(groups[0]["rank"]), int(groups[1]["rank"])]

	if int(groups[0]["count"]) == 3 and int(groups[1]["count"]) == 2:
		return [6, int(groups[0]["rank"]), int(groups[1]["rank"])]

	if flush:
		return [5] + ranks

	if straight_high > 0:
		return [4, straight_high]

	if int(groups[0]["count"]) == 3:
		return [3, int(groups[0]["rank"]), int(groups[1]["rank"]), int(groups[2]["rank"])]

	if int(groups[0]["count"]) == 2 and int(groups[1]["count"]) == 2:
		return [2, int(groups[0]["rank"]), int(groups[1]["rank"]), int(groups[2]["rank"])]

	if int(groups[0]["count"]) == 2:
		return [
			1,
			int(groups[0]["rank"]),
			int(groups[1]["rank"]),
			int(groups[2]["rank"]),
			int(groups[3]["rank"]),
		]

	return [0] + ranks
