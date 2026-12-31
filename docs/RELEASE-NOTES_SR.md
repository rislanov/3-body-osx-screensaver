# ThreeBody 0.4.1 · Potpis i notarizacija za macOS

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Srpski](RELEASE-NOTES_SR.md)

Ovo je prvo izdanje programa ThreeBody sa potpisom Developer ID i Appleovom notarizacijom. Instalacioni paket sadrži potvrdu za ceo paket. U ZIP arhivi aplikacija za pregled i čuvar ekrana imaju zasebne potvrde. Scene, komande i sačuvana podešavanja ostali su isti kao u verziji 0.4.0.

[Otvorite New Year u pregledaču](https://rislanov.github.io/3-body-osx-screensaver/#new-year) ili instalirajte ThreeBody da vidite jelku na Macu.

![Tri zlatne zvezde kreću se duž svetlećih grana jelke](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.4.1/docs/media/new-year.gif)

*Prvih 12 sekundi pri podrazumevanoj brzini 2×, snimljeno direktno iz Metala.*

## Kako uključiti New Year

- **Čuvar ekrana** — izaberite ThreeBody u System Settings → Screen Saver. Otvorite **Options** i izaberite **Scenes → New Year**.
- **Pregled** — otvorite ThreeBodyPreview.app, pritisnite **⌘,** i izaberite **Scenes → New Year**. Taster **R** vraća zvezde u početni položaj.

Aplikacija i čuvar ekrana odvojeno čuvaju podešavanja. Možete menjati brzinu (Speed), sjaj (Glow) i kvalitet (Quality). Jelka se prikazuje dok ne izaberete drugu scenu. Ažuriranje čuva podešavanja i nasumični redosled 150 orbita.

## Instalacija

Za izgradnju 26 potrebni su Apple Silicon i macOS 14 ili noviji. Pre ažuriranja zaustavite čuvar ekrana. Ako i dalje vidite staru verziju, odjavite se sa sistema i ponovo se prijavite da se modul ponovo učita.

- **ZIP** — za pregled otvorite ThreeBodyPreview.app. Za sistemski dijalog za instalaciju otvorite ThreeBody.saver.
- **PKG** — uz odobrenje administratora paket instalira ThreeBodyPreview.app u `/Applications`, a ThreeBody.saver u `/Library/Screen Savers`.

Za deinstalaciju izaberite drugi čuvar ekrana i uklonite samo instalirane pakete ThreeBody.saver i ThreeBodyPreview.app.

Potpisane datoteke preuzmite [sa stranice izdanja na GitHubu](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.4.1). Lokalne i razvojne verzije koriste ad hoc potpise.

Putanje su zasnovane na [katalogu Milovana Šuvakova](https://suvakov.github.io/three-body-catalogue/). Integrisali smo jednačine kretanja, rotirali krive i ponovo ih uzorkovali pod licencom [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Rad i izvori su navedeni u [odeljku o naučnoj osnovi](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.1/README.md#scientific-background--credits).
