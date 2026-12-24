## ضومنة — Phase 5 (رقم 3): كأس القهوة (تصفيات أوفلاين)
## 4 مشاركين: اللاعب + الخصوم التلاتة المعتمدين. نص نهائي ثم نهائي.
## قرار إسلام (3954): هدف ثابت 101 لكل ماتش (مش اختيار 51/101).
## واعتماد إسلام النهائي (4050) لرهان الكأس: تسلسل ثابت 50 ثم 100
## ثم 200 والنهائي 400 — بدل أي مضاعف ×1/×2 قديم.
## الوحدة دي بتدير الجدول والتقدم بس؛ نتيجة كل ماتش بتيجي من المحرك
## عن طريق record_result() — مفيش محاكاة نتائج من عندنا،
## وماتش الكمبيوتر ضد الكمبيوتر نتيجته مسؤولية المحرك/الذكاء (Phase 1).

class_name CoffeeCup
extends RefCounted

## هدف ثابت معتمد من إسلام (3954) — مش قابل للاختيار.
const MATCH_TARGET := 101
## تسلسل رهان الكأس المعتمد نهائيًا من إسلام (4050): 50 ثم 100 ثم
## 200 والنهائي 400. مفيش مضاعفات على رهان أساسي بعد كده.
const BET_SEQUENCE: Array = [50, 100, 200, 400]
## رهان بداية كل دور في التصفيات الحالية: نص النهائي يبدأ من أول
## التسلسل (50) وبيتصعّد جولة ورا جولة، والنهائي ثابت 400.
const BET_BY_ROUND: Dictionary = {"semi": 50, "final": 400}
const FINAL_BET := 400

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
			"bet_amount": int(BET_BY_ROUND.get(round_name, BET_SEQUENCE[0]))}

## رهان بداية دور معين (semi/final) من التسلسل المعتمد (4050).
static func bet_for_round_name(round_name: String) -> int:
	return int(BET_BY_ROUND.get(round_name, 0))

## خطوة من تسلسل الرهان المعتمد 50/100/200/400 (4050): المؤشر
## بيتلزم بآخر خطوة، فمفيش رهان أعلى من 400.
static func bet_for_stage_index(stage_index: int) -> int:
	return int(BET_SEQUENCE[clampi(stage_index, 0, BET_SEQUENCE.size() - 1)])

## رهان ماتش معين الثابت من التسلسل المعتمد: نص النهائي 50
## والنهائي 400. -1 لو الماتش غير معروف. البراميتر التاني للتوافق
## مع النداءات القديمة بس وبيتجاهل — مفيش رهان أساسي ولا مضاعف.
## الحجز نفسه مسؤولية نظام الرصيد/المحرك.
func bet_for_match(match_id: String, _base_bet: int = 0) -> int:
	var m := get_match(match_id)
	if m.is_empty():
		return -1
	return int(m.get("bet_amount",
			bet_for_round_name(String(m.get("round", "")))))

## رهان جولة بعينها جوه ماتش: بيتصعّد مع التسلسل المعتمد
## 50 ثم 100 ثم 200 ثم 400، والنهائي ثابت 400 من أول جولة (4050).
## -1 لو الماتش غير معروف.
func bet_for_match_round(match_id: String, round_index: int) -> int:
	var m := get_match(match_id)
	if m.is_empty():
		return -1
	if String(m.get("round", "")) == "final":
		return FINAL_BET
	return bet_for_stage_index(round_index)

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
	## فائز فاضي أو طرفا الماتش لسه متحددوش (زي النهائي قبل نص
	## النهائي): مرفوض — الفاضي مبيطابقش الفاضي (إصلاح 4038).
	if winner_name == "" or m["home"] == "" or m["away"] == "":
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
	## ورهان كل ماتش مسترجع بيتثبت على التسلسل المعتمد 50/100/200
	## والنهائي 400 (4050) — أي مضاعف قديم بيتمسح.
	match_targets = [MATCH_TARGET, MATCH_TARGET]
	for m in matches:
		m["target"] = MATCH_TARGET
		m.erase("bet_multiplier")
		m["bet_amount"] = bet_for_round_name(String(m.get("round", "")))
