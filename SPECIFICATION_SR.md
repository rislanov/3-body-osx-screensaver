# ThreeBody · Specifikacija filmskog čuvara ekrana za macOS

[English](SPECIFICATION.md) · [Русский](SPECIFICATION_RU.md) · [Srpski](SPECIFICATION_SR.md)

Prevod prvobitnog projektnog zadatka. Zahtevi opisuju zamišljeni proizvod. Rezultati i preostale provere su u [izveštaju o prihvatanju](docs/ACCEPTANCE_SR.md).

## 1. Cilj i prioriteti

Napraviti potpun izvorni čuvar ekrana za macOS sa simulacijom tri tela u realnom vremenu. Potrebni su uglađeno kretanje, izražajni tragovi, meko svetlo i mirna kompozicija. Nastavni primer, prototip ili video u petlji nisu dovoljni.

Prioriteti redom su kvalitet slike i kretanja, pouzdanost, energetska efikasnost i dodatna podešavanja. Ispravna fizika i instalacija same ne znače da je proizvod spreman.

Na gotovo crnoj plavoj pozadini svetle tri zvezde u tirkiznoj, ružičastoj i zlatnoj boji. Za njima blede tanki tragovi. Ispod je perspektivna mreža sa gravitacionim udubljenjima. Ovaj opis određuje stil bez referentne slike.

Polazne odluke su Swift i Metal, Apple Silicon, dva režima i rad bez zvuka. Sitne nedoumice rešiti samostalno i zabeležiti u README dokumentu. Izbegavati nepotrebno širenje obima.

## 2. Platforma i sadržaj isporuke

- Glavna platforma je Apple Silicon, a osnovni ciljni računar MacBook Pro M1 Pro.
- Minimalna verzija je macOS 14.0. Svaku noviju verziju proveriti zasebno. Ciljna verzija izgradnje ne potvrđuje kompatibilnost.
- Isporučiti `ThreeBody.saver` i `ThreeBodyPreview.app` sa zajedničkom fizikom, iscrtavanjem, vizuelnim podešavanjima i logikom scena.
- Za integraciju koristiti ScreenSaver.framework i AppKit, za iscrtavanje Metal/MetalKit. SwiftUI je prihvatljiv za podešavanja i prozor pregleda, ali ne za svaki kadar.
- Jezgro fizike u Swiftu je nezavisno od interfejsa i Metala. Intel, App Store i žive pozadine nisu deo prvog izdanja.
- Potpuno lokalni rad bez WebView-a, Electrona, Python okruženja, udaljenih resursa, analitike, naloga i pozadinskih servisa.

Veb-okvir olakšava izradu prototipa, a video garantuje zadatu sliku. Izabrana je izvorna simulacija u realnom vremenu radi kontrole kvaliteta, potrošnje resursa i ponašanja čuvara ekrana.

## 3. Vizuelni stil

Svedena naučna vizuelizacija za veliki ekran. Puno tamnog prostora, mali svetli objekti i bez suvišnih detalja.

| Element | Početna paleta |
|---|---|
| Pozadina | Gotovo crna sa tamnoplavom nijansom, oko `#03050D` |
| Zvezda A | Hladna tirkizna, `#64DFFF` |
| Zvezda B | Prigušena ružičasta, `#FF7FA8` |
| Zvezda C | Topla zlatna, `#FFD58A` |
| Polje | Veoma tamna plavoljubičasta, znatno slabija od zvezda |

**Zvezde.** Sitna svetla jezgra, obojene korone i široki bledi oreoli. Moguće su suptilne proceduralne promene površine. Zvezde treba da deluju kao izvori svetla. Preklopljeni sjaj treba da zadrži boju bez belih mrlja.

