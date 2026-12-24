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
	check(GameModes.hint_config()["max_hints_per_match"] == 3 \
			and GameModes.hint_config("training")["max_hints_per_match"] == -1 \
			and GameModes.hint_config("training")["hint_unlimited"],
			"حد التلميحات 3 في الماتش والتدريب من غير حد (4050)")
	check(GameModes.get_mode("training")["bet_policy"] == "none", "التدريب من غير رهان")
	## قرارات إسلام 3954
	var pp_mode: Dictionary = GameModes.get_mode("pass_and_play")
	check(pp_mode["bet_policy"] == "none" and pp_mode["bet_amount"] == 0 \
			and pp_mode["affects_wallet"] == false and pp_mode["fun_only"],
			"Pass&Play للمتعة بس من غير رهان على الرصيد (3954)")
	var cup_mode: Dictionary = GameModes.get_mode("coffee_cup")
	check(cup_mode["match_target"] == 101, "كأس القهوة هدف ثابت 101 (3954)")
	check(cup_mode["bet_sequence"] == [50, 100, 200, 400] \
			and cup_mode["bet_by_round"]["final"] == 400 \
			and not cup_mode.has("bet_multiplier_by_round"),
			"رهان الكأس تسلسل ثابت 50/100/200 والنهائي 400 (4050)")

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
	## كسر تعادل أتقل ورقة (اعتماد إسلام النهائي 4050): صاحب أكبر
	## طرف أعلى يفتح — (6-3) قبل (5-4) — ومفيش seat=-1 معلّق.
	var tie_open := ModeSession.opener_for_round(0, {}, [[[5, 4]], [[6, 3]]])
	check(tie_open["seat"] == 1 and tie_open["forced_tile"] == [6, 3],
			"كسر تعادل أتقل ورقة: (6-3) تلعب قبل (5-4) (4050)")
	var tie_open2 := ModeSession.opener_for_round(0, {}, [[[6, 3]], [[5, 4]]])
	check(tie_open2["seat"] == 0 and tie_open2["forced_tile"] == [6, 3],
			"كسر التعادل لأكبر طرف أعلى مهما كان ترتيب الكراسي (4050)")
	## «الدوش في البنك» (4050): صاحب أعلى دبل متوزّع يفتح.
	var bank_open := ModeSession.opener_for_round(0, {}, [[[5, 5]], [[6, 5]]])
	check(bank_open["seat"] == 0 and bank_open["free_choice"] \
			and bank_open["reason"] == "first_round_dush_in_bank_highest_double",
			"الدوش في البنك: صاحب أعلى دبل متوزّع يفتح (4050)")
	check(ModeSession.opener_for_round(0, {},
			[[[4, 4]], [[5, 5], [6, 1]]])["seat"] == 1,
			"الدوش في البنك: الأعلى دبلًا يكسب الأقل (4050)")
	check(ModeSession.opener_for_round(1, {"type": "block_tie"},
			[[[6, 5]], [[3, 3]]])["seat"] == 1,
			"تعادل قفلة والدوش في البنك: صاحب أعلى دبل يفتح (4050)")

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
	## إصلاح 4038: فائز فاضي قبل تحديد طرفي النهائي مرفوض
	## (الفاضي كان بيطابق الفاضي ويرجع true)، والبطل يفضل فاضي.
	check(not cup.record_result("final", "") and cup.champion == "" \
			and not cup.record_result("sf1", ""),
			"فائز فاضي مرفوض والنهائي قبل طرفيه مبيتسجلش (4038)")
	check(cup.record_result("sf1", "إسلام"), "تسجيل نص نهائي")
	check(not cup.record_result("sf1", "الواد سيد"), "النتيجة مبتتغيرش")
	check(cup.record_result("sf2", "المعلم حنفي"), "نص النهائي التاني")
	check(cup.next_match()["id"] == "final", "النهائي بقى جاهز")
	check(cup.record_result("final", "إسلام") and cup.champion == "إسلام", "البطل")
	check(cup.is_eliminated("الواد سيد"), "الخسران بره")
	check(cup.get_match("sf1")["target"] == 101 \
			and cup.get_match("final")["target"] == 101,
			"كل ماتشات الكأس هدفها 101 ثابت (3954)")
	check(cup.bet_for_match("sf1") == 50 and cup.bet_for_match("sf2") == 50 \
			and cup.bet_for_match("final") == 400,
			"رهان الكأس: نص النهائي من 50 والنهائي ثابت 400 (4050)")
	check(cup.bet_for_match_round("sf1", 0) == 50 \
			and cup.bet_for_match_round("sf1", 1) == 100 \
			and cup.bet_for_match_round("sf1", 2) == 200 \
			and cup.bet_for_match_round("sf1", 3) == 400 \
			and cup.bet_for_match_round("final", 0) == 400,
			"تسلسل رهان الكأس 50 ثم 100 ثم 200 والنهائي 400 (4050)")
	var cup_old := CoffeeCup.new()
	cup_old.from_dict({"entrants": [], "champion": "",
			"match_targets": [51, 101],
			"matches": [{"id": "sf1", "round": "semi", "home": "أ",
					"away": "ب", "winner": "", "target": 51}]})
	check(cup_old.get_match("sf1")["target"] == 101,
			"حفظ قديم بهدف 51 بيتصحح لـ101 (3954)")
	check(cup_old.get_match("sf1")["bet_amount"] == 50 \
			and not cup_old.get_match("sf1").has("bet_multiplier"),
			"حفظ قديم بمضاعف رهان بيتصحح للتسلسل الثابت (4050)")

	## التدريب
	var tr := TrainingMode.new()
	check(tr.setup("عم رمضان", 2), "تدريب setup")
	check(not tr.setup("غريب", 1), "خصم غير معتمد مرفوض")
	check(tr.round_config()["bet_amount"] == 0, "رهان التدريب صفر")
	check(tr.round_config()["hint_enabled"] == true, "التلميح متاح في التدريب")
	check(tr.round_config()["max_hints_per_match"] == -1 \
			and tr.round_config()["hint_unlimited"],
			"تلميحات التدريب من غير حد (4050)")

	## الجولة السريعة (اعتماد إسلام النهائي 4050): جولة واحدة حاسمة
	## برهان ثابت صغير، مؤقّت 30 ثانية، والانتهاء لعب تلقائي لأي
	## ورقة صالحة.
	var qr := QuickRound.new()
	check(qr.setup("pairs"), "جولة سريعة فوق الزوجي")
	check(qr.round_config()["turn_seconds"] == 30, "مؤقّت الجولة السريعة 30 ثانية (4050)")
	check(qr.round_config()["rounds_per_match"] == 1 \
			and qr.round_config()["single_decisive_round"],
			"الجولة السريعة جولة واحدة حاسمة (4050)")
	check(qr.round_config()["bet_amount"] == 50 \
			and qr.round_config()["bet_policy"] == "fixed_small_once",
			"رهان الجولة السريعة ثابت صغير 50 (4050)")
	check(qr.round_config()["timeout_policy"] == "auto_play_any_legal_tile" \
			and qr.round_config()["timeout_auto_play"],
			"انتهاء مؤقّت الجولة السريعة لعب تلقائي (4050)")
	check(qr.round_config()["hint_enabled"] \
			and qr.round_config()["max_hints_per_match"] == 3,
			"التلميح متاح في الجولة السريعة بحد 3 في الماتش (4050)")
	check(not qr.setup("quick_round"), "مفيش جولة سريعة فوق جولة سريعة")
	check(not qr.setup("pairs", 10), "مؤقّت غير الـ30 ثانية المعتمدة مرفوض (4050)")
	check(not qr.setup("training"), "مفيش جولة سريعة برهان فوق التدريب")
	check(qr.setup("threes", 30), "جولة سريعة فوق الثلاثي بمؤقّت 30")
	qr.begin_turn()
	check(qr.tick(5.0) == "" and qr.remaining_seconds() == 25.0, "المؤقّت بينقص")
	check(qr.tick(25.0) == "timeout", "انتهاء الـ30 ثانية بيبلّغ مرة")
	check(qr.tick(1.0) == "", "الانتهاء مبيتكررش")
	var timeout_move := qr.timeout_move(FakeLegalEngine.new(), 0)
	check(timeout_move["action"] == "auto_play" \
			and timeout_move["tile"] == [1, 0] and timeout_move["auto_play"],
			"انتهاء المؤقّت يلعب تلقائيًا أي ورقة صالحة (4050)")
	check(qr.timeout_move(FakeNoMovesEngine.new(), 0)["action"] == "no_legal_tile",
			"انتهاء المؤقّت من غير ورقة صالحة مبيخترعش حركة")
	qr.begin_turn()
	qr.stop_turn()
	check(qr.tick(99.0) == "", "المؤقّت الواقف مبيخلصش")
	check(GameModes.quick_round_config("free4")["turn_seconds"] == 30 \
			and GameModes.quick_round_config("free4")["bet_amount"] == 50 \
			and GameModes.quick_round_config("free4")["rounds_per_match"] == 1,
			"اختصار إعدادات الجولة السريعة باعتماد 4050")
	check(GameModes.quick_round_config("free4", 8).is_empty(), "مؤقّت غير 30 مرفوض في الاختصار (4050)")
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
	## حد التلميحات المعتمد (4050): 3 في الماتش كله، مش في الجولة.
	var hp_match := HintProvider.new()
	var first_three := true
	for i in range(3):
		first_three = first_three \
				and hp_match.request_hint(FakeLegalEngine.new(), 0)["available"]
	check(first_three, "أول 3 تلميحات في الماتش متاحة (4050)")
	check(not hp_match.request_hint(FakeLegalEngine.new(), 0)["available"],
			"التلميح الرابع في الماتش مرفوض (4050)")
	hp_match.reset_round()
	check(not hp_match.request_hint(FakeLegalEngine.new(), 0)["available"],
			"بداية جولة جديدة مبتجددش حد تلميحات الماتش (4050)")
	hp_match.reset_match()
	check(hp_match.request_hint(FakeLegalEngine.new(), 0)["available"],
			"حد التلميحات بيتصفر مع ماتش جديد (4050)")
	var training_hints := true
	for i in range(4):
		training_hints = training_hints \
				and tr.request_hint(FakeLegalEngine.new(), 0)["available"]
	check(training_hints, "تلميحات التدريب من غير حد: الرابع متاح (4050)")
	## إصلاح 4038: الدبل مبيزوّدش نقط على المجموع؛ بيكسر التعادل بس
	## عند تساوي المجموع فعلًا.
	check(HintProvider._best_of([[3, 3], [6, 1]])["tile"] == [6, 1],
			"الدبل مبيعدّيش ورقة مجموعها أعلى: [6,1] تكسب [3,3] (4038)")
	check(HintProvider._best_of([[4, 2], [3, 3]])["tile"] == [3, 3] \
			and HintProvider._best_of([[6, 0], [3, 3]])["tile"] == [3, 3],
			"عند تساوي المجموع الدبل يكسر التعادل (4038)")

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
