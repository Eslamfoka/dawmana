## ضومنة — Dawmana
## محرك قواعد الدومينو المصري (المعتمد من إسلام 2026-12-24):
## - فردي: 7 ورقات + بنك 14، سحب لحد ما ييجي لعب، ولو البنك خلص «جلا».
## - تلاتة: 9 ورقات، البلاطة برّه، حساب عادي (اللي يروّح ياخد نقط الاتنين).
## - رباعي (فري/زوجي): 7 ورقات، مفيش بنك.
## - الافتتاح: أعلى دبل متوزع (الدوش ثم نزولًا).
## - القفلة: أقل إيد تاخد باقي النقط؛ وفي الزوجي على ورق لاعب واحد لوحده.
## - الدبل بالعرض، واللعب من الطرفين بس.
class_name DominoEngine
extends RefCounted

enum Mode { SINGLES, THREES, FREE4, PAIRS }

var mode: int = Mode.SINGLES
var hands: Array = []        # Array of Array of tiles, per player
var boneyard: Array = []     # البنك / الطرابيزة
var chain: Array = []        # الورق اللي على الطاولة بالترتيب
var left_end: int = -1
var right_end: int = -1
var scores: Array = []       # مجموع كل لاعب (وفي الزوجي: مجموع الفريق بيتجمع عند العرض)
var target: int = 101        # 51 / 101 / 151

func player_count() -> int:
	match mode:
		Mode.SINGLES: return 2
		Mode.THREES: return 3
		_: return 4

func deal_size() -> int:
	return 9 if mode == Mode.THREES else 7

## تجهيز جولة جديدة: خلط وتوزيع. seed لاختبارات قابلة للتكرار.
func new_round(seed_value: int = 0) -> void:
	var rng := RandomNumberGenerator.new()
	if seed_value != 0:
		rng.seed = seed_value
	else:
		rng.randomize()
	var deck: Array = []
	for t in Tiles.ALL:
		if mode == Mode.THREES and int(t[0]) == 0 and int(t[1]) == 0:
			continue  # البلاطة برّه في التلاتة
		deck.append([int(t[0]), int(t[1])])
	# Fisher-Yates
	for i in range(deck.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = deck[i]; deck[i] = deck[j]; deck[j] = tmp
	hands.clear()
	var n := player_count()
	var d := deal_size()
	for p in range(n):
		hands.append(deck.slice(p * d, (p + 1) * d))
	boneyard = deck.slice(n * d)
	chain.clear()
	left_end = -1
	right_end = -1

## مين يفتح؟ صاحب أعلى دبل متوزع. بيرجع [رقم اللاعب، الورقة] أو [] لو مفيش دبل خالص.
func find_opener() -> Array:
	for value in range(6, -1, -1):
		for p in range(hands.size()):
			for t in hands[p]:
				if int(t[0]) == value and int(t[1]) == value:
					return [p, t]
	return []

## الورق اللي يقدر يلعب على الطرفين الحاليين.
func legal_moves(hand: Array) -> Array:
	var out: Array = []
	if chain.is_empty():
		return hand.duplicate()
	for t in hand:
		if int(t[0]) == left_end or int(t[1]) == left_end or int(t[0]) == right_end or int(t[1]) == right_end:
			out.append(t)
	return out

func hand_pips(hand: Array) -> int:
	var s := 0
	for t in hand:
		s += Tiles.pips(t)
	return s

## حساب نهاية جولة عادية: الكسبان (روّح) بياخد مجموع نقط ورق الباقيين.
## بيرجع النقط اللي خدها الكسبان.
func score_round_winner(winner: int) -> int:
	var gained := 0
	for p in range(hands.size()):
		if p != winner:
			gained += hand_pips(hands[p])
	scores[winner] += gained
	return gained

## حساب القفلة:
## - فردي/تلاتة/فري: أقل إيد بتاخد مجموع أيادي الباقيين. تعادل = 0 ومحدش ياخد.
## - زوجي: بنقارن كل إيد لوحدها؛ فريق صاحب أقل إيد بياخد مجموع ورق الفريق التاني.
## بيرجع [الكسبان أو الفريق، النقط] أو [] لو تعادل.
func score_block() -> Array:
	if mode == Mode.PAIRS:
		var totals := [hand_pips(hands[0]), hand_pips(hands[1]), hand_pips(hands[2]), hand_pips(hands[3])]
		var lowest := totals.min()
		var owners := []
		for p in range(4):
			if totals[p] == lowest:
				owners.append(p % 2)  # فريق 0: لاعبين 0,2 — فريق 1: لاعبين 1,3
		if owners.size() != 1:
			return []
		var win_team: int = owners[0]
		var gained := 0
		for p in range(4):
			if p % 2 != win_team:
				gained += totals[p]
		return [win_team, gained]
	var totals2: Array = []
	for p in range(hands.size()):
		totals2.append(hand_pips(hands[p]))
	var lowest2: int = totals2.min()
	if totals2.count(lowest2) != 1:
		return []
	var winner2: int = totals2.find(lowest2)
	var gained2 := 0
	for p in range(hands.size()):
		if p != winner2:
			gained2 += totals2[p]
	scores[winner2] += gained2
	return [winner2, gained2]
