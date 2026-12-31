# Vodič za razvoj

[English](DEVELOPMENT.md) · [Русский](DEVELOPMENT_RU.md) · [Srpski](DEVELOPMENT_SR.md)

Preduslovi i komande za izgradnju su u [README dokumentu](../README_SR.md), a pakovanje u [vodiču za izdanja](RELEASING_SR.md).

## Lokalna izgradnja

Komanda Run u Codexu poziva `script/build_and_run.sh`. Za izgradnju bez pokretanja koristite `./script/build.sh`. Uz dodatni Metal kompajler dobija se prevedena biblioteka metallib. Inače paket sadrži izvorni kod šejdera za lokalno prevođenje pri pokretanju. Za rad aplikacije nisu potrebni spoljni paketi.

Za proveru životnog ciklusa interfejsa i slika pokrenite `./script/verify.sh`. Pogledajte [specifikaciju](../SPECIFICATION_SR.md), [raniji izveštaj o prihvatanju](ACCEPTANCE_SR.md) i [regresioni test crnog pregleda](validation/black-preview-0.1.3_SR.md).

## Reprodukcija i snimanje

```sh
open -n dist/ThreeBodyPreview.app --args --preset eight --seed 42 --size 1440x900
open -n dist/ThreeBodyPreview.app --args --preset choreography --seed 42
open -n dist/ThreeBodyPreview.app --args --preset new-year
open -n dist/ThreeBodyPreview.app --args --preset dragonfly --seed 42 --mode cinematic
open -n dist/ThreeBodyPreview.app --args --preset binary --seed 17 --mode cinematic
open -n dist/ThreeBodyPreview.app --args --preset eight --seed 42 --time 12 --size 1920x1200 --snapshot "$PWD/artifacts/eight.png"
open -n dist/ThreeBodyPreview.app --args --capture "$PWD/artifacts/visual" --size 1920x1200
open -n dist/ThreeBodyPreview.app --args --lifecycle-test --log "$PWD/artifacts/lifecycle.log"
open -n dist/ThreeBodyPreview.app --args --benchmark 60 --pixels 3840x2160 --log "$PWD/artifacts/benchmark.json"
```

`--capture` snima tri PNG slike iz produkcijskog renderera i 40 sekundi videa H.264 (1280×800, 30 kadrova/s). `--no-video` preskače video. Prelazi se traže na 18 s i 28 s, a na 29,5 s u mraku se uključuje Cinematic. Snimanje van realnog vremena **ne meri FPS**. Za sliku bliskog prolaska pretražuje se postojeća deterministička putanja. Pri običnom pokretanju scene nema te pretrage.

Za merenja `--pixels` određuje veličinu površine Metala nezavisno od veličine prozora u tačkama. Test crta u produkcijsku teksturu van ekrana i kada je prozor prekriven. Običan pregled se pauzira kada je skriven. Mere se učestalost slanja kadrova i trajanje GPU komandi. Stvarni prikaz na monitoru nije garantovan. Zagrevanje traje tri sekunde. Detalji i ograničenja su u [izveštaju o prihvatanju](ACCEPTANCE_SR.md).

## Arhitektura

- `Sources/Core` obuhvata dinamiku dvostruke preciznosti, scene, ograničenu istoriju tragova, podešavanja, kameru i stanje epizode. Koristi Foundation i CryptoKit bez zavisnosti od interfejsa i Metala.
- `Sources/Rendering` sadrži zajednički Metal renderer, šejdere i izvorni panel podešavanja. Koristi linearni HDR međurezultat RGBA16Float, aditivno mešanje zvezda i tragova, analitičko izglađivanje linija, razdvojiv filter sjaja niže rezolucije, tonsko preslikavanje u SDR i sRGB izlaz sa statičkim diteringom.
- `Sources/Saver` sadrži malu potklasu `ScreenSaverView`, jedan sistemski povratni poziv animacije, izričito crtanje u pauzirani `MTKView` i posebno stanje za svaki prikaz.
- `Sources/Preview` obuhvata aplikaciju AppKit, komande, snimanje iz produkcijskog renderera, merenja i samostalni test životnog ciklusa modula.

