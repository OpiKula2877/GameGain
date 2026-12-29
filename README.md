# Huliva

Párty hra pro dva hráče na jednom PC a dvou telefonech s Androidem. Oba šplháte na kopec, kupujete Zlaté palice, perete se v minihrách a poražený hází čtyřstěnnou Hulivou, která určí počet potahů. Stopka na telefonu potahy kdykoli zruší a hra jede dál.

Hrát se dá i v jednom: připoj jeden telefon a na PC klikni na **Hrát proti botovi**. Obtížnost bota se volí v nastavení partie.

## Jak si zahrát

Potřebujete PC s Windows 10 nebo 11 (64 bitů) a dva telefony s Androidem 7 nebo novějším. Soubory jsou v [posledním vydání](https://github.com/OpiKula2877/GameGain/releases/latest) i v obchodě na [store.opikula.dev](https://store.opikula.dev/cs/app/huliva/).

1. PC i oba telefony připojte ke stejné Wi-Fi. Internet hra nepotřebuje.
2. Do obou telefonů stáhněte soubor `Huliva-….apk` a otevřete ho. Android se zeptá na povolení instalace z neznámého zdroje.
3. Na PC stáhněte a spusťte `Huliva-Setup-….exe`. Soubor není podepsaný, takže Windows může varovat: zvolte **Další informace** a **Přesto spustit**. Potom spusťte hru, a když se zeptá brána firewall, povolte **soukromé sítě**.
4. V telefonech otevřete aplikaci Huliva. PC si najdou samy.
5. Na PC myší nastavte délku hry, interval rvaček, strop potahů a handicap. Zbytek se ovládá telefony.

### Celá obrazovka na PC

Přepíná ji **F11** (nebo Alt+Enter) a tlačítko vpravo dole. **Esc** vrátí okno. Hra si poslední volbu pamatuje.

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
| `core/` | pravidla hry bez grafiky, uložená partie a paměť dvojice |
| `net/` | spojení a hledání PC v síti |
| `herna/` | obrazovka PC a 3D kopec |
| `ovladac/` | obrazovky telefonu |
| `minihry/<id>/` | `logic.gd`, `phone.gd`, `pc.gd`, `bot.gd` |
| `data/` | texty a figurky |
| `assets/` | modely (GLB) a textury (WebP), jen pro PC |
| `grafika/` | zdroje modelů pro Scultu a generátor textur |
| `testy/` | testy, robot `play.gd` a snímky scén `ukazka.gd`, `ukazka_miniher.gd` |

Příkazy předpokládají Godot v proměnné `G`. Hotové soubory vznikají ve složce `build/`, která v repu není:

```bash
bash testy/vse.sh                                          # všechny testy
"$G" --headless --path . -s testy/run.gd -- serif          # jen jeden soubor
"$G" --path . -s testy/play.gd                             # Herna v okně
"$G" --path . -s testy/play.gd -- --ovladac --profil=A --adresa=127.0.0.1   # telefon v okně
"$G" --headless --path . --export-release "Windows Desktop" build/Huliva.exe
"$G" --headless --path . --export-debug Android build/huliva.apk
"$LOCALAPPDATA/Programs/Inno Setup 6/ISCC.exe" instalator/huliva.iss  # build/Huliva-Setup-0.1.0.exe
```

Jak se přidává minihra, popisuje `docs/minihry.md`.

Skript `testy/vse.sh` hledá Godot v proměnné `GODOT`. S parametrem `--bot` hraje robot sám, `bash testy/partie.sh` odehraje celou partii robotů přes síť a `bash testy/partie_sam.sh` partii jednoho telefonu proti botovi.

### Grafika

Modely popisují skripty `grafika/modely/*.sculta`. Vyrábí je `sculta-mcp` z `~/.sculta/bin`, pracovní složka je `~/Documents/Sculta`. Textury počítá `grafika/textury.py`, potřebuje numpy (stačí Python z Blenderu), a `grafika/zmensit.py` je převede na WebP (potřebuje Pillow).

```bash
python grafika/postav.py                                   # všechny modely
python grafika/postav.py bob --nahled build/nahledy        # jeden model i s náhledem
python grafika/textury.py drevo && python grafika/zmensit.py
"$G" --headless --path . --import
python testy/skryte.py --path . -s testy/ukazka.gd -- --snimky=build/ukazka  # snímky sídliště, figurek a kostek
python testy/skryte.py --path . -s testy/ukazka.gd -- --mapa=kopec --snimky=build/ukazka  # totéž na kopci (nebo --mapa=valhala)
python testy/skryte.py --path . -s testy/ukazka.gd -- --nahled-mapy          # obrázky map do nastavení, uloží je do ui/obrazky
python testy/skryte.py --path . -s testy/ukazka_miniher.gd -- --snimky=build/ukazka --jen=serif  # snímky scén miniher
python testy/skryte.py --path . -s testy/ukazka_ui.gd -- --snimky=build/ukazka_ui --jen=telefon    # snímky obrazovek (telefon, pc nebo název)
python testy/skryte.py --path . -s grafika/obrazky.gd                       # obrázky do ui/obrazky z modelů a z grafika/ikony/*.svg
```

Povrch modelu určuje začátek názvu materiálu: `drevo_dvere` dostane texturu dřeva. Přehled je v `herna/look.gd`.

Každá minihra má na PC vlastní 3D scénu. Základ (kamera, figurky hráčů, titulek, jmenovky, konfety) je v `herna/scene_screen.gd`, scéna sama v `minihry/*/pc.gd`: `_build()` ji postaví a `_update(view)` do ní promítne stav hry.

Nová minihra: složka `minihry/<id>/` se třemi skripty podle `core/minigame.gd` a vzorek `testy/hry/<id>.gd`. Do seznamu se zařadí sama.
