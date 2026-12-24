#!/usr/bin/env python3
"""مرآة بايثون لمنطق Phase 5 النقي — للتحقق هنا لعدم وجود Godot على الجهاز.
الاختبار الرسمي هو test_phase5.gd ويتشغل في Godot بعد الدمج.
الأسماء منقولة من tiles.gd في الريبو (Phase 1) للتحقق من اكتمال الـ28."""
import sys

FAIL = []
def check(cond, label):
    print(("PASS: " if cond else "FAIL: ") + label)
    if not cond:
        FAIL.append(label)

# --- GameModes: مجموع الورق 28 ---
modes = {
    "threes": (3, 9, 0, 1),   # لعيبة، توزيع، بنك، مستبعد (البلاطة)
    "free4": (4, 7, 0, 0),
    "pairs": (4, 7, 0, 0),
    "singles_ref": (2, 7, 14, 0),
}
for mid, (p, d, bone, excl) in modes.items():
    check(p * d + bone + excl == 28, f"{mid}: مجموع الورق 28")

# --- ModeSession: الفتح ---
def dush_holder(hands):
    for seat, hand in enumerate(hands):
        if [6, 6] in hand:
            return seat
    return -1

def opener(round_index, prev, hands):
    if round_index == 0:
        return dush_holder(hands)
    if prev.get("type") in ("win", "pairs_win"):
        return prev["winner_seat"]
    if prev.get("type") == "block_tie":
        return dush_holder(hands)
    return -1

hands = [[[6, 5]], [[6, 6], [0, 1]], [[3, 3]]]
check(dush_holder(hands) == 1, "صاحب الدوش")
check(opener(0, {}, hands) == 1, "أول جولة: صاحب الدوش")
check(opener(1, {"type": "win", "winner_seat": 2}, hands) == 2, "الكسبان يفتح")
check(opener(1, {"type": "block_tie"}, hands) == 1, "تعادل قفلة: صاحب الدوش")
check(dush_holder([[[1, 0]], [[2, 2]]]) == -1, "دوش مش متوزع = -1")

# --- 3954 + اعتمادات إسلام النهائية 4050: الفتح من غير دوش ---
def any_double(hands):
    return any(t[0] == t[1] for hand in hands for t in hand)
def highest_double_opener(hands):
    best_seat, best_value, best_tile = -1, -1, None
    for seat, hand in enumerate(hands):
        for t in hand:
            if t[0] == t[1] and t[0] > best_value:
                best_seat, best_value, best_tile = seat, t[0], list(t)
    return best_seat, best_tile
def heaviest_opener(hands):
    # المجموع أولًا، وكسر التعادل لصاحب أكبر طرف أعلى: (6-3) قبل (5-4)
    best_key, best = (-1, -1), (-1, None)
    for seat, hand in enumerate(hands):
        for t in hand:
            key = (sum(t), max(t))
            if key > best_key: best_key, best = key, (seat, list(t))
    return best
def first_opener(hands):
    d = dush_holder(hands)
    if d >= 0: return (d, None, True)
    seat, tile = highest_double_opener(hands)  # الدوش في البنك (4050)
    if seat >= 0: return (seat, tile, True)
    seat, tile = heaviest_opener(hands)        # مفيش دبل خالص
    return (seat, tile, False)
check(first_opener([[[6, 5], [1, 0]], [[6, 4], [2, 1]]]) == (0, [6, 5], False),
      "مفيش دبل: صاحب أتقل ورقة يفتح بيها (3954)")
check(first_opener([[[5, 4]], [[6, 3]]]) == (1, [6, 3], False),
      "كسر تعادل أتقل ورقة: (6-3) تلعب قبل (5-4) (4050)")
check(first_opener([[[6, 3]], [[5, 4]]]) == (0, [6, 3], False),
      "كسر التعادل لأكبر طرف أعلى مهما كان ترتيب الكراسي (4050)")
check(first_opener([[[5, 5]], [[6, 5]]]) == (0, [5, 5], True),
      "الدوش في البنك: صاحب أعلى دبل متوزّع يفتح (4050)")
check(first_opener([[[4, 4]], [[5, 5], [6, 1]]])[0] == 1,
      "الدوش في البنك: الأعلى دبلًا يكسب الأقل (4050)")

