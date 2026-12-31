# Verzije i izdanja

[English](RELEASING.md) · [Русский](RELEASING_RU.md) · [Srpski](RELEASING_SR.md)

## Pravila za verzije

Datoteka `VERSION` je jedini izvor javne verzije, počev od `0.1.0`. Koristite tačno oblik `MAJOR.MINOR.PATCH`, bez prefiksa, vodećih nula i sufiksa za probna izdanja. Iz nje se izvode `CFBundleShortVersionString` oba paketa, metapodaci za PKG, imena arhiva i Git oznake. Oznaka oblika `v0.1.0` mora odgovarati verziji u datoteci. Neslaganje prekida postupak pre izgradnje.

Datoteka `BUILD_NUMBER` određuje `CFBundleVersion`. Povećajte broj pri svakoj distribuciji, čak i kad numeraciju javne verzije vratite na početak. Prvi broj je 11 jer je već postojala interna izgradnja 10. Broj se čuva u Gitu nezavisno od broja pokretanja CI-ja, pa lokalne i CI verzije imaju iste metapodatke. Dozvoljene vrednosti su 1–9999.

Za ispravke povećajte PATCH, za nove funkcije i nekompatibilne izmene tokom razvoja 0.x povećajte MINOR, a za stabilnu verziju 1.0 i kasnije nekompatibilne izmene povećajte MAJOR. Nikada ne pomerajte objavljenu oznaku. Objavite novu verziju. Oznake 1.0.x u starim izveštajima odnose se na interne verzije.

## CI i CD

Proces `.github/workflows/ci.yml` pokreće se za PR, pri slanju izmena na `main`, slanju oznaka `v*` i ručno. Posao na sistemu `macos-15` sa Apple Silicon čipom izvodi sledeće korake.

1. Proverava metapodatke i izvornu arhitekturu, beleži verzije Xcode-a i Swifta.
2. Pokreće testove jezgra u konfiguraciji release.
3. Gradi aplikaciju i čuvar ekrana, pravi PKG i ZIP.
4. Raspakuje PKG bez instalacije. Proverava verzije, odredišne putanje, arhitekturu, potpise, zahteve za OS i kontrolne sume.
5. Otprema datoteke za preuzimanje i dnevnike kao artefakte izvršavanja.

Za PR, grane i ručna pokretanja postupak se završava razvojnim artefaktima. Potpisivanje pokreće samo slanje odgovarajuće oznake verzije. Zaseban posao na macOS-u čeka odobrenje za okruženje `release`, proverava da li je označeni komit na grani `main` i potpisuje proverene datoteke. Samo završni posao na Ubuntuu ima pravo `contents: write`. On proverava kontrolne sume datoteka posle notarizacije i objavljuje izdanje preko nacrta pomoću `GITHUB_TOKEN`. Ako otpremanje ne uspe, nacrt ostaje za novi pokušaj. Ponovljeni pokušaj ne može prepisati objavljeno izdanje.

