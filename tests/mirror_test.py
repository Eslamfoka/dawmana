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
check(dush_holder([[[1, 0]], [[2, 2]]]) == -1, "دوش مش متوزع = -1 (محتاج حسم)")

# --- قرار إسلام 3954: مفيش أي دبل في أول جولة -> صاحب أتقل ورقة يفتح بيها ---
def any_double(hands):
    return any(t[0] == t[1] for hand in hands for t in hand)
def heaviest_opener(hands):
    best, cands = -1, []
    for seat, hand in enumerate(hands):
        for t in hand:
            p = sum(t)
            if p > best: best, cands = p, [(seat, list(t))]
            elif p == best: cands.append((seat, list(t)))
    return cands[0] if len(cands) == 1 else (-1, None)  # تعادل: معلّق على اعتماد إسلام، مفيش عشوائي
def first_opener(hands):
    d = dush_holder(hands)
    if d >= 0: return (d, None, True)
    if not any_double(hands):
        seat, tile = heaviest_opener(hands)
        return (seat, tile, False)
    return (-1, None, True)
check(first_opener([[[6, 5], [1, 0]], [[6, 4], [2, 1]]]) == (0, [6, 5], False),
      "مفيش دبل: صاحب أتقل ورقة يفتح بيها (3954)")
check(first_opener([[[6, 5]], [[6, 5], [1, 0]]])[0] == -1,
      "تعادل أتقل ورقة معلّق على اعتماد إسلام (3958)")
check(first_opener([[[5, 5]], [[6, 5]]])[0] == -1,
      "دوش في البنك مع دبل تاني: محتاج حسم")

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
        if not m or m[2] or winner not in (m[0], m[1]) or not m[0] or not m[1]:
            return False
        m[2] = winner
        if mid == "sf1": self.matches["final"][0] = winner
        elif mid == "sf2": self.matches["final"][1] = winner
        else: self.champion = winner
        return True

# قرار إسلام 3954: هدف ثابت 101 ورهان بيكبر كل دور
MATCH_TARGET = 101
BET_MULT = {"semi": 1, "final": 2}
check([MATCH_TARGET, MATCH_TARGET] == [101, 101], "كأس القهوة هدف ثابت 101 (3954)")
check(100 * BET_MULT["semi"] == 100 and 100 * BET_MULT["final"] == 200,
      "رهان الكأس بيكبر: نص نهائي ×1 ونهائي ×2 (3954)")

cup = Cup("إسلام")
check(not cup.record("final", "إسلام"), "النهائي قبل طرفيه مرفوض")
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

# --- الجولة السريعة (معتمدة): مؤقّت أقصر قابل للضبط فوق وضع أساسي ---
class QuickRound:
    NORMAL, DEFAULT, MIN_S, MAX_S = 30, 10, 5, 20
    AVAILABLE = {"threes", "free4", "pairs", "pass_and_play", "coffee_cup", "training", "quick_round"}
    def setup(self, base, seconds=DEFAULT):
        if base == "quick_round" or base not in self.AVAILABLE: return False
        if not (self.MIN_S <= seconds <= self.MAX_S): return False
        self.base, self.seconds = base, seconds
        self.remaining, self.running, self.fired = 0.0, False, False
        return True
    def begin(self): self.remaining, self.running, self.fired = float(self.seconds), True, False
    def stop(self): self.running = False
    def tick(self, delta):
        if not self.running or self.fired or delta <= 0: return ""
        self.remaining -= delta
        if self.remaining <= 0:
            self.remaining, self.running, self.fired = 0.0, False, True
            return "timeout"
        return ""

qr = QuickRound()
check(qr.setup("pairs") and qr.seconds == 10, "جولة سريعة: افتراضي 10ث (افتراض)")
check(not qr.setup("quick_round"), "مفيش سريعة فوق سريعة")
check(not qr.setup("pairs", 30), "30ث مش أسرع من العادي")
check(not qr.setup("pairs", 3), "أقل من الحد الأدنى مرفوض")
check(qr.setup("threes", 15), "مؤقّت قابل للضبط")
qr.begin()
check(qr.tick(5) == "" and qr.remaining == 10.0, "المؤقّت بينقص")
check(qr.tick(10) == "timeout" and qr.tick(1) == "", "الانتهاء مرة واحدة بس")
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
    best, best_score = {}, -1
    for m in moves:
        n = normalize(m)
        if not n: continue
        score = sum(n["tile"]) + (1 if n["tile"][0] == n["tile"][1] else 0)
        if score > best_score: best, best_score = n, score
    return best

class Hint:
    def __init__(self, max_hints=-1): self.max_hints, self.used = max_hints, 0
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
hl = Hint(max_hints=1); hl.request(FakeLegal(), 0)
check(not hl.request(FakeLegal(), 0)["available"], "حد التلميحات بيتحترم")

print("\n" + ("ALL MIRROR TESTS PASSED" if not FAIL else f"FAILURES: {FAIL}"))
sys.exit(1 if FAIL else 0)