**Tragovi.** Tanki i svetli uz zvezdu, postepeno se sužavaju i blede. Početi sa istorijom od 12–25 s pri 1× uz podesivu dužinu i jačinu. Čuvati tačke u svetskim koordinatama u ograničenom kružnom baferu da prate kameru. Gustina uzorkovanja i slabljenje ne zavise od FPS-a. Izbeći stepenice, prekide, oštre prelome i imitiranje tragova zamućenjem prethodnog kadra.

**Pozadina.** Blag taman gradijent, po želji nekoliko bledih udaljenih zvezda. Bez svetlih maglina, leteće prašine, stalnog treperenja ili efekta hipersvemira.

**Kompozicija.** Jasna izdaleka, sa marginama i naglaskom na interakcijama. Podržati 16:10, 16:9, 21:9 i male sistemske preglede bez rastezanja.

Podrazumevano sakriti tekst, logotipe, satove, jednačine, legende, FPS i komande.

## 4. Dva potpuna režima prikaza

### Gravity Fabric

Zvezde i tragovi su iznad tanke perspektivne mreže sa udubljenjima koja se glatko menjaju. Kretanje i polje čine jedinstvenu scenu.

- Blago nagnuti kameru iznad ravni kretanja. Visina zvezda iznad mreže je ukrasna.
- Izvori polja i zvezde imaju iste koordinate u ravni.
- Visina mreže prati zbir gravitacionih potencijala. Normalizovati i ograničiti dubinu samo pri prikazu.
- Blago obojiti oblast polja bojom odgovarajuće zvezde.
- Zvezde i tragovi imaju prednost. Mreža bledi u daljini i uz ivice.
- Izgladiti linije i suzbiti moare. Izbeći treperenje i gustu svetlu rešetku pri kretanju.

Ovo je umetnički prikaz Njutnovog potencijala. Opšta relativnost se ne modeluje. Deformacija mreže ne menja fiziku. Ne dodavati izmišljene gravitacione talase.

### Cinematic

Pri prvom pokretanju i resetovanju izabrati Cinematic, Choreography i 2×. Sačuvati podešavanja pri ažuriranju.

Iste zvezde i fizika bez mreže. Dovršena kompozicija sa čistim tamnim prostorom, izražajnim tragovima i svetlom. Ovo je pun režim za korisnike.

Oba režima su obavezna. Složenost nije razlog za izostavljanje režima Gravity Fabric.

## 5. Kretanje, kamera i prelazi

- Gotovo mirna kamera nežno prati centar mase uz ograničenu promenu razmere. Bez trzaja, stalnog okretanja, podrhtavanja i naglog zuma.
- Histerezom i ograničenjem brzine zuma sprečiti vidljivo pulsiranje pri bliskim prolascima.
- Za dve sekunde prikazati jasnu kompoziciju. Po potrebi unapred izračunati ograničeno početno stanje i kratku istoriju tragova. Izbeći skupu pretragu pri pokretanju.
- Pripremiti bar osam proverenih konfiguracija sa izražajnim haotičnim epizodama, parovima koji deluju sa trećom zvezdom i zasebnom periodičnom osmicom.
- Auto menja konfiguracije bez uzastopnih ponavljanja. Cilj je 90–240 aktivnih sekundi po epizodi. Definisati pretvaranje vremena prikaza u jedinice simulacije i proveriti ceo maksimalni interval uključujući 2×.
- I Figure Eight koristi konačne epizode i blag ponovni početak. Zaokruženi početni uslovi ne garantuju beskonačnu tačnu periodičnost.
- Omogućiti ponavljanje prema sceni, semenu i parametrima. Ne obećavati matematičku jedinstvenost svakog pokretanja.
- Završiti epizodu kada se telo trajno udaljava, kompozicija se naruši ili se dostignu numeričke granice. Ne udaljavati kameru beskonačno za telom.
- Postepeno ugasiti zvezde, tragove i polje, zameniti stanje u mraku i postepeno prikazati novu scenu. Ukupno 2,5–4 sekunde. Tamna pozadina je neprekidna, dve trojke se nikad ne preklapaju.
- Bez nevidljivih zidova, povratnih opruga, veštačkog privlačenja centru, vidljive teleportacije i menjanja brzine radi izgleda.