Verzija GitHub okruženja je izabrana izričito umesto `macos-latest`. Podrazumevana verzija Xcode-a ipak može da se promeni. Arhitektura je navedena u [dokumentaciji GitHuba](https://docs.github.com/en/actions/reference/runners/github-hosted-runners).

CI ne proverava izgled ni rad instaliranog modula u sistemskom procesu. Za proveru životnog ciklusa i snimaka pokrenite `./script/verify.sh` u lokalnoj grafičkoj sesiji, a zatim zasebno obavite [ručne provere](ACCEPTANCE_SR.md).

## Objavljivanje verzije

1. Ažurirajte `VERSION` i povećajte `BUILD_NUMBER`. Ažurirajte `CHANGELOG.md`, `docs/RELEASE-NOTES.md` i primere sa aktuelnom verzijom u README dokumentu na sva tri jezika.
2. Pokrenite `swift test -c release`, `./script/package.sh` i `./script/verify-package.sh`.
3. Napravite komit, spojite izmene sa granom `main` putem PR-a i proverite uspeh CI-ja.
4. Napravite i pošaljite odgovarajuću oznaku sa opisom.

```sh
git tag -a v0.1.0 -m "ThreeBody 0.1.0"
git push origin v0.1.0
```

Unesite novu verziju umesto primera. Pre slanja proverite komit i verziju. Samo vlasnik može da pravi oznake `v*`. Izmene i brisanje su zabranjeni.

5. U **Actions → CI and Release** otvorite izvršavanje za oznaku. Proverite SHA komita, tok rada, skripte za potpisivanje i rezultate izgradnje. Izborom **Review deployments → release → Approve and deploy** odobravate potpisivanje i automatsko objavljivanje za to izvršavanje. Odbijte neočekivane zahteve. Odbijanje ili greška pri potpisivanju, notarizaciji ili proveri zaustavlja objavljivanje.

## Datoteke i instalacija

Skripta `./script/package.sh` pravi `dist/ThreeBody-VERSION-macos-arm64.pkg`, `.zip` i `.sha256`. Opcija `--no-build` ponovo koristi pakete tek posle provere verzija i potpisa. Dijagnostičke verzije se odbijaju. Git zanemaruje rezultate izgradnje.

PKG je namenjen za Apple Silicon i macOS 14+, instalira se za sve korisnike i ne sadrži instalacione skripte. Putanje su fiksne pa se ažuriraju upravo `/Applications/ThreeBodyPreview.app` i `/Library/Screen Savers/ThreeBody.saver`. Pakovanje i provera ništa ne instaliraju. ZIP sadrži oba paketa, licencu, podatke o autorima, verzije, istoriju izmena i beleške o izdanju kao samostalni README. Galerije ostaju na internetu.

Za deinstalaciju izaberite drugi čuvar ekrana i uklonite samo `/Library/Screen Savers/ThreeBody.saver` i `/Applications/ThreeBodyPreview.app`. Ako macOS još koristi stari modul, odjavite se i ponovo se prijavite.

Za proveru stavite PKG, ZIP i datoteku sa kontrolnim sumama u istu fasciklu. Unesite broj preuzete verzije.

```sh
shasum -a 256 -c ThreeBody-0.4.1-macos-arm64.sha256
```

Kontrolne sume otkrivaju oštećenja. Za proveru priložene potvrde pokrenite `xcrun stapler validate ThreeBody-0.4.1-macos-arm64.pkg` za paket ili istu komandu za svaki paket raspakovan iz ZIP arhive.

## Potpisivanje i notarizacija

Ograničite GitHub okruženje `release` na oznake `v*`. Zahtevajte odobrenje vlasnika repozitorijuma i zabranite administratorima da zaobiđu zaštitu. Dozvolite vlasniku da odobri sopstvenu oznaku. To je ručna odluka jedne osobe, bez nezavisne provere druge osobe. Zaštitite nalog vlasnika i pažljivo pregledajte izmene tokova rada i skripti.

Sledeće vrednosti čuvajte kao **tajne okruženja** `release`. Ne unosite ih u promenljive repozitorijuma, izvorne datoteke ili dnevnike.

- `APPLE_CERTIFICATE_P12` sadrži šifrovani izvoz PKCS#12 u formatu base64 sa sertifikatima Developer ID Application i Developer ID Installer, privatnim ključevima i posredničkim sertifikatom.
- `APPLE_CERTIFICATE_PASSWORD` otključava taj izvoz.
- `APPLE_TEAM_ID` označava tim kome pripadaju oba sertifikata.
- `APPLE_ID` i `APPLE_APP_SPECIFIC_PASSWORD` služe za prijavu na Appleov servis za notarizaciju.

Skripta uvozi ključeve i sertifikate u privremeni privezak za ključeve, uključuje hardened runtime, dodaje bezbedne vremenske žigove, potpisuje instalacioni paket i uklanja privezak. Zatim šalje PKG, čeka status Accepted, prilaže potvrde uz PKG i oba paketa i ponovo pravi ZIP i kontrolne sume. Sadržaj instalera je upakovan pre prilaganja potvrda pa proverite sam PKG i oba paketa iz ZIP arhive. Potvrde se proveravaju posle raspakivanja, a Gatekeeper ocenjuje instalacioni paket. Ako Apple odbije zahtev, koristite identifikator zahteva iz izvršenog posla, `xcrun notarytool log` i lokalne pristupne podatke.

Razvojne verzije i prvobitne datoteke 0.4.0 imaju ad hoc potpise paketa i nepotpisan instalacioni program. Novo potpisano izdanje proverite na čistom Macu i potvrdite da instalirani čuvar ekrana radi u sistemskom procesu. Ostavite Gatekeeper uključen.

## Prelazak sa instalacije za jednog korisnika

Proces `legacyScreenSaver` može zadržati stari modul i njegov prvobitni URL i posle zatvaranja sistemskih podešavanja. Ako premestite `~/Library/Screen Savers/ThreeBody.saver` dok je modul učitan, on može izgubiti pristup resursima i prikazati crn ekran. Instalacija za sve korisnike ne uklanja staru biblioteku iz memorije.

Tokom prelaska sačuvajte pristup preko stare putanje. Na razvojnom Macu, posle izrade rezervne kopije starog modula, simbolička veza sa `~/Library/Screen Savers/ThreeBody.saver` na `/Library/Screen Savers/ThreeBody.saver` vratila je pristup resursima aktivnom procesu. Dve putanje vode do jednog primerka. Pre izmene proverite da li tu već postoji paket ili druga simbolička veza.

Posle instalacije za sve korisnike sačuvajte rad, odjavite se i ponovo se prijavite. Kada se stari proces završi, uklonite samo privremenu vezu i po potrebi izaberite sistemski ThreeBody. Instalacioni program ne sme prekidati sistemski proces ni menjati zaključavanje ili bezbednosna podešavanja. Ponovo otvorite sistemska podešavanja da osvežite keširanu sličicu.

Posle prelaska proverite kretanje u sistemskim podešavanjima i u stvarnoj sesiji ScreenSaverEngine preko celog ekrana. Provera paketa, potpisa i samostalnog pregleda nije dovoljna.