# --- Pass & Play ---
class PP:
    def __init__(self, names):
        assert 2 <= len(names) <= 4
        self.names, self.cur, self.playing = names, -1, False
    def begin(self, seat): self.cur, self.playing = seat, False
    def confirm(self):
        if self.playing or self.cur < 0: return False
        self.playing = True; return True
    def visible(self): return self.cur if self.playing else -1

pp = PP(["أحمد", "سارة"])
pp.begin(0)
check(pp.visible() == -1, "شاشة التسليم مخفية الورق")
check(pp.confirm() and pp.visible() == 0, "بعد التأكيد الورق لصاحبه")
pp.begin(1)
check(pp.visible() == -1, "نهاية الدور تخفي فورًا")
# قرار إسلام 3954: Pass&Play للمتعة بس
pp_config = {"bet_amount": 0, "affects_wallet": False, "affects_rank": False, "fun_only": True}
check(pp_config["bet_amount"] == 0 and not pp_config["affects_wallet"] and pp_config["fun_only"],
      "Pass&Play للمتعة بس من غير رهان على الرصيد (3954)")

# --- Coffee Cup ---
class Cup:
    def __init__(self, player):
        self.matches = {
            "sf1": [player, "الواد سيد", ""], "sf2": ["عم رمضان", "المعلم حنفي", ""],
            "final": ["", "", ""]}
        self.champion = ""
    def record(self, mid, winner):
        m = self.matches.get(mid)
        # إصلاح 4038: فائز فاضي أو طرفا الماتش مش متحددين = مرفوض
        if not m or m[2] or not winner or not m[0] or not m[1] \
                or winner not in (m[0], m[1]):
            return False
        m[2] = winner
        if mid == "sf1": self.matches["final"][0] = winner
        elif mid == "sf2": self.matches["final"][1] = winner
        else: self.champion = winner
        return True

# 3954: هدف ثابت 101 — واعتماد 4050: رهان الكأس تسلسل ثابت
# 50 ثم 100 ثم 200 والنهائي 400، بدل أي مضاعف ×1/×2.
MATCH_TARGET = 101
BET_SEQUENCE = [50, 100, 200, 400]
BET_BY_ROUND = {"semi": 50, "final": 400}
def bet_for_match_round(round_name, round_index):
    if round_name == "final": return 400
    return BET_SEQUENCE[max(0, min(round_index, len(BET_SEQUENCE) - 1))]
check([MATCH_TARGET, MATCH_TARGET] == [101, 101], "كأس القهوة هدف ثابت 101 (3954)")
check(BET_SEQUENCE == [50, 100, 200, 400] and BET_BY_ROUND["final"] == 400,
      "رهان الكأس تسلسل ثابت 50/100/200 والنهائي 400 (4050)")
check([bet_for_match_round("semi", i) for i in range(4)] == [50, 100, 200, 400]
      and bet_for_match_round("final", 0) == 400,
      "تصعيد رهان الكأس جولة ورا جولة والنهائي ثابت 400 (4050)")

cup = Cup("إسلام")
check(not cup.record("final", "إسلام"), "النهائي قبل طرفيه مرفوض")
check(not cup.record("final", "") and cup.champion == ""
      and not cup.record("sf1", ""),
      "فائز فاضي مرفوض والنهائي قبل طرفيه مبيتسجلش (4038)")
check(cup.record("sf1", "إسلام"), "نص نهائي 1")
check(not cup.record("sf1", "الواد سيد"), "النتيجة مبتتغيرش")
check(cup.record("sf2", "المعلم حنفي"), "نص نهائي 2")
check(cup.matches["final"][:2] == ["إسلام", "المعلم حنفي"], "طرفا النهائي")
check(cup.record("final", "إسلام") and cup.champion == "إسلام", "البطل")

# --- أسماء الورق الـ28 (من tiles.gd) ---
names = ["البلاطة","ياك الأبيض","الهابيك","دو الأبيض","دو الياك","الدبارة",
 "ثه الأبيض","ثه الياك","ثه الدو","الدوسة","جهار الأبيض","جهار الياك","جهار الدو",
 "جهار الثه","الدورجي","بيش الأبيض","بيش الياك","بيش الدو","بيش الثه","بيش الجهار",
 "الدبش","شيش الأبيض","شيش الياك","شيش الدو","شيش الثه","شيش الجهار","شيش البيش","الدوش"]
check(len(names) == 28 and len(set(names)) == 28, "28 اسم مختلف")
pairs = {(a, b) for a in range(7) for b in range(a + 1)}
check(len(pairs) == 28, "28 تركيبة ورق")

