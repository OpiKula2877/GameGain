# Huliva: sídliště po půlnoci, nové UI a 30 miniher

Stav: návrh ke schválení, 28. 12. 2026. Navazuje na [původní návrh](2026-12-25-huliva-party-hra-design.md) a mění jeho části 3 (mapa), 6 (minihry) a 9 (obrazovky).

Značky: **[zadání]** je rozhodnutí uživatele, **[volba]** je moje volba, kterou může změnit.

## 1. Záměr

Hra má být hlavně o hraní, ne o čtení a psaní. Textové minihry jsou nuda, naopak Telepatie, kde oba musí tajně zvolit totéž, baví. **[zadání]** Proto zmizí psaní, přibude 30 miniher, nová hezčí mapa a hezčí UI. Na čase nezáleží, na kvalitě ano. **[zadání]**

**Cíle**
- Každá minihra má vlastní nápad, vlastní 3D scénu na PC a ovládání, které se pochopí do 5 sekund.
- Mapa, UI a minihry vypadají jako jedna hra.
- Při jednom večeru je znát, že miniher je hodně.

**Mimo rozsah:** Power-upy, Večerka jako obchod, Průsery, Brigády, zkratky, zvuky a hudba, více než dva hráči, hra po internetu. Nic z toho teď nevzniká.

**Co by byl neúspěch, i kdyby hra fungovala**
- Minihry jsou jedna hra ve třiceti kabátech.
- Některá minihra je zjevně odbytá proti ostatním.
- Mapa je sice noční, ale není na ní nic vidět.

## 2. Omezení

- Godot 4.8, GDScript, PC s Windows a dva telefony s Androidem na stejné Wi-Fi, bez internetu.
- Herna rozhoduje o všem. Pohled pro telefon nikdy neobsahuje tajemství druhého hráče.
- Telefon nenačítá nic z `assets/` ani 3D scény.
- `core/` a `minihry/*/logic.gd` jsou bez uzlů a náhodu berou jen z `ctx.rng`.
- Texty pro hráče česky a bez rodu hráče, názvy v kódu anglicky, komentáře česky.
- Žádné postavy, názvy ani grafika z Mario Party.
- Modely vznikají v Sculta MCP ze skriptů `grafika/modely/*.sculta`. **[zadání]**
- Najednou pracují nejvýš 3 subagenti, všichni na modelu Opus 5.6. **[zadání]**

## 3. Zvažované přístupy

| Přístup | Výhody | Nevýhody |
|---|---|---|
| A) Každá minihra úplně zvlášť | Největší volnost | 30× znovu joystick, odpočet a skóre, každá hra se ovládá trochu jinak |
| B) Několik šablon s vyměněnými kulisami | Nejrychlejší | Po páté hře je poznat, že jde pořád o totéž |
| **C) Společný základ, vlastní pravidla a scéna (vybráno) [volba]** | Ovládání je všude stejné, každá hra má vlastní nápad | Základ musí vzniknout dřív než minihry |

Uživatel nechal způsob stavby na mně.

## 4. Mapa: Sídliště po půlnoci

Téma vybral uživatel. **[zadání]** Kopec zůstává jako druhá mapa. V nastavení na PC se volí obrázkem, výchozí je sídliště. **[volba]**

```
                         ____________
          satelity  o   |  GAUČ  *   |   <- cíl: střecha nejvyššího paneláku
                    |___|____________|
                    | o-o-o-o-o      |
                    |          o     |   <- 4. lešení na fasádě
                    |    o-o-o-o     |
   ______           |    o           |      ______
  |panel.|          |____o___________|     |panel.|
  |______|   o-o-o-o-o       3. pasáž s neony, večerka
             o   
             o-o-o-o-o-o-o   2. dvůr: hřiště, klepadlo, prádlo, popelnice
                         o
   zastávka  o-o-o-o-o-o-o   1. parkoviště, garáže, starý autobus
   (start)
```

- **Cesta** vede od zastávky nočního autobusu přes parkoviště, dvůr a pasáž k paneláku a po lešení na střechu ke gauči. Nekříží se a má 30, 45 nebo 60 políček se stejným rozestupem.
- **Pravidla desky:** druhy políček, stánky s Palicí i vrchol fungují stejně na všech mapách, přibylo políčko Aktivita (část 6 E). U stánku se hráč zastaví vždy, i když na Palici nemá. **[zadání]**
- **Noc je čitelná:** políčka svítí vlastní barvou, cestu lemují lampy, okna a neony. Celkový pohled ukáže celou trasu i obě figurky.
- **Život v okolí:** v oknech se rozsvěcí a zhasíná, bliká neon večerky, za oknem občas stojí silueta, přeletí holub, nad kanálem stoupá pára.
- **Modely:** alespoň 20 nových, například zastávka, autobus, auto, garáž, popelnice, klepadlo, prolézačka, pískoviště, šňůra s prádlem, večerka, neon, lešení, satelit, výtahová strojovna, holub, nákupní vozík, lavička, telefonní budka, kanál, pouliční lampa. Panelák dostane blízkou, podrobnou verzi.
- **Technicky:** z `herna/hill.gd` se oddělí společný základ mapy (figurky, chůze, kamera, políčka, stánky) a obě mapy na něm staví. Mapa je součást nastavení partie. Uložená partie bez tohoto údaje se otevře na kopci.

