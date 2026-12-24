## ضومنة — Phase 5 (رقم 3): الجولة السريعة (مكوّن معتمد من إسلام)
## وضع متراكب فوق أي وضع أساسي متاح: نفس القوانين والتوزيع والرهان،
## الفرق الوحيد مؤقّت دور أقصر من المؤقّت العادي (30 ثانية — Phase 3)
## وقابل للضبط. مفيش قواعد لعب جديدة هنا.
##
## افتراضات محتاجة اعتماد المدير/إسلام (PLAN مذكرش أرقام):
## - الافتراضي 10 ثواني للدور، والمدى المسموح 5..20 ثانية.
## - عند انتهاء المؤقّت: المكوّن بيبلّغ "timeout" مرة واحدة بس،
##   وإجراء الانتهاء (سحب/باس/لعب تلقائي) قرار المحرك/الواجهة —
##   المكوّن مبيخترعش عقوبة ولا حركة.

class_name QuickRound
extends RefCounted

const NORMAL_TURN_SECONDS := 30 ## المؤقّت العادي المعتمد (Phase 3)
const DEFAULT_TURN_SECONDS := 10 ## افتراض — محتاج اعتماد
const MIN_TURN_SECONDS := 5 ## افتراض — محتاج اعتماد
const MAX_TURN_SECONDS := 20 ## افتراض — محتاج اعتماد (لازم يفضل أسرع من العادي)
const TIMEOUT_POLICY := "engine_decides" ## افتراض — محتاج اعتماد

var base_mode_id: String = ""
var turn_seconds: int = DEFAULT_TURN_SECONDS
var _remaining: float = 0.0
var _running: bool = false
var _timeout_fired: bool = false

## إعداد الجولة السريعة فوق وضع أساسي متاح في GameModes.
## بيرجع false لو الوضع الأساسي مش متاح أو هو نفسه الجولة السريعة،
## أو المؤقّت بره المدى المسموح.
func setup(base_mode: String, seconds: int = DEFAULT_TURN_SECONDS) -> bool:
	if base_mode == "quick_round" or not GameModes.is_available(base_mode):
		return false
	if seconds < MIN_TURN_SECONDS or seconds > MAX_TURN_SECONDS:
		return false
	base_mode_id = base_mode
	turn_seconds = seconds
	_remaining = 0.0
	_running = false
	_timeout_fired = false
	return true

## إعدادات الجولة اللي بتتبعت للمحرك/الواجهة: إعدادات الوضع الأساسي
## زي ما هي + طبقة السرعة فوقها.
func round_config() -> Dictionary:
	var config: Dictionary = GameModes.get_mode(base_mode_id).duplicate()
	config["quick_round"] = true
	config["base_mode_id"] = base_mode_id
	config["turn_seconds"] = turn_seconds
	config["normal_turn_seconds"] = NORMAL_TURN_SECONDS
	config["timeout_policy"] = TIMEOUT_POLICY
	config["hint_enabled"] = true ## زرار التلميح معتمد ومتاح هنا كمان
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
## بترجع "timeout" مرة واحدة بس لحظة الانتهاء، و"" في غير كده.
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
