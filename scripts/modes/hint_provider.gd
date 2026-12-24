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

## اعتماد إسلام النهائي (4050): حد التلميحات 3 في الماتش، والتدريب
## من غير حد (-1). الحد على الماتش كله مش على الجولة، فـ reset_round()
## مبيصفّرش العدّاد؛ التصغير عند بداية ماتش جديد بـ reset_match() بس.
const MAX_HINTS_PER_MATCH := 3
const UNLIMITED_HINTS := -1 ## التدريب

var max_hints_per_match: int = MAX_HINTS_PER_MATCH
## اسم قديم للتوافق مع أي كود بيضبط الحد — نفس القيمة بالظبط.
var max_hints_per_round: int:
	get:
		return max_hints_per_match
	set(value):
		max_hints_per_match = value
var hints_used: int = 0

## بداية ماتش جديد: العدّاد يتصفر.
func reset_match() -> void:
	hints_used = 0

## للتوافق بس: حد الـ3 على الماتش كله (4050)، فبداية جولة جديدة
## مبتزوّدش تلميحات ولا بتصفّر العدّاد.
func reset_round() -> void:
	pass

func hints_remaining() -> int:
	if max_hints_per_match < 0:
		return -1
	return maxi(0, max_hints_per_match - hints_used)

## طلب تلميح لكرسي معين. بيرجع دايمًا Dictionary:
## {"available": bool, "tile": [a, b] أو [], "side": String,
##  "source": "engine"/"fallback_ranking"/"", "reason": String,
##  "auto_play": false}  ## auto_play ثابتة false — التلميح ميلعبش لوحده
func request_hint(engine: Object, seat: int) -> Dictionary:
	if engine == null:
		return _unavailable("no_engine")
	if max_hints_per_match >= 0 and hints_used >= max_hints_per_match:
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
		"max_hints_per_match": max_hints_per_match,
		"hint_limit_scope": "match",
	}

func _unavailable(reason: String) -> Dictionary:
	return {"available": false, "tile": [], "side": "", "source": "",
			"reason": reason, "auto_play": false,
			"hints_used": hints_used, "hints_remaining": hints_remaining(),
			"max_hints_per_match": max_hints_per_match,
			"hint_limit_scope": "match"}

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

## الترتيب المحافظ الاحتياطي: المقارنة بالمجموع أولًا، والدبل يكسر
## التعادل بس عند تساوي المجموع — مبيزوّدش نقط على المجموع، فالدبل
## مبيعدّيش ورقة مجموعها أعلى منه (إصلاح قبول Instinct المشروط 4038).
static func _best_of(legal_moves: Variant) -> Dictionary:
	if not (legal_moves is Array):
		return {}
	var best: Dictionary = {}
	var best_sum := -1
	var best_is_double := false
	for move in legal_moves:
		var normalized := _normalize(move)
		if normalized.is_empty():
			continue
		var tile: Array = normalized["tile"]
		var tile_sum: int = int(tile[0]) + int(tile[1])
		var is_double: bool = int(tile[0]) == int(tile[1])
		if tile_sum > best_sum \
				or (tile_sum == best_sum and is_double and not best_is_double):
			best_sum = tile_sum
			best_is_double = is_double
			best = normalized
	return best