### Třetí mapa: Schody do Valhaly **[zadání 28. 12.]**

- Klíč `valhala`, vybírá se v nastavení vedle sídliště a kopce. Výchozí zůstává sídliště.
- Mohutné kamenné schodiště stoupá z mlhy mezi oblaka: vikingské pochodně, runové kameny, sochy se zhulenýma očima, vlajky, dole fjord a nahoře polární záře. Políčka jsou na schodech a podestách.
- Na vrcholu stojí obrovské zlaté brány. Když k nim někdo dojde první, rozevřou se a za nimi ve světle stojí **obří brko s trávou**, ze kterého se kouří.
- **Pravidlo jen pro tuhle mapu:** kdo je první na vrcholu, dostane 1 Palici navíc a hned vyhrává celou partii. Bonusy se nerozdávají, poražený hází finální Hulivou jako jinde. Palice ze stánků a miniher tu výsledek nemění.
- Stejný vzhled bran a brka používá i minihra Schody do Valhaly, modely jsou společné.

## 5. UI

Styl: neonový vývěsní štít na nočním sídlišti. **[volba]** Tmavě fialový základ a barvy hráčů (oranžová, tyrkysová) zůstávají, protože se podle nich hráči poznají.

- **Písmo:** nadpisy v písmu Bungee (volná licence OFL, z Google Fonts), běžný text zůstává v současném písmu. Stažení písma potřebuje souhlas uživatele. Bez něj zůstane i pro nadpisy současné písmo s obrysem. Před použitím se ověří česká diakritika.
- **Prvky:** tlačítka s hranou, která se při stisku zamáčkne, neonové rámečky, ikony peněz, Palic a potahů místo dlouhých popisků, krátké animace přechodů do 0,3 s.
- **Portréty:** šest figurek dostane obrázky vyrenderované z vlastních 3D modelů. Používá je PC i telefon.
- **PC:** připojení, nastavení s výběrem mapy, výběr figurek, horní lišta, los sázky a minihry, pravidla, výsledek rvačky, finále, statistiky a pauza.
- **Telefon:** všechny obrazovky ze seznamu `SCREENS` a připojení. Vždy jedna věc na displeji a velké plochy pro palec.
- **Pravidla minihry** ukážou velkou ikonu ovládání (joystick, tah, podržení, náklon), jednu větu a štítek „Proti sobě“ nebo „Spolu“.

```
PC, pravidla minihry                          TELEFON
+------------------------------------------+  +------------------+
|  O PRACHY                  PROTI SOBĚ    |  |  SUMO NA GAUČI   |
|                                          |  |                  |
|            SUMO NA GAUČI                 |  |     ( o )        |
|   [Pepa]      živá scéna       [Bob]     |  |   joystick       |
|      Vystrkej soupeře z gauče.           |  |  + tlačítko RAMENO|
|   (joystick) pohyb   (tlačítko) rameno   |  |                  |
|        Čeká se na: Bob                   |  |  [ JDEME NA TO ] |
+------------------------------------------+  +------------------+
```

## 6. Minihry

**Pryč:** Malíř a věštec, protože se v něm píše, včetně slov, porovnávání slov a testů. Z původního plánu se ruší Výslech, Odhadovna a Zkorumpovaná porota. **[volba]**
**Zůstává:** Telepatie, ale bez otázek: oba vybírají stejný ze 4 obrázků **[zadání 28. 12.]**, Šerif, Přetahovaná a Minové pole. S novými je společných miniher 40 (z toho 6 v části F), k tomu 9 jen na jedné mapě (D) a 9 aktivit pro jednoho (E).

### Pravidla společná pro všechny nové hry

