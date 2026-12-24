## ضومنة — Phase 5 (رقم 3): الجولة السريعة (مكوّن معتمد من إسلام)
## اعتماد إسلام النهائي (رسالة المدير 4050): جولة واحدة حاسمة برهان
## ثابت صغير، ومؤقّت الدور 30 ثانية، وانتهاء المؤقّت = لعب تلقائي
## لأي ورقة صالحة. بتتركب فوق وضع أساسي عشان قوانين التوزيع واللعب
## بس؛ الرهان وعدد الجولات والمؤقّت وإجراء الانتهاء ثابتين باعتماد
## 4050 ومبيتاخدوش من الوضع الأساسي.
## رقم الرهان: الكود القديم مكانش فيه رقم ثابت للجولة السريعة،
## فاتثبت 50 — أصغر رهان في تسلسل كأس القهوة المعتمد — كرقم تنفيذي
## معلن في مكان واحد (FIXED_BET_AMOUNT) مش منسوب لإسلام.

class_name QuickRound
extends RefCounted

const TURN_SECONDS := 30 ## مؤقّت الدور المعتمد نهائيًا (4050)
const DEFAULT_TURN_SECONDS := 30
const MIN_TURN_SECONDS := 30 ## ثابت — مش قابل للضبط
const MAX_TURN_SECONDS := 30
const ROUNDS_PER_MATCH := 1 ## جولة واحدة حاسمة (4050)
const FIXED_BET_AMOUNT := 50 ## رهان ثابت صغير — شوف ملحوظة الرقم فوق
const BET_POLICY := "fixed_small_once"
const TIMEOUT_POLICY := "auto_play_any_legal_tile" ## اعتماد 4050
const TIMEOUT_AUTO_PLAY := true
const MAX_HINTS_PER_MATCH := 3 ## حد التلميحات المعتمد (4050)

var base_mode_id: String = ""
var turn_seconds: int = TURN_SECONDS
var _remaining: float = 0.0
var _running: bool = false
var _timeout_fired: bool = false

## إعداد الجولة السريعة فوق وضع أساسي متاح في GameModes عشان قوانين
## التوزيع واللعب. بيرجع false لو الوضع الأساسي مش متاح أو هو نفسه
## الجولة السريعة أو وضع من غير رهان (تدريب/Pass&Play) أو كأس القهوة
## (تصفيات بهدف 101 مش جولة واحدة)، أو المؤقّت مش 30 ثانية المعتمدة.
func setup(base_mode: String, seconds: int = TURN_SECONDS) -> bool:
	if base_mode == "quick_round" or not GameModes.is_available(base_mode):
		return false
	if base_mode in ["training", "pass_and_play", "coffee_cup"]:
		return false
	if seconds != TURN_SECONDS:
		return false
	base_mode_id = base_mode
	turn_seconds = TURN_SECONDS
	_remaining = 0.0
	_running = false
	_timeout_fired = false
	return true

## إعدادات الجولة اللي بتتبعت للمحرك/الواجهة: قوانين الوضع الأساسي
## + اعتماد 4050 فوقها (جولة واحدة حاسمة، رهان ثابت صغير، مؤقّت
## 30 ثانية، انتهاء المؤقّت لعب تلقائي لأي ورقة صالحة).
func round_config() -> Dictionary:
	var config: Dictionary = GameModes.get_mode(base_mode_id).duplicate()
	config["quick_round"] = true
	config["base_mode_id"] = base_mode_id
	config["rounds_per_match"] = ROUNDS_PER_MATCH
	config["single_decisive_round"] = true
	config["bet_policy"] = BET_POLICY
	config["bet_amount"] = FIXED_BET_AMOUNT
	config["turn_seconds"] = TURN_SECONDS
	config["timeout_policy"] = TIMEOUT_POLICY
	config["timeout_auto_play"] = TIMEOUT_AUTO_PLAY
	config["hint_enabled"] = true ## زرار التلميح معتمد ومتاح هنا كمان
	config["max_hints_per_match"] = MAX_HINTS_PER_MATCH
	return config

## بداية دور جديد: المؤقّت يتصفر ويشتغل.
func begin_turn() -> void:
	_remaining = float(turn_seconds)
	_running = true
	_timeout_fired = false

## إيقاف المؤقّت (اللاعب لعب قبل ما يخلص، أو الجولة وقفت).
func stop_turn() -> void:
	_running = false

func remaining_seconds() -> float:
	return maxf(0.0, _remaining)

func is_running() -> bool:
	return _running

## تقدم المؤقّت — الواجهة تناديها كل فريم بـ delta.
## بترجع "timeout" مرة واحدة بس لحظة انتهاء الـ30 ثانية، و"" في غير
## كده. عند "timeout" الواجهة/المحرك ينفذوا timeout_move() فورًا.
func tick(delta: float) -> String:
	if not _running or _timeout_fired or delta <= 0.0:
		return ""
	_remaining -= delta
	if _remaining <= 0.0:
		_remaining = 0.0
		_running = false
		_timeout_fired = true
		return "timeout"
	return ""

## إجراء انتهاء المؤقّت المعتمد (4050): لعب تلقائي لأي ورقة صالحة —
## أول ورقة من legal_moves(seat) عند المحرك، من غير ترتيب ولا اختيار
## «الأحسن». بيرجع {"action": "auto_play", "tile": [a, b],
## "side": ..., "auto_play": true}، أو action "no_legal_tile" لو
## مفيش ورقة صالحة أصلًا (السحب/الباس ساعتها قرار المحرك).
func timeout_move(engine: Object, seat: int) -> Dictionary:
	if engine == null or not engine.has_method("legal_moves"):
		return {"action": "no_legal_tile", "tile": [], "side": "",
				"auto_play": false, "reason": "engine_has_no_legal_moves"}
	var moves: Variant = engine.call("legal_moves", seat)
	if moves is Array:
		for move in moves:
			var normalized := _normalize_move(move)
			if not normalized.is_empty():
				return {"action": "auto_play",
						"tile": normalized["tile"],
						"side": String(normalized.get("side", "")),
						"auto_play": true,
						"reason": "timeout_auto_play_any_legal_tile"}
	return {"action": "no_legal_tile", "tile": [], "side": "",
			"auto_play": false, "reason": "no_legal_moves"}

## توحيد شكل حركة واحدة من المحرك لـ {"tile": [a, b], "side": ...} أو {}.
static func _normalize_move(move: Variant) -> Dictionary:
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
