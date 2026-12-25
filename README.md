# Huliva

Párty hra pro dva hráče na jednom PC a dvou telefonech s Androidem. Oba šplháte na kopec, kupujete Zlaté palice, perete se v minihrách a poražený hází čtyřstěnnou Hulivou, která určí počet potahů. Stopka na telefonu potahy kdykoli zruší a hra jede dál.

## Jak si zahrát

1. PC i oba telefony připojte ke stejné Wi-Fi.
2. Zkopírujte `build/huliva.apk` do obou telefonů a otevřete ho. Android se zeptá na povolení instalace z neznámého zdroje.
3. Na PC spusťte `build/Huliva.exe`. Když se zeptá brána firewall, povolte **soukromé sítě**.
4. V telefonech otevřete aplikaci Huliva. PC si najdou samy.
5. Na PC myší nastavte délku hry, interval rvaček, strop potahů a handicap. Zbytek se ovládá telefony.

### Když se telefon nepřipojí

- Opište do telefonu ruční adresu, kterou ukazuje PC. Je-li jich víc, zkuste je postupně, správná obvykle začíná `192.168.`.
- Ve Windows musí být síť označená jako soukromá. Hra používá UDP porty 47810 a 47811.
- Některé Wi-Fi (hosté, hotely, koleje) oddělují zařízení od sebe. Pomůže hotspot: zapněte ho na jednom telefonu a připojte k němu PC i druhý telefon.

### Výpadky

Zamčený nebo odpojený telefon hru zastaví a po návratu se vrátí na své místo. Když se zavře hra na PC, uloží se začátek posledního tahu. Po spuštění a připojení obou telefonů zvolte **Pokračovat v rozehrané**.

## Vývoj

Projekt je v Godotu 4.8 (GDScript). Jeden projekt má dvě role: na PC se spustí Herna, na Androidu Ovladač.

| Složka | Obsah |
| --- | --- |
| `core/` | pravidla hry bez grafiky |
| `net/` | spojení a hledání PC v síti |
| `herna/` | obrazovka PC a 3D kopec |
| `ovladac/` | obrazovky telefonu |
| `minihry/<id>/` | `logic.gd`, `phone.gd`, `pc.gd` |
| `data/` | texty, slova, otázky, figurky |
| `testy/` | testy a robot `play.gd` |

Příkazy předpokládají Godot v proměnné `G`:

```bash
bash testy/vse.sh                                          # všechny testy
"$G" --headless --path . -s testy/run.gd -- serif          # jen jeden soubor
"$G" --path . -s testy/play.gd                             # Herna v okně
"$G" --path . -s testy/play.gd -- --ovladac --profil=A --adresa=127.0.0.1   # telefon v okně
"$G" --headless --path . --export-release "Windows Desktop" build/Huliva.exe
"$G" --headless --path . --export-debug Android build/huliva.apk
```

Skript `testy/vse.sh` hledá Godot v proměnné `GODOT`. S parametrem `--bot` hraje robot sám.

Nová minihra: složka se třemi skripty podle `core/minigame.gd` a její id v `minihry/registry.gd`.