- Na telefonu se nic nepíše. Obrázky mají přednost před textem.
- Hry s joystickem se celé hrají s telefonem na šířku: joystick pod levým palcem, tlačítko pod pravým. Telefon se otočí už na obrazovce s pravidly. Hry na jeden palec a s mřížkou obrázků zůstávají na výšku. **[zadání 28. 12.]**
- Nikde nejsou kvízové ani jiné otázky, na které se odpovídá. **[zadání 28. 12.]**
- Jedna minihra trvá 20 až 60 sekund a má pevný časový strop. Skončí i tehdy, když se nikdo ničeho nedotkne.
- V soubojích hrají oba zároveň, nikdo nečeká, až druhý dohraje.
- Kooperace má vycházet zhruba v 50 až 65 % případů. Prahy v tabulkách jsou odhad, všechny jsou na jednom místě a doladí se podle skutečného hraní. Roboti lidskou shodu změřit neumějí.
- Souboj končí výhrou jednoho hráče, nebo remízou. Kooperace končí úspěchem, nebo neúspěchem obou.
- Handicap (nejvýš 10 %) platí v hrách na rychlost a sílu. V hrách na paměť, blafování a shodu ne.
- Čísla níže jsou výchozí. Doladí se podle zkoušek.

### A) Oba stejně: 8 her, všechny kooperativní

Volí se tajně a bez mluvení. PC ukáže obě volby najednou. Mluvení hra nehlídá, kdo se domluví, kazí si zábavu sám. Nesmí ale stačit pevná dohoda typu „vždycky první zleva“, proto má každá hra pojistku.

| # | Hra (`id`) | Co dělají telefony | Co ukazuje PC | Úspěch | Pojistka proti dohodě |
|---|---|---|---|---|---|
| 1 | **Garáže** (`garaze`) | Každý zvolí jednu z 8 garáží podle obrázku na vratech. Zvolené se pak zavřou, takže výběr ubývá | Řada garáží, vrata se otevřou a v každé čeká jiný nesmysl | 2 shody ze 4 | Náhodné obrázky a na každém telefonu jiné pořadí |
| 2 | **Půlnoční pizza** (`pizza`) | Každý vybere 3 z 8 přísad | Dvě pizzy se složí přes sebe | 4 společné přísady z 9 za 3 pizzy | Pokaždé jiných 8 přísad, jiné pořadí na telefonech |
| 3 | **Kde se sejdem?** (`sraz`) | Každý píchne prstem do mapy náměstí, na které je dokola 8 míst na obrázcích | Mlžné ráno na náměstí. Mlha se zvedne, figurky vyrazí na svá místa a hledají se | 3 body ze 3 srazů. Stejné místo jsou 2 body, sousední 1 (v mlze se aspoň uslyší) | Mapa se mění, místa jsou po obvodu pravidelně a každý telefon má mapu natočenou náhodně a nezávisle. PC ji před odhalením neukáže |
| 4 | **Stejný taneček** (`tanecek`) | 10× švihni nahoru, dolů, vlevo nebo vpravo. Doba bliká na PC a telefon ji zavibruje | Figurky tančí na dvoře, po každé době je vidět, co kdo udělal | 6 shod z 10 | V každé době je jeden směr zakázaný a poslední pohyb se nesmí opakovat |
| 5 | **Ohňostroj** (`ohnostroj`) | Podrž a pusť ve stejnou chvíli jako druhý, zhruba po zadaném čase 4 až 9 s | Doutnák a hodiny, které po 2 s zhasnou. Při shodě rakety vybuchnou spolu, jinak v kontejneru | 3 z 5, rozdíl do 0,4 s a nejvýš 2 s od zadání | Čas je pokaždé jiný, společné počítání v hlavě je podstata hry |
| 6 | **Holubi na střeše** (`holubi`) | Hejno se ukáže na 2 s. Každý nastaví číslo otočným kolečkem. Důležitá je shoda, ne přesnost | Holubi odletí a zobrazí se obě čísla i skutečnost | 2 ze 3, rozdíl do 20 % | Hejno má 12 až 90 holubů, malá jsou stejně častá jako velká, a číslo mimo ±35 % skutečnosti neplatí. Kolečka začínají daleko od sebe |
| 7 | **Cesta domů** (`cesta_domu`) | Každý nakreslí prstem trasu z hospody ke vchodu přes jednu ze dvou zelených a jednu ze dvou fialových zastávek | Rozkopaný dvůr v lijáku. Figurky projdou své trasy, za nimi zůstávají stopy a společné kusy se rozsvítí zlatě | V průměru za 3 večery aspoň 55 % společné trasy | Dvůr je souměrný a každému telefonu se zvlášť losuje, jestli ho ukáže zrcadlově. Obrázky se neopakují a společný je jen kus stejným směrem. PC dvůr před odhalením neukáže |
| 8 | **Skvrny** (`skvrny`) | PC ukáže symetrickou skvrnu. Každý vybere, který ze 6 obrázků to je | Ordinace, skvrna se promění ve zvolené obrázky | 3 shody z 5 | Skvrna je křížencem 2 obrázků ze 6, takže není náhodná ani jednoznačná. Pořadí je na telefonech jiné |

