# Huliva: návrh párty hry pro PC a 2 telefony

Stav: schváleno 25. 12. 2026, telefony Android. Název „Huliva“ je pracovní.

Značky: **[zadání]** je tvoje rozhodnutí, **[volba]** je moje volba, kterou můžeš změnit.

## 1. Záměr

Desková párty hra pro dva kamarády u jedné obrazovky. **[zadání]** PC ukazuje 3D kopec, po kterém figurky stoupají ve spirále. Telefony jsou ovladače a zároveň tajné obrazovky, na které soupeř nevidí. Po každých pár tazích přijde „rvačka“, tedy náhodná minihra. Kdo prohraje, hází čtyřstěnnou kostkou Huliva a ta určí počet potahů.

**Cíle**
- Od spuštění do prvního hodu se dostanete rychle a bez nastavování sítě.
- Hra je srozumitelná i ve chvíli, kdy už vám to moc nemyslí: velká tlačítka, krátké texty, na telefonu vždy jen jedna věc.
- Napětí vydrží do konce, protože o vítězi rozhodují až bonusy ve finále.

**Mimo rozsah**
- Hra po internetu, více než 2 hráči, obchody s aplikacemi, účty a žebříčky online.

**Co by byl neúspěch, i kdyby hra fungovala**
- Dlouhé čekání, než soupeř dohraje.
- Vedoucí hráč má od poloviny hry jistou výhru.
- Hra někoho tlačí do dalších potahů, když už nechce.

## 2. Technické řešení

### Zvažované varianty

| Varianta | Výhody | Nevýhody |
|---|---|---|
| **Godot 4: program pro PC a appka do telefonu z jednoho projektu (vybráno)** | Skutečná aplikace na obou stranách, pořádné 3D, senzory a vibrace, společný kód pravidel | Appka se musí do telefonů nainstalovat |
| Unity, stejné rozdělení | Velký ekosystém | Těžší projekt a delší sestavení, pro tuhle hru bez výhody |
| Webový server na PC a stránka v telefonu | Nic se neinstaluje | Odmítnuto: chceš aplikaci, ne web **[zadání]** |

Jazyk je GDScript. **[volba]** Export C# projektů na mobily má v Godotu víc omezení.

### Telefony

- **Android:** na tomhle PC se sestaví soubor APK a nainstaluje se přes kabel nebo zkopírováním. Android SDK, emulátor i Java 17 už tu jsou. Chybí Godot a jeho exportní šablony.
- **iPhone:** sestavení vyžaduje macOS s Xcode, na Windows to přímo nejde. S bezplatným Apple ID navíc podpis appky po 7 dnech vyprší. Pokud má někdo z vás iPhone, musíme cestu vyřešit před etapou 1.

Návrh počítá s Androidem, dokud neřekneš jinak. **[volba]**

### Jeden projekt, dvě role

Projekt se podle platformy spustí jako **Herna** (PC) nebo **Ovladač** (telefon). Na PC jde spustit i Ovladač v okně, takže se dá vyvíjet a testovat bez telefonů.

- **Herna** drží celý stav hry, losuje, počítá pravidla a kreslí 3D scénu.
- **Ovladač** posílá pouze vstupy a zobrazuje to, co mu Herna pošle. Tajné informace druhého hráče nikdy nedostane.

### Připojení

1. PC i telefony jsou na stejné Wi-Fi. Internet není potřeba.
2. Ovladač rozešle do sítě dotaz (UDP broadcast), Herna odpoví a telefon ukáže tlačítko „Připojit“.
3. Když síť dotazy blokuje, zadá se adresa, kterou PC ukazuje na obrazovce. Druhá záchrana je mobilní hotspot z PC.
4. Vlastní hra běží přes ENet, tedy vestavěnou síťovou vrstvu Godotu.

Windows se při prvním spuštění zeptají na povolení ve firewallu. Je nutné povolit soukromé sítě. Obrazovka připojení to napoví.

### Odolnost