Posle završetka glavnih režima moguće je dodati generisanje slučajnih sistema. Ograničiti vreme i broj pokušaja, pretragu izvesti van kritičnog puta i obezbediti proverenu rezervnu scenu.

Naknadni zahtev uvodi nasumičan početak po pravilu. Dozvoljena je nasumična rotacija proverene putanje. Sačuvati ponavljanje sa fiksnim semenom.

## 6. Fizika i numerička stabilnost

- Tačno tri mase koje se međusobno gravitaciono privlače. Dovoljna je ravanska Njutnova dinamika sa 3D prikazom.
- Bezdimenzione jedinice uz `G = 1`. Na CPU-u koristiti `Double`, prelaz na `Float` tek pri predaji rendereru. Bez fizičkih jedinica vremena ili brzine dok se ne definiše razmera.
- Početi brzinskim Verletovim algoritmom ili metodom leapfrog sa fiksnim korakom. Korak odrediti testovima nezavisno od FPS-a. Drugi metod obrazložiti i jednako proveriti.
- Odvojiti simulaciju od iscrtavanja ograničenim akumulatorom vremena i interpolacijom. Kvalitet i 30/60 FPS ne menjaju jednačine ni parametre scena.
- Pod opterećenjem ograničiti nadoknađivanje vremena. Bezbednije je usporiti prikaz nego napraviti veliki nestabilan korak. Preskočiti vreme mirovanja računara.
- Za haotične scene dozvoljeno je malo ublažavanje. Navesti i dokumentovati vrednost koja je ista za ubrzanje i potencijalnu energiju i stalna tokom epizode.
- Referentnu osmicu proveriti objavljenim početnim uslovima i izvornim zakonom sile bez ublažavanja. Ublaženu verziju ne nazivati tačno periodičnom. Izglađivanje mreže je nezavisno od ublažavanja sile.
- Ista scena, seme, korak i vreme moraju dati isti rezultat u granicama tolerancije. Podudarnost svakog bita među platformama nije potrebna.
- Proveravati konačnost položaja, brzina, ubrzanja i energije. Sprečiti NaN, beskonačnost i neograničenu memoriju. Ne prikrivati greške korekcijama energije ili brzine.

## 7. Iscrtavanje i performanse

- Linearno mešanje boja, kontrolisan sjaj i završno tonsko preslikavanje u SDR. Obavezna je dobra slika na običnom SDR ekranu. HDR/EDR nije uslov za prvo izdanje.
- Smanjiti rezoluciju sjaja uz očuvanje detalja jezgara, tragova i mreže. Proveriti trake na tamnim gradijentima, oreole, preseke tragova i tanke linije.
- Za tri objekta izbeći zahtevno praćenje zraka i glomazan 3D pogon.
- Ponuditi Auto, High i Low. Na bateriji Auto daje prednost režimu 30 FPS i lakšoj naknadnoj obradi uz očuvanje brzine simulacije kada je moguće.
- Ciljevi za M1 Pro sa jednim aktivnim ekranom na mrežnom napajanju su Auto 60 FPS do uključivo 4K i stabilnih 30 FPS na 5K, poželjno 60 FPS. Rezultate potvrditi merenjem.
- Objaviti izmereni FPS, p95 trajanja kadra, potrošnju memorije, hardver, OS, rezoluciju, režim, podešavanja i napajanje. Ako ciljevi nisu dostignuti, prvo optimizovati sjaj, mrežu i bafere pa navesti ograničenja.
- Ograničiti tačke tragova, resurse GPU-a i istovremene komande. Posle zagrevanja potrošnja memorije ne sme rasti s vremenom.
- Posle zaustavljanja ne slati kadrove ni nastavljati simulaciju. Ispravno završiti poslate GPU komande. Ponovni start ne dodaje petlje iscrtavanja.

