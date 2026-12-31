# ThreeBody 0.5.2 · Ажурирање чувара екрана

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Српски](RELEASE-NOTES_SR.md)

Пре и после замене датотека, PKG проверава да ли је стара верзија чувара ThreeBody остала у меморији. Ако је неактивна, може да је затвори без поновног покретања Mac рачунара. Покренути чувар екрана преузима измене из апликације ThreeBodyPreview и из панела Options. Ако датотека са подешавањима привремено није доступна, ThreeBody задржава последња прочитана подешавања.

[Отворите New Year у прегледачу](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или инсталирајте ThreeBody да видите јелку на Mac рачунару.

![Три златне звезде крећу се дуж светлећих грана јелке](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.5.2/docs/media/new-year.gif)

*Првих 12 секунди при подразумеваној брзини 2×, снимљено директно из система Metal.*

## Како укључити New Year

- **PKG** — Отворите **ThreeBodyPreview** са завршне странице инсталационог програма или из фасцикле Applications.
- **ZIP** — За преглед анимације отворите **ThreeBodyPreview.app** у распакованој фасцикли. За аутоматско покретање отворите **ThreeBody.saver**, потврдите инсталацију и изаберите ThreeBody у систему macOS.

Инсталациони програм задржава тренутни избор чувара екрана. Ако већ користите ThreeBody, прескочите корак 1 у наставку.

1. Кликните на **Choose Screen Saver in macOS**. Изаберите **Custom** ако постоји. Померите листу до **Other → Show All**, затим још ниже и изаберите **ThreeBody**. Подесите време мировања пре покретања чувара екрана и кликните на **Done**.
2. У прозору **ThreeBodyPreview → Customize Animation** (⌘,) изаберите **Scenes → New Year**. Подесите брзину, сјај и квалитет, па кликните на **Apply to Screen Saver**.

**Провера по жељи.** Кликните на **Check in macOS**. Проверите да ли је изабран ThreeBody. Кликните на слику на врху за приказ преко целог екрана, чак и ако је црна.

**И даље видите стару сцену?** Изађите из приказа преко целог екрана и затворите системска подешавања помоћу ⌘Q. У апликацији ThreeBodyPreview кликните на **Apply to Screen Saver**, затим на **Check in macOS**. Ако се сцена не промени, [проверите да ли имате старију копију чувара ThreeBody](https://github.com/rislanov/3-body-osx-screensaver/blob/main/docs/RELEASING.md#moving-from-a-per-user-installation).

**Apply to Screen Saver** чува подешавања анимације. Ако је ThreeBody 0.5.2 већ покренут, сачекајте неколико секунди да се сцена освежи. Можете да затворите ThreeBodyPreview. Ако затворите **Customize Animation** или изађете из апликације са новим изменама, **Apply to Screen Saver** примењује их на чувар екрана, **Keep in Preview** чува их само у апликацији, а **Cancel** вас враћа на уређивање.

Да бисте касније применили нацрт, поново отворите **Customize Animation** и кликните на **Apply to Screen Saver**.

## Инсталација

За изградњу 29 потребни су Apple Silicon и macOS 14 или новији. Пре ажурирања зауставите чувар екрана и затворите системска подешавања помоћу ⌘Q. За инсталацију PKG пакета потребно је одобрење администратора. Апликација ће бити у фасцикли Applications, а чувар екрана у `/Library/Screen Savers`.

[Прелазак са инсталације за једног корисника](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.2/docs/RELEASING_SR.md#прелазак-са-инсталације-за-једног-корисника)

За деинсталацију изаберите други чувар екрана и уклоните само инсталиране пакете ThreeBody.saver и ThreeBodyPreview.app.

Потписане датотеке преузмите [са странице издања на платформи GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.5.2). Локалне и развојне верзије користе ad hoc потписе.

Путање су засноване на [каталогу Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Интегрисали смо једначине кретања, ротирали криве и поново их узорковали под лиценцом [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Рад и извори су наведени у [одељку о научној основи](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.2/README.md#scientific-background--credits).
