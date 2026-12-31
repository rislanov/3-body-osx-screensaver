# Arhivski izveštaj o prihvatanju razvojne verzije

[English](ACCEPTANCE.md) · [Русский](ACCEPTANCE_RU.md) · [Srpski](ACCEPTANCE_SR.md)

Izveštaj se odnosi na probnu verziju **1.0.9 / izgradnja 10**. Javne verzije počinju sa **0.1.0 / izgradnja 11**. Merenja i imena datoteka zadržavaju stare oznake. Provere nisu ponovljene za 0.1.0.

Ažurirano 10. novembra 2026. **1.0.9, izgradnja 10**. Instalirani modul prošao je tri uzastopna pokretanja preko celog ekrana i pet minuta posmatranja. Korisnik je potvrdio kretanje, različite početne kompozicije i odsustvo crnog ekrana. **Prihvatanje prema prvobitnom zadatku nije završeno.** Nisu provereni rad od jednog sata, 20 sistemskih ciklusa, spavanje i buđenje i više ekrana.

## Uslovi provere

MacBook Air M4, 10 CPU / 10 GPU jezgara, 24 GB RAM-a, ugrađeni ekran 2880×1864, macOS 26.7.2 (25G332), Xcode 26.5, baterija. Skaliranje je dalo prikaz od 1710×1107 tačaka i **drawable od 3420×2214 piksela**. Dimenzije se razlikuju od rezolucije panela.

Cilj je macOS 14.0, arm64. Nisu provereni M1 Pro, Intel, druge verzije macOS-a, spoljni ekrani 4K/5K ni više monitora. Lokalni potpis je ad hoc, bez Developer ID i notarizacije.

Instalirana dijagnostička verzija ima opcionu sondu koju redovno izdanje nema. Iscrtavanje i životni ciklus su isti. Dodatni Metal kompajler za Xcode nije bio dostupan pa su oba paketa pri inicijalizaciji lokalno prevodila priloženi kod šejdera preko Metala. Delimično preuzimanje alata je prekinuto. Za rad nisu potrebni.

## Realizovano ponašanje

Oba paketa dele fiziku, kameru, stanje scene, podešavanja i Metal renderer. Gravity Fabric i Cinematic imaju osam proverenih scena, konačne epizode, bezbedne izlaske i blage prelaze bez preklapanja dve trojke. Koriste se linearni HDR baferi, sjaj smanjene rezolucije, tonsko preslikavanje u SDR, analitičko izglađivanje linija i ditering tamnih gradijenata.

Jedan sistemski poziv animacije upravlja pauziranim MTKView prikazom. U obradi su do tri GPU komande. Tragovi i baferi temena su ograničeni. Resursi se učitavaju iz sopstvenog paketa.

Podešavanja podržavaju uvoz i izvoz JSON-a. Novo seme podrazumevano nasumično rotira proverenu putanju bez promene energije ili dodatnih sila. Fiksno seme i izvezena epizoda daju determinističko ponavljanje. Pregled nudi pauzu, ceo ekran, sledeću scenu, ponovni start, dijagnostiku i snimanje slika i videa produkcijskim rendererom.

## Automatske provere

**Svih 15 testova jezgra prošlo je bez grešaka.** [Izlaz testova](validation/core-tests-1.0.9.log).

Obim provera

- Simetrija sila u paru, održanje impulsa i determinističko stanje.
- Ekscentrična orbita dva tela (`e = 0.4`), 100 perioda. Najveća normalizovana greška energije **7,10×10⁻⁸** ispod je praga `10⁻⁴`.
- Referentna osmica bez ublažavanja tokom 20 perioda daje **3,55×10⁻⁸**, ispod istog praga. Tolerancija povratka posle perioda je 0,001 svetske jedinice zbog zaokruživanja i fiksnog koraka.
- Isti fizički rezultati pri 30/60 FPS. Pauza od sata ne pokreće nadoknadu.
- Ograničena istorija i trajanje tragova, prelazi, bezbedni bliski prolasci i bekstva.
- Konačnost stanja tokom maksimalnog intervala svih osam scena uz zagrevanje i brzinu 2×.
- Provera pri 0,5×/1×/2× do redovnog ili dokumentovanog bezbednosnog završetka.
- Kompozicija sa semenom 17 za osam scena × tri brzine × dva režima × tri formata. Do prelaza centri zvezda ostaju unutar 95% NDC.
- Odsecanje u Cinematic, ponavljanje kasnijih epizoda, nasumična početna orijentacija, očuvanje energije pri rotaciji, fiksno seme i migracija starog JSON-a podešavanja.

