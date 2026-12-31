# Zabeleženi rezultati provera

[English](README.md) · [Русский](README_RU.md) · [Srpski](README_SR.md)

Oznake `1.0.x` pripadaju internim verzijama pre početka javne numeracije sa `0.1.0`. Prvobitni nazivi su sačuvani, a merenja se ne pripisuju novim izdanjima.

Ovo su rezultati sa razvojnog Maca. Ne ažuriraju se automatski i ne potvrđuju rad na svim platformama.

- [Provere za 0.3.1](0.3.1_SR.md) pokrivaju pokretanje, geometriju tragova, reprodukciju, pakovanje i instaliranu verziju.
- [Crn pregled u 0.1.3](black-preview-0.1.3_SR.md) obuhvata instalirani modul u podešavanjima i dve sesije preko celog ekrana koje je potvrdio korisnik.
- `core-tests-1.0.9.log` sadrži 15 testova jezgra, uključujući nasumičan početak i determinističko ponavljanje.
- `lifecycle-1.0.9.log` beleži 20 ciklusa u testnom okruženju odvojeno od sistemskog procesa.
- `soak-1.0.9.json` beleži pet minuta praćenja sistemskog procesa, tri početna semena i memoriju po izlasku.

Ispisi procesa, grafovi memorije, instalirani paketi i administratorski dnevnici napajanja čuvaju se samo lokalno i Git ih zanemaruje. Za testove jezgra pokrenite `swift test -c release`, a za test paketa `./script/verify.sh`. Provera sistemskog procesa zahteva instaliran modul i ručno praćenje zaključavanja i otključavanja. Skripta je ne obavlja.