Prahy, které se od odhadu změnily podle simulace. Slušná dvojice v ní volí s šancí 55 % to nejnápadnější, jinak cokoli:

- `sraz`: 2 setkání ze 3 by slušné dvojici vyšla asi v 34 %. S bodem za sousední místo je to 58 % a naslepo 21 %. Mapa tím navíc něco znamená, není to jen jiná mřížka obrázků.
- `tanecek`: zakázaný směr je společný a ukazuje ho PC, navíc má každý v polovině dob tajnou křeč, tedy ještě jeden zákaz jen pro sebe. Práh 6 z 10 zůstal. Slušná dvojice (v 70 % dob si všimne, co minule udělal druhý) uspěje asi v 63 %, naslepo v 19 % a dohoda na pořadí směrů v 75 %. S tajným zákazem pro každého by slušné dvojici vyšlo 6 shod jen v 10 %.
- `ohnostroj`: zadání je 4 až 7,5 s místo 9 s, aby se partie vešla do minuty. Doutnák chytne, až drží oba, a čekání na druhého se odečte. Délku stisku měří telefon a cesta stisku po síti se odečítá podle doby, za kterou přišla odpověď. Pauza uprostřed držení kolo zapálí znovu. V simulaci uspěje slušná dvojice (chyba tempa 10 %, náhodná chyba 8 %) v 55 %, sehraná v 90 % a naslepo ve 3 %.
- `cesta_domu`: se zastávkami 2 z 5 na náhodných místech vyhrávala dohoda „dvě nejblíž hospodě“ v 99 % her. Na souměrném dvoře s náhodným zrcadlem vyjde každá zkoušená dohoda nejvýš asi v polovině her. Na 2 povedená kola ze 3 by i dvojice se šancí 60 % vyhrála jen ve 48 %, s průměrem za celou hru má slušná dvojice 54 % a naslepo je to 26 %.
- `holubi`: s původními ±50 % a hejnem losovaným po kusech stačilo říkat pořád 46 a vyšlo to v 86 % her. S ±35 % a losováním po násobcích vyhraje nejlepší pevné číslo jen asi 34 %. Slušná dvojice (vlastní chyba odhadu 18 %, část chyby společná) uspěje s tolerancí 20 % asi v 54 %, naslepo v 1 %. Dohoda na třech velikostech (18, 37, 70) vyhraje asi 80 %, pořád ale musí oba hejno odhadnout a zařadit stejně.

### B) Proti sobě: 17 her