Test paketa prošao je **20 ciklusa** uz zadržavanje zaustavljenih instanci ScreenSaverView. Provereni su ponovni start, smena drawable oznaka, zaustavljanje, zakasneli pozivi, nastavak, nulte dimenzije, podešavanja, poništavanje slabih referenci na renderer i MTKView i uklanjanje sopstvenih rasterskih podataka i zahteva za podlogom. [Izlaz testa](validation/lifecycle-1.0.9.log).

Završni test memorije nije prošao na 1.0.8, a prošao je na 1.0.9. Ispravljen je uslov da se svaki CALayer oslobodi jer predak sa slojem može zadržati implicitni podređeni sloj. Sada se proveravaju oslobađanje sopstvenih resursa i odsustvo rasterskog sadržaja. **Ovo ne potvrđuje 20 ciklusa u sistemskom procesu.**

## Pet minuta rada instaliranog modula i memorija

Korisnik je odobrio instalaciju za svoj nalog. Posle nove prijave 1.0.9 je radila u procesu PID 74792. Posmatrač je samo čitao stanje istog pogona i procesa na pet sekundi tokom **300,025 s**, ukupno 61 uzorak. Korisnik je potvrdio neprekidno kretanje, odsustvo crnog ekrana i promenjenu početnu kompoziciju. Modul je radio do ručnog izlaska. Ispod je samo posmatrani interval.

| Proteklo vreme | Fizička memorija |
|---:|---:|
| 0 s | 238,2 MB |
| 60 s | 238,9 MB |
| 120 s | 238,9 MB |
| 180 s | 238,9 MB |
| 240 s | 238,9 MB |
| 300 s | 238,9 MB |

Prosečno opterećenje CPU-a bilo je **5,06% jednog jezgra**, najviše 6,1%. Praćeni su memorija i životni ciklus bez novog merenja snage. [Sažetak u JSON-u](validation/soak-1.0.9.json).

Još dva kratka pokretanja preko celog ekrana pokazala su kretanje i različite početne položaje. To potvrđuju korisnik i tri različita semena. Stare instance su beležile `ignored-ended-session` bez ponovnog stvaranja renderera. Posle svakog izlaska zabeleženi su završetak pogona, zaustavljanje i oslobađanje resursa. CPU se vratio na 0,0% pri prikazanoj preciznosti.

Odmah posle izlazaka zauzeće je bilo **17,5 → 24,7 → 25,0 MB**. Posle odloženog sistemskog čišćenja palo je na **17,6 MB**, blizu prvog izlaska. Verzija 1.0.8 je posle tri izlaska zadržala 81,8 MB, uključujući 43,9 MB bafera CoreAnimation.

Posle trećeg izlaska na hipu su ostala dva mala kontejnera ThreeBodyView bez instanci Renderer, Scene ili MTKView. Alat `leaks` prijavio je **0 curenja / 0 izgubljenih bajtova**. Reference dva objekta NSViewBackingLayerContents vode kroz sistemske slojeve ScreenSaverView i LegacyViewController/LegacyExtensionManager. Posle odloženog čišćenja ostao je jedan bafer od 7488 KB. Imena klasa potiču iz čitanja grafa memorije. Program ne koristi privatne API-je.

U posmatranom intervalu uklonjeno je uočeno zadržavanje sopstvenih resursa i memorija je stabilna. Curenje na drugim sistemima, u drugim konfiguracijama ili pri dužem radu nije isključeno.

## Ranije merenje snage u 1.0.8

Merenje prethodi promenama memorije u 1.0.9. Ne pripisujte ga verziji 1.0.9.

