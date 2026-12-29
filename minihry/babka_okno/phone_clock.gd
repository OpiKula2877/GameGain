class_name BabkaOknoClock
extends RefCounted
## Odhad času hry na telefonu. Bere ho z pohledů a věří tomu, který letěl nejkratší dobu,
## takže se opožďuje vždycky stejně: právě o nejrychlejší cestu z PC.

## Kolik posledních pohledů se pamatuje, zhruba vteřina. Starší by po zadrhnutí PC ukazovaly napřed.
const KEEP := 16

## O kolik je hra pozadu za časem telefonu, pro každý pohled.
var _gaps: Array[float] = []


## Přišel pohled s časem hry. local je čas telefonu v sekundách.
func heard(game_time: float, local: float) -> void:
	_gaps.append(local - game_time)
	if _gaps.size() > KEEP:
		_gaps.pop_front()


func known() -> bool:
	return not _gaps.is_empty()


func now(local: float) -> float:
	return local - _gaps.min()