| # | Hra (`id`) | Co dělají telefony | Co ukazuje PC | Výhra |
|---|---|---|---|---|
| 9 | **Sumo na gauči** (`sumo`) | Joystick a tlačítko pro ráz ramenem | Dvě figurky na obřím houpavém gauči | 2 shození ze 3 |
| 10 | **Plameňák** (`plamenak`) | Drž a nafukuj, pusť včas. Mez prasknutí je tajná a každé kolo jiná | Dva rostoucí nafukovací plameňáci | Větší neprasklý ve 2 kolech ze 3 |
| 11 | **Betonový pinec** (`pinec`) | Prstem posouvej pálku. Pohyb při úderu dává míčku faleš | Betonový stůl na dvoře, míček zrychluje | První na 5 bodů, nebo víc bodů v čase |
| 12 | **Koloběžky** (`kolobezky`) | Švihem měň pruh, nahoru skoč | Dvě souběžné noční ulice s kanály, psy a popelnicemi | Dál po 35 s |
| 13 | **Popelnice** (`popelnice`) | Švihem házej pytle, směr a síla podle prstu | Dva balkony a kontejner, který jezdí po dvoře | Víc zásahů za 30 s |
| 14 | **Holubí nálet** (`nalet`) | Joystick řídí holuba, tlačítko pouští náklad | Sídliště shora, auta, prádlo a chodci s různými body | Víc bodů za 35 s |
| 15 | **Schody do Valhaly** (`valhala`) | Klepni vlevo nebo vpravo podle dalšího schodu. Chyba znamená pád o pár schodů | Dvě figurky běží po schodišti v oblacích. Prvnímu nahoře se otevřou brány a za nimi stojí obří brko s trávou **[zadání 28. 12.]** | První u brány vyhrává a dostane 1 Palici navíc. Když nikdo nedojde včas, vyhrává ten výš, ale bez Palice |
| 16 | **Okna** (`okna`) | Klepej na okna, která se rozsvítí. Naštvaný soused bod bere | Fasáda paneláku, okna se barví podle hráče | Víc oken za 35 s |
| 17 | **Pašerák** (`paserak`) | Oba zároveň schovají zboží do jedné ze svých 3 tašek a na jednu ukážou, klidně falešně. Pak oba prohledají jednu soupeřovu | Celní kontrola, rentgen sjede na prohledávanou tašku, poražený skončí v kleci | Víc bodů po 3 kolech. Nález boduje celníkovi, propašované zboží pašerákovi. Když jde o ukázanou tašku (bylo v ní zboží, nebo ji celník otevřel), hraje se o 2 body, jinak o 1 |
| 18 | **Kelímky** (`kelimky`) | Sleduj na PC míchání a klepni na správný kelímek | Stolek podvodníka, kelímky každé kolo rychlejší | Víc bodů z 5 kol. Bod za správný tip, při dvou správných navíc bod rychlejšímu. Reakci měří telefon a půlka cesty po síti se přičte, takže Wi-Fi nerozhoduje. Rozdíl do 10 ms je nastejno |
| 19 | **Nákupní košík** (`kosik`) | Zapamatuj si řadu obrázků z PC a naťukej ji. Oba zároveň, řada roste ze 4 na 8 | Pás u pokladny v samoobsluze, dvě účtenky s fajfkami, vítěz odjede ve vozíku | Soupeř se splete dřív. Řady mají 4, 5, 6 a 8 věcí, na naťukání je 2 s a 0,8 s na věc. Při stejném výsledku rozhoduje součet časů, měří je telefon |
| 20 | **Kapr ve vaně** (`kapr`) | Po záběru rychle klepni a pak podržením drž napětí vlasce v zelené zóně | Dvě vany, dva kapři, spousta vody | První vytáhne kapra, nebo má víc nataženo v čase |
| 21 | **Řízky ve vzduchu** (`rizky`) | Tahem krájej letící jídlo, budíku se vyhni | Kuchyň, dvě prkýnka a kusy jídla všude | Víc bodů za 30 s |
| 22 | **Motání** (`motani`) | Tři kroky: nasypat náklonem, zavinout obkreslením křivky, zalepit rovným tahem | Dva stoly a dva obří výtvory, porota z diváků | Vyšší součet přesnosti a rychlosti |
| 23 | **Vozíky** (`voziky`) | Joystick řídí nákupní vozík | Parkoviště hypermarketu s mincemi, po nárazu mince vypadnou | Víc mincí za 40 s |
| 24 | **Zábradlí** (`zabradli`) | Náklonem telefonu drž rovnováhu, vítr sílí | Dvě figurky na zábradlí střechy, dole hromada matrací | Kdo spadne později. Vítr je pro oba stejný, na plno zesílí za 40 s a po 50 s je konec. Po návratu telefonu na 1,8 s ztichne, než si telefon znovu najde rovinu (nejvýš 5× za zápas) |
| 25 | **Babka v okně** (`babka_okno`) | Drž a plížíš se. Když se babka otočí, pusť | Noční dvůr, okno ve druhém patře, dvě figurky v křoví | První u vchodu, nebo dál v čase |

### C) Spolu: 5 her

| # | Hra (`id`) | Co dělají telefony | Co ukazuje PC | Úspěch |
|---|---|---|---|---|
| 26 | **Rozvoz** (`rozvoz`) | Jeden točí volantem, druhý má plyn a brzdu | Skútr s pizzou v nočních ulicích | Dojet do 60 s se zbytkem pizzy |
| 27 | **Cesta na záchod** (`zachod`) | Jeden vidí půdorys bytu, druhý jde joystickem, po každé hře se vystřídají. Mluvit se smí | Tma a jen malý kruh světla, po nárazu se budí máma. Hračky na zemi v půdorysu nejsou a po bytě chodí kocour | Dojít do 60 s s nejvýš 2 nárazy, třetí mámu probudí. Tiché dotknutí se nepočítá a po nárazu je 1,5 s klid |
| 28 | **Pojistky** (`pojistky`) | Jeden vidí skříň s dráty, druhý obrázkový návod. Mluvit se smí | Tmavý panelák, po každém modulu se rozsvítí patro | 3 moduly do 60 s, nejvýš 2 chyby |
| 29 | **Stěhování gauče** (`stehovani`) | Každý joystickem nese jeden konec | Schodiště s ostrými rohy a sousedy | Donést gauč do 60 s s nejvýš 5 nárazy |
| 30 | **Záchranná deka** (`deka`) | Každý posouvá svůj konec deky | Z oken padají věci, deka musí být pod nimi a napnutá | Chytit 8 z 12 |

### D) Jen na jedné mapě: 9 her **[zadání 28. 12.]**

