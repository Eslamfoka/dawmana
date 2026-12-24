class_name DawmanaProgression
extends Node
## Phase 4 — مدير التقدم والاقتصاد «ضومنة» (Godot 4).
##
## الاستخدام: سجّله Autoload باسم Progression، أو اعمل instance وحطه في الشجرة.
## كل تغيير بيتحفظ فورًا في user://progression.json (حفظ ذري: ملف مؤقت + rename).
## الرهان نفسه (حجز أول الماتش وتسليم الكسبان) مسؤولية Phase 1؛ هنا بس:
## أرقام القهاوي، أهلية الدخول، مكافأة الفوز، السلفة، والقهوة (الطاقة).
## الواجهة (Phase 3) بتسمع للإشارات وبتقرأ الحالة من الدوال العامة.

signal credits_changed(new_balance: int)
signal xp_changed(level: int, xp_in_level: int, xp_needed: int)
signal coffee_changed(coffee: int)
signal mission_completed(mission_id: String)
signal achievement_unlocked(achievement_id: String)
signal login_reward_available(day_index: int, amount: int)
signal wheel_result(segment: Dictionary)
signal item_purchased(item_id: String)
signal item_equipped(item_id: String, category: String)

const Data := preload("res://scripts/progression/progression_data.gd")
const SAVE_PATH := "user://progression.json"
const SAVE_TMP := "user://progression.json.tmp"

var _state: Dictionary = {}
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	load_state()
	_rollover_day_if_needed()
	_regen_coffee()
	if can_claim_login_reward():
		login_reward_available.emit(login_streak_day(), _login_reward_amount())


# ---------------------------------------------------------------- الحالة والحفظ

func _default_state() -> Dictionary:
	return {
		"version": 1,
		"credits": Data.STARTING_CREDITS,
		"level": 1,
		"xp_in_level": 0,
		"coffee": Data.STARTING_COFFEE,
		"coffee_last_regen_unix": int(Time.get_unix_time_from_system()),
		"last_login_day": "",        # "YYYY-MM-DD" لآخر مكافأة دخول اتاخدت
		"login_streak": 0,           # أيام دخول متتالية (0..6 داخل السلسلة)
		"last_wheel_day": "",
		"day_key": _today_key(),
		"daily": {"matches": 0, "wins": 0, "points": 0, "qafala": 0, "wheel": 0, "shop": 0},
		"daily_missions_claimed": [],
		"stats": {"matches": 0, "wins": 0, "losses": 0, "points": 0, "qafala": 0,
				"current_streak": 0, "best_streak": 0},
		"achievements_unlocked": [],
		"owned_items": ["tiles_classic", "table_wood"],
		"equipped": {"tiles": "tiles_classic", "table": "table_wood", "celebration": ""},
		"loan_taken_day": "",        # سلفة واحدة في اليوم كحد أقصى (أوفلاين تجريبي)
	}


func load_state() -> void:
	_state = _default_state()
	if FileAccess.file_exists(SAVE_PATH):
		var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if file:
			var parsed: Variant = JSON.parse_string(file.get_as_text())
			if parsed is Dictionary:
				for key in parsed:
					_state[key] = parsed[key]
	# مفاتيح ناقصة من نسخ قديمة تتكمل من الافتراضي من غير ما تضيع التقدم.


func save_state() -> void:
	var file := FileAccess.open(SAVE_TMP, FileAccess.WRITE)
	if file == null:
		push_warning("DawmanaProgression: cannot open save tmp file")
		return
	file.store_string(JSON.stringify(_state))
	file.close()
	DirAccess.rename_absolute(SAVE_TMP, SAVE_PATH)


func reset_state_for_testing() -> void:
	_state = _default_state()
	save_state()


# ---------------------------------------------------------------- قراءة سريعة

func credits() -> int: return int(_state["credits"])
func level() -> int: return int(_state["level"])
func xp_in_level() -> int: return int(_state["xp_in_level"])
func xp_needed() -> int: return Data.XP_PER_LEVEL_BASE * level()
func coffee() -> int:
	_regen_coffee()
	return int(_state["coffee"])
func stats() -> Dictionary: return (_state["stats"] as Dictionary).duplicate()
func daily_stats() -> Dictionary: return (_state["daily"] as Dictionary).duplicate()


