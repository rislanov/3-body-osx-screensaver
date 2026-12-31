# Istorija izmena

[English](CHANGELOG.md) · [Русский](CHANGELOG_RU.md) · [Srpski](CHANGELOG_SR.md)

Javne verzije prate obrazac MAJOR.MINOR.PATCH od 0.1.0. Stari izveštaji zadržavaju interne brojeve 1.0.x.

## [0.4.1] - 2026-12-31

- Aplikacija, čuvar ekrana i instalacioni paket potpisani su sertifikatima Developer ID. Pre objave PKG i ZIP datoteka obavezne su Appleova notarizacija i provera priloženih potvrda.
- [Scena New Year dodata je u veb-demo](https://rislanov.github.io/3-body-osx-screensaver/#new-year). Scene i podešavanja za macOS ostali su kao u 0.4.0.

## [0.4.0] - 2026-12-31

- U čuvar ekrana i aplikaciju za macOS dodata je scena **Scenes → New Year**. Tri zlatne zvezde prate zasebne putanje orbite 21.542p1-D1-36-1 na pozadini svetleće jelke.
- Jelka ostaje osvetljena iz ciklusa u ciklus. Scena ima sopstveni kadar i sjaj. Redosled 150 orbita je nepromenjen.
- Dodati su `--preset new-year`, unapred izračunate tačke putanja, maske osvetljenja i GIF sa kadrovima iz Metala.
- Oba paketa sadrže nove resurse. Proverava se njihovo prisustvo u instalacionom paketu.

## [0.3.1] - 2026-12-31

- Koreografija se menja posle celog perioda pri izabranoj brzini. Sačuvani su putanje, nasumični redosled po ciklusima i JSON format za ponavljanje.
- Aktivna orbita se dekodira i proverava po potrebi. Zajednička temena tragova se ponovo koriste, a tačke se čitaju direktno iz kružnog bafera.
- Pregled u podešavanjima se obnavlja ako sistem pri izlasku iz prikaza preko celog ekrana zaustavi oba prikaza.
- Aktivan pregled se nastavlja posle ponovnog povezivanja sa prozorom, osim ako ga je sistem izričito zaustavio.
- Galerije ostaju na internetu, a ZIP sadrži samostalno uputstvo za instalaciju.
- README poredi oba režima. Dokumentovana je istraga problema sa celim ekranom i pregledom.

## [0.3.0] - 2026-12-31

- Dodato je 100 koreografija u tekući ciklus bez ponavljanja prikazanih orbita. Za isto seme generatora redosled je ponovljiv u ovoj verziji, ali može odstupati od 0.2.0.
- Pri prvom pokretanju i posle komande Reset uključuju se Cinematic i Choreography pri brzini 2×. Ažuriranje čuva podešavanja.
- Obojeni tragovi su blaži. Zvezde i kontura koja se postepeno iscrtava zadržale su sjaj.

## [0.2.0] - 2026-12-30

- Cinematic i Choreography su početni izbor pri prvom pokretanju i resetovanju. Dodato je pet ponovljivih paleta, svetlije konture, blago osvetljenje pri bliskim prolascima i sporo približavanje kamere.
- Choreography donosi 50 unapred izračunatih orbita, postepeno iscrtavanje i nasumični izbor koji pamti preostale orbite.
- Seme određuje početnu fazu. Dodati su ponavljanje iz JSON-a i `--preset dragonfly`. Redosled simulacija u realnom vremenu je sačuvan.
- Orbite i podaci o autorstvu uključeni su u oba paketa i proveravaju se pri pakovanju.

## [0.1.3] - 2026-11-10

- Pregled u podešavanjima se više ne zaustavlja po završetku kasnije pokrenutog procesa ScreenSaverEngine preko celog ekrana. Prikaz se vezuje samo za proces aktivan na početku.
- Ime glavne klase čuvara ekrana sada sadrži ime modula umesto stare globalne oznake za Objective-C.
- Opisan je bezbedan prelazak sa instalacije za jednog korisnika. Instalirani modul proveren je u podešavanjima i u dve sesije preko celog ekrana.

## [0.1.2] - 2026-11-10

- Podrazumevanu sličicu u galeriji zamenila je osmica sa tri obojena tela, uz verziju za Retina ekrane.

## [0.1.1] - 2026-11-10

- U aplikaciju su dodati dugme Open Screen Saver Settings, stavka menija i kratko uputstvo na engleskom.
- Na macOS-u 26 otvara se Screen Saver u odeljku Wallpaper. Za macOS 14–15 sačuvano je ranije odredište.
- Korisnik sam bira čuvar ekrana i podešavanja.

## [0.1.0] - 2026-11-10

- Javna verzija je u `VERSION`, a nezavisan rastući broj izgradnje u `BUILD_NUMBER` (11).
- Dodati su testovi u GitHub Actions, izgradnja za Apple Silicon, provera paketa i objava na GitHub Releases po oznaci.
- Dostupni su instalacioni PKG za macOS, prenosivi ZIP i kontrolne sume SHA-256.
- Opisani su instalacija, razvoj, objavljivanje i obim prethodnih provera.
- Uključeni su simulacija tri tela u realnom vremenu, dva režima prikaza, osam scena, nasumični početak, determinističko ponavljanje i ispravke životnog ciklusa.

U ovom izdanju instalacioni programi su nepotpisani, a paketi imaju ad hoc potpise. Notarizacija nije obavljena.