# --- pip layout ---
pip_counts = [0, 1, 2, 3, 4, 5, 6]
check(all(pip_counts[v] == v for v in range(7)), "عدد النقط = الرقم")

# --- الجولة السريعة (اعتماد إسلام النهائي 4050): جولة واحدة حاسمة
# برهان ثابت صغير، مؤقّت 30 ثانية، والانتهاء لعب تلقائي لأي ورقة صالحة.
# رقم الرهان 50 تنفيذي معلن: الكود القديم مكانش فيه رقم ثابت لها. ---
class QuickRound:
    TURN_SECONDS, ROUNDS_PER_MATCH, FIXED_BET = 30, 1, 50
    TIMEOUT_POLICY = "auto_play_any_legal_tile"
    AVAILABLE = {"threes", "free4", "pairs", "pass_and_play", "coffee_cup", "training", "quick_round"}
    def setup(self, base, seconds=TURN_SECONDS):
        if base == "quick_round" or base not in self.AVAILABLE: return False
        if base in ("training", "pass_and_play", "coffee_cup"): return False
        if seconds != self.TURN_SECONDS: return False
        self.base, self.seconds = base, seconds
        self.remaining, self.running, self.fired = 0.0, False, False
        return True
    def config(self):
        return {"turn_seconds": self.TURN_SECONDS,
                "rounds_per_match": self.ROUNDS_PER_MATCH,
                "single_decisive_round": True,
                "bet_amount": self.FIXED_BET,
                "bet_policy": "fixed_small_once",
                "timeout_policy": self.TIMEOUT_POLICY,
                "timeout_auto_play": True, "max_hints_per_match": 3}
    def begin(self): self.remaining, self.running, self.fired = float(self.seconds), True, False
    def stop(self): self.running = False
    def tick(self, delta):
        if not self.running or self.fired or delta <= 0: return ""
        self.remaining -= delta
        if self.remaining <= 0:
            self.remaining, self.running, self.fired = 0.0, False, True
            return "timeout"
        return ""
    def timeout_move(self, engine, seat):
        # لعب تلقائي لأي ورقة صالحة: أول ورقة من legal_moves
        if not hasattr(engine, "legal_moves"):
            return {"action": "no_legal_tile", "tile": [], "auto_play": False}
        for move in engine.legal_moves(seat):
            tile = move.get("tile", []) if isinstance(move, dict) else move
            if isinstance(tile, list) and len(tile) == 2:
                return {"action": "auto_play", "tile": list(tile), "auto_play": True}
        return {"action": "no_legal_tile", "tile": [], "auto_play": False}

qr = QuickRound()
check(qr.setup("pairs") and qr.seconds == 30, "جولة سريعة: مؤقّت 30 ثانية (4050)")
check(qr.config()["rounds_per_match"] == 1 and qr.config()["single_decisive_round"],
      "الجولة السريعة جولة واحدة حاسمة (4050)")
check(qr.config()["bet_amount"] == 50 and qr.config()["bet_policy"] == "fixed_small_once",
      "رهان الجولة السريعة ثابت صغير 50 (4050)")
check(qr.config()["timeout_policy"] == "auto_play_any_legal_tile"
      and qr.config()["timeout_auto_play"],
      "انتهاء مؤقّت الجولة السريعة لعب تلقائي (4050)")
check(not qr.setup("quick_round"), "مفيش سريعة فوق سريعة")
check(not qr.setup("pairs", 10), "مؤقّت غير الـ30 ثانية المعتمدة مرفوض (4050)")
check(not qr.setup("training"), "مفيش جولة سريعة برهان فوق التدريب")
check(qr.setup("threes", 30), "جولة سريعة فوق الثلاثي بمؤقّت 30")
qr.begin()
check(qr.tick(5) == "" and qr.remaining == 25.0, "المؤقّت بينقص")
check(qr.tick(25) == "timeout" and qr.tick(1) == "", "انتهاء الـ30 ثانية مرة واحدة بس")
qr.begin(); qr.stop()
check(qr.tick(99) == "", "المؤقّت الواقف مبيخلصش")

# --- التلميح (معتمد): اقتراح بس، مفيش لعب تلقائي ---
def normalize(move):
    if isinstance(move, dict):
        t = move.get("tile", [])
        return {"tile": list(t), "side": move.get("side", "")} if len(t) == 2 else {}
    if isinstance(move, list) and len(move) == 2 and not isinstance(move[0], list):
        return {"tile": list(move), "side": ""}
    return {}

