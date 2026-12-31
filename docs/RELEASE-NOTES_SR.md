# ThreeBody 0.4.1 · Потпис и нотаризација за macOS

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Српски](RELEASE-NOTES_SR.md)

Ово је прво издање програма ThreeBody са потписом Developer ID и нотаризацијом код компаније Apple. Инсталациони пакет садржи потврду за цео пакет. У ZIP архиви апликација за преглед и чувар екрана имају засебне потврде. Сцене, команде и сачувана подешавања остали су исти као у верзији 0.4.0.

[Отворите New Year у прегледачу](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или инсталирајте ThreeBody да видите јелку на Mac рачунару.

![Три златне звезде крећу се дуж светлећих грана јелке](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.4.1/docs/media/new-year.gif)

*Првих 12 секунди при подразумеваној брзини 2×, снимљено директно из система Metal.*

## Како укључити New Year

- **Чувар екрана** — изаберите ThreeBody у System Settings → Screen Saver. Отворите **Options** и изаберите **Scenes → New Year**.
- **Преглед** — отворите ThreeBodyPreview.app, притисните **⌘,** и изаберите **Scenes → New Year**. Тастер **R** враћа звезде у почетни положај.

Апликација и чувар екрана одвојено чувају подешавања. Можете мењати брзину (Speed), сјај (Glow) и квалитет (Quality). Јелка се приказује док не изаберете другу сцену. Ажурирање чува подешавања и насумични редослед 150 орбита.

## Инсталација

За изградњу 26 потребни су Apple Silicon и macOS 14 или новији. Пре ажурирања зауставите чувар екрана. Ако и даље видите стару верзију, одјавите се са система и поново се пријавите да се модул поново учита.

- **ZIP** — за преглед отворите ThreeBodyPreview.app. За системски дијалог за инсталацију отворите ThreeBody.saver.
- **PKG** — уз одобрење администратора пакет инсталира ThreeBodyPreview.app у `/Applications`, а ThreeBody.saver у `/Library/Screen Savers`.

За деинсталацију изаберите други чувар екрана и уклоните само инсталиране пакете ThreeBody.saver и ThreeBodyPreview.app.

Потписане датотеке преузмите [са странице издања на платформи GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.4.1). Локалне и развојне верзије користе ad hoc потписе.

Путање су засноване на [каталогу Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Интегрисали смо једначине кретања, ротирали криве и поново их узорковали под лиценцом [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Рад и извори су наведени у [одељку о научној основи](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.1/README.md#scientific-background--credits).