Korisnik je ručno pokrenuo `powermetrics` uz posebno odobren sudo izuzetak za dijagnostiku. Proizvod nema te privilegije. Treće vidljivo pokretanje ručno je završeno posle oko 47 s. Početak, dijagnostički snimak i izlazak su izostavljeni. Stabilan interval 9. novembra 2026. od 22:50:35 do 22:51:00 UTC dao je 24 uzorka od oko sekunde. Baterija, drawable 3420×2214, oko 30 FPS.

| Mera | Stabilan interval |
|---|---:|
| CPU procesa čuvara ekrana | 5,19% jednog jezgra, p95 5,74% |
| Snaga CPU-a na celom čipu | 0,406 W |
| Snaga GPU-a na celom čipu | 0,458 W |
| Udeo vremena aktivnosti GPU-a | 61,35% |

Pre pokretanja 18 uzoraka radne površine dalo je CPU 0,308 W i GPU 0,116 W. Ukupna razlika od oko 0,44 W samo je orijentir pri promenljivom pozadinskom opterećenju. Ne izdvaja snagu aplikacije. Aktivnost GPU-a meri udeo vremena rada, a ne iskorišćenost računskog kapaciteta. Vreme GPU-a po procesu na ovom Macu nije dovoljno za takvu procenu. Energy Impact se ne izražava u vatima.

## Ranija merenja van ekrana

Stara merenja zajedničkog renderera ne mere aktuelni prikaz preko celog ekrana. Svaki test na M4 na bateriji imao je 3 s zagrevanja i 30 s merenja sa stvarnom teksturom Metala van ekrana bez povratnog čitanja.

| Rezolucija teksture | Kvalitet | Poslati FPS | Interval p95 | GPU p95 | Memorija posle zagrevanja |
|---|---|---:|---:|---:|---:|
| 3840×2160 | Auto | 30,00 | 33,36 ms | 12,55 ms | 189,7–190,9 MiB |
| 3840×2160 | High | 60,00 | 17,43 ms | 12,87 ms | 215,3–217,7 MiB |
| 5120×2880 | Auto | 30,03 | 34,12 ms | 19,63 ms | 277,6–277,8 MiB |

Interval p95 opisuje ritam slanja sa CPU-a, a GPU p95 razliku završnog i početnog vremena izvršavanja bafera komandi na GPU-u. Ne mere kašnjenje prikaza na ekranu. Memorija obuhvata proces i pripisane GPU resurse. Kratka merenja posle zagrevanja ne zamenjuju dug test. Prvo merenje sa prekrivenim prozorom je izostavljeno.

## Vizuelni materijali

Slike su dobijene direktno iz produkcijskog renderera.

- [Pregled režima Gravity Fabric](media/gravity-fabric.png).
- [Bliski prolazak](media/close-approach.png).
- [Cinematic](media/cinematic.png).
- [Niz kadrova kretanja](media/motion-contact-sheet.jpg).
- [Niz kadrova prelaza](media/transition-contact-sheet.jpg).