- Telefon si pamatuje svůj identifikátor. Po výpadku nebo zamčení se sám vrátí do stejného místa.
- Při odpojení se hra pozastaví a PC ukáže, na koho se čeká.
- Herna po každém tahu uloží stav do souboru. Po pádu nabídne pokračování.
- Displej telefonu během hry nezhasíná.

### Průběh hry jako stavový automat

```
PŘIPOJENÍ > VÝBĚR FIGURKY > HOD O POŘADÍ
  > TAH HRÁČE: předmět > hod > pohyb (stánky, zkratky) > políčko
  > TAH DRUHÉHO HRÁČE
  > po N kolech: RVAČKA: los > pravidla > hra > výsledek > (HULIVA)
  > další kolo ...
  > někdo je nahoře a kolo je dohrané: FINÁLE > STATISTIKY > ODVETA
```

„Kolo“ znamená jeden tah každého hráče.

### Rozhraní minihry

Každá minihra je samostatná složka se stejným rozhraním. Nová minihra se přidá zápisem do seznamu, bez zásahu do zbytku hry.

```gdscript
class_name Minigame
func setup(ctx) -> void                    # náhoda, hráči, obtížnost, handicap
func handle_input(player: int, data: Dictionary) -> void
func tick(delta: float) -> void
func view_for(who: int) -> Dictionary      # PC, hráč 1 nebo hráč 2; hlídá tajné informace
func result() -> Dictionary                # {done, winner} nebo {done, success}
```

### Struktura

```
project.godot
core/        pravidla bez grafiky: stav, deska, ekonomika, Huliva, finále
net/         hledání Herny, připojení, návrat po výpadku
herna/       3D kopec, figurky, kostky, moderátor, obrazovky PC
ovladac/     obrazovky telefonu
minihry/     jedna složka na minihru
data/        texty moderátora, průsery, předměty, slova, otázky (JSON)
testy/       testy pravidel a simulace celé hry
```

## 3. Deska

Kopec má spirálovou cestu. **[zadání]** Čím výš, tím větší bizár v okolí: dole zahrádkářská kolonie, uprostřed sídliště, nad ním mlha a na vrcholu gauč.

| Délka | Políček | Stánků s Palicí | Kol | Rvaček | Potahů dohromady |
|---|---|---|---|---|---|
| Krátká | 30 | 3 | asi 8 | asi 3 | asi 9 |
| **Střední (výchozí)** | 45 | 4 | asi 12 | asi 5 | asi 13 |
| Dlouhá | 60 | 6 | asi 16 | asi 7 až 8 | asi 16 |

Čísla jsou průměry ze 40 000 simulovaných her na každou délku, při rvačce po 2 kolech. Simulace je zjednodušená a nezahrnuje power-upy, předměty ani zkratky. Doladí se podle skutečné hry.

**Rvačka po kolika kolech** je nastavitelná na 1, 2 nebo 3. **[zadání]** Výchozí jsou 2. **[volba]** Při nastavení 1 se méně hraje o Hulivu, jinak by na střední mapě vyšlo asi 21 potahů. S úpravou jich je asi 14.

### Políčka

| Políčko | Podíl | Co dělá |
|---|---|---|
| Výplata | 30 % | +3 prachy |
| Pokuta | 15 % | −3 prachy |
| Průser `?` | 18 % | Náhodná událost |
| Power-up | 12 % | Předmět zdarma |
| Večerka | 9 % | Obchod |
| Brigáda | 9 % | Krátká vydělávací hra na telefonu |
| Huliva | 7 % | Hod Hulivou bez soudu |

- **Stánek s Palicí** stojí mezi políčky a stačí jím projít.
- **Zkratka:** dva žebříky přeskočí patro spirály za 8 prachů. Hráč ale mine stánek, takže je rychlejší a chudší.
- **Večerka, Brigáda, Power-up a Huliva** platí jen při zastavení, ne při průchodu.
- **Mýtné:** kdo dojde na políčko se soupeřem, sebere mu 3 prachy.

### Průsery