## 8. Integracija sa macOS-om

- Realizovati pun `ScreenSaverView` sa inicijalizacijom, `startAnimation()`, `animateOneFrame()`, `stopAnimation()` i sistemskim podešavanjima. Obraditi ponovljena pokretanja i zaustavljanja i zakasnele pozive.
- Čuvar ekrana ima jedan izvor kadrova. Sistemski poziv izričito crta u pauzirani `MTKView`. Pregled može imati sopstvenu petlju. Dva izvora ne smeju raditi zajedno.
- Podešavanja čuvara čuvati pod posebnim identifikatorom `ScreenSaverDefaults`. Pregled ima istu šemu i početne vrednosti. Zajedničko skladište je opciono. Za ponavljanje podržati uvoz i izvoz.
- Šejdere i resurse učitavati iz sopstvenog paketa bez pretpostavki o `Bundle.main`. Oba proizvoda moraju raditi bez izvornog koda i određene radne fascikle.
- Svaki prikaz ima zasebno stanje simulacije i renderera. U prvom izdanju svaki ekran prikazuje svoju scenu bez rastezanja.
- Obraditi Retina razmeru, promenu veličine, male preglede, nedostupne drawable objekte, promene ekrana, spavanje i buđenje. Proveriti veličinu i vidljivost nezavisno od `isPreview`. Preskočiti nulte dimenzije.
- Ne presretati lozinke, zaključavanje ni globalne tastere. Izlaskom upravlja macOS. Ne tražiti Accessibility, Screen Recording niti druge nepotrebne dozvole.
- Bez privatnih API-ja, izmena zaštite, sudo komandi, demona ili globalnih zakrpa. Ne popravljati životni ciklus pozivom `exit(0)` ili prekidanjem sistemskog procesa. Preostale probleme po verzijama sistema navesti kao ograničenja podrške.

## 9. Podešavanja i aplikacija za pregled

Jednostavna podešavanja sa dobrim početnim vrednostima

- Gravity Fabric / Cinematic.
- Auto / Chaotic / Figure Eight.
- Brzina 0,5× / 1× / 2×.
- Dužina tragova, jačina sjaja i osvetljenost mreže.
- Kvalitet Auto / High / Low.
- Vraćanje početnih vrednosti.

Pregled dodatno nudi ceo ekran, pauzu, ponovno pokretanje, sledeću scenu, fiksno seme i podrazumevano skrivenu dijagnostiku. Za testove i snimanje omogućiti ponovljivo pokretanje uz zadatu scenu, seme i veličinu kadra. Prečice važe samo u aplikaciji za pregled.

## 10. Provera i prihvatanje

**Fizika i logika.** Automatizovati provere simetrije sila u paru, održanja impulsa, ponovljivosti, trajanja i kapaciteta tragova, prelaza i dugih pauza. Porediti 30 i 60 FPS pri istom vremenu simulacije.

Za nedegenerisani problem dva tela tokom 100 perioda i referentnu osmicu tokom 20 perioda početni prag greške energije je `max |E(t) − E(0)| / (K(0) + |U(0)|) ≤ 10⁻⁴`. To je normalizacija testa na konačnom intervalu, bez poređenja haotičnih putanja do beskonačnosti. Proveriti povratak osmice posle jednog perioda uz dokumentovanu prostornu toleranciju. Uslove i period uzeti iz primarnih izvora uz uvažavanje preciznosti.

Izvršiti svaku scenu, uključujući Figure Eight, tokom cele epizode pri svim brzinama. Proveriti konačnost stanja, kompoziciju i bezbedne izlaske na granicama. Test od 20 perioda nije dovoljan. Testovi bliskih prolazaka i bekstva moraju proveriti bezbedan završetak bez prikrivanja grešaka.

