## ضومنة — Phase 5 (رقم 3): طبقة الربط بين أوضاع اللعب ومحرك Phase 1
## دي مش محرك موازي: دي دوال نقية بتاخد بيانات الأيادي من المحرك
## وترجع قرارات الوضع (مين يفتح، مين شريك مين)، وواجهة المحرك المطلوبة
## مكتوبة صراحة في required_engine_methods() عشان المدير يدمج على أساسها.
##
## قاعدة الفتح المصححة (قرار إسلام):
## - الجولة الأولى: صاحب الدوش يبدأ، وحر يلعب أي ورقة (مش لازم الدوش نفسه).
## - اللي كسب جولة يفتح اللي بعدها بأي ورقة.
## - تعادل القفلة: محدش ياخد نقط، والجولة اللي بعدها يبدأها صاحب الدوش.
## - قرار إسلام (3954): لو مفيش أي دبل متوزع في أول جولة، صاحب أتقل
##   ورقة بالنقط يفتح بيها نفسها — مفيش إعادة توزيع.
## - اعتمادات إسلام النهائية (رسالة المدير 4050): كسر تعادل أتقل ورقة
##   لصاحب أكبر طرف أعلى — (6-3) تلعب قبل (5-4) — ومفيش seat=-1 معلّق.
##   و«الدوش في البنك»: صاحب أعلى دبل متوزّع يفتح، ولو مفيش دبل خالص
##   صاحب أتقل ورقة بقاعدة كسر التعادل دي.
## ملحوظة دمج: find_opener() الحالية في domino_engine.gd لسه على القاعدة
## القديمة (أعلى دبل) — لازم تتظبط على القاعدة دي في Phase 1.

class_name ModeSession
extends RefCounted

const DUSH := [6, 6]

## الواجهة اللي Phase 5 محتاجاها من المحرك. validate_engine بترجع الناقص.
static func required_engine_methods() -> Array:
	return [
		"new_round",      ## خلط عشوائي حقيقي + توزيع حسب الوضع
		"legal_moves",    ## الورق القابل للعب على الطرفين
		"hand_pips",      ## مجموع نقط إيد
		"score_round_winner",
		"score_block",    ## لازم ترجع صاحب أقل إيد كمان في الزوجي (شوف تحت)
	]

## واجهة اختيارية للتلميح المعتمد: لو المحرك عنده suggest_move أو
## best_move، HintProvider بيستخدمها؛ وإلا بيقع على legal_moves
## ويرتبها ترتيبًا محافظًا. غيابها مش بيكسر الدمج.
static func optional_engine_methods() -> Array:
	return ["suggest_move", "best_move"]

static func validate_engine(engine: Object) -> Array:
	var missing: Array = []
	for method_name in required_engine_methods():
		if not engine.has_method(method_name):
			missing.append(method_name)
	return missing

## مين معاه الدوش؟ بيرجع رقم الكرسي أو -1 لو مش في أي إيد
## (في الثلاثي والأربعة الدوش متوزع دايمًا؛ في الفردي ممكن يبقى في
## البنك — وساعتها opener_for_round() بيطبق اعتماد إسلام النهائي
## 4050: أعلى دبل متوزّع، وإلا أتقل ورقة بكسر تعادل أكبر طرف أعلى).
static func dush_holder(hands: Array) -> int:
	for seat in range(hands.size()):
		for tile in hands[seat]:
			if int(tile[0]) == 6 and int(tile[1]) == 6:
				return seat
	return -1

## هل فيه أي دبل متوزع في الأيادي؟
static func any_double_dealt(hands: Array) -> bool:
	for hand in hands:
		for tile in hand:
			if int(tile[0]) == int(tile[1]):
				return true
	return false

## صاحب أعلى دبل متوزّع (اعتماد إسلام النهائي 4050 لحالة «الدوش في
## البنك»). بيرجع {"seat": n, "tile": [a, a], "pips": 2a}، أو
## {"seat": -1, "reason": "no_double_dealt"} لو مفيش أي دبل متوزّع.
static func highest_double_opener(hands: Array) -> Dictionary:
	var best: Dictionary = {"seat": -1, "reason": "no_double_dealt"}
	var best_value := -1
	for seat in range(hands.size()):
		for tile in hands[seat]:
			if int(tile[0]) == int(tile[1]) and int(tile[0]) > best_value:
				best_value = int(tile[0])
				best = {"seat": seat,
						"tile": [int(tile[0]), int(tile[1])],
						"pips": int(tile[0]) + int(tile[1])}
	return best