1. **Razie:** oba přijdou o 5 prachů. Kdo první schová pytlík přejetím po displeji, neplatí.
2. **Babička volá:** odpověz na 3 otázky bez slova „ne“. Soudí soupeř. Odměna 6 prachů.
3. **Dealer dal slevu:** další Palice stojí o 5 méně.
4. **Usnul jsi na lavičce:** vynecháš hod, ale najdeš v kapse 6 prachů.
5. **Špatný autobus:** posun o 1 až 4 políčka náhodným směrem.
6. **Exekutor:** vezme jeden předmět. Když žádný nemáš, je mu tě líto a dá ti 4 prachy.
7. **Rodinná oslava:** soupeř vybere otázku, ty odpovíš pravdivě, nebo zaplatíš 5.
8. **Našel jsi cizí peněženku:** nech si 8, nebo ji vrať a dostaneš power-up.
9. **Sousedka to cítí:** v příští rvačce máš ztlumené ovládání na první 3 sekundy.
10. **Výměna bytů:** vyměníte si pozice. Padá jen při rozdílu do 8 políček.
11. **Pohřeb vzdáleného strýce:** dědíš 10 prachů a jeho dluh, za 3 kola zaplatíš 6.
12. **Karma:** bohatší dá chudšímu 5 prachů.

### Brigády

Každá trvá asi 20 sekund a vydělá 2 až 8 prachů.
- **Pizzerie:** naskládej přísady podle lístku.
- **Venčení psa:** drž vodítko v zelené zóně.
- **Call centrum:** ukonči hovor dřív, než zákazník začne křičet.
- **Noční hlídač:** nesmíš se dotknout displeje, i když tě k tomu hra láká.

## 4. Peníze, Zlaté palice a vítězství

Bodování vychází z přiloženého scénáře Mario Party. **[zadání]** Postavy, názvy i grafika jsou vlastní.

- **Prachy** odpovídají mincím. Každý začíná s 10.
- **Zlatá palice** odpovídá hvězdě a rozhoduje o vítězi.

**Jak získat Palici**
- Ve stánku za 20 prachů. Každý hráč smí v jednom stánku koupit jednu. Druhý kupující platí 15, protože „už je načatá“. To pomáhá hráči vzadu.
- První na vrcholu dostane 1 Palici. Vrchol nevyžaduje přesný hod.
- Bonusové Palice ve finále.

**Konec hry:** jakmile někdo dojde nahoru, dohraje se kolo a začne finále. Rvačka už po tomto kole není.

### Finále

1. **Gong a tma.** Moderátor ukáže průběžnou tabulku Palic a prachů.
2. **Tři bonusové Palice.** Reflektor bloudí mezi figurkami, víří bubny. **Zhulenec večera** se uděluje vždy, další dvě se losují.
   - *Zhulenec večera:* nejvíc hozených potahů
   - *Prachová:* nejvíc vydělaných prachů za celou hru
   - *Rvačková:* nejvíc vyhraných miniher, úspěšná kooperace se počítá oběma
   - *Průserová:* nejvíc políček `?`
   - *Rozhazovačná:* nejvíc utracených prachů
   - Při shodě ji dostanou oba. V nastavení je i režim Klasika s trojicí Prachová, Rvačková a Průserová.
3. **Sečtení.** Rozhodují Palice, při shodě zbylé prachy. Při další shodě přijde **Poslední šluk**, jedno kolo hry Šerif.
4. **Stupně vítězů.** Vítěz je **Král kopce** a sedí na gauči. Poražený hází finální Hulivou.
5. **Statistiky:** potahy, výhry, největší ztráta, nejhorší rozhodnutí večera. Tlačítka Odveta a Konec.

V simulaci vyhraje hráč, který dojde první, asi v 60 % her a bonusy změní vítěze ve více než čtvrtině her. Vrchol tedy pomáhá, ale nic nezaručuje.

## 5. Rvačka a Huliva

Před minihrou se losuje, o co jde:

| Sázka | Rvačka po 2 nebo 3 kolech | Rvačka po každém kole |
|---|---|---|
| O Hulivu | 50 % | 25 % |
| O prachy | 30 % | 60 % |
| O všechno | 20 % | 15 % |

