## ضومنة — Phase 5 (رقم 3): كأس القهوة (تصفيات أوفلاين)
## 4 مشاركين: اللاعب + الخصوم التلاتة المعتمدين. نص نهائي ثم نهائي.
## الوحدة دي بتدير الجدول والتقدم بس؛ نتيجة كل ماتش بتيجي من المحرك
## عن طريق record_result() — مفيش محاكاة نتائج من عندنا،
## وماتش الكمبيوتر ضد الكمبيوتر نتيجته مسؤولية المحرك/الذكاء (Phase 1).

class_name CoffeeCup
extends RefCounted

## أهداف الماتشات (51/101/151 المعتمدة) — قابلة للضبط من المدير.
var match_targets: Array = [51, 101] ## [نص النهائي، النهائي]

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
			"winner": "", "target": target}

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
	match_targets = (data.get("match_targets", [51, 101]) as Array).duplicate()
