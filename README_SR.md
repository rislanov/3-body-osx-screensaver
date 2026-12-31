# ThreeBody

[English](README.md) · [Русский](README_RU.md) · [Srpski](README_SR.md) · [Kako doprineti](CONTRIBUTING_SR.md)

[![CI za main](https://img.shields.io/github/actions/workflow/status/rislanov/3-body-osx-screensaver/ci.yml?branch=main&label=CI&logo=github)](https://github.com/rislanov/3-body-osx-screensaver/actions/workflows/ci.yml?query=branch%3Amain)
[![Najnovije izdanje](https://img.shields.io/github/v/release/rislanov/3-body-osx-screensaver?color=ea7c32)](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=f97348)](Package.swift)
[![macOS 14+ na računarima sa Apple Silicon čipom](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20Silicon-6264ce?logo=apple)](#instalacija)
[![Licenca Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-147cb3)](LICENSE)

[![Preuzmite najnoviji instalacioni paket za macOS (.pkg)](https://img.shields.io/badge/Preuzmi_za_macOS-.pkg-198754?style=for-the-badge&logo=apple&logoColor=white)](https://rislanov.github.io/3-body-osx-screensaver/download.html)
[![Pokrenite interaktivni demo](https://img.shields.io/badge/Pokreni_demo-4657b6?style=for-the-badge)](https://rislanov.github.io/3-body-osx-screensaver/)

ThreeBody je **čuvar ekrana za macOS**. Tri zvezde prate jedna drugu duž iste orbite i iscrtavaju vilinog konjica, hrizantemu i još 148 oblika. Program je napisan u Swiftu, koristi Metal i radi bez interneta.

[![Tri zvezde iscrtavaju krila i rep vilinog konjica u režimu Cinematic](docs/media/dragonfly.gif)](https://rislanov.github.io/3-body-osx-screensaver/#dragonfly)

*Dragonfly · Cinematic · ubrzana reprodukcija. [Pogledajte osam orbita i novogodišnju jelku u pregledaču](https://rislanov.github.io/3-body-osx-screensaver/).*

## Instalacija

**Apple Silicon · macOS 14 ili noviji**

1. [Preuzmite najnoviji instalacioni paket](https://rislanov.github.io/3-body-osx-screensaver/download.html). Pre ažuriranja zaustavite čuvar ekrana.
2. Otvorite `.pkg` i potvrdite instalaciju. ThreeBodyPreview će biti u fascikli Applications, a ThreeBody u fascikli `/Library/Screen Savers`.
3. Pokrenite **ThreeBodyPreview**, kliknite na **Open Screen Saver Settings** i izaberite **ThreeBody** u sistemskim podešavanjima.

Za pregled bez instalacije [preuzmite ZIP](https://github.com/rislanov/3-body-osx-screensaver/releases/latest), raspakujte ga i otvorite **ThreeBodyPreview.app**. Za ručnu instalaciju otvorite **ThreeBody.saver**.

Od verzije 0.4.1 zvanična izdanja imaju potpis Developer ID i prolaze Appleovu notarizaciju. Uz instalacioni paket je priložena potvrda za ceo paket. U ZIP arhivi aplikacija za pregled i čuvar ekrana imaju zasebne potvrde.

[Prelazak sa instalacije za jednog korisnika](docs/RELEASING_SR.md#prelazak-sa-instalacije-za-jednog-korisnika) · [Provera i uklanjanje](docs/RELEASING_SR.md#datoteke-i-instalacija)

## Jedna orbita u dva režima

Orbita Chrysanthemum u istom trenutku u oba režima. U svakoj galeriji možete pogledati svih 150 orbita.

| [Cinematic](docs/gallery_SR.md) | [Gravity Fabric](docs/gallery-fabric_SR.md) |
| :---: | :---: |
| [![Tri zvezde crtaju deset latica na tamnom nebu](docs/media/orbits/cinematic/chrysanthemum.webp)](docs/gallery_SR.md) | [![Istih deset latica iznad mreže koja se ugiba oko svake zvezde](docs/media/orbits/fabric/chrysanthemum.webp)](docs/gallery-fabric_SR.md) |

## Koreografija

Čuvar ekrana se podrazumevano pokreće u režimu **Cinematic** pri brzini **2×**. U sceni **Scenes → Choreography** tri zvezde se kreću istom zatvorenom putanjom u razmacima od po trećine perioda. Tragovi blede i za sobom ostavljaju tanku konturu. Posle celog perioda pojavljuje se sledeća orbita. U svakom ciklusu svih 150 orbita se prikazuje nasumičnim redom, bez ponavljanja.

Ove putanje su izračunate unapred. Za simulaciju kretanja po Njutnovim zakonima u realnom vremenu izaberite **Auto**, **Chaotic** ili **Figure Eight**.

## Nova godina

[![Tri zlatne zvezde pale svetla na granama jelke](docs/media/new-year.png)](https://rislanov.github.io/3-body-osx-screensaver/#new-year)

Izaberite **Scenes → New Year** ili [otvorite scenu u pregledaču](https://rislanov.github.io/3-body-osx-screensaver/#new-year). Svaka zvezda prati svoju putanju na [orbiti 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). Scena se ponavlja nezavisno od nasumičnog redosleda orbita, a grane ostaju osvetljene.

## Komande i podešavanja

U aplikaciji za pregled pritisnite **⌘,**. Za čuvar ekrana otvorite **Options** u sistemskim podešavanjima. Aplikacija i čuvar ekrana čuvaju podešavanja zasebno. Scenu možete preneti izvozom i uvozom JSON datoteke.

| Taster u aplikaciji za pregled | Radnja |
| --- | --- |
| Razmaknica | Pauza ili nastavak |
| N / R | Sledeća scena / ponovni početak |
| F / H | Uključivanje ili isključivanje celog ekrana / skrivanje komandi |
| D | Uključivanje ili isključivanje dijagnostike |

## Kako radi čuvar ekrana

Na snimku iz Metala kretale su se tri zvezde, dok je macOS prikazivao crn ekran. [Kako smo otkrili uzrok](docs/ENGINEERING_SR.md) vodi vas od prvog nestalog kadra do drugog čuvara ekrana koji je radio iza prvog.

## Izgradnja i pokretanje

Na Mac računaru sa Apple Silicon čipom, Xcode-om, Swiftom 5.9 ili novijim i Pythonom 3 pokrenite sledeće komande iz korena repozitorijuma.

```sh
./script/build_and_run.sh
swift test -c release
```

[Vodič za razvoj](docs/DEVELOPMENT_SR.md) · [Pakovanje i potpisivanje](docs/RELEASING_SR.md) · [Istorija izmena](CHANGELOG_SR.md) · [Rezultati provera](docs/validation/README_SR.md) · [Preostale provere na Macu](docs/ACCEPTANCE_SR.md)

## Naučna osnova i zahvalnice

Hvala **Milovanu Šuvakovu** što je javno objavio [katalog orbita problema tri tela](https://suvakov.github.io/three-body-catalogue/) i [podatke i alate na GitHubu](https://github.com/suvakov/three-body-catalogue). Istraživanje na kome se zasniva katalog opisao je u radu [*A catalogue of over a million periodic orbits of the planar three-body problem*](https://arxiv.org/abs/2612.44942).

- **Podaci o orbitama** © 2026 Milovan Šuvakov, licenca [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Odabrali smo 150 skupova početnih uslova, numerički integrisali jednačine kretanja, rotirali krive i ponovo ih uzorkovali za reprodukciju bez interneta. [Spisak izvora](Resources/Orbits.txt) povezuje svaki naziv sa oznakom u katalogu i navodi ranije publikacije gde ih ima.
- Za **New Year** koristimo [poseban zapis iz kataloga](script/new_year.csv). Oba paketa sadrže sve tri putanje i maske njihovog osvetljenja.
- **Numerički rešavač** prilagođen je iz Šuvakovog programa `data/check_orbit.py` pod [licencom MIT](https://opensource.org/license/mit). Generator `script/make_orbits.py` radi van mreže i zadržava izvorno obaveštenje o autorskim pravima i licenci.

## Licenca

Izvorni kod projekta ThreeBody dostupan je pod licencom [Apache 2.0](LICENSE). Za podatke o orbitama i prilagođeni rešavač važe zasebne licence navedene iznad.