- **Souboj o prachy nebo o všechno:** vítěz +10, poražený +2.
- **Souboj o Hulivu:** vítěz +4, poražený +2.
- **Kooperace, úspěch:** oba +8, u sázky o Hulivu +4.
- **Remíza v souboji:** oba +5 a nikdo nehází.
- **Prohra při sázce o Hulivu nebo o všechno:** poražený hází. V kooperaci hází oba, každý sám za sebe.

Losuje se bez opakování, dokud se nevystřídají všechny zapnuté minihry.

### Kostka

Pravidelný čtyřstěn s čísly 1 až 4 u vrcholů. **[zadání]** Platí číslo u horního vrcholu.

| Číslo | 1 | 2 | 3 | 4 |
|---|---|---|---|---|
| Šance | 40 % **[zadání]** | 30 % | 20 % | 10 % |

Průměr je 2,0 potahu. Výsledek vylosuje Herna předem a animace kostku dotočí na správný vrchol. Skutečná fyzika by vážené šance nedodržela. Hází se zatřesením nebo švihnutím po displeji.

### Pojistky

- **Stopka:** velké tlačítko u každé Hulivy. Hráč potahy vynechá, hra jde dál bez trestu a moderátor to nekomentuje. Do statistik i pro Zhulence se počítá hozené číslo, takže kvůli bonusu nikdo hulit nemusí.
- **Strop na hráče:** výchozí 10 potahů za hru, nastavitelný. Počítají se hozená čísla. V simulaci na něj někdo narazí asi v pětině středních a skoro v polovině dlouhých her. Potom Huliva místo potahů losuje **suchý trest**, třeba mluvit do dalšího kola jako navigace.
- **Pauza** jde zapnout kdykoli z obou telefonů.
- Čísla jsou nastavená pro potahy. Jedlé věci nastupují se zpožděním, takže se na ně tenhle systém nehodí.

### Pomoc pro prohrávajícího

- Kdo je pozadu o 10 a víc políček, bere power-upy z lepší sady.
- Kdo má víc hozených potahů, dostane v reflexních hrách malou výhodu: 2 % za každý potah rozdílu, nejvýš 10 %. Dá se vypnout.
- Zhulenec večera dává prohrávajícímu šanci na obrat.

## 6. Minihry

Označení **1** patří do první hratelné verze.

### Kooperativní

| Hra | Telefony | PC | Úspěch |
|---|---|---|---|
| **Malíř a věštec (1)** | Jeden vidí tajné slovo a kreslí, druhý píše tipy | Kresba živě a čas 75 s | Uhodnutí slova. Občas s komplikací: jeden tah, otočené plátno, mizející čáry |
| **Telepatie (1)** | Oba tajně volí jednu ze 4 odpovědí | Otázka a společné odhalení | 3 shody z 5 |
| **Výslech** | Každý sám odpovídá policajtovi na 6 otázek | Nejdřív 30 s na domluvu alibi, pak protokol s rozpory | 4 shodné odpovědi |
| **Zneškodni bong** | Jeden vidí přístroj, druhý návod. Displeje si neukazujete | Odpočet a nervózní soused | 3 moduly do 90 s |
| **Rozvoz** | Jeden točí volantem, druhý má plyn a brzdu | Jízda s pizzou | Doručení se zbytkem pizzy |
| **Cesta na záchod** | Jeden vidí mapu bytu, druhý jde potmě | Tma a zvuky, po nárazu se probouzí máma | Dojít s nejvýš 3 nárazy |

### Soubojové

