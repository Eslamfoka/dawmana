## ضومنة — Phase 5 (رقم 3): سجل أوضاع اللعب
## مصدر الحقيقة لإعدادات كل وضع. المحرك (Phase 1) بيقرأ الإعدادات دي
## بدل ما يعرّف أرقامه بنفسه، عشان مفيش تعارض بين الوضع والمحرك.
##
## قرارات إسلام المحسومة المطبقة هنا:
## - الوضع المصري بالسحب بس؛ وضع البلوك مرفوض نهائيًا (مش موجود أصلًا).
## - الرهان مرة واحدة أول الماتش يتحجز من الطرفين وكسبان الماتش ياخد الكل.
## - التدريب من غير رهان.
## - «الجولة السريعة/التلميح» بند مفتوح: مسجل هنا كـ deferred وممنوع تفعيله
##   لحد ما إسلام يحسمه. is_available() بترجع false له دايمًا.

class_name GameModes
extends RefCounted

## أسماء الخصوم المعتمدة (قابلة للتعديل من الواجهة — Phase 3).
const OPPONENT_NAMES: Array = ["المعلم حنفي", "عم رمضان", "الواد سيد"]

## سياسات الرهان
const BET_ONCE_AT_MATCH_START := "once_at_match_start" ## يتحجز من الطرفين، الكسبان ياخد الكل
const BET_NONE := "none" ## تدريب / لعب محلي على نفس الجهاز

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
		## افتراض محتاج اعتماد المدير: مفيش رهان محفظة، لأن كل اللعيبة
		## على نفس الجهاز ونفس الحساب — مينفعش تراهن ضد نفسك.
		"bet_policy": BET_NONE,
		"available": true,
	},
	"coffee_cup": {
		"title_ar": "كأس القهوة",
		"engine_mode": "SINGLES", ## كل ماتش في التصفيات فردي
		"offline": true,
		"entrants": 4, ## إنت + الخصوم التلاتة المعتمدين
		"bet_policy": BET_ONCE_AT_MATCH_START, ## لكل ماتش، زي الماتش العادي
		"available": true,
	},
	"training": {
		"title_ar": "التدريب",
		"engine_mode": "SINGLES",
		"bet_policy": BET_NONE,
		"affects_wallet": false,
		"affects_rank": false,
		"free_restart": true,
		## التلميح بند مفتوح عند إسلام — مقفول لحد الحسم.
		"hint_enabled": false,
		"available": true,
	},
	## بند مفتوح — ممنوع التنفيذ أو الحسم من عندنا.
	"quick_round": {
		"title_ar": "الجولة السريعة",
		"available": false,
		"deferred": true,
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