def best_of(moves):
    # إصلاح 4038: المجموع أولًا، والدبل كاسر تعادل بس عند تساوي المجموع
    best, best_sum, best_double = {}, -1, False
    for m in moves:
        n = normalize(m)
        if not n: continue
        tile_sum = sum(n["tile"])
        is_double = n["tile"][0] == n["tile"][1]
        if tile_sum > best_sum or (tile_sum == best_sum and is_double
                                   and not best_double):
            best, best_sum, best_double = n, tile_sum, is_double
    return best

class Hint:
    # اعتماد 4050: الحد 3 في الماتش، والتدريب من غير حد (-1)
    def __init__(self, max_hints=3): self.max_hints, self.used = max_hints, 0
    def reset_round(self): pass  # الحد على الماتش، الجولة مبتجددوش
    def reset_match(self): self.used = 0
    def request(self, engine, seat):
        if self.max_hints >= 0 and self.used >= self.max_hints:
            return {"available": False, "reason": "hint_limit_reached", "auto_play": False}
        if hasattr(engine, "suggest_move"):
            sug, source = normalize(engine.suggest_move(seat)), "engine"
        elif hasattr(engine, "legal_moves"):
            sug, source = best_of(engine.legal_moves(seat)), "fallback_ranking"
        else:
            return {"available": False, "reason": "engine_has_no_move_api", "auto_play": False}
        if not sug:
            return {"available": False, "reason": "no_legal_moves", "auto_play": False}
        self.used += 1
        return {"available": True, "tile": sug["tile"], "side": sug["side"],
                "source": source, "auto_play": False}

class FakeLegal:
    def legal_moves(self, seat): return [[1, 0], {"tile": [6, 5], "side": "right"}, [3, 3]]
class FakeSuggest:
    def suggest_move(self, seat): return {"tile": [2, 2], "side": "left"}
class FakeNone:
    def legal_moves(self, seat): return []

h = Hint().request(FakeLegal(), 0)
check(h["available"] and h["tile"] == [6, 5] and h["side"] == "right", "التلميح: أعلى ورقة قابلة للعب")
check(h["auto_play"] is False and h["source"] == "fallback_ranking", "تلميح من غير لعب تلقائي")
h2 = Hint().request(FakeSuggest(), 1)
check(h2["tile"] == [2, 2] and h2["source"] == "engine", "اقتراح المحرك بيعدي زي ما هو")
check(Hint().request(FakeNone(), 0)["reason"] == "no_legal_moves", "مفيش حركة: مفيش تلميح مخترع")
hl = Hint()
check(all(hl.request(FakeLegal(), 0)["available"] for _ in range(3)),
      "أول 3 تلميحات في الماتش متاحة (4050)")
check(not hl.request(FakeLegal(), 0)["available"],
      "التلميح الرابع في الماتش مرفوض (4050)")
hl.reset_round()
check(not hl.request(FakeLegal(), 0)["available"],
      "بداية جولة جديدة مبتجددش حد تلميحات الماتش (4050)")
hl.reset_match()
check(hl.request(FakeLegal(), 0)["available"],
      "حد التلميحات بيتصفر مع ماتش جديد (4050)")
ht = Hint(max_hints=-1)  # التدريب
check(all(ht.request(FakeLegal(), 0)["available"] for _ in range(4)),
      "تلميحات التدريب من غير حد: الرابع متاح (4050)")
check(qr.timeout_move(FakeLegal(), 0) == {"action": "auto_play", "tile": [1, 0], "auto_play": True},
      "انتهاء المؤقّت يلعب تلقائيًا أي ورقة صالحة (4050)")
check(qr.timeout_move(FakeNone(), 0)["action"] == "no_legal_tile",
      "انتهاء المؤقّت من غير ورقة صالحة مبيخترعش حركة")
check(best_of([[3, 3], [6, 1]])["tile"] == [6, 1],
      "الدبل مبيعدّيش ورقة مجموعها أعلى: [6,1] تكسب [3,3] (4038)")
check(best_of([[4, 2], [3, 3]])["tile"] == [3, 3]
      and best_of([[6, 0], [3, 3]])["tile"] == [3, 3],
      "عند تساوي المجموع الدبل يكسر التعادل (4038)")

print("\n" + ("ALL MIRROR TESTS PASSED" if not FAIL else f"FAILURES: {FAIL}"))
sys.exit(1 if FAIL else 0)
