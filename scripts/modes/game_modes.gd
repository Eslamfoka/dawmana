## ضومنة — Phase 5 (رقم 3): سجل أوضاع اللعب
## مصدر الحقيقة لإعدادات كل وضع. المحرك (Phase 1) بيقرأ الإعدادات دي
## بدل ما يعرّف أرقامه بنفسه، عشان مفيش تعارض بين الوضع والمحرك.
##
## قرارات إسلام المحسومة المطبقة هنا:
## - الوضع المصري بالسحب بس؛ وضع البلوك مرفوض نهائيًا (مش موجود أصلًا).
## - الرهان مرة واحدة أول الماتش يتحجز من الطرفين وكسبان الماتش ياخد الكل.
## - التدريب من غير رهان.
## - قرارات إسلام (رسالة الرئيس 3954): Pass&Play للمتعة بس من غير رهان
##   على الرصيد؛ كأس القهوة هدف ثابت 101؛ لو مفيش أي دبل متوزع في
##   أول جولة صاحب أتقل ورقة بالنقط يفتح بيها (مفيش إعادة توزيع) —
##   التنفيذ في mode_session.gd.
## - الجولة السريعة وزرار التلميح مكوّنات معتمدة من إسلام
##   (قرارات 03:24 و03:36 يوم 2026-12-24، تصحيح المدير رسالة 3951):
##   متنفذة في quick_round.gd وhint_provider.gd ومتاحة هنا.
## - اعتمادات إسلام النهائية (رسالة المدير 4050) مطبقة هنا وفي
##   الوحدات المعنية: كسر تعادل أتقل ورقة لأكبر طرف أعلى ((6-3) قبل
##   (5-4))؛ حد التلميحات 3 في الماتش والتدريب من غير حد؛ الجولة
##   السريعة جولة واحدة حاسمة برهان ثابت صغير ومؤقّت 30 ثانية
##   وانتهاؤه لعب تلقائي لأي ورقة صالحة؛ رهان كأس القهوة تسلسل ثابت
##   50 ثم 100 ثم 200 والنهائي 400؛ «الدوش في البنك» صاحب أعلى دبل
##   متوزّع يفتح ولو مفيش دبل صاحب أتقل ورقة بكسر التعادل.

class_name GameModes
extends RefCounted

## أسماء الخصوم المعتمدة (قابلة للتعديل من الواجهة — Phase 3).
const OPPONENT_NAMES: Array = ["المعلم حنفي", "عم رمضان", "الواد سيد"]

## سياسات الرهان
const BET_ONCE_AT_MATCH_START := "once_at_match_start" ## يتحجز من الطرفين، الكسبان ياخد الكل
const BET_NONE := "none" ## تدريب / Pass&Play (للمتعة بس — قرار إسلام 3954)
const BET_ESCALATES_EACH_ROUND := "fixed_sequence_50_100_200_final_400" ## كأس القهوة (اعتماد 4050)
const BET_FIXED_SMALL_ONCE := "fixed_small_once" ## الجولة السريعة (اعتماد 4050)

const MODES: Dictionary = {
	"threes": {
		"title_ar": "الثلاثي",
		"engine_mode": "THREES",
		"players": 3,
		"deal_size": 9,
		"boneyard_size": 0,
		"excluded_tiles": [[0, 0]], ## البلاطة بره
		"teams": false,
		"bet_policy": BET_ONCE_AT_MATCH_START,
		"available": true,
	},
	"free4": {
		"title_ar": "الأربعة — حر",
		"engine_mode": "FREE4",
		"players": 4,
		"deal_size": 7,
		"boneyard_size": 0,
		"excluded_tiles": [],
		"teams": false,
		"bet_policy": BET_ONCE_AT_MATCH_START,
		"available": true,
	},
	"pairs": {
		"title_ar": "الأربعة — أزواج",
		"engine_mode": "PAIRS",
		"players": 4,
		"deal_size": 7,
		"boneyard_size": 0,
		"excluded_tiles": [],
		"teams": true,
		"team_of_seat": [0, 1, 0, 1], ## اللي قدامك شريكك
		## قفلة الزوجي: بنقارن كل إيد لوحدها (مش مجموع الفريق)،
		## وفريق صاحب أقل إيد ياخد مجموع ورق الفريق التاني.
		"block_scoring": "lowest_single_hand",
		"bet_policy": BET_ONCE_AT_MATCH_START,
		"available": true,
	},
	"pass_and_play": {
		"title_ar": "Pass & Play — على نفس التليفون",
		"engine_mode": "", ## بيتركب فوق أي وضع حسب عدد اللعيبة (2..4)
		"players_min": 2,
		"players_max": 4,
		"handoff_screen": true, ## شاشة تسليم تخفي الورق بين كل دور والتاني
		## قرار إسلام (3954): للمتعة بس — من غير رهان على الرصيد نهائيًا.
		"bet_policy": BET_NONE,
		"bet_amount": 0,
		"affects_wallet": false,
		"affects_rank": false,
		"fun_only": true,
		"available": true,
	},
	"coffee_cup": {
		"title_ar": "كأس القهوة",
		"engine_mode": "SINGLES", ## كل ماتش في التصفيات فردي
		"offline": true,
		"entrants": 4, ## إنت + الخصوم التلاتة المعتمدين
		## قرار إسلام (3954): هدف ثابت 101 لكل ماتشات الكأس (مش اختيار
		## 51/101). واعتماد إسلام النهائي (4050): رهان الكأس تسلسل
		## ثابت 50 ثم 100 ثم 200 والنهائي 400 — مفيش مضاعفات.
		"match_target": 101,
		"bet_policy": BET_ESCALATES_EACH_ROUND,
		"bet_sequence": [50, 100, 200, 400],
		"bet_by_round": {"semi": 50, "final": 400},
		"final_bet": 400,
		"available": true,
	},
	"training": {
		"title_ar": "التدريب",
		"engine_mode": "SINGLES",
		"bet_policy": BET_NONE,
		"affects_wallet": false,
		"affects_rank": false,
		"free_restart": true,
		"hint_enabled": true, ## زرار التلميح معتمد من إسلام
		"max_hints_per_match": -1, ## التدريب من غير حد (اعتماد 4050)
		"hint_unlimited": true,
		"available": true,
	},
	## اعتماد إسلام النهائي (4050): جولة واحدة حاسمة برهان ثابت صغير،
	## مؤقّت دور 30 ثانية، وانتهاء المؤقّت = لعب تلقائي لأي ورقة صالحة.
	## بيتركب فوق وضع أساسي لقوانين التوزيع واللعب بس (quick_round.gd).
	## رقم الرهان 50 رقم تنفيذي معلن (الكود القديم مكانش فيه رقم ثابت
	## للجولة السريعة) وهو أصغر رهان في تسلسل الكأس المعتمد.
	"quick_round": {
		"title_ar": "الجولة السريعة",
		"overlay": true, ## بيتركب فوق وضع أساسي — شوف QuickRound.setup()
		"rounds_per_match": 1,
		"single_decisive_round": true,
		"bet_policy": BET_FIXED_SMALL_ONCE,
		"bet_amount": 50,
		"turn_seconds_default": 30,
		"turn_seconds_min": 30,
		"turn_seconds_max": 30,
		"timeout_policy": "auto_play_any_legal_tile",
		"timeout_auto_play": true,
		"hint_enabled": true,
		"max_hints_per_match": 3, ## حد التلميحات المعتمد (4050)
		"available": true,
	},
}

