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

print("\n" + ("ALL MIRROR TESTS PASSED" if not FAIL else f"FAILURES: {FAIL}"))
sys.exit(1 if FAIL else 0)