Istovremeno su u obradi do tri GPU komande. Baferi temena se ponovo koriste. Tri zvezde dele do 1.600 uzoraka tragova. Zamena odredišta čeka pražnjenje reda. Pri zaustavljanju modul ignoriše zakasnele pozive, resetuje sat, čeka završetak poslatih komandi i oslobađa renderer i Metal prikaz. Zasebna provera na 0,5 s prati povezani proces bez pokretanja iscrtavanja. Završene sesije ne mogu ponovo pokrenuti zadržane prikaze. Nezavisni pregled pri odvajanju oslobađa renderer i može se nastaviti pri ponovnom povezivanju. Izričito zaustavljanje u međuvremenu otkazuje nastavak. Jednobojna pozadina koristi updateLayer() bez rasterske podloge. Kadrovi nulte veličine, bez prozora ili drawable objekta se preskaču. Svaki ekran ima svoju scenu.

Na macOS-u 27.2.1 pokretanje preko celog ekrana može poslati dodatni start aktivnom pregledu u podešavanjima. Pregled pamti taj proces odvojeno od svoje sesije. Posle zaustavljanja na svakih 250 ms do jedne sekunde proverava da li je odgovarajući prikaz preko celog ekrana zaustavljen u istom procesu i da li pogon miruje. Za nastavak isti prozor mora biti vidljiv. Prekriven prozor čeka obaveštenje o vidljivosti. Novi start, zaustavljanje ili promena prozora otkazuju proveru. Samo redovni tajmer ScreenSaverView pokreće kadrove. Pogledajte [zapis instalirane verzije](validation/0.3.1_SR.md#dijagnostika-instalirane-izgradnje-22).

Auto traži 30 FPS na bateriji, u režimu štednje energije ili iznad 8,4 miliona piksela, inače 60 FPS. Low koristi 30 FPS i četvrtinu dimenzija za sjaj, High traži 60 FPS. Auto i High obično koriste polovinu dimenzija za sjaj. Kvalitet ne menja jednačine ni fiksni korak simulacije.

## Reprodukcija koreografija

U `script/orbits.csv` je 150 punih koreografija iz tomova 01–09 i 11 [kataloga problema tri tela](https://github.com/suvakov/three-body-catalogue/tree/f1b85b8883e3b884a1753710277eda0fcc652ab0/data). ThreeBody im daje nazive i rotira uske oblike za četvrt kruga. To su numerička rešenja. Integracija sa fiksnim korakom u realnom vremenu može odstupiti pre prvog povratka.

Za lokalno obnavljanje resursa iz Gita pokrenite `python3 script/make_orbits.py`. Tejlorov rešavač proverava zatvaranje, fazne pomake i interpolaciju na sredinama intervala. Orbits.bin prati redosled manifesta. Svaka orbita zauzima 96 KiB sa 12.288 ravnomerno vremenski raspoređenih parova koordinata Float32 u formatu little-endian. Orbits.json navodi period, ID iz kataloga i SHA-256 za svaki zapis. Oba paketa sadrže [podatke o autorima i izvorima](../Resources/Orbits.txt).

Katalog čuva manifest i datoteku otvorenu samo za čitanje. Pri izboru orbite čita se jedan zapis od 96 KiB sa njegovog pomeraja, proverava se heš i samo ta kriva se pretvara u Double. Oštećen zapis se preskače pre čuvanja izbora. Ako nijedan preostali zapis ni ceo naredni krug ne uspeju, pokreće se Figure Eight u realnom vremenu.

Za nasumični izbor koristite `--preset choreography`, a za određenu orbitu navedite ID iz manifesta, recimo `dragonfly` ili `star-knot`. Epizoda traje jedan period pri izabranoj brzini. Bira se među preostalim oznakama. Pri prvom izboru novog kruga izostavlja se poslednja prikazana orbita. Aplikacija i čuvar ekrana pamte redove zasebno u svojim podešavanjima. Pri prelasku sa 0.2.0 svakom redu se dodaje 100 novih oznaka. Zbog migracije zadržite prvih 50 oznaka na početku manifesta. Sistemski pregled, snimanje, merenja i fiksno seme koriste redove u memoriji. JSON za ponavljanje čuva seme, tekući ID i preostale izbore.

Periodična interpolacija Catmull–Rom izračunava tačke iste krive sa pomacima 0, T/3 i 2T/3. Tragovi počinju na položajima koje određuje seme i uzorkuju se na 0,005 jedinica. Metal crta samo pređene segmente od početka scene. Kontura se zatvara posle T/3. Kamera ostavlja mesta za pomeranje i zum od ±2% tokom 60 aktivnih sekundi. Seme za ponavljanje bira jednu od pet paleta po epizodi bez pomeranja generatora orbita. Šejder koristi iste boje za zvezde, tragove i mrežu. Najbliža zvezda zasebno utiče na svaki oreol. Bafer konture se menja u mraku na sredini prelaza. Neispravne krive se preskaču. Ako katalog nije dostupan, pokreće se simulacija Figure Eight.

## Fizika u realnom vremenu i scene

Bezdimenzioni ravanski problem sa G = 1 i masama 1. Brzinski Verletov algoritam, korak **1/2400**, na CPU-u Double, a Float tek pri predaji rendereru. Jedna aktivna sekunda prikaza odgovara **0,18 jedinica vremena simulacije × brzina**. Akumulator je ograničen na 0,09 jedinica odnosno 216 koraka po pozivu. Pauze duže od 250 ms se ne nadoknađuju. Kadar se interpolira između prethodnog i trenutnog stanja. Nema veštačkih sila, zidova ni korekcija energije ili brzine.

Referentna `eight` koristi zakon obrnutih kvadrata bez ublažavanja. Zaokružene početne uslove autora Simó objavio je [Richard Montgomery sa UCSC-a](https://people.ucsc.edu/~rmont/Nbdy/NbdyB.html). Period **6.32591398** je sa slike 1 u [radu Chenciner i Montgomery, Annals of Mathematics 152 (2000), 881–901](https://arxiv.org/pdf/math/0011268). Konfiguracija sa UCSC-a rotirana je za π u odnosu na rad. Zbog zaokruživanja i fiksnog koraka tolerancija povratka iznosi 0,001 svetske jedinice. Test ne dokazuje tačnu periodičnost na beskonačnom intervalu.

Prvobitne konfiguracije

| ID | Vrsta kretanja | Najviše aktivnih sekundi |
|---|---|---:|
| `eight` | Referentna osmica bez ublažavanja | 150 |
| `ribbon` | Mali poremećaj brzina osmice | 120 |
| `tide` | Razmena sa poremećajem | 135 |
| `ember` | Jača asimetrična razmena | 150 |
| `drift` | Haotični poremećaj | 165 |
| `binary` | Interakcija bliskog para i pratioca | 180 |
| `satellite` | Udaljeniji pratilac | 180 |
| `exchange` | Ekscentrična hijerarhijska trojka | 180 |

Sve scene osim `eight` koriste Plamerovo ublažavanje ε = **0,055** za ubrzanje i potencijalnu energiju. Sedam autorskih scena osmišljeno je za prikaz bez tvrdnje da su objavljene periodične orbite. Seme određuje orijentaciju i ponovljiv redosled, bez garancije matematičke jedinstvenosti. Auto izbegava uzastopna ponavljanja. Figure Eight se ponovo pokreće u konačnim epizodama. Determinističko zagrevanje od 1,8 jedinica daje početnu istoriju za deset sekundi prikaza.

Tačke traga se čuvaju u svetskim koordinatama na svakih 12 koraka (0,005 jedinica simulacije). Pri 1× trag bledi za 8–25 aktivnih sekundi. Pri 0,5× traje dvostruko duže, a pri 2× upola kraće. Gustina i trajanje su isti pri 30 i 60 FPS.

Epizoda bledi 1,5 s, u mraku se menja celo stanje i nova scena se pojavljuje za 1,5 s. Vide se samo tri tela. Kraj nastupa po isteku vremena, pri rastojanju ispod 0,025, poluprečniku iznad 5,5, izlasku zvezde iz 87% projektovanog kadra, nekonačnoj vrednosti ili normalizovanoj grešci energije iznad 0,002. Binarne i haotične scene ponekad ranije dosegnu granicu, naročito pri 2×. Testovi beleže taj namerni bezbedni izlaz. Kamera se ne udaljava beskonačno da bi pratila telo koje odlazi.

Kamera polako prati centar mase. Korekcija razmere ima ograničenu brzinu i histerezu od 8% ka spolja i 22% ka unutra. Gravity Fabric prikazuje zbirni potencijal kao površinu sa zasebnim izglađivanjem i ograničenom dubinom. Ilustracija ne modeluje opštu relativnost i ne utiče na dinamiku.


## Sličica čuvara ekrana u galeriji

Za galeriju podešavanja koriste se `Resources/thumbnail.png` (480×312) i `thumbnail@2x.png` (960×624). Modul navodi `ScreenSaverThumbnail` odvojeno od ikone aplikacije i animiranog pregleda. Za ponovno crtanje osmice sa tri tela pokrenite `swift script/make_thumbnail.swift Resources`. Provera paketa obuhvata metapodatke i dimenzije obe PNG slike.

## Demo u pregledaču

Iz korena repozitorijuma pokrenite statički plejer lokalno pomoću Pythona 3.

```sh
python3 script/build_web.py
python3 -m http.server 8000 --bind 127.0.0.1 --directory build/site
```

Otvorite [localhost:8000](http://localhost:8000/). Menjajte orbite strelicama ili prevlačenjem. Razmaknica pauzira, a F uključuje prikaz preko celog ekrana gde je podržan. Fragment URL-a bira orbitu, recimo [Blue Morpho](https://rislanov.github.io/3-body-osx-screensaver/#blue-morpho). Uz Reduce Motion plejer počinje pauziran sa celom konturom. Uključivanje te opcije tokom reprodukcije pauzira scenu u trenutnoj fazi. Pritisnite Play za nastavak.

Izvoz čita osam oznaka iz `FEATURED`, proverava SHA-256 i kopira izvornih 12.288 parova float vrednosti u formatu little-endian po orbiti. Plejer koristi istu periodičnu interpolaciju Catmull–Rom i pomake za trećinu perioda kao čuvar ekrana. Pri običnom pokretanju zvezde počinju bez tragova i otkrivaju samo pređene segmente. Zajedno završe konturu za trećinu perioda. Paleta odgovara aplikaciji sa semenom 42.

Kao u čuvaru ekrana brzina množi 0,18 jedinica simulacije po aktivnoj sekundi. Dostupne su brzine 1×, 2×, 5× i 10×. Galerija počinje pri 5×. Ručni izbor ostaje pri promeni scene. Period traje `period / (0.18 * speed)` sekundi. Pri automatskoj promeni kretanje staje tokom 1,5 s nestajanja i 1,5 s pojavljivanja, kao u čuvaru ekrana. Ručni izbor i Reduce Motion preskaču prelaze.

Za ponovno generisanje resursa New Year instalirajte NumPy, SciPy i Pillow i pokrenite `python3 script/make_new_year.py`.

Izaberite [New Year](https://rislanov.github.io/3-body-osx-screensaver/#new-year) za ponavljanje jelke pri standardnoj brzini aplikacije 2× izvan ciklusa osam orbita. Pri prvom izboru učitavaju se izvorna maska sjaja i 24.000 naizmenično raspoređenih uzoraka tri nezavisne putanje. Preko spoja se koristi linearna interpolacija uz neprekidno pomeranje kamere. Prolaz WebGL2 odgovara funkciji `newYearFragment` i direktno daje ekranski RGB.

U WebGL2 su preneti prolazi Cinematic iz `Sources/Rendering/Shaders.metal`, sa istim pomeranjem kamere, perspektivom, slabljenjem tragova i sjajem zavisnim od blizine. Svetlo se sabira u linearnoj teksturi RGBA16F, zatim slede sjaj u pola rezolucije, tonsko preslikavanje i sRGB kodiranje. Platno je ograničeno na oko četiri megapiksela. Bez WebGL2 ili odredišta sa pokretnim zarezom Canvas 2D približno prikazuje osvetljenje.

Za vizuelno poređenje snimite pregled aplikacije sa `--preset dragonfly --mode cinematic --seed 42 --quality high --time 48 --size 960x600` pri početnim podešavanjima (2×, tragovi 18 s, sjaj 1). Uporedite sa `webgl(canvas)(scene(orbit, 0.5682303266525804, 48 * 0.36, 48, 960, 600))` na platnu 960×600 uz prvi zapis iz `loadOrbits()`. Za delimičnu konturu zamenite 48 sa 12 u komandi aplikacije i u oba vremenska argumenta.

Posle izvoza pokrenite `node --test Tests/Web/orbits.mjs` uz Node.js 22 ili noviji. Testovi proveravaju da li učitavanje u pregledaču čuva izvorne tačke i centar mase, kao i kadar kamere i tragove.

Orbit demo pokreće veb-testove za PR. Na GitHub Pages objavljuje samo `build/site` posle relevantnih izmena na grani `main`. Za proveru otvorite direktnu vezu u novoj kartici, promenite orbitu, pauzirajte, nastavite i probajte mobilni prikaz. Izdanje za macOS ima zaseban postupak.
