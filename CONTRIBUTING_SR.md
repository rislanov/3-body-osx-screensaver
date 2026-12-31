# Kako doprineti projektu ThreeBody

[English](CONTRIBUTING.md) · [Русский](CONTRIBUTING_RU.md) · [Srpski](CONTRIBUTING_SR.md)

Otvorite zahtev za spajanje (PR) iz zasebne grane u `main`. Opišite izmene, rezultate provera i provere koje ste preskočili. Pogledajte [vodič za razvoj](docs/DEVELOPMENT_SR.md) i [provere na hardveru](docs/ACCEPTANCE_SR.md).

## Dokumentacija na tri jezika

U istom PR-u ažurirajte englesku, rusku i srpsku verziju (latinicom) svakog README dokumenta ili vodiča koji menjate. Za novi dokument u istoj fascikli napravite `Guide.md`, `Guide_RU.md` i `Guide_SR.md`. Ispod naslova povežite sve tri verzije. Veze ka drugim vodičima treba da vode do verzije na jeziku čitaoca. Ako vam treba pomoć oko prevoda, navedite jezik i datoteku u PR-u.

## Privatnost

U Git nikada ne dodajte privatne podatke, lozinke, tokene, privatne ključeve, sertifikate sa ključevima za potpisivanje ni lokalne datoteke okruženja. Neobrađene dnevnike, ispise memorije pri padu i tragove izvršavanja čuvajte lokalno. Pre objavljivanja dijagnostike u PR-u ili prijavi greške, zamenite lične podatke, korisnička imena, nazive i identifikatore računara i lokalne putanje generičkim oznakama. Proverite snimke ekrana i njihove metapodatke. Navedite samo podatke o hardveru potrebne za reprodukciju problema.

Pre komita proverite da li izlaz komandi `git status --short` i `git diff --cached` sadrži poverljive podatke. Posebno pregledajte slike i druge binarne datoteke pripremljene za komit.
