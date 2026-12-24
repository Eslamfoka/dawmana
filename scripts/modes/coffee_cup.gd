## ضومنة — Phase 5 (رقم 3): كأس القهوة (تصفيات أوفلاين)
## 4 مشاركين: اللاعب + الخصوم التلاتة المعتمدين. نص نهائي ثم نهائي.
## قرار إسلام (3954): هدف ثابت 101 لكل ماتش (مش اختيار 51/101)،
## والرهان بيكبر كل دور (نص النهائي ×1، النهائي ×2 من الأساسي).
## الوحدة دي بتدير الجدول والتقدم بس؛ نتيجة كل ماتش بتيجي من المحرك
## عن طريق record_result() — مفيش محاكاة نتائج من عندنا،
## وماتش الكمبيوتر ضد الكمبيوتر نتيجته مسؤولية المحرك/الذكاء (Phase 1).

class_name CoffeeCup
extends RefCounted

## هدف ثابت معتمد من إسلام (3954) — مش قابل للاختيار.
const MATCH_TARGET := 101
## مضاعف الرهان لكل دور (الرهان بيكبر كل دور — 3954). مقدار الزيادة
## (×1 ثم ×2) تنفيذ قابل للضبط من المدير لو إسلام اعتمد نسبة تانية.
const BET_MULTIPLIER_BY_ROUND: Dictionary = {"semi": 1, "final": 2}

var match_targets: Array = [MATCH_TARGET, MATCH_TARGET] ## توافق: [نص النهائي، النهائي]

var entrants: Array = [] ## [اللاعب, الواد سيد, عم رمضان, المعلم حنفي]
var matches: Array = []  ## كل ماتش: {id, round, home, away, winner, target}
var champion: String = ""

func setup(player_name: String) -> void:
	## البذرة: اللاعب يقابل أخف خصم الأول، والنهائي غالبًا مع المعلم.
	entrants = [player_name, "الواد سيد", "عم رمضان", "المعلم حنفي"]
	matches = [
		_make_match("sf1", "semi", entrants[0], entrants[1], int(match_targets[0])),
		_make_match("sf2", "semi", entrants[2], entrants[3], int(match_targets[0])),
		_make_match("final", "final", "", "", int(match_targets[1])),
	]
	champion = ""

func _make_match(id: String, round_name: String, home: String, away: String, target: int) -> Dictionary:
	return {"id": id, "round": round_name, "home": home, "away": away,
			"winner": "", "target": MATCH_TARGET,
			"bet_multiplier": int(BET_MULTIPLIER_BY_ROUND.get(round_name, 1))}

## مضاعف رهان دور معين (semi/final) — بيكبر كل دور (قرار 3954).
static func bet_multiplier_for_round(round_name: String) -> int:
	return int(BET_MULTIPLIER_BY_ROUND.get(round_name, 0))

## رهان ماتش معين من الرهان الأساسي: الأساسي × مضاعف دوره.
## -1 لو الماتش غير معروف. الحجز نفسه مسؤولية نظام الرصيد/المحرك.
func bet_for_match(match_id: String, base_bet: int) -> int:
	var m := get_match(match_id)
	if m.is_empty():
		return -1
	return base_bet * int(m.get("bet_multiplier",
			bet_multiplier_for_round(String(m.get("round", "")))))

func get_match(match_id: String) -> Dictionary:
	for m in matches:
		if m["id"] == match_id:
			return m
	return {}

## تسجيل نتيجة ماتش من المحرك. بترجع false لو الماتش مش جاهز
## (طرفيه لسه متحددوش) أو النتيجة اتسجلت قبل كده أو الكسبان مش طرف فيه.
func record_result(match_id: String, winner_name: String) -> bool:
	var m := get_match(match_id)
	if m.is_empty() or m["winner"] != "":
		return false
	if winner_name != m["home"] and winner_name != m["away"]:
		return false
	m["winner"] = winner_name
	if match_id == "sf1":
		get_match("final")["home"] = winner_name
	elif match_id == "sf2":
		get_match("final")["away"] = winner_name
	elif match_id == "final":
		champion = winner_name
	return true

## الماتش الجاي القابل للعب (طرفيه معروفين ولسه مخلصش)، أو {}.
func next_match() -> Dictionary:
	for m in matches:
		if m["winner"] == "" and m["home"] != "" and m["away"] != "":
			return m
	return {}

func is_eliminated(name: String) -> bool:
	for m in matches:
		if m["winner"] != "" and (m["home"] == name or m["away"] == name) \
				and m["winner"] != name:
			return true
	return false

func is_finished() -> bool:
	return champion != ""

func to_dict() -> Dictionary:
	return {"entrants": entrants, "matches": matches, "champion": champion,
			"match_targets": match_targets}

func from_dict(data: Dictionary) -> void:
	entrants = (data.get("entrants", []) as Array).duplicate()
	matches = (data.get("matches", []) as Array).duplicate(true)
	champion = String(data.get("champion", ""))
	## الهدف ثابت 101 (3954): أي حفظ قديم بأهداف تانية بيتصحح هنا،
	## ومضاعفات الرهان بتتثبت على كل ماتش مسترجع.
	match_targets = [MATCH_TARGET, MATCH_TARGET]
	for m in matches:
		m["target"] = MATCH_TARGET
		m["bet_multiplier"] = bet_multiplier_for_round(String(m.get("round", "")))
