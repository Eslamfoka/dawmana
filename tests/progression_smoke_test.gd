extends SceneTree
## اختبار دخان Phase 4 — يشتغل: godot --headless --script tests/progression_smoke_test.gd
## بيصفّر الحالة في الأول والآخر؛ شغّله على نسخة تجربة بس.

const Manager := preload("res://scripts/progression/progression_manager.gd")

var _failures := 0


func _check(condition: bool, label: String) -> void:
	if condition:
		print("ok - ", label)
	else:
		_failures += 1
		push_error("FAIL - " + label)


func _initialize() -> void:
	var p = Manager.new()
	root.add_child(p)
	p.reset_state_for_testing()

	_check(p.credits() == 1000, "starting credits 1000")
	_check(p.level() == 1 and p.coffee() == 5, "level 1, coffee 5")

	# مكافأة الدخول: أول مرة 50، وتاني مرة في نفس اليوم صفر.
	_check(p.claim_login_reward() == 50, "login reward day 1 = 50")
	_check(p.claim_login_reward() == 0, "login reward not twice a day")

	# العجلة: لفة واحدة في اليوم ونتيجتها segment معروف.
	var segment: Dictionary = p.spin_wheel()
	_check(not segment.is_empty(), "wheel spins once")
	_check(p.spin_wheel().is_empty(), "wheel not twice a day")

	# مهام اليوم: 3 دايمًا.
	_check(p.todays_missions().size() == 3, "3 daily missions")

	# ماتش فوز في القهوة الشعبي: إحصائيات + مكافأة فوز 25 + XP.
	var before := p.credits()
	p.record_match_result(true, 101, 1, "shaabi")
	_check(p.stats()["wins"] == 1 and p.stats()["matches"] == 1, "stats after win")
	_check(p.credits() >= before + 25, "shaabi win bonus paid")

	# أهلية القهاوي: برو مقفولة بالمستوى في الأول.
	_check(p.can_enter_cafe("shaabi")["ok"], "shaabi open")
	_check(p.can_enter_cafe("pro")["reason"] == "level", "pro locked by level")
	_check(p.can_enter_cafe("nope")["reason"] == "unknown_cafe", "unknown cafe")

	# الدكان: شراء وتجهيز، ورفض شراء أغلى من الرصيد أو مكرر.
	_check(p.buy_item("tiles_ivory"), "buy ivory tiles")
	_check(not p.buy_item("tiles_ivory"), "no double buy")
	_check(p.equip_item("tiles_ivory") and p.equipped_item("tiles") == "tiles_ivory", "equip tiles")
	_check(not p.buy_item("table_basha"), "cannot afford basha table yet")

	# قهوة مستهلكة: الخصم والإضافة بسقف 5.
	_check(p.spend_coffee(2) and p.coffee() == 3, "spend coffee")
	p.add_coffee(10)
	_check(p.coffee() == 5, "coffee capped at 5")

	# السلفة: مش متاحة والرصيد مكفي رهان الشعبي.
	_check(p.claim_loan("shaabi") == 0, "no loan while solvent")

	# خصم أكبر من الرصيد مرفوض والرصيد ما يبقاش سالب.
	_check(not p.add_credits(-999999) and p.credits() >= 0, "balance never negative")

	p.reset_state_for_testing()
	if _failures == 0:
		print("PHASE4_SMOKE_OK")
		quit(0)
	else:
		push_error("PHASE4_SMOKE_FAILED failures=%d" % _failures)
		quit(1)