# ---------------------------------------------------------------- الرصيد والخبرة

## amount موجب = إضافة، سالب = خصم. بيرجع false لو الخصم أكبر من الرصيد (مفيش رصيد سالب).
func add_credits(amount: int) -> bool:
	if amount < 0 and credits() + amount < 0:
		return false
	_state["credits"] = credits() + amount
	credits_changed.emit(credits())
	save_state()
	return true


func add_xp(amount: int) -> void:
	if amount <= 0:
		return
	var xp := xp_in_level() + amount
	while xp >= xp_needed():
		xp -= xp_needed()
		_state["level"] = level() + 1
	_state["xp_in_level"] = xp
	xp_changed.emit(level(), xp_in_level(), xp_needed())
	_check_achievements()
	save_state()


# ---------------------------------------------------------------- القهوة (طاقة)

func _regen_coffee() -> void:
	var now := int(Time.get_unix_time_from_system())
	var last := int(_state["coffee_last_regen_unix"])
	if int(_state["coffee"]) >= Data.MAX_COFFEE:
		_state["coffee_last_regen_unix"] = now
		return
	var gained := (now - last) / Data.COFFEE_REGEN_SECONDS
	if gained > 0:
		_state["coffee"] = mini(Data.MAX_COFFEE, int(_state["coffee"]) + gained)
		_state["coffee_last_regen_unix"] = last + gained * Data.COFFEE_REGEN_SECONDS
		coffee_changed.emit(int(_state["coffee"]))
		save_state()


## بيخصم قهوة دخول قهوة معينة. بيرجع false لو مش كفاية (الواجهة تعرض الدكان/الانتظار).
func spend_coffee(amount: int) -> bool:
	_regen_coffee()
	if amount <= 0:
		return true
	if int(_state["coffee"]) < amount:
		return false
	_state["coffee"] = int(_state["coffee"]) - amount
	coffee_changed.emit(int(_state["coffee"]))
	save_state()
	return true


func add_coffee(amount: int) -> void:
	_state["coffee"] = mini(Data.MAX_COFFEE, int(_state["coffee"]) + amount)
	coffee_changed.emit(int(_state["coffee"]))
	save_state()


# ---------------------------------------------------------------- مكافأة الدخول

func _today_key() -> String:
	var d := Time.get_date_dict_from_system()
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


func _yesterday_key() -> String:
	var unix := int(Time.get_unix_time_from_system()) - 86400
	var d := Time.get_date_dict_from_unix_time(unix)
	return "%04d-%02d-%02d" % [d["year"], d["month"], d["day"]]


## رقم اليوم داخل سلسلة الـ7 (0..6) اللي هيتاخد لو اللاعب استلم دلوقتي.
func login_streak_day() -> int:
	if String(_state["last_login_day"]) == _yesterday_key():
		return int(_state["login_streak"]) % Data.LOGIN_REWARDS.size()
	return 0


func _login_reward_amount() -> int:
	return Data.LOGIN_REWARDS[login_streak_day()]


func can_claim_login_reward() -> bool:
	return String(_state["last_login_day"]) != _today_key()


## بيرجع مبلغ المكافأة، أو 0 لو اتاخدت النهاردة خلاص.
func claim_login_reward() -> int:
	if not can_claim_login_reward():
		return 0
	var day_index := login_streak_day()
	var amount := Data.LOGIN_REWARDS[day_index]
	_state["login_streak"] = day_index + 1
	_state["last_login_day"] = _today_key()
	add_credits(amount)
	add_xp(10)
	save_state()
	return amount


# ---------------------------------------------------------------- عجلة الحظ

func can_spin_wheel() -> bool:
	return String(_state["last_wheel_day"]) != _today_key()


