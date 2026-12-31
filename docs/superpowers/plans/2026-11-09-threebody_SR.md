# Plan realizacije projekta ThreeBody

[English](2026-11-09-threebody.md) · [Русский](2026-11-09-threebody_RU.md) · [Srpski](2026-11-09-threebody_SR.md)

**Cilj** je izvorni filmski čuvar ekrana sa tri tela i prateća aplikacija prema SPECIFICATION_SR.md.
**Arhitektura** obuhvata zajedničku dinamiku u čistom Swiftu i ograničeno stanje scene. Zajednički Metal renderer koristi HDR međurezultat, sjaj u pola rezolucije i SDR kompoziciju. Tanke AppKit i ScreenSaver komponente imaju izričit korak.
**Tehnologije** su Swift, Metal, AppKit, ScreenSaver, macOS 14+, arm64. Bez spoljnih zavisnosti.
**Specifikacija** — [SPECIFICATION_SR.md](../../../SPECIFICATION_SR.md)

## Ograničenja i odluke
- G=1, brzinski Verlet sa Double, fiksni korak nezavisan od kadrova. Ublažavanje samo za nereferentne scene.
- Osam odabranih scena, deterministička rotacija prema semenu, epizode 120–180 s, pri 1× prolazi 0,18 jedinica simulacije po sekundi prikaza.
- Zaseban renderer po prikazu. Bez automatske instalacije ili menjanja zaštite sistema.
- Izgradnja instaliranim SDK-om i swiftc, testovi jezgra preko SwiftPM-a. Za lokalni razvoj samo ad hoc potpis.
- Početni prikaz ima gravitacionu mrežu, mirnu kameru, tirkiznu, ružičastu i zlatnu zvezdu. Bez teksta u čuvaru ekrana.

## Zadaci
- [x] Fizika u Core/Physics.swift i Presets.swift. Proveriti sile u paru, impuls, dva tela tokom 100 perioda, osmicu tokom 20 perioda i povratak, determinističko stanje.
- [x] Scena u Core/Scene.swift i Settings.swift. Proveriti fiksni korak, ograničene tragove, prelaze, spavanje i pune intervale scena pri 0,5/1/2×.
- [x] Renderer u Rendering/Renderer.swift i Shaders.metal. Osnovni testovi, stvarni snimci van ekrana i pregled mreže, bliskog prolaska, Cinematic režima i videa prelaza.
- [x] Integracija u Preview/main.swift, Saver/ThreeBodyView.swift i Rendering/SettingsPanel.swift. Izvorne komande, uvoz i izvoz, test životnog ciklusa i izgradnja oba paketa.
- [x] Isporuka uključuje ponovljive skripte izgradnje, pokretanja i testiranja, merenja, arhivu, README i izveštaj o prihvatanju. Odvojiti realizovano, provereno i preskočene hardverske i sistemske provere.

## Šta proveriti pri pregledu
Bezbedno ograničiti pogrešne uvezene vrednosti. Ne nadoknađivati vreme spavanja. Zakasneli pozivi ne pomeraju zaustavljen čuvar ekrana. Bez drawable objekta ili pri nultim dimenzijama preskočiti GPU rad. Putanje koje odlaze uz konačne koordinate treba da izblede pre gubitka kompozicije.

Na razvojnom Macu provereni su instalacija, tri uzastopna pokretanja preko celog ekrana, nasumični počeci i pet minuta rada instaliranog modula. Nisu provereni 20 sistemskih ciklusa, 60 minuta rada, spavanje i buđenje ni dodatni hardver. Pogledajte [izveštaj](../../ACCEPTANCE_SR.md). Izgradnja ne instalira modul automatski.