Každá mapa má navíc 3 minihry pro oba hráče, které se losují jen na ní. V `info()` mají `maps = ["<klíč>"]`. Platí pro ně stejná pravidla jako pro ostatní. **[volba: konkrétní hry]**

| # | Mapa | Hra (`id`) | Druh | Co dělají telefony | Co ukazuje PC | Výhra |
|---|---|---|---|---|---|---|
| 31 | Sídliště | **Klepadlo** (`klepadlo`) | proti sobě | Klepej do koberce v rytmu, rytmus se zrychluje a vynechává | Dvě klepadla na dvoře, oblaka prachu, z koberce padají ztracené věci | Víc přesných úderů za 30 s |
| 32 | Sídliště | **Noční autobus** (`autobus`) | proti sobě | Švihni proti směru, kam to s autobusem hodí. Na PC je chvíli předem vidět zatáčka nebo brzda | Vnitřek autobusu, figurky na tyči, spící důchodce | Kdo déle ustojí jízdu, 3 pády a konec |
| 33 | Sídliště | **Sprejeři** (`sprejeri`) | spolu | Každý prstem stříká svou polovinu obrázku na zeď | Zeď garáže, šablona, blížící se baterka hlídky | Pokrýt 75 % šablony do 40 s a nejvýš 20 % mimo |
| 34 | Kopec | **Sekačky** (`sekacky`) | proti sobě | Joystick řídí zahradní traktůrek | Louka shora, posekaný pruh má barvu hráče a dá se přebrat | Víc plochy za 40 s |
| 35 | Kopec | **Pouťová střelnice** (`strelnice`) | proti sobě | Joystick míří, tlačítko střílí | Maringotka se střelnicí, plechovky, kachny a zlatý trpaslík | Víc bodů za 35 s |
| 36 | Kopec | **Ovce** (`ovce`) | spolu | Oba joystickem nahánějí stádo, ovce utíkají od figurek | Pastvina s ohradou a jednou ovcí, která má svůj názor | 8 z 10 ovcí v ohradě do 50 s |
| 37 | Valhala | **Thorovo kladivo** (`kladivo`) | proti sobě | Krouživým tahem kladivo roztoč a pusť ve správném úhlu | Dvě figurky na skále nad mraky, kladivo letí přes fjord | Delší ze 3 hodů |
| 38 | Valhala | **Blesky** (`blesky`) | proti sobě | Joystick a tlačítko pro odstrčení | Kruhová aréna v oblacích, dlaždice před úderem zčervenají a pak zmizí | 2 kola ze 3, vyhrává poslední stojící |
| 39 | Valhala | **Drakkar** (`drakkar`) | spolu | Každý má vesla na jedné straně lodi, tahem dolů zabere | Loď mezi krami a pod mořským hadem | Doplout do 60 s, nejvýš 4 nárazy |

### E) Políčko Aktivita: 9 krátkých her pro jednoho **[zadání 28. 12.]**

Na každé mapě je asi 14 % políček Aktivita, tedy kolem tří zastávek za partii. Kdo na políčko stoupne, zahraje si sám hru na 8 až 15 sekund. Druhý telefon ukazuje „Koukej na PC“. Výsledek je 0 až 3 body a za ně 0, 2, 4 nebo 6 prachů. Pak pokračuje další hráč. Do statistiky vyhraných miniher se nepočítá. **[volba]**

| Mapa | Aktivita (`id`) | Telefon | PC | Body |
|---|---|---|---|---|
| Sídliště | **Automat** (`automat`) | Třemi klepnutími zastav tři válce | Oprýskaný automat v hospodě | Dva stejné symboly 1, tři 2, tři koruny 3 |
| Sídliště | **Koš** (`kos`) | Švihem hoď 3× na koš | Hřiště, obruč bez síťky, vzdálenost i vítr se mění | Bod za koš |
| Sídliště | **Výtah** (`vytah`) | Drž, výtah jede. Pusť přesně v označeném patře | Průřez panelákem, v patrech bydlí divní lidé | Do 18 cm 3, do 40 cm 2, do 90 cm 1 |
| Kopec | **Houby** (`houby`) | Klepej na jedlé, muchomůrky nech být | Mechová paseka, houby vykukují a mizí | Podle počtu za 10 s, muchomůrka ubírá |
| Kopec | **Polena** (`polena`) | Klepni, když je sekera nad středem | Špalek před chatou, 3 polena, každé rychlejší | Bod za rozštípnuté |
| Kopec | **Med** (`med`) | Drž ruku v úlu a včas uteč | Úl bzučí čím dál víc, včely rudnou | Čím déle, tím víc, po žihadle 0 |
| Valhala | **Sekery** (`sekery`) | Klepnutím hoď 3 sekery | Otáčející se štít, trefit volné místo mezi sekerami | Bod za zaseknutou |
| Valhala | **Medovina** (`medovina`) | Drž a nalévej, pusť u rysky. Pěna ještě doroste | Obří roh a netrpělivý Viking | Podle vzdálenosti od rysky, po přelití 0 |
| Valhala | **Runy** (`runy`) | Zopakuj řadu run, která se rozsvítí | Runový kámen, řady po 3, 4 a 5 | Bod za správnou řadu |

