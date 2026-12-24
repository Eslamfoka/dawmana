## ضومنة — Phase 5 (رقم 3): زرار التلميح (مكوّن معتمد من إسلام)
## التلميح اقتراح بس: بيقترح أفضل ورقة قابلة للعب ومبيلعبش تلقائيًا أبدًا،
## واللاعب حر ياخد بيه أو يلعب غيره. القرار النهائي للاعب دايمًا.
##
## واجهة الدمج مع محرك Phase 1 (بالأفضلية):
## 1. لو المحرك عنده suggest_move(seat) أو best_move(seat): بنستخدم نتيجته
##    زي ما هي (Array [a, b] أو Dictionary فيه "tile" واختياريًا "side").
## 2. وإلا بنستخدم legal_moves(seat) المطلوبة أصلًا في ModeSession،
##    ونرتب الورق القابل للعب ترتيبًا محافظًا: الأعلى نقطًا الأول
##    (تخفيف الإيد)، وعند التعادل الدبل قبل غيره.
## شكل legal_moves المقبول: Array من [a, b] أو من Dictionary
## {"tile": [a, b], "side": "left"/"right"} — الـ side بيعدي للواجهة زي ما هو.

class_name HintProvider
extends RefCounted

## افتراض محتاج اعتماد المدير/إسلام: مفيش حد لعدد التلميحات في الجولة
## (-1 = بلا حد) لحد ما يتحدد رقم معتمد. القيمة قابلة للضبط من الواجهة.
var max_hints_per_round: int = -1
var hints_used: int = 0

func reset_round() -> void:
	hints_used = 0

func hints_remaining() -> int:
	if max_hints_per_round < 0:
		return -1
	return maxi(0, max_hints_per_round - hints_used)

## طلب تلميح لكرسي معين. بيرجع دايمًا Dictionary:
## {"available": bool, "tile": [a, b] أو [], "side": String,
##  "source": "engine"/"fallback_ranking"/"", "reason": String,
##  "auto_play": false}  ## auto_play ثابتة false — التلميح ميلعبش لوحده
func request_hint(engine: Object, seat: int) -> Dictionary:
	if engine == null:
		return _unavailable("no_engine")
	if max_hints_per_round >= 0 and hints_used >= max_hints_per_round:
		return _unavailable("hint_limit_reached")

	var suggestion: Dictionary = {}
	var source := ""
	if engine.has_method("suggest_move"):
		suggestion = _normalize(engine.call("suggest_move", seat))
		source = "engine"
	elif engine.has_method("best_move"):
		suggestion = _normalize(engine.call("best_move", seat))
		source = "engine"
	elif engine.has_method("legal_moves"):
		suggestion = _best_of(engine.call("legal_moves", seat))
		source = "fallback_ranking"
	else:
		return _unavailable("engine_has_no_move_api")

	if suggestion.is_empty():
		## مفيش ورقة قابلة للعب: السحب/الباس قرار المحرك والواجهة،
		## التلميح مبيخترعش حركة.
		return _unavailable("no_legal_moves")

	hints_used += 1
	return {
		"available": true,
		"tile": suggestion["tile"],
		"side": String(suggestion.get("side", "")),
		"source": source,
		"reason": "suggested_tile",
		"auto_play": false,
		"hints_used": hints_used,
		"hints_remaining": hints_remaining(),
	}

func _unavailable(reason: String) -> Dictionary:
	return {"available": false, "tile": [], "side": "", "source": "",
			"reason": reason, "auto_play": false,
			"hints_used": hints_used, "hints_remaining": hints_remaining()}

## توحيد شكل حركة واحدة من المحرك لـ {"tile": [a, b], "side": ...} أو {}.
static func _normalize(move: Variant) -> Dictionary:
	if move is Dictionary:
		var tile: Variant = (move as Dictionary).get("tile", [])
		if tile is Array and (tile as Array).size() == 2:
			return {"tile": [int(tile[0]), int(tile[1])],
					"side": String((move as Dictionary).get("side", ""))}
		return {}
	if move is Array and (move as Array).size() == 2 \
			and not ((move as Array)[0] is Array):
		return {"tile": [int(move[0]), int(move[1])], "side": ""}
	return {}

## الترتيب المحافظ الاحتياطي: أعلى نقط، والدبل يكسر التعادل.
static func _best_of(legal_moves: Variant) -> Dictionary:
	if not (legal_moves is Array):
		return {}
	var best: Dictionary = {}
	var best_score := -1
	for move in legal_moves:
		var normalized := _normalize(move)
		if normalized.is_empty():
			continue
		var tile: Array = normalized["tile"]
		var score: int = int(tile[0]) + int(tile[1])
		if int(tile[0]) == int(tile[1]):
			score += 1 ## كسر تعادل بس، مش قاعدة لعب جديدة
		if score > best_score:
			best_score = score
			best = normalized
	return best
