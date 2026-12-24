## ضومنة — Phase 5 (رقم 3): طبقة الربط بين أوضاع اللعب ومحرك Phase 1
## دي مش محرك موازي: دي دوال نقية بتاخد بيانات الأيادي من المحرك
## وترجع قرارات الوضع (مين يفتح، مين شريك مين)، وواجهة المحرك المطلوبة
## مكتوبة صراحة في required_engine_methods() عشان المدير يدمج على أساسها.
##
## قاعدة الفتح المصححة (قرار إسلام):
## - الجولة الأولى: صاحب الدوش يبدأ، وحر يلعب أي ورقة (مش لازم الدوش نفسه).
## - اللي كسب جولة يفتح اللي بعدها بأي ورقة.
## - تعادل القفلة: محدش ياخد نقط، والجولة اللي بعدها يبدأها صاحب الدوش.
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

static func validate_engine(engine: Object) -> Array:
	var missing: Array = []
	for method_name in required_engine_methods():
		if not engine.has_method(method_name):
			missing.append(method_name)
	return missing

## مين معاه الدوش؟ بيرجع رقم الكرسي أو -1 لو مش في أي إيد
## (في الثلاثي والأربعة الدوش متوزع دايمًا؛ في الفردي ممكن يبقى في البنك —
## الحالة دي مش محسومة من إسلام، فبنرجع -1 والمدير يرفعها له بدل التخمين).
static func dush_holder(hands: Array) -> int:
	for seat in range(hands.size()):
		for tile in hands[seat]:
			if int(tile[0]) == 6 and int(tile[1]) == 6:
				return seat
	return -1

## مين يفتح الجولة دي؟
## round_index: صفر للجولة الأولى.
## previous_result: {} في الأولى، وبعد كده واحد من:
##   {"type": "win", "winner_seat": n}        روّح أو كسب قفلة (فردي/ثلاثي/حر)
##   {"type": "block_tie"}                    تعادل قفلة
##   {"type": "pairs_win", "winner_seat": n}  زوجي: صاحب الإيد الكسبانة نفسه
## بيرجع {"seat": n, "free_choice": true, "reason": "..."} أو seat=-1
## لو القرار محتاج حسم (دوش مش متوزع).
static func opener_for_round(round_index: int, previous_result: Dictionary, hands: Array) -> Dictionary:
	if round_index == 0:
		return {"seat": dush_holder(hands), "free_choice": true, "reason": "first_round_dush_holder"}
	match String(previous_result.get("type", "")):
		"win", "pairs_win":
			return {"seat": int(previous_result.get("winner_seat", -1)),
					"free_choice": true, "reason": "previous_winner_opens"}
		"block_tie":
			return {"seat": dush_holder(hands), "free_choice": true,
					"reason": "block_tie_dush_holder_opens"}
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