**Slika.** Priložiti bar tri stvarna kadra renderera — pregled Gravity Fabric, bliski prolazak i Cinematic. Snimiti 30–60 sekundi kretanja sa promenom epizode. Ne koristiti generisane ilustracije kao zamenu. Pregledati snimke i ispraviti vidljive nedostatke.

Odbaciti tri obična kruga sa linijama, gubitak boje usled sjaja, dominantnu ili treperavu mrežu, stepenaste tragove, trzaje kamere, često odsecanje na ivicama i duge prazne scene. Lep kadar ne nadoknađuje loše kretanje.

**Sistem.** Proveriti instalirani modul u sistemskom pregledu i preko celog ekrana, izlazak, ponovno pokretanje, podešavanja, spavanje i buđenje. Obaviti bar 20 sistemskih ciklusa pokretanja i zaustavljanja i 60 minuta neprekidnog rada. Proveriti dva monitora ako su dostupna, inače to navesti.

## 11. Redosled realizacije

1. Proveriti dostupnost macOS-a i Xcode-a i učitavanje minimalnog Metal čuvara ekrana. Odmah utvrditi prepreke platforme.
2. Napraviti zajednički renderer i pregled. Prvo dovršiti zvezdu, trag, pravilno kretanje tri tela, svetlo pa mrežu. Složen meni podešavanja ostaviti za kasnije.
3. Uključiti proverenu fiziku, biblioteku scena i glatke prelaze. Privremenu animaciju za podešavanje svetla potpuno zameniti pravom simulacijom.
4. Doterati oba režima, kameru, izglađivanje i tamne tonove. Snimiti i pregledati video.
5. Završiti integraciju, podešavanja, upravljanje resursima, optimizaciju, provere prihvatanja, ispravke i pakovanje.

Posle prvog uspešnog prevođenja prototipa obavezna je vizuelna dorada.

## 12. Isporuka

- Izvorni kod i ponovljiv projekat sa komandama za izgradnju i testiranje.
- Ako je dostupan Mac, arhiva sa proverenim čuvarom ekrana i aplikacijom.
- README sa izgradnjom, instalacijom i uklanjanjem samo ovog modula, podešavanjima, arhitekturom, fizičkim pretpostavkama, izvorima scena, proverenim verzijama sistema i ograničenjima.
- Izveštaji o testovima, performansama i vizuelnoj proveri sa slikama i videom.
- Jasno razlikovati razvojne verzije i potpisana notarizovana izdanja. Ne pretpostavljati dostupnost Developer ID podataka niti izjednačavati ad hoc potpis sa notarizacijom. Ne isključivati Gatekeeper. Automatska instalacija i uključivanje zahtevaju zasebnu dozvolu korisnika.

Bez macOS-a ili izvršnog okruženja na Macu pripremiti kod i dostupne testove bez tvrdnji o izgradnji, instalaciji ili proveri paketa. Navesti preostale provere na Macu. Odvojiti realizovano, provereno i neprovereno.

Glavni kriterijum je želja da čuvar ekrana ostane uključen zbog kretanja, svetla i kompozicije. Sama tehnička ispravnost nije dovoljna.

## Glavni tehnički izvori

- [Apple Screen Saver](https://developer.apple.com/documentation/screensaver)
- [Apple ScreenSaverView](https://developer.apple.com/documentation/screensaver/screensaverview)
- [Apple MTKView](https://developer.apple.com/documentation/metalkit/mtkview)
- [Richard Montgomery, UCSC — početni uslovi osmice i materijali o orbiti](https://people.ucsc.edu/~rmont/Nbdy/NbdyB.html)

Pre realizacije proveriti dostupnost API-ja i zahteve za potpisivanje u instaliranom SDK-u i Appleovoj dokumentaciji. Možete proučiti druge projekte. Pre kopiranja koda ili resursa proverite licence.