## لفة واحدة في اليوم. بيرجع الـsegment اللي وقفت عليه العجلة، أو {} لو لفت النهاردة.
## الواجهة تلف العجلة بصريًا لحد ما توصل لنفس الـsegment (النتيجة محسومة هنا).
func spin_wheel() -> Dictionary:
	if not can_spin_wheel():
		return {}
	var total_weight := 0
	for segment in Data.WHEEL_SEGMENTS:
		total_weight += int(segment["weight"])
	var roll := _rng.randi_range(1, total_weight)
	var chosen: Dictionary = Data.WHEEL_SEGMENTS[0]
	for segment in Data.WHEEL_SEGMENTS:
		roll -= int(segment["weight"])
		if roll <= 0:
			chosen = segment
			break
	_state["last_wheel_day"] = _today_key()
	_bump_daily("wheel", 1)
	match String(chosen["type"]):
		"credits": add_credits(int(chosen["amount"]))
		"coffee": add_coffee(int(chosen["amount"]))
		"xp": add_xp(int(chosen["amount"]))
	wheel_result.emit(chosen)
	save_state()
	return chosen


# ---------------------------------------------------------------- المهام اليومية

func _rollover_day_if_needed() -> void:
	if String(_state["day_key"]) == _today_key():
		return
	_state["day_key"] = _today_key()
	_state["daily"] = {"matches": 0, "wins": 0, "points": 0, "qafala": 0, "wheel": 0, "shop": 0}
	_state["daily_missions_claimed"] = []
	save_state()


## 3 مهام ثابتة لليوم (نفس الاختيار طول اليوم، بيتغير تاني يوم).
func todays_missions() -> Array[Dictionary]:
	_rollover_day_if_needed()
	var d := Time.get_date_dict_from_system()
	var seed_value := int(d["year"]) * 372 + int(d["month"]) * 31 + int(d["day"])
	var pool: Array[Dictionary] = []
	pool.assign(Data.DAILY_MISSIONS)
	var picked: Array[Dictionary] = []
	var local_rng := RandomNumberGenerator.new()
	local_rng.seed = seed_value
	while picked.size() < Data.DAILY_MISSION_COUNT and not pool.is_empty():
		var index := local_rng.randi_range(0, pool.size() - 1)
		picked.append(pool[index])
		pool.remove_at(index)
	return picked


func mission_progress(mission: Dictionary) -> int:
	_rollover_day_if_needed()
	return int((_state["daily"] as Dictionary).get(String(mission["metric"]), 0))


func is_mission_claimed(mission_id: String) -> bool:
	return (_state["daily_missions_claimed"] as Array).has(mission_id)


## استلام مكافأة مهمة مكتملة. بيرجع false لو مش مكتملة أو اتاخدت قبل كده.
func claim_mission(mission_id: String) -> bool:
	var mission := Data.mission_by_id(mission_id)
	if mission.is_empty() or is_mission_claimed(mission_id):
		return false
	if mission_progress(mission) < int(mission["target"]):
		return false
	(_state["daily_missions_claimed"] as Array).append(mission_id)
	add_credits(int(mission["reward_credits"]))
	add_xp(int(mission["reward_xp"]))
	save_state()
	return true


func _bump_daily(metric: String, amount: int) -> void:
	_rollover_day_if_needed()
	var daily: Dictionary = _state["daily"]
	daily[metric] = int(daily.get(metric, 0)) + amount
	for mission in todays_missions():
		if String(mission["metric"]) == metric \
				and int(daily[metric]) >= int(mission["target"]) \
				and not is_mission_claimed(String(mission["id"])):
			mission_completed.emit(String(mission["id"]))


# ---------------------------------------------------------------- نتيجة ماتش

## تنادى مرة واحدة عند نهاية كل ماتش من Phase 1.
## cafe_id من جدول القهاوي (أو "" لماتش تدريب/حر من غير مكافأة قهوة).
## مكافأة فوز القهوة بتتضاف هنا؛ الرهان نفسه بيتسلم في Phase 1.
func record_match_result(won: bool, points: int, qafala_count: int, cafe_id: String) -> void:
	var s: Dictionary = _state["stats"]
	s["matches"] = int(s["matches"]) + 1
	s["points"] = int(s["points"]) + points
	s["qafala"] = int(s["qafala"]) + qafala_count
	if won:
		s["wins"] = int(s["wins"]) + 1
		s["current_streak"] = int(s["current_streak"]) + 1
		s["best_streak"] = maxi(int(s["best_streak"]), int(s["current_streak"]))
	else:
		s["losses"] = int(s["losses"]) + 1
		s["current_streak"] = 0
	_bump_daily("matches", 1)
	_bump_daily("points", points)
	_bump_daily("qafala", qafala_count)
	if won:
		_bump_daily("wins", 1)
		var cafe := Data.cafe_by_id(cafe_id)
		if not cafe.is_empty():
			add_credits(int(cafe["win_bonus"]))
	add_xp(30 if won else 12)
	_check_achievements()
	save_state()


