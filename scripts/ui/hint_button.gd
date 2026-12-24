## ضومنة — Phase 5 (رقم 3): زرار التلميح في الواجهة (معتمد من إسلام)
## الزرار بيطلب اقتراح من HintProvider ويبعته بإشارة hint_shown عشان
## الواجهة تبرز الورقة المقترحة. الزرار ميلعبش الورقة ولا يغير حالة
## اللعب — اللاعب هو اللي يقرر يلعبها أو يلعب غيرها.

class_name HintButton
extends Button

signal hint_shown(hint: Dictionary)

var _provider: HintProvider = null
var _engine: Object = null
var _seat: int = -1

func _ready() -> void:
	text = "تلميح"
	pressed.connect(_on_pressed)

## ربط الزرار بمحرك Phase 1 وكرسي اللاعب. provider اختياري:
## لو مش متبعت، الزرار يعمل واحد خاص بيه (عدّاد التلميحات عنده).
func bind(engine: Object, seat: int, provider: HintProvider = null) -> void:
	_engine = engine
	_seat = seat
	_provider = provider if provider != null else HintProvider.new()

func _on_pressed() -> void:
	if _provider == null or _engine == null or _seat < 0:
		hint_shown.emit({"available": false, "tile": [], "side": "",
				"source": "", "reason": "not_bound", "auto_play": false})
		return
	hint_shown.emit(_provider.request_hint(_engine, _seat))
