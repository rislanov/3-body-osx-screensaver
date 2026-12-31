# ThreeBody 0.5.1 · Подешавање чувара екрана у апликацији ThreeBodyPreview

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Српски](RELEASE-NOTES_SR.md)

Завршна страница нуди да отворите **ThreeBodyPreview**. Дугме **Choose Screen Saver in macOS** служи за избор чувара екрана, а **Customize Animation** за подешавање анимације.

[Отворите New Year у прегледачу](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или инсталирајте ThreeBody да видите јелку на Mac рачунару.

![Три златне звезде крећу се дуж светлећих грана јелке](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.5.1/docs/media/new-year.gif)

*Првих 12 секунди при подразумеваној брзини 2×, снимљено директно из система Metal.*

## Како укључити New Year

1. Отворите **ThreeBodyPreview** са завршне странице инсталационог програма или из фасцикле Applications.
2. Кликните на **Choose Screen Saver in macOS**. Изаберите **Custom** ако постоји. Померите листу до **Other → Show All**, затим још ниже, изаберите **ThreeBody** и кликните на **Done**.
3. У прозору **ThreeBodyPreview → Customize Animation** (⌘,) изаберите **Scenes → New Year**. Подесите брзину, сјај и квалитет, па кликните на **Apply to Screen Saver**.
4. После чувања кликните на **Check in macOS**. Проверите да ли је изабран ThreeBody. Кликните на слику на врху за приказ преко целог екрана, чак и ако је црна или приказује стару сцену. Ако се и даље приказује стара сцена, изађите из прегледа преко целог екрана и поново кликните на слику. Ако је потребно, затворите панел, изађите из системских подешавања помоћу ⌘Q и поново их отворите.

**Apply to Screen Saver** чува анимацију за следеће покретање чувара екрана. Можете да затворите ThreeBodyPreview. Ако затворите **Customize Animation** или изађете из апликације са новим изменама, **Apply to Screen Saver** примењује их на чувар екрана, **Keep in Preview** чува их само у апликацији, а **Cancel** вас враћа на уређивање.

## Инсталација

За изградњу 28 потребни су Apple Silicon и macOS 14 или новији. Пре ажурирања зауставите чувар екрана. Ако и даље видите стару верзију, одјавите се са система и поново се пријавите да се модул поново учита.

- **ZIP** — за преглед отворите ThreeBodyPreview.app. За системски дијалог за инсталацију отворите ThreeBody.saver.
- **PKG** — уз одобрење администратора пакет инсталира ThreeBodyPreview.app у `/Applications`, а ThreeBody.saver у `/Library/Screen Savers`.

За деинсталацију изаберите други чувар екрана и уклоните само инсталиране пакете ThreeBody.saver и ThreeBodyPreview.app.

Потписане датотеке преузмите [са странице издања на платформи GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.5.1). Локалне и развојне верзије користе ad hoc потписе.

Путање су засноване на [каталогу Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Интегрисали смо једначине кретања, ротирали криве и поново их узорковали под лиценцом [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Рад и извори су наведени у [одељку о научној основи](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.1/README.md#scientific-background--credits).
