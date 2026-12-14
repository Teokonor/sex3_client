class_name ReplayFilters
extends RefCounted


static func years(items: Array) -> Array:
	var values := {}
	for item in items:
		var started := String(item.get("started_at", ""))
		if started.length() >= 4:
			values[started.substr(0, 4)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


static func months(items: Array, year: String) -> Array:
	var values := {}
	for item in items:
		var started := String(item.get("started_at", ""))
		if started.length() >= 7 and (year.is_empty() or started.substr(0, 4) == year):
			values[started.substr(5, 2)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


static func days(items: Array, year: String, month: String) -> Array:
	var values := {}
	for item in items:
		var started := String(item.get("started_at", ""))
		if started.length() < 10:
			continue
		if not year.is_empty() and started.substr(0, 4) != year:
			continue
		if not month.is_empty() and started.substr(5, 2) != month:
			continue
		values[started.substr(8, 2)] = true
	var list := values.keys()
	list.sort()
	list.reverse()
	return list


static func filter(items: Array, year: String, month: String, day: String, search: String) -> Array:
	var result: Array = []
	var needle := search.strip_edges().to_lower()
	for item in items:
		var started := String(item.get("started_at", ""))
		if not year.is_empty() and started.substr(0, 4) != year:
			continue
		if not month.is_empty() and started.substr(5, 2) != month:
			continue
		if not day.is_empty() and started.substr(8, 2) != day:
			continue
		if not needle.is_empty():
			var white := String(item.get("white", "")).to_lower()
			var black := String(item.get("black", "")).to_lower()
			if needle not in white and needle not in black:
				continue
		result.append(item)
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("started_at", "")) > String(b.get("started_at", ""))
	)
	return result
