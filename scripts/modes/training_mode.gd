## ضومنة — Phase 5 (رقم 3): وضع التدريب
## من غير رهان، ومبيأثرش على المحفظة ولا التصنيف، وإعادة الجولة حرة.
## مستوى الذكاء بيعدي للمحرك زي ما هو (Phase 1): يلعب صح دايمًا،
## والمستوى الأضعف تفكيره أقل — مفيش غلطات بشرية مصطنعة.
## زرار التلميح معتمد من إسلام ومتاح في التدريب (hint_provider.gd):
## اقتراح بس، ميلعبش تلقائيًا. واعتماد إسلام النهائي (4050): حد
## التلميحات 3 في الماتش، والتدريب من غير حد خالص.

class_name TrainingMode
extends RefCounted

var opponent_name: String = "الواد سيد"
var ai_level: int = 1 ## 1..3 — بيتبعت لمحرك Phase 1
var hint_provider: HintProvider = HintProvider.new()
var rounds_played: int = 0
var rounds_won: int = 0
var restarts: int = 0

const BET_AMOUNT := 0
const HINT_ENABLED := true ## معتمد من إسلام (قرار 03:36)
const MAX_HINTS_PER_MATCH := -1 ## التدريب من غير حد (اعتماد 4050)

func _init() -> void:
	hint_provider.max_hints_per_match = MAX_HINTS_PER_MATCH

func setup(opponent: String, level: int) -> bool:
	if not GameModes.OPPONENT_NAMES.has(opponent):
		return false
	if level < 1 or level > 3:
		return false
	opponent_name = opponent
	ai_level = level
	rounds_played = 0
	rounds_won = 0
	restarts = 0
	hint_provider.max_hints_per_match = MAX_HINTS_PER_MATCH
	hint_provider.reset_match()
	return true

## إعدادات الجولة اللي بتتبعت للمحرك/نظام الرصيد.
func round_config() -> Dictionary:
	return {
		"engine_mode": "SINGLES",
		"opponent_name": opponent_name,
		"ai_level": ai_level,
		"bet_amount": BET_AMOUNT,
		"affects_wallet": false,
		"affects_rank": false,
		"hint_enabled": HINT_ENABLED,
		"max_hints_per_match": MAX_HINTS_PER_MATCH,
		"hint_unlimited": true,
	}

func record_round(player_won: bool) -> void:
	rounds_played += 1
	if player_won:
		rounds_won += 1

## إعادة حرة في أي وقت — من غير خصم ومن غير ما تتحسب خسارة.
func restart_round() -> void:
	restarts += 1

func summary() -> Dictionary:
	return {"opponent_name": opponent_name, "ai_level": ai_level,
			"rounds_played": rounds_played, "rounds_won": rounds_won,
			"restarts": restarts, "bet_amount": BET_AMOUNT}

## طلب تلميح من محرك Phase 1 — اقتراح بس، مفيش لعب تلقائي.
func request_hint(engine: Object, seat: int) -> Dictionary:
	return hint_provider.request_hint(engine, seat)
