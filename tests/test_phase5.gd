## اختبارات Phase 5 — تتشغل جوه الريبو بعد الدمج:
##   godot --headless --script tests/test_phase5.gd
## (محتاجة Tiles من Phase 1 عشان LearnContent.)
extends SceneTree

var failures: int = 0

func check(cond: bool, label: String) -> void:
	if cond:
		print("PASS: ", label)
	else:
		failures += 1
		printerr("FAIL: ", label)

func _init() -> void:
	## أوضاع اللعب
	check(GameModes.validate_all().is_empty(), "كل وضع مجموع ورقه 28")
	check(GameModes.get_mode("threes")["excluded_tiles"] == [[0, 0]], "الثلاثي: البلاطة بره")
	check(GameModes.get_mode("pairs")["block_scoring"] == "lowest_single_hand", "قفلة الزوجي فردية")
	check(not GameModes.is_available("quick_round"), "الجولة السريعة مؤجلة ومقفولة")
	check(GameModes.get_mode("training")["bet_policy"] == "none", "التدريب من غير رهان")

	## الفتح
	var hands := [[[6, 5]], [[6, 6], [0, 1]], [[3, 3]]]
	check(ModeSession.dush_holder(hands) == 1, "صاحب الدوش")
	var first := ModeSession.opener_for_round(0, {}, hands)
	check(first["seat"] == 1 and first["free_choice"], "أول جولة: صاحب الدوش وحر")
	check(ModeSession.opener_for_round(1, {"type": "win", "winner_seat": 2}, hands)["seat"] == 2,
			"الكسبان يفتح اللي بعدها")
	check(ModeSession.opener_for_round(1, {"type": "block_tie"}, hands)["seat"] == 1,
			"تعادل القفلة: صاحب الدوش يبدأ")
	check(ModeSession.partner_of(0) == 2 and ModeSession.team_of(3) == 1, "شراكة الزوجي")

	## Pass & Play
	var pp := PassAndPlay.new()
	check(pp.setup(["أحمد", "سارة"]), "Pass&Play setup")
	check(not pp.setup(["واحد"]), "Pass&Play بيرفض لاعب واحد")
	pp.begin_turn(0)
	check(pp.visible_hand_owner() == -1, "شاشة التسليم مخفية الورق")
	check(pp.confirm_ready() and pp.visible_hand_owner() == 0, "بعد التأكيد الورق يظهر لصاحبه")
	pp.end_turn(1)
	check(pp.visible_hand_owner() == -1, "نهاية الدور تخفي الورق فورًا")

	## كأس القهوة
	var cup := CoffeeCup.new()
	cup.setup("إسلام")
	check(cup.next_match()["id"] == "sf1", "الكأس يبدأ بنص النهائي")
	check(not cup.record_result("final", "إسلام"), "النهائي ميتسجلش قبل طرفيه")
	check(cup.record_result("sf1", "إسلام"), "تسجيل نص نهائي")
	check(not cup.record_result("sf1", "الواد سيد"), "النتيجة مبتتغيرش")
	check(cup.record_result("sf2", "المعلم حنفي"), "نص النهائي التاني")
	check(cup.next_match()["id"] == "final", "النهائي بقى جاهز")
	check(cup.record_result("final", "إسلام") and cup.champion == "إسلام", "البطل")
	check(cup.is_eliminated("الواد سيد"), "الخسران بره")

	## التدريب
	var tr := TrainingMode.new()
	check(tr.setup("عم رمضان", 2), "تدريب setup")
	check(not tr.setup("غريب", 1), "خصم غير معتمد مرفوض")
	check(tr.round_config()["bet_amount"] == 0, "رهان التدريب صفر")
	check(tr.round_config()["hint_enabled"] == false, "التلميح مقفول (مؤجل)")

	## التعليم
	var cards := LearnContent.tile_cards()
	check(cards.size() == 28, "28 ورقة في صفحة التعليم")
	var names := {}
	for c in cards:
		names[c["name"]] = true
	check(names.size() == 28, "28 اسم مختلف")
	check(names.has("الدوش") and names.has("البلاطة"), "الدوش والبلاطة موجودين")
	for v in range(7):
		check(LearnContent.pip_layout(v).size() == v, "نقط الرقم %d" % v)

	if failures == 0:
		print("ALL PHASE5 TESTS PASSED")
	else:
		printerr("FAILURES: ", failures)
	quit(1 if failures > 0 else 0)
