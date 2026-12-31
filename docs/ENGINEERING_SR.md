# Zašto je ekran ostao crn

[English](ENGINEERING.md) · [Русский](ENGINEERING_RU.md) · [Srpski](ENGINEERING_SR.md)

Na snimljenim kadrovima videle su se sve tri zvezde. U istom trenutku, na istom Macu, čuvar preko celog ekrana prikazivao je crnilo.

ThreeBody radi u dva okruženja. Aplikacija za pregled ima sopstveni prozor. Instalirani modul radi u procesu macOS-a koji može zadržati prikaz i posle povratka na radnu površinu. Snimak iz renderera pokazuje šta je Metal nacrtao. Tek drugo pokretanje u istom procesu otkriva šta je ostalo od prvog.

## Put kadra do ekrana

Slika se prvo zamrzla. Direktan poziv renderera zaobilazio je `MTKView.draw()` i stalno vraćao isti drawable. Kada smo sistemski poziv animacije usmerili preko delegata za iscrtavanje prikaza, kretanje se vratilo. Regresioni test sada beleži identifikatore drawable objekata za pet kadrova i zahteva bar dve različite vrednosti.

Kasnije je ekran pocrneo posle promene formata tekstura za sjaj i HDR. Vraćanje prethodnog formata nije pomoglo. Ugrađeni Flurry je radio, a dijagnostička verzija programa ThreeBody snimala je ispravne kadrove iz ciljnih tekstura. Preostalo je da pratimo kako kadrovi stižu na ekran.

Čuvar ekrana uključuje `presentsWithTransaction`. U tom režimu [Metal renderer](../Sources/Rendering/Renderer.swift) predaje bafer komandi, čeka da ga Metal rasporedi za izvršavanje i poziva `drawable.present()` na niti kojoj pripada transakcija Core Animation. Prvo pokretanje preko celog ekrana je uspelo.

Pri drugom pokretanju ekran je opet bio crn.

## Šta se dešava posle izlaska

Čuvar ekrana je nestao, ali je sistemski proces nastavio da crta. Potrošnja memorije je tada porasla sa oko 249 na 441 MB. Pomoglo je oslobađanje renderera i Metal prikaza pri zaustavljanju i odvajanju. Dnevnici naredna dva uspešna pokretanja otkrili su još jedan problem. Sistem je uz novi prikaz ponovo pokrenuo i stari.

[Prikaz čuvara ekrana](../Sources/Saver/ThreeBodyView.swift) pamti završenu sesiju. Zakasneli poziv iz te sesije ne može ponovo da napravi renderer. Pri gašenju prikaz prestaje da šalje kadrove, čeka da GPU završi posao i oslobađa resurse Metala.

Posle tri izlaska proces je zauzimao 81,8 MB, od čega 43,9 MB za bafere Core Animation. Čak je i jednobojna pozadina imala cenu. Prelaskom na `updateLayer()` i čišćenjem sadržaja sopstvenih slojeva uklonjena je potreba za rasterskom podlogom.

| Interna verzija | Posle tri izlaska | Posle odloženog čišćenja |
| --- | ---: | ---: |
| 1.0.8 | 81,8 MB | Nije mereno |
| 1.0.9 | 25,0 MB | 17,6 MB |

Na hipu su ostala dva mala prikaza čuvara ekrana. Renderera ThreeBody, scene i Metal prikaza više nije bilo. Odatle potiče [test životnog ciklusa](../Sources/Preview/main.swift). On namerno zadržava zaustavljene prikaze tokom 20 ciklusa i proverava da li se resursi za iscrtavanje ipak oslobađaju.

## Pregled može trajati duže od sesije preko celog ekrana

Kasnije je po izlasku iz režima celog ekrana pocrneo mali pregled u sistemskim podešavanjima. Pregled je mogao da prijavi `isPreview == false` i veže se za kasnije pokrenut proces. Kada se taj proces završio, stao je i pregled.

Identitet procesa sada beležimo samo pri pokretanju prikaza. Prikaz pokrenut bez tog procesa ostaje nezavisan. U instaliranoj verziji 0.1.3 pregled je nastavio da se kreće posle dve sesije preko celog ekrana. Poređenjem uzastopnih kadrova potvrdili smo da animacija i dalje radi.

## Drugi kvar u verziji 0.3.1

Na macOS-u 27.2.1 u izgradnji 20 mali pregled je pocrneo posle drugog izlaska iz režima celog ekrana. Pomoglo je ponovno otvaranje sistemskih podešavanja. Zaseban test je ponovio gubitak pregleda pri premeštanju prikaza između prozora. Izgradnja 21 prolazi taj test i oslobađa resurse pri odvajanju. Ipak, instalirani pregled je pocrneo posle oba naredna izlaska. Tokom druge sesije samo je prikaz preko celog ekrana imao referencu na proces. Po izlasku je pregled izgubio renderer.

U izgradnji 22 beležili smo povratne pozive. Aktivni pregled je na početku prikaza preko celog ekrana dobio još jedan poziv za start. Pri izlasku se prikaz preko celog ekrana odvojio. Posle 11 ms sistem je zaustavio i pregled. Prozor je ostao vidljiv, ali se tokom posmatranja animacija nije nastavila. Ponovno otvaranje panela menjalo je samo vidljivost prozora.

Izgradnja 23 oslobađa oba renderera. Pre ponovnog pokretanja nezavisnog pregleda proverava da li je zaustavljen drugi prikaz iz iste sesije preko celog ekrana. Ponovno zaustavljanje ili promena prozora otkazuje oporavak. [Izveštaj za 0.3.1](validation/0.3.1_SR.md) sadrži hronologiju i ograničenja testa.

## Podaci i ograničenja

Merenja 1.0.x su sa računara MacBook Air M4 sa macOS-om 26.7.2. To su stare interne oznake. [Prva istraga](ACCEPTANCE_SR.md#istraga-životnog-ciklusa-i-istorija-verzija) i [regresioni test instalirane verzije 0.1.3](validation/black-preview-0.1.3_SR.md) odnose se na različite izgradnje. Ne potvrđuju dugoročnu stabilnost aktuelnog izdanja.

Za lokalne provere pokrenite `./script/verify.sh` u grafičkoj sesiji. Za instalirani modul proverite koju je verziju sistem učitao, pratite kretanje preko celog ekrana, izađite, proverite da li se mali pregled kreće i ponovite. Zabeležite memoriju odmah po izlasku i posle čišćenja. Zaseban test ne može videti šta prikazuje sistemski proces.