| Hra | Telefony | PC | Výhra |
|---|---|---|---|
| **Šerif (1)** | Klepni, až přijde povel | Pravé i falešné povely: „TEĎ“, „TEĎKA NE“, „TEĎ?“ | 3 vyhrané přestřelky |
| **Přetahovaná (1)** | Rychlé střídavé klepání | Lano nad kalužinou | Přetažení soupeře |
| **Minové pole (1)** | Schovej 3 miny na poli 4×4, pak odkrývej soupeřovo | Obě pole a naběhané body | Víc bodů. Kdykoli můžeš přestat, mina body smaže |
| **Kamenná tvář** | Jeden vidí kartu a tvrdí, co na ní je. Druhý věří, nebo ne | Tvrzení a stav | Víc bodů po 6 kartách |
| **Odhadovna** | Tajný číselný tip | Absurdní otázka a odhalení | 2 bližší tipy ze 3 |
| **Zkorumpovaná porota** | Oba kreslí totéž a tajně posílají úplatek | Galerie a verdikt s nesmyslným zdůvodněním | Porota: polovinu váží náhoda, polovinu úplatek. Peníze propadnou oběma |
| **Nafukovačka** | Drž tlačítko, pusť včas | Dva rostoucí nafukovací plameňáci | Větší plameňák, který nepraskl |
| **Sumo na gauči** | Telefon jako joystick | Dvě figurky se strkají | 2 shození ze 3 |
| **Nákupní seznam** | Opakuj řadu položek a přidej jednu | Nákupní košík | Soupeř se splete |

V Šerifovi měří reakci telefon od chvíle, kdy povel sám zobrazí. Zpoždění Wi-Fi tak nikoho nezvýhodní.

Hádané slovo se porovnává bez diakritiky a velikosti písmen. U slov od 5 písmen se toleruje jeden překlep.

## 7. Power-upy a Večerka

Hráč unese 3 předměty a před hodem smí použít jeden. Předměty na Hulivu se používají při ní. Předmět navíc nahradí jiný, nebo se zahodí.

### Power-upy z políček

| Předmět | Účinek |
|---|---|
| **Dvojitá kostka** | Sečteš dva hody |
| **Cinknutá kostka** | Sám zvolíš 1 až 6 |
| **Slupka od kebabu** | Položíš ji na své políčko, soupeř na ní skončí pohyb |
| **Rozbitá navigace** | Soupeřův další hod je o 3 nižší, nejméně 1 |
| **Kapsář** | Ukradneš 5 až 10 prachů |
| **Filtr** | Tvoje Huliva −1, nejméně 1 |
| **Sirky** | Hodíš svou Hulivu znovu a platí druhý hod |
| **Parťák** | Soupeř si dá stejný počet potahů jako ty |
| **Přesazení** *(lepší sada)* | Vyměníš si pozici se soupeřem |
| **Papír od doktora** *(lepší sada)* | Zruší jednu Hulivu |

### Večerka

Nabízí 3 náhodné položky.

| Zboží | Cena | Účinek |
|---|---|---|
| **Munchies balíček** | 6 | +3 k hodu |
| **Pojistka** | 8 | Po prohrané rvačce dostaneš 6 prachů navíc |
| **Permice na žebřík** | 8 | Jedna zkratka zdarma, kdykoli později |
| **Kouřová clona** | 10 | Soupeři se v příští soubojové minihře na 5 s zakouří displej |
| **Advokát** | 12 | Zruší příští Pokutu nebo Průser |
| **Podplacený rozhodčí** | 14 | Příští minihru vybereš ze tří |
| **Zrcadlo** | 15 | Přesuneš svou Hulivu na soupeře |
| **Půjčka od strejdy** | 0 | Hned +15 prachů, na začátku finále −20, ještě před bonusy. Když nemáš, strejda vezme Palici. Do Prachové Palice se půjčka nepočítá |

Potahy přenesené Zrcadlem nebo Parťákem se počítají do soupeřova stropu. Soupeř má i tady Stopku.

## 8. Postavy, moderátor a humor

Figurky se liší vzhledem, hláškou a animací. Herní výhody nemají, aby výběr nerozhodoval.

- **Brko Bob:** chodící joint s krizí identity.
- **Babka Bonga:** důchodkyně, „je to na klouby“.
- **Kapr Karel:** utekl z vany před Vánoci.
- **Policajt Pepa:** zabavuje pro vlastní potřebu.
- **Trpaslík Zdenda:** hlídá záhonek, neví čí.
- **Lenochod Luboš:** ve finále teprve pochopí, že hra začala.

