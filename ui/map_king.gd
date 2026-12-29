class_name MapKing
## Jak se na které mapě říká vítězi. Stejný titul ukáže PC i telefon.

const TITLES := {"sidliste": "Král sídliště", "valhala": "Vládce Valhaly"}


static func title(map: String) -> String:
	return TITLES.get(map, "Král kopce")