Žádná aktivita nedá všechny body bez zásahu hráče a náhodné klepání nesmí vynést v průměru víc než 1 bod. Aby aktivity nezlevnily Palice, ubylo políček s výplatou (z 58 na 42 %). Simulace drží stejný cíl 40 až 55 % zastávek s dost prachy.

### F) Joystick a tlačítko: 6 her navíc **[zadání 28. 12.]**

Všechny proti sobě, na všech mapách, telefon na šířku, na PC pohled shora nebo šikmo shora, aby byl pořád vidět celý prostor. Tanky zadal uživatel podrobně, ostatní jsou **[volba]**.

| # | Hra (`id`) | Joystick a tlačítko | Co ukazuje PC | Výhra |
|---|---|---|---|---|
| 40 | **Tanky** (`tanky`) | Jízda, mírné vychýlení jen otáčí. Tlačítko střílí, nabíjí se asi 3 až 4 s | Velké 3D bludiště shora. Střely se prvních 25 s neodrážejí, pak 2×, 3× a nakonec hromadně. Barva střely ukazuje, kolik odrazů jí zbývá. Vlastní střela neublíží. Bez zmenšující se zóny | První na 5 zásahů, nebo víc zásahů za 75 s. Po zásahu se tank objeví jinde a chvíli je nezranitelný |
| 41 | **Petardy** (`petardy`) | Chůze po sklepním bludišti. Tlačítko položí petardu | Sklepní kóje s bednami. Petarda za 2 s bouchne do kříže a bedny rozbije. V bednách je delší dosah, víc petard a rychlejší boty | Soupeř přijde o 3 životy. Od 45. sekundy padají ze stropu trubky a prostor ubývá, strop 75 s |
| 42 | **UFO a krávy** (`ufo`) | Let se setrvačností. Podržené tlačítko zapne paprsek a zvedá krávu | Noční pastvina, dva talíře, sedlák s vidlemi. Náraz do soupeře mu krávu vyklepne | Víc krav ve své lodi za 45 s |
| 43 | **Hokejbal** (`hokejbal`) | Běh. Podržené tlačítko napřahuje, puštění střílí, bez míčku je to ráz | Plácek mezi garážemi, branky z popelnic, diváci v oknech | První na 3 góly, nebo víc gólů za 60 s |
| 44 | **Kocour a myš** (`kocour`) | Běh po tmavém bytě. Tlačítko je krátký úprk, kocourovi skok | Myš sbírá sýr, kocour vidí jen kužel světla z očí. Po 25 s se role prohodí | Víc sýrů. Chycená myš o dva přijde a začíná v díře |
| 45 | **Koulovaná** (`koulovacka`) | Běh za barikádou. Podržení určí délku hodu | Zasněžený dvůr, barikády ze sněhu se zásahy rozpadají, na zemi se dá nabrat sníh | První na 5 zásahů, nebo víc za 50 s |

Miniher pro oba hráče je tak celkem 49, na jedné mapě se jich losuje 43.

U her s rozdílnou rolí se role při dalším losování prohodí, i když přijde až v jiné partii.

### Náklon

Zábradlí a Motání používají senzor náklonu. Když ho zařízení nemá, nebo běží Ovladač na PC, objeví se místo něj posuvník. Výchozí polohu telefonu si hra vezme při startu minihry.

### Jak často se hraje

Na střední mapě je při současném nastavení asi 5 rvaček za partii. Výchozí nastavení se změní na rvačku po každém kole, tedy asi 11. **[volba]** Volby po 2 a 3 kolech zůstávají.

- **Prachy:** dvojnásobek rvaček by udělal z Palic samozřejmost. Při rvačce po každém kole se proto odměny z miniher sníží zhruba na polovinu: souboj +6 a +2, u sázky o Hulivu +3 a +1, remíza +3, kooperace +4, u sázky o Hulivu +2. Ceny Palic zůstávají. Cíl simulace: na Palici má hráč při 40 až 55 % zastávek u stánku.
- **Potahy:** už teď se při rvačce po každém kole hraje víc o prachy (60 %). Cíl simulace na střední mapě je nejvýš 16 hozených potahů dohromady. Když vyjde víc, sníží se podíl sázek o Hulivu. Strop 10 potahů na hráče i Stopka platí dál.
- **Paměť mezi partiemi:** co už se losovalo, kdo měl jakou roli, se ukládá do vlastního souboru pro danou dvojici telefonů. Vydrží odvetu i zavření hry na PC, takže se minihry neopakují, dokud neproběhnou všechny.

