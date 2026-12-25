class_name WordMatch
## Porovnání tipu se slovem bez diakritiky, velikosti písmen a s jedním překlepem.

const FROM := "áäčďéěíĺľňóôöřŕšťúůüýž"
const TO := "aacdeeillnooorrstuuuyz"
const TYPO_FROM_LENGTH := 5


static func normalize(s: String) -> String:
	var out := ""
	for ch in s.to_lower():
		var i := FROM.find(ch)
		if i >= 0:
			out += TO[i]
		elif (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
		else:
			out += " "
	return " ".join(out.split(" ", false))


static func matches(guess: String, word: String) -> bool:
	var a := normalize(guess)
	var b := normalize(word)
	if a == "" or absi(a.length() - b.length()) > 1:
		return false
	return a == b or (b.length() >= TYPO_FROM_LENGTH and _distance(a, b) <= 1)


## Levenshteinova vzdálenost.
static func _distance(a: String, b: String) -> int:
	var row := range(b.length() + 1)
	for i in range(1, a.length() + 1):
		var diagonal: int = row[0]
		row[0] = i
		for j in range(1, b.length() + 1):
			var above: int = row[j]
			row[j] = mini(mini(above, row[j - 1]) + 1, diagonal + (0 if a[i - 1] == b[j - 1] else 1))
			diagonal = above
	return row[-1]
