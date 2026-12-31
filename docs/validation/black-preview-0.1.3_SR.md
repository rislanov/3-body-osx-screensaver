# Regresioni test crnog pregleda instaliranog čuvara ekrana

[English](black-preview-0.1.3.md) · [Русский](black-preview-0.1.3_RU.md) · [Srpski](black-preview-0.1.3_SR.md)

Provereno 10. novembra 2026. Lokalna verzija 0.1.3 / izgradnja 14, MacBook Air M4, macOS 26.7.2. Provera van CI-ja na neobjavljenoj izgradnji.

## Potvrđeni uzroci

Stari sistemski proces zadržao je korisnički modul posle premeštanja paketa. Prvobitna putanja resursa više nije bila dostupna. Privremena simbolička veza na toj putanji vratila je sliku. Instalacija drugog paketa nije uklonila staru biblioteku iz memorije.

Ostao je zaseban problem životnog ciklusa. Pregled je mogao da prijavi `isPreview == false`, otkrije kasnije pokrenuti ScreenSaverEngine za ceo ekran i zaustavi se kada se taj nezavisni proces završi. U staroj verziji pregled je pocrneo posle prve provere celog ekrana. Dijagnostika je zabeležila kasno vezivanje, završetak procesa i oslobađanje resursa.

## Ispravka i provera posle instalacije

Identitet pogona beleži se samo pri pokretanju prikaza. Prikaz pokrenut bez pogona ne vezuje se za kasniju sesiju. Zaštita završenih sesija i čišćenje sopstvenih resursa su sačuvani. Ime glavne klase sada uključuje ime modula umesto ranijeg globalnog imena Objective-C.

- Verzija 0.1.3 je izgrađena, upakovana, proverena i instalirana sistemskim programom macOS-a.
- Modul je učitan u samostalnom testu. Glavna klasa je prepoznata kao `ThreeBodySaver.ThreeBodyView`, a na početku je napravljen MTKView. To nije dovoljno za vizuelno prihvatanje.
- Po zatvaranju podešavanja i potvrdi da ScreenSaverEngine ne radi, redovno je zaustavljen samo identifikovani sopstveni neaktivni legacy proces. To je bila ručna dijagnostika van instalera i proizvoda. Na novim procesima pomoću `lsof` potvrđeno je da inode učitane biblioteke odgovara instaliranoj izvršnoj datoteci 0.1.3.
- Privremena veza je uklonjena, a dijagnostički modul premešten iz instalacione fascikle. Sistemska produkcijska verzija je ostala instalirana.
- Potvrđena je animacija u sistemskim podešavanjima.
- Sistemski ScreenSaverEngine pokrenut je dvaput. Mac se normalno zaključao. Korisnik je potvrdio animaciju u obe sesije i ručno otključao Mac.
- Posle oba izlaska mali pregled je nastavio da radi. Posle drugog su uzastopni snimci pokazali promene položaja zvezda i potvrdili kretanje.

Zaštita i zaključavanje nisu oslabljeni. Nije dodat automatski izbor čuvara ekrana za druge naloge.

## Ograničenja

Automatizacija ne vidi zaključani ekran pa je korisnik potvrdio prikaz preko celog ekrana. Dva kratka sistemska ciklusa ne potvrđuju dugoročnu stabilnost, rad posle buđenja, sa više ekrana ili na drugim verzijama macOS-a. Ranija merenja su u zasebnom izveštaju i ovde nisu ponavljana.