## 7. Společný základ

- **Ovládací prvky telefonu:** joystick, podržení, směrový švih, volný tah, náklon s náhradou, mřížka obrázků, otočné kolečko, posuvník. Jednou napsané a otestované, minihry je jen skládají.
- **Společná logika:** tajná volba s odhalením, kola a skóre, odpočet, jednoduchý pohyb a nárazy kruhů v aréně. Vše bez uzlů, aby šlo testovat.
- **Společné prvky scén na PC:** ukazatel času, skóre a výhra navazují na nové UI a nahrazují dnešní popisky v `herna/scene_screen.gd`.
- **Obrázky pro telefon:** nástroj vyrenderuje modely do malých obrázků mimo `assets/`, aby je telefon mohl načíst.
- **Síť:** dnes každý vstup okamžitě odešle oběma telefonům nový pohled. U joysticku by to síť zahltilo, takže průběžné vstupy (nejvýš 20 za sekundu) počkají na pravidelné odeslání, které je dnes 15× za sekundu.
- **Verze:** změní se číslo síťového protokolu, takže starý telefon s novým PC slušně odmítne spojení a řekne proč.
- **Odezva:** kde rozhoduje rychlost jednotlivce, měří čas telefon od vykreslení jako v Šerifovi. U Ohňostroje rozhoduje délka stisku změřená telefonem, takže na zpoždění Wi-Fi nezáleží.
- **Čtyři staré minihry** přejdou na nové UI. Pravidla se mění jen Telepatii, která má místo otázek obrázky.

## 8. Postup

Práce běží na větvi `sidliste`. Každý subagent má vlastní pracovní kopii a vlastní soubory, výsledky slučuji já. Společné soubory (seznam miniher, vzhled) měním jen já, nebo ten, komu je kolo přiděluje.

| Kolo | Subagent 1 | Subagent 2 | Subagent 3 |
|---|---|---|---|
| **1** | Mapa sídliště | UI pro PC i telefon | Společný základ a tři vzorové hry: Garáže, Sumo, Deka |
| **2 až 6** | 2 minihry | 2 minihry | 2 minihry |
| **7** | Sídliště: 3 minihry a 3 aktivity | Kopec: 3 minihry a 3 aktivity | Valhala: 3 minihry a 3 aktivity |
| **8** | Celková kontrola a opravy: jednotný vzhled, vyvážení, výkon | | |

V kolech 2 až 6 vznikne zbylých 27 her, tedy čtyři kola po šesti a poslední po třech. V 1. kole se nejdřív dohodnou názvy společných prvků, aby na sebe UI a základ nečekaly. Po 1. kole si prohlédnu všechno pohromadě a teprve pak pustím další, aby se chyba základu nerozkopírovala do třiceti her. Po 2. kole připravím zkušební APK a EXE, aby šlo ovládání zkusit na skutečných telefonech. Na zkoušku se nečeká, připomínky se zapracují průběžně.

## 9. Kdy je minihra hotová

1. Testy pravidel: výhra, prohra, remíza, časový strop, neplatné vstupy, konec bez jediného dotyku.
2. Test tajemství: pohled jednoho hráče neobsahuje tajná data druhého.
3. Robot ji dohraje přes skutečnou síť mezi Hernou a dvěma Ovladači, bez chyb ve výpisu.
4. Snímky PC i telefonu ze začátku, průběhu a konce. Prohlížím je já a slabé vracím k přepracování.
5. Scéna má vlastní prostředí a aspoň dva vlastní modely, figurky v ní reagují na dění.

Pro celek navíc: všechny testy, celé partie robotů na obou mapách, simulace délky a potahů, na tomto PC (RTX 4060, 1600×900) aspoň 90 FPS na mapě i ve scénách. Co ověřit neumím, je pocit z ovládání na skutečném telefonu a výkon na slabším PC. To zůstane v závěrečné zprávě napsané.

## 10. Vydání

Hotová větev se nabídne ke sloučení do `main` a k vydání verze 0.2.0 na GitHubu. Obojí až na pokyn uživatele.

## 11. Na staviteli

Přesné rozměry a tvar cesty, počty a podoba modelů, konkrétní obrázky ve volbách, rychlosti a obtížnost, rozdělení her mezi subagenty v kolech 2 až 6.