# ---------------------------------------------------------------- الإنجازات

func _achievement_value(metric: String) -> int:
	if metric == "level":
		return level()
	return int((_state["stats"] as Dictionary).get(metric, 0))


func _check_achievements() -> void:
	var unlocked: Array = _state["achievements_unlocked"]
	for achievement in Data.ACHIEVEMENTS:
		var id := String(achievement["id"])
		if unlocked.has(id):
			continue
		if _achievement_value(String(achievement["metric"])) >= int(achievement["target"]):
			unlocked.append(id)
			achievement_unlocked.emit(id)
			add_credits(int(achievement["reward_credits"]))


func achievements_status() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for achievement in Data.ACHIEVEMENTS:
		var entry := achievement.duplicate()
		entry["progress"] = _achievement_value(String(achievement["metric"]))
		entry["unlocked"] = (_state["achievements_unlocked"] as Array).has(String(achievement["id"]))
		result.append(entry)
	return result


# ---------------------------------------------------------------- القهاوي والسلفة

## أهلية دخول قهوة: بيرجع {"ok": bool, "reason": "" | "level" | "balance" | "coffee" | "unknown_cafe"}
func can_enter_cafe(cafe_id: String) -> Dictionary:
	var cafe := Data.cafe_by_id(cafe_id)
	if cafe.is_empty():
		return {"ok": false, "reason": "unknown_cafe"}
	if level() < int(cafe["min_level"]):
		return {"ok": false, "reason": "level"}
	if credits() < int(cafe["min_balance"]):
		return {"ok": false, "reason": "balance"}
	if coffee() < int(cafe["coffee_cost"]):
		return {"ok": false, "reason": "coffee"}
	return {"ok": true, "reason": ""}


## سلفة القهوجي (أوفلاين تجريبي): مرة واحدة في اليوم، ولما الرصيد أقل من رهان القهوة.
## بيرجع مبلغ السلفة أو 0 لو مش متاحة. الأونلاين (فيديوهات/دعوات) Phase 8.
func claim_loan(cafe_id: String) -> int:
	var cafe := Data.cafe_by_id(cafe_id)
	if cafe.is_empty():
		return 0
	if String(_state["loan_taken_day"]) == _today_key():
		return 0
	if credits() >= int(cafe["bet"]):
		return 0
	var amount := int(cafe["loan"])
	_state["loan_taken_day"] = _today_key()
	add_credits(amount)
	save_state()
	return amount


# ---------------------------------------------------------------- الدكان

func owned_items() -> Array:
	return (_state["owned_items"] as Array).duplicate()


func equipped_item(category: String) -> String:
	return String((_state["equipped"] as Dictionary).get(category, ""))


## شراء من الدكان بالرصيد بس. المستهلكات (قهوة) بتتضاف فورًا ومش بتتخزن كملكية.
func buy_item(item_id: String) -> bool:
	var item := Data.item_by_id(item_id)
	if item.is_empty():
		return false
	var is_consumable := String(item["category"]) == "consumable"
	if not is_consumable and (_state["owned_items"] as Array).has(item_id):
		return false
	if not add_credits(-int(item["price"])):
		return false
	if is_consumable:
		add_coffee(int(item.get("coffee", 0)))
	else:
		(_state["owned_items"] as Array).append(item_id)
	_bump_daily("shop", 1)
	item_purchased.emit(item_id)
	save_state()
	return true


func equip_item(item_id: String) -> bool:
	var item := Data.item_by_id(item_id)
	if item.is_empty() or String(item["category"]) == "consumable":
		return false
	if not (_state["owned_items"] as Array).has(item_id):
		return false
	(_state["equipped"] as Dictionary)[String(item["category"])] = item_id
	item_equipped.emit(item_id, String(item["category"]))
	save_state()
	return true