Raniji snimak van realnog vremena traje 40 s, 1280×800, 30 FPS. Prelazi su zatraženi na 18 i 28 s, a Cinematic je izabran u mraku na 29,5 s. Fizika i šejderi su isti. Stvarna učestalost prikaza nije merena. Za ponavljanje koristite komandu za snimanje iz [vodiča za razvoj](DEVELOPMENT_SR.md#reprodukcija-i-snimanje). Video ostaje lokalno.

Ispravljeni su previše vidljiva mreža pri vrhu, obrnuta perspektiva, presvetli tragovi i odsecanje u Cinematic. Nizovi kadrova pokazuju jednu trojku, neprekidnu pozadinu i zamenu scene u mraku. Slike su iz ranijeg snimanja bez novog merenja za 1.0.9. Konačnu vizuelnu ocenu daje vlasnik.

## Istraga životnog ciklusa i istorija verzija

| Verzija | Zapažanja i izmene |
|---|---|
| 1.0.1 | Zaobilaženje MTKView.draw() koristilo je keširani drawable i zamrzavalo sliku. Delegat sada menja drawable objekte. Regresioni test je pao pre ispravke i prošao posle. Korisnik je potvrdio kretanje preko celog ekrana. |
| 1.0.2 | Obe kompozicije su spuštene za 12% visine ekrana zbog sistemskog sata, u prikazu i proverama granica. Test od jednog sata prekinut je posle oko dva minuta i nije uračunat. |
| 1.0.3 | Isprobani su RG11B10Float za HDR i sjaj i keširanje izvora napajanja na sekundu. Na 2880×1864 memorija van ekrana pala je sa 153,8–157,1 na 130,8–131,4 MiB, a GPU p95 sa 10,87 na 5,85 ms. Sledeći prikaz preko celog ekrana bio je crn. |
| 1.0.4 | Dodata je opciona dijagnostika. Uz crn ekran snimci scene bili su ispravni, što potvrđuje samo iscrtavanje van ekrana. |
| 1.0.5 | Vraćen je RGBA16Float. Ekran je ostao crn, pa format nije bio jedini uzrok. Kontrolni Flurry je radio. |
| 1.0.6 | Prikaz kroz transakciju pomogao je pri prvom pokretanju, drugo je dalo crn ekran. Proces je nastavio da crta posle izlaska. Memorija je porasla sa oko 249 na 441 MB, CPU sa 3,2% na 7,7% jezgra. Merenja snage pri kvaru su isključena. |
| 1.0.7 | Renderer i MTKView se oslobađaju pri zaustavljanju i odvajanju. Kraj konkretnog pogona prati se javnim stanjem NSRunningApplication. Dva uspešna pokretanja, ali dnevnici pokazuju da je sistem uz novi prikaz ponovo pokrenuo stari i udvostručio renderere. |
| 1.0.8 | Zapamćen je identitet završenog pogona i sprečen povratak sesije. Tri uspešna pokretanja bez dvostrukih renderera. Preostala memorija porasla je na 81,8 MB pa je istraga nastavljena. |
| 1.0.9 | Dodati su nasumičan start i fiksna semena za ponavljanje. Za jednobojnu pozadinu updateLayer() zamenjuje nasleđeno rastersko crtanje. Sadržaj sopstvenih slojeva se čisti pri zaustavljanju. Oslobađanje je provereno zadržavanjem prikaza i analizom sistemske memorije. Rezultati su iznad. |

Sistem može zadržati stari modul posle zamene datoteke. Za ažuriranje je bila potrebna ručna odjava i prijava. Proveren je identitet izvršnih datoteka. Sistemski procesi nisu prinudno prekinuti. Zaključavanjem je upravljao macOS, korisnik je ručno unosio lozinke.

## Dijagnostika i čuvanje rezultata

`THREEBODY_DIAGNOSTICS=1 ./script/build.sh` uključuje lokalne dnevnike životnog ciklusa i do šest snimaka sopstvene scene po procesu u njegovom kešu. Ne snima ekran ni unos i ništa ne šalje mrežom. Obična verzija nema oznaku. Dijagnostički `presentation-mode.txt` bira transakcioni ili asinhroni prikaz bez izmene potpisanog paketa. Uobičajen je transakcioni prikaz.

U Gitu su sažetak i dnevnici testova u [odeljku za provere](validation/README_SR.md) i izabrane slike. Sirovi podaci ostaju lokalno u zanemarenoj fascikli `artifacts/` — raniji uzorci procesa, `power-1.0.8` i `memory-1.0.9`, uključujući 61 uzorak, snimke vmmap, graf hipa, lance vlasništva, dnevnike životnog ciklusa i tri početne slike. Čista kopija nema ispise memorije ni administratorske dnevnike napajanja.

Svi privremeni posmatrači i procesi caffeinate zaustavljeni su ili završeni redovno.

## Preostale provere prihvatanja

- 20 punih ciklusa pokretanja i zaustavljanja u stvarnom sistemskom procesu odvojeno od 20 ciklusa testa.
- Neprekidan rad instaliranog modula 60 minuta. Provereno je pet minuta.
- Stvarno spavanje i buđenje, promene priključenih ekrana i dva monitora.
- M1 Pro na mrežnom napajanju sa fizičkim ekranima 4K/5K i druge podržane verzije macOS-a.
- Potpis Developer ID, notarizacija i provera preuzete arhive na čistom Macu za javnu distribuciju.

Proizvod ne koristi mrežne resurse, globalnu obradu tastature, demone, privatne API-je ni privilegovane operacije tokom rada. Gatekeeper i sistemska zaštita nisu oslabljeni.