**Moderátor MC Bongo** je vyhořelý televizní bavič a hraní bere jako výkon trestu. Mluví v bublinách. Hlas zajistí čtení textu ve Windows, pokud je nainstalovaný český hlas.

Ukázky:
- *Prohra:* „Gratuluju. Tvoji rodiče měli dvě možnosti a vybrali špatně.“
- *Prohra v kooperaci:* „Dva mozky. Dohromady skoro jeden.“
- *Čtyřka na Hulivě:* „Čtyři. Notář už je na cestě.“
- *Bankrot:* „Nula prachů. Konečně jsi zase sám sebou.“
- *Pohřeb strýce:* „Upřímnou soustrast. Měl vkus na boty, máš je na sobě.“
- *Zhulenec večera:* „Cena za celoživotní dílo, odvedené za čtyřicet minut.“

**Co hru dělá vtipnější**
- **Paměť na ostudu:** moderátor se vrací k dřívějším trapasům, třeba k nejhorší kresbě večera.
- **Galerie hanby:** kresby visí na kopci jako billboardy až do konce hry.
- **Přezdívky:** po třetí prohře ti soupeř vybere titul a hra ho používá.
- **Mlha:** s hozenými potahy přibývá na PC mlhy a figurky mají červenější oči. Ovládání to nezhoršuje.

**Úroveň humoru:** Babička u stolu, Normál, Bez servítek. Černý humor míří na hráče, moderátora, smrt, úřady a rodinné oslavy. Vtip nestojí na rase, víře ani orientaci. **[volba]**

## 9. Obrazovky

```
PC                                          TELEFON
+----------------------------------------+  +------------------+
| Bob  2 palice  14 prachů     Kolo 6    |  |  JSI NA TAHU     |
| Karel 1 palice 31 prachů  Rvačka za 1  |  |                  |
|              /\  gauč                  |  |   [ HOĎ ]        |
|            /----\                      |  |  švihni nahoru   |
|          /--o-----\   3D kopec         |  |                  |
|        /-------x----\                  |  | Předměty (2/3)   |
| MC Bongo: "Tak hoď, nebo umřem."       |  | [Filtr] [Slupka] |
+----------------------------------------+  +------------------+
```

Hráč, který není na tahu, má na telefonu reakce, které vyskakují na PC, a přehled svých předmětů.

## 10. Etapy

| Etapa | Obsah | Hotovo, když |
|---|---|---|
| **1. Spojení** | Godot projekt, Herna, Ovladač, hledání v síti, návrat po výpadku, APK | Dva telefony se připojí a po zamčení se vrátí |
| **2. Deska** | Kopec, figurky, hod, prachy, Palice, základní finále | Celá partie bez miniher jde dohrát |
| **3. Rvačka** | Huliva, Stopka, strop, 5 miniher označených 1 | **První hratelný večer** |
| **4. Chaos** | Power-upy, Večerka, Průsery, Brigády, zkratky | Všechny předměty fungují i v kombinacích |
| **5. Zbytek miniher** | Dalších 10 miniher | Každá odehraná na skutečných telefonech |
| **6. Show** | Moderátor, zvuky, celé finále, galerie hanby, vyvážení | Celý večer bez pádu a bez vysvětlování pravidel |

## 11. Ověřování

- **Automatické testy pravidel:** pohyb, nákup Palic, rozdělení Hulivy, strop, přenos potahů, shody ve finále.
- **Simulace:** tisíce celých her s náhodnými hráči hledají zaseknutí a ukazují délku, počet potahů a vyváženost.
- **Test tajemství:** pohled pro jednoho hráče nikdy neobsahuje tajná data druhého.
- **Zkouška na zařízeních:** nejdřív dva Ovladače v oknech na PC, na konci každé etapy dva skutečné telefony.

## 12. Otevřené

- **Android, nebo iPhone?** Mění způsob sestavení a instalace, herní návrh ne.
- **Wi-Fi:** jestli vaše síť dovolí telefonům vidět PC, se ukáže v etapě 1. Záložní cesty jsou v části Připojení.
