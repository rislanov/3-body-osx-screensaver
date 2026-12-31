# Plan automatizacije izdanja

[English](2026-11-10-release-pipeline.md) · [Русский](2026-11-10-release-pipeline_RU.md) · [Srpski](2026-11-10-release-pipeline_SR.md)

**Cilj** je izrada verzionisanih PKG i ZIP paketa i objavljivanje izdanja na GitHubu po oznaci od 0.1.0.

**Arhitektura** zadržava postojeće skripte komandne ljuske. Centralizovati verziju i broj izgradnje. Pakovati module za sve korisnike Appleovim alatima. CI testira i proverava artefakte pre objave u zasebnom poslu.

**Ograničenja** su Apple Silicon, macOS 14+ i provera bez instalacije. Sačuvati ranije rezultate. Ne izmišljati pristupne podatke za potpisivanje.

- [x] Proveriti VERSION i BUILD_NUMBER i koristiti ih pri čistoj izgradnji paketa.
- [x] Odrediti fiksne putanje instalacije, napraviti ZIP i kontrolne sume. Odbiti zastarele i dijagnostičke pakete.
- [x] Dodati CI provere i objavljivanje samo po oznakama.
- [x] Odvojiti kratko uputstvo, tehničku dokumentaciju, postupak objave i stare rezultate.
- [x] Pokrenuti testove jezgra, izgraditi stvarni paket, proveriti sadržaj i tok rada, obaviti statičke provere.

Pri pregledu proveriti neslaganja oznaka, zastarele metapodatke, dijagnostičke oznake, fiksna odredišta ažuriranja i očuvanje starih oznaka verzija.