static func get_mode(mode_id: String) -> Dictionary:
	return MODES.get(mode_id, {})

static func is_available(mode_id: String) -> bool:
	var m: Dictionary = get_mode(mode_id)
	return bool(m.get("available", false))

## التحقق الحسابي: ورق متوزع + بنك + مستبعد = 28 دايمًا.
static func validate_mode(mode_id: String) -> Array:
	var errors: Array = []
	var m: Dictionary = get_mode(mode_id)
	if m.is_empty():
		return ["وضع غير معروف: " + mode_id]
	if m.has("players") and m.has("deal_size"):
		var total: int = int(m["players"]) * int(m["deal_size"]) \
			+ int(m.get("boneyard_size", 0)) \
			+ (m.get("excluded_tiles", []) as Array).size()
		if total != 28:
			errors.append("%s: مجموع الورق %d مش 28" % [mode_id, total])
	return errors

static func validate_all() -> Array:
	var errors: Array = []
	for mode_id in MODES.keys():
		errors.append_array(validate_mode(mode_id))
	return errors

## توزيع أسماء الخصوم على كراسي الكمبيوتر بالترتيب.
## human_seats: أرقام الكراسي البشرية. بيرجع Dictionary seat -> الاسم.
static func assign_opponent_names(player_count: int, human_seats: Array) -> Dictionary:
	var names: Dictionary = {}
	var idx := 0
	for seat in range(player_count):
		if human_seats.has(seat):
			continue
		names[seat] = OPPONENT_NAMES[idx % OPPONENT_NAMES.size()]
		idx += 1
	return names

## إعدادات الجولة السريعة فوق وضع أساسي — نفس منطق QuickRound.round_config()
## للواجهة/المحرك من غير instance. {} لو الإعداد غير صالح. اعتماد
## 4050: جولة واحدة حاسمة، رهان ثابت صغير، مؤقّت 30 ثانية ثابت،
## وانتهاء المؤقّت لعب تلقائي لأي ورقة صالحة.
static func quick_round_config(base_mode_id: String,
		seconds: int = 30) -> Dictionary:
	var quick: Dictionary = get_mode("quick_round")
	if base_mode_id == "quick_round" or not is_available(base_mode_id):
		return {}
	if base_mode_id in ["training", "pass_and_play", "coffee_cup"]:
		return {}
	if seconds != int(quick["turn_seconds_default"]):
		return {}
	var config: Dictionary = get_mode(base_mode_id).duplicate()
	config["quick_round"] = true
	config["base_mode_id"] = base_mode_id
	config["rounds_per_match"] = int(quick["rounds_per_match"])
	config["single_decisive_round"] = true
	config["bet_policy"] = String(quick["bet_policy"])
	config["bet_amount"] = int(quick["bet_amount"])
	config["turn_seconds"] = int(quick["turn_seconds_default"])
	config["timeout_policy"] = String(quick["timeout_policy"])
	config["timeout_auto_play"] = true
	config["hint_enabled"] = true
	config["max_hints_per_match"] = int(quick["max_hints_per_match"])
	return config

## إعدادات زرار التلميح المعتمد. اعتماد إسلام النهائي (4050): الحد
## 3 تلميحات في الماتش، والتدريب من غير حد (-1). auto_play بتاعة
## التلميح نفسه ثابتة false — التلميح اقتراح بس وميلعبش لوحده.
static func hint_config(mode_id: String = "") -> Dictionary:
	var unlimited := mode_id == "training"
	return {"hint_enabled": true,
			"max_hints_per_match": -1 if unlimited else 3,
			"hint_unlimited": unlimited,
			"hint_limit_scope": "match",
			"auto_play": false}
