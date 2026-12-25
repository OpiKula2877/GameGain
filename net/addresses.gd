class_name Addresses
## Vybere adresy, na kterých může být PC vidět z domácí sítě.


static func usable(all: PackedStringArray) -> Array[String]:
	var out: Array[String] = []
	for a in all:
		var p := a.split(".")
		if p.size() != 4:
			continue
		var second := p[1].to_int()
		if p[0] == "10" or (p[0] == "192" and second == 168) \
				or (p[0] == "172" and second >= 16 and second <= 31):
			out.append(a)
	return out
