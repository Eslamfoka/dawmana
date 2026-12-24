## ضومنة — Phase 5 (رقم 3): Pass & Play على نفس التليفون
## آلة حالات شاشة التسليم: الورق مخفي دايمًا إلا بعد ما اللاعب صاحب
## الدور يأكد إنه استلم التليفون. الواجهة (Phase 2/3) تسأل
## visible_hand_owner() قبل ما ترسم أي ورق: -1 يعني متعرضش ورق حد.
## قرار إسلام (3954): Pass&Play للمتعة بس — من غير رهان على الرصيد،
## ومبيأثرش على المحفظة ولا التصنيف.

class_name PassAndPlay
extends RefCounted

enum State { HANDOFF, PLAYING }

const BET_AMOUNT := 0
const AFFECTS_WALLET := false
const AFFECTS_RANK := false
const FUN_ONLY := true

var player_names: Array = [] ## 2..4 لعيبة بشر على نفس الجهاز
var current_seat: int = -1
var state: int = State.HANDOFF

func setup(names: Array) -> bool:
	if names.size() < 2 or names.size() > 4:
		return false
	player_names = names.duplicate()
	current_seat = -1
	state = State.HANDOFF
	return true

## بداية دور لاعب: شاشة تسليم، الورق مخفي.
func begin_turn(seat: int) -> void:
	current_seat = seat
	state = State.HANDOFF

## اللاعب أكد «أنا جاهز» — بس ساعتها ورقه يظهر.
func confirm_ready() -> bool:
	if state != State.HANDOFF or current_seat < 0:
		return false
	state = State.PLAYING
	return true

## نهاية الدور: اخفي الورق فورًا واعرض شاشة التسليم للي بعده.
func end_turn(next_seat: int) -> void:
	begin_turn(next_seat)

## مين ورقه معروض دلوقتي؟ -1 = محدش (شاشة التسليم).
func visible_hand_owner() -> int:
	return current_seat if state == State.PLAYING else -1

func handoff_message() -> String:
	if current_seat < 0 or current_seat >= player_names.size():
		return ""
	return "سلّم التليفون لـ%s — دوس «أنا جاهز» لما تستلمه" % player_names[current_seat]

## إعدادات الجولة للمحرك/نظام الرصيد: رهان صفر دايمًا (قرار 3954).
func round_config() -> Dictionary:
	return {"bet_amount": BET_AMOUNT, "affects_wallet": AFFECTS_WALLET,
			"affects_rank": AFFECTS_RANK, "fun_only": FUN_ONLY}

func to_dict() -> Dictionary:
	return {"player_names": player_names, "current_seat": current_seat, "state": state}

func from_dict(data: Dictionary) -> void:
	player_names = (data.get("player_names", []) as Array).duplicate()
	current_seat = int(data.get("current_seat", -1))
	## بعد الاسترجاع نرجع لشاشة التسليم دايمًا — الورق ميتعرضش من غير تأكيد.
	state = State.HANDOFF
