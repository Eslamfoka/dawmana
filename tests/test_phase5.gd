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
	check(GameModes.is_available("quick_round"), "الجولة السريعة معتمدة ومتاحة")
	check(GameModes.hint_config()["hint_enabled"], "زرار التلميح معتمد")
	check(GameModes.hint_config()["auto_play"] == false, "التلميح ميلعبش تلقائيًا")
	check(GameModes.get_mode("training")["bet_policy"] == "none", "التدريب من غير رهان")
	## قرارات إسلام 3954
	var pp_mode: Dictionary = GameModes.get_mode("pass_and_play")
	check(pp_mode["bet_policy"] == "none" and pp_mode["bet_amount"] == 0 \
			and pp_mode["affects_wallet"] == false and pp_mode["fun_only"],
			"Pass&Play للمتعة بس من غير رهان على الرصيد (3954)")
	var cup_mode: Dictionary = GameModes.get_mode("coffee_cup")
	check(cup_mode["match_target"] == 101, "كأس القهوة هدف ثابت 101 (3954)")
	check(cup_mode["bet_multiplier_by_round"]["final"] \
			> cup_mode["bet_multiplier_by_round"]["semi"],
			"رهان الكأس بيكبر كل دور (3954)")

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
	## مفيش أي دبل في أول جولة: صاحب أتقل ورقة يفتح بيها (3954)
	var no_double := [[[6, 5], [1, 0]], [[6, 4], [2, 1]]]
	var heavy_open := ModeSession.opener_for_round(0, {}, no_double)
	check(heavy_open["seat"] == 0 and heavy_open["forced_tile"] == [6, 5] \
			and not heavy_open["free_choice"],
			"مفيش دبل: صاحب أتقل ورقة يفتح بيها (3954)")
	## تعادل أتقل ورقة: معلّق على اعتماد إسلام، مفيش عشوائي (3958)
	var tied := [[[6, 5]], [[6, 5], [1, 0]]]
	var tie_open := ModeSession.opener_for_round(0, {}, tied)
	check(tie_open["seat"] == -1 \
			and tie_open["reason"] == "heaviest_tile_tie_pending_approval",
			"تعادل أتقل ورقة معلّق على اعتماد إسلام (3958)")
	## الدوش في البنك وفيه دبل تاني: مش مغطاة بـ3954، لسه محتاجة حسم
	check(ModeSession.opener_for_round(0, {}, [[[5, 5]], [[6, 5]]])["seat"] == -1,
			"دوش مش متوزع مع دبل تاني: محتاج حسم")

	## Pass & Play
	var pp := PassAndPlay.new()
	check(pp.setup(["أحمد", "سارة"]), "Pass&Play setup")
	check(not pp.setup(["واحد"]), "Pass&Play بيرفض لاعب واحد")
	pp.begin_turn(0)
	check(pp.visible_hand_owner() == -1, "شاشة التسليم مخفية الورق")
	check(pp.confirm_ready() and pp.visible_hand_owner() == 0, "بعد التأكيد الورق يظهر لصاحبه")
	pp.end_turn(1)
	check(pp.visible_hand_owner() == -1, "نهاية الدور تخفي الورق فورًا")
	check(pp.round_config()["bet_amount"] == 0 \
			and pp.round_config()["affects_wallet"] == false \
			and pp.round_config()["fun_only"],
			"Pass&Play رهان صفر ومبيأثرش على الرصيد (3954)")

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
	check(cup.get_match("sf1")["target"] == 101 \
			and cup.get_match("final")["target"] == 101,
			"كل ماتشات الكأس هدفها 101 ثابت (3954)")
	check(cup.bet_for_match("sf1", 100) == 100 \
			and cup.bet_for_match("final", 100) == 200,
			"رهان الكأس بيكبر: نص نهائي ×1 ونهائي ×2 (3954)")
	var cup_old := CoffeeCup.new()
	cup_old.from_dict({"entrants": [], "champion": "",
			"match_targets": [51, 101],
			"matches": [{"id": "sf1", "round": "semi", "home": "أ",
					"away": "ب", "winner": "", "target": 51}]})
	check(cup_old.get_match("sf1")["target"] == 101,
			"حفظ قديم بهدف 51 بيتصحح لـ101 (3954)")

	## التدريب
	var tr := TrainingMode.new()
	check(tr.setup("عم رمضان", 2), "تدريب setup")
	check(not tr.setup("غريب", 1), "خصم غير معتمد مرفوض")
	check(tr.round_config()["bet_amount"] == 0, "رهان التدريب صفر")
	check(tr.round_config()["hint_enabled"] == true, "التلميح متاح في التدريب")

	## الجولة السريعة (معتمدة)
	var qr := QuickRound.new()
	check(qr.setup("pairs"), "جولة سريعة فوق الزوجي")
	check(qr.round_config()["turn_seconds"] == 10, "المؤقّت الافتراضي 10ث (افتراض)")
	check(qr.round_config()["bet_policy"] == "once_at_match_start", "رهان الوضع الأساسي زي ما هو")
	check(qr.round_config()["hint_enabled"], "التلميح متاح في الجولة السريعة")
	check(not qr.setup("quick_round"), "مفيش جولة سريعة فوق جولة سريعة")
	check(not qr.setup("pairs", 30), "مؤقّت 30ث مش أسرع من العادي — مرفوض")
	check(not qr.setup("pairs", 3), "مؤقّت أقل من الحد الأدنى مرفوض")
	check(qr.setup("threes", 15), "مؤقّت قابل للضبط 15ث")
	qr.begin_turn()
	check(qr.tick(5.0) == "" and qr.remaining_seconds() == 10.0, "المؤقّت بينقص")
	check(qr.tick(10.0) == "timeout", "الانتهاء بيبلّغ مرة")
	check(qr.tick(1.0) == "", "الانتهاء مبيتكررش")
	qr.begin_turn()
	qr.stop_turn()
	check(qr.tick(99.0) == "", "المؤقّت الواقف مبيخلصش")
	check(GameModes.quick_round_config("free4", 8)["turn_seconds"] == 8, "اختصار إعدادات الجولة السريعة")
	check(GameModes.quick_round_config("nope").is_empty(), "وضع أساسي غير معروف مرفوض")

	## التلميح (معتمد) — محركات وهمية للاختبار
	var hp := HintProvider.new()
	var hint := hp.request_hint(FakeLegalEngine.new(), 0)
	check(hint["available"] and hint["tile"] == [6, 5], "التلميح يقترح أعلى ورقة قابلة للعب")
	check(hint["auto_play"] == false, "التلميح ميلعبش تلقائيًا")
	check(hint["source"] == "fallback_ranking", "من غير suggest_move بيقع على legal_moves")
	var hint2 := HintProvider.new().request_hint(FakeSuggestEngine.new(), 1)
	check(hint2["tile"] == [2, 2] and hint2["side"] == "left", "اقتراح المحرك بيعدي زي ما هو")
	check(hint2["source"] == "engine", "مصدر التلميح: المحرك")
	var hint3 := HintProvider.new().request_hint(FakeNoMovesEngine.new(), 0)
	check(not hint3["available"] and hint3["reason"] == "no_legal_moves", "مفيش ورق قابل للعب: مفيش تلميح مخترع")
	var hp_limited := HintProvider.new()
	hp_limited.max_hints_per_round = 1
	hp_limited.request_hint(FakeLegalEngine.new(), 0)
	check(not hp_limited.request_hint(FakeLegalEngine.new(), 0)["available"], "حد التلميحات بيتحترم")
	hp_limited.reset_round()
	check(hp_limited.request_hint(FakeLegalEngine.new(), 0)["available"], "الحد بيتصفر مع جولة جديدة")
	check(tr.request_hint(FakeLegalEngine.new(), 0)["available"], "تلميح التدريب شغال")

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


## محركات وهمية لاختبار واجهة التلميح بس.
class FakeLegalEngine:
	extends RefCounted
	func legal_moves(_seat: int) -> Array:
		return [[1, 0], {"tile": [6, 5], "side": "right"}, [3, 3]]

class FakeSuggestEngine:
	extends RefCounted
	func suggest_move(_seat: int) -> Dictionary:
		return {"tile": [2, 2], "side": "left"}

class FakeNoMovesEngine:
	extends RefCounted
	func legal_moves(_seat: int) -> Array:
		return []