## أتقل ورقة بالنقط وصاحبها (3954 + اعتماد 4050). المقارنة بالمجموع
## أولًا، وعند تساوي المجموع صاحب أكبر طرف أعلى يفتح: (6-3) قبل
## (5-4). بيرجع {"seat": n, "tile": [a, b], "pips": n, "high_end": n}.
## الورقة الواحدة مش بتتكرر في التوزيع الحقيقي، فالمجموع + أكبر طرف
## بيحسموا دايمًا ومفيش seat=-1 معلّق؛ seat=-1 بس لو مفيش ورق أصلًا.
static func heaviest_tile_opener(hands: Array) -> Dictionary:
	var best: Dictionary = {"seat": -1, "reason": "no_tiles_dealt"}
	var best_pips := -1
	var best_high := -1
	for seat in range(hands.size()):
		for tile in hands[seat]:
			var pips: int = int(tile[0]) + int(tile[1])
			var high_end: int = maxi(int(tile[0]), int(tile[1]))
			if pips > best_pips \
					or (pips == best_pips and high_end > best_high):
				best_pips = pips
				best_high = high_end
				best = {"seat": seat,
						"tile": [int(tile[0]), int(tile[1])],
						"pips": pips, "high_end": high_end}
	return best

## مين يفتح الجولة دي؟
## round_index: صفر للجولة الأولى.
## previous_result: {} في الأولى، وبعد كده واحد من:
##   {"type": "win", "winner_seat": n}        روّح أو كسب قفلة (فردي/ثلاثي/حر)
##   {"type": "block_tie"}                    تعادل قفلة
##   {"type": "pairs_win", "winner_seat": n}  زوجي: صاحب الإيد الكسبانة نفسه
## بيرجع {"seat": n, "free_choice": bool, "reason": "..."} (ومعاه
## "forced_tile" في حالة أتقل ورقة). الدوش في البنك محسوم باعتماد
## إسلام النهائي 4050: أعلى دبل متوزّع يفتح بحرية، ولو مفيش دبل خالص
## صاحب أتقل ورقة يفتح بيها وكسر التعادل لأكبر طرف أعلى.
static func opener_for_round(round_index: int, previous_result: Dictionary, hands: Array) -> Dictionary:
	if round_index == 0:
		var dush := dush_holder(hands)
		if dush >= 0:
			return {"seat": dush, "free_choice": true,
					"reason": "first_round_dush_holder"}
		## الدوش في البنك (اعتماد 4050): أعلى دبل متوزّع يفتح.
		var highest_double := highest_double_opener(hands)
		if int(highest_double["seat"]) >= 0:
			return {"seat": int(highest_double["seat"]),
					"free_choice": true,
					"opening_tile": highest_double["tile"],
					"reason": "first_round_dush_in_bank_highest_double"}
		## مفيش دبل خالص (3954 + 4050): صاحب أتقل ورقة يفتح بيها
		## نفسها، وكسر تعادل المجموع لأكبر طرف أعلى — مفيش إعادة توزيع.
		var heavy := heaviest_tile_opener(hands)
		return {"seat": int(heavy["seat"]), "free_choice": false,
				"forced_tile": heavy.get("tile", []),
				"reason": "first_round_no_double_heaviest_tile"}
	match String(previous_result.get("type", "")):
		"win", "pairs_win":
			return {"seat": int(previous_result.get("winner_seat", -1)),
					"free_choice": true, "reason": "previous_winner_opens"}
		"block_tie":
			var dush_seat := dush_holder(hands)
			if dush_seat >= 0:
				return {"seat": dush_seat, "free_choice": true,
						"reason": "block_tie_dush_holder_opens"}
			## الدوش في البنك (4050): أعلى دبل متوزّع، وإلا أتقل ورقة.
			var highest_double := highest_double_opener(hands)
			if int(highest_double["seat"]) >= 0:
				return {"seat": int(highest_double["seat"]),
						"free_choice": true,
						"opening_tile": highest_double["tile"],
						"reason": "block_tie_dush_in_bank_highest_double"}
			var heavy := heaviest_tile_opener(hands)
			return {"seat": int(heavy["seat"]), "free_choice": false,
					"forced_tile": heavy.get("tile", []),
					"reason": "block_tie_dush_in_bank_heaviest_tile"}
		_:
			return {"seat": -1, "free_choice": true, "reason": "unknown_previous_result"}

## الزوجي: فريق كل كرسي وشريكه (اللي قدامه).
static func team_of(seat: int) -> int:
	return seat % 2

static func partner_of(seat: int) -> int:
	return (seat + 2) % 4

## ترتيب اللعب حوالين الطرابيزة بدءًا من اللي فتح.
static func turn_order(opener_seat: int, player_count: int) -> Array:
	var order: Array = []
	for i in range(player_count):
		order.append((opener_seat + i) % player_count)
	return order
