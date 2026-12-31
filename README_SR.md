# ThreeBody

[English](README.md) · [Русский](README_RU.md) · [Српски](README_SR.md) · [Како допринети](CONTRIBUTING_SR.md)

[![CI за main](https://img.shields.io/github/actions/workflow/status/rislanov/3-body-osx-screensaver/ci.yml?branch=main&label=CI&logo=github)](https://github.com/rislanov/3-body-osx-screensaver/actions/workflows/ci.yml?query=branch%3Amain)
[![Најновије издање](https://img.shields.io/github/v/release/rislanov/3-body-osx-screensaver?color=ea7c32)](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=f97348)](Package.swift)
[![macOS 14+ на рачунарима са Apple Silicon чипом](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20Silicon-6264ce?logo=apple)](#инсталација)
[![Лиценца Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-147cb3)](LICENSE)

[![Преузмите најновији инсталациони пакет за macOS (.pkg)](https://img.shields.io/badge/%D0%9F%D1%80%D0%B5%D1%83%D0%B7%D0%BC%D0%B8_%D0%B7%D0%B0_macOS-.pkg-198754?style=for-the-badge&logo=apple&logoColor=white)](https://rislanov.github.io/3-body-osx-screensaver/download.html)
[![Покрените интерактивни демо](https://img.shields.io/badge/%D0%9F%D0%BE%D0%BA%D1%80%D0%B5%D0%BD%D0%B8_%D0%B4%D0%B5%D0%BC%D0%BE-4657b6?style=for-the-badge)](https://rislanov.github.io/3-body-osx-screensaver/)

ThreeBody је **чувар екрана за macOS**. Три звезде прате једна другу дуж исте орбите и исцртавају вилиног коњица, хризантему и још 148 облика. Програм је написан на језику Swift, користи Metal и ради без интернета.

[![Три звезде исцртавају крила и реп вилиног коњица у режиму Cinematic](docs/media/dragonfly.gif)](https://rislanov.github.io/3-body-osx-screensaver/#dragonfly)

*Dragonfly · Cinematic · убрзана репродукција. [Погледајте осам орбита и новогодишњу јелку у прегледачу](https://rislanov.github.io/3-body-osx-screensaver/).*

## Инсталација

**Apple Silicon · macOS 14 или новији**

1. [Преузмите најновији инсталациони пакет](https://rislanov.github.io/3-body-osx-screensaver/download.html). Пре ажурирања зауставите чувар екрана.
2. Отворите `.pkg` и потврдите инсталацију. ThreeBodyPreview ће бити у фасцикли Applications, а ThreeBody у фасцикли `/Library/Screen Savers`.

**Преузели сте 0.4.1?** Верзија је у називу датотеке. У верзији 0.4.1 отворите ThreeBodyPreview из фасцикле Applications, кликните на **Open Screen Saver Settings**, изаберите ThreeBody и подесите га преко **Options** у систему macOS. **Settings** у апликацији мења само преглед. Ако се Options не отвара, затворите панел чувара екрана, изађите из системских подешавања помоћу ⌘Q и поново их отворите.

### Подешавање верзије ThreeBody 0.5.1

Инсталациони програм задржава тренутни избор чувара екрана. Ако већ користите ThreeBody, прескочите корак 2 у наставку.

1. Отворите **ThreeBodyPreview** са завршне странице инсталационог програма или из фасцикле Applications.
2. Кликните на **Choose Screen Saver in macOS**. Изаберите **Custom** ако постоји. Померите листу до **Other → Show All**, затим још ниже и изаберите **ThreeBody**. Подесите време мировања пре покретања чувара екрана и кликните на **Done**.
3. У апликацији ThreeBodyPreview кликните на **Customize Animation** (⌘,), изаберите сцену и кликните на **Apply to Screen Saver**.

**Провера по жељи.** Кликните на **Check in macOS**. Проверите да ли је изабран ThreeBody. Кликните на слику на врху за приказ преко целог екрана, чак и ако је црна.

**И даље видите стару сцену?** Изађите из приказа преко целог екрана и поново кликните на слику. Ако је потребно, затворите панел, изађите из системских подешавања помоћу ⌘Q и поново их отворите. Ако после ажурирања и даље видите стару сцену, сачувајте рад, одјавите се са система и поново се пријавите.

**[ZIP](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)** — За преглед анимације отворите **ThreeBodyPreview.app** у распакованој фасцикли. За аутоматско покретање отворите **ThreeBody.saver**, потврдите инсталацију и изаберите ThreeBody у систему macOS.

Од верзије 0.4.1 званична издања имају потпис Developer ID и пролазе нотаризацију код компаније Apple. Уз инсталациони пакет је приложена потврда за цео пакет. У ZIP архиви апликација за преглед и чувар екрана имају засебне потврде.

[Прелазак са инсталације за једног корисника](docs/RELEASING_SR.md#прелазак-са-инсталације-за-једног-корисника) · [Провера и уклањање](docs/RELEASING_SR.md#датотеке-и-инсталација)

## Једна орбита у два режима

Орбита Chrysanthemum у истом тренутку у оба режима. У свакој галерији можете погледати свих 150 орбита.

| [Cinematic](docs/gallery_SR.md) | [Gravity Fabric](docs/gallery-fabric_SR.md) |
| :---: | :---: |
| [![Три звезде цртају десет латица на тамном небу](docs/media/orbits/cinematic/chrysanthemum.webp)](docs/gallery_SR.md) | [![Истих десет латица изнад мреже која се угиба око сваке звезде](docs/media/orbits/fabric/chrysanthemum.webp)](docs/gallery-fabric_SR.md) |

## Кореографија

Чувар екрана се подразумевано покреће у режиму **Cinematic** при брзини **2×**. У сцени **Scenes → Choreography** три звезде се крећу истом затвореном путањом у размацима од по трећине периода. Трагови бледе и за собом остављају танку контуру. После целог периода појављује се следећа орбита. У сваком циклусу свих 150 орбита се приказује насумичним редом, без понављања.

Ове путање су израчунате унапред. За симулацију кретања по Њутновим законима у реалном времену изаберите **Auto**, **Chaotic** или **Figure Eight**.

## Нова година

[![Три златне звезде пале светла на гранама јелке](docs/media/new-year.png)](https://rislanov.github.io/3-body-osx-screensaver/#new-year)

Изаберите **Scenes → New Year** или [отворите сцену у прегледачу](https://rislanov.github.io/3-body-osx-screensaver/#new-year). Свака звезда прати своју путању на [орбити 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). Сцена се понавља независно од насумичног редоследа орбита, а гране остају осветљене.

## Команде и подешавања

**Apply to Screen Saver** чува анимацију за следеће покретање чувара екрана. Можете да затворите ThreeBodyPreview. Ако затворите **Customize Animation** или изађете из апликације са новим изменама, **Apply to Screen Saver** примењује их на чувар екрана, **Keep in Preview** чува их само у апликацији, а **Cancel** вас враћа на уређивање.

Да бисте касније применили нацрт, поново отворите **Customize Animation** и кликните на **Apply to Screen Saver**.

Можете користити и **Options**. Те промене важе до следећег клика на **Apply to Screen Saver**. Ако се Options не отвара, подесите чувар екрана у апликацији за преглед или затворите панел чувара екрана, изађите из системских подешавања помоћу ⌘Q и поново их отворите. Извоз и увоз JSON датотеке омогућавају понављање сцене.

| Тастер у апликацији за преглед | Радња |
| --- | --- |
| Размакница | Пауза или наставак |
| N / R | Следећа сцена / поновни почетак |
| F / H | Укључивање или искључивање целог екрана / скривање команди |
| D | Укључивање или искључивање дијагностике |

## Како ради чувар екрана

На снимку из система Metal кретале су се три звезде, док је macOS приказивао црн екран. [Како смо открили узрок](docs/ENGINEERING_SR.md) води вас од првог несталог кадра до другог чувара екрана који је радио иза првог.

## Изградња и покретање

На Mac рачунару са чипом Apple Silicon потребни су Xcode, Swift 5.9 или новији и Python 3. Покрените следеће команде из корена репозиторијума.

```sh
./script/build_and_run.sh
swift test -c release
```

[Водич за развој](docs/DEVELOPMENT_SR.md) · [Паковање и потписивање](docs/RELEASING_SR.md) · [Историја измена](CHANGELOG_SR.md) · [Резултати провера](docs/validation/README_SR.md) · [Преостале провере на Mac рачунару](docs/ACCEPTANCE_SR.md)

## Научна основа и захвалнице

Хвала **Миловану Шувакову** што је јавно објавио [каталог орбита проблема три тела](https://suvakov.github.io/three-body-catalogue/) и [податке и алате на платформи GitHub](https://github.com/suvakov/three-body-catalogue). Истраживање на коме се заснива каталог описао је у раду [*A catalogue of over a million periodic orbits of the planar three-body problem*](https://arxiv.org/abs/2612.44942).

- **Подаци о орбитама** © 2026 Милован Шуваков, лиценца [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Одабрали смо 150 скупова почетних услова, нумерички интегрисали једначине кретања, ротирали криве и поново их узорковали за репродукцију без интернета. [Списак извора](Resources/Orbits.txt) повезује сваки назив са ознаком у каталогу и наводи раније публикације где их има.
- За **New Year** користимо [посебан запис из каталога](script/new_year.csv). Оба пакета садрже све три путање и маске њиховог осветљења.
- **Нумерички решавач** прилагођен је из Шуваковог програма `data/check_orbit.py` под [лиценцом MIT](https://opensource.org/license/mit). Генератор `script/make_orbits.py` ради ван мреже и задржава изворно обавештење о ауторским правима и лиценци.

## Лиценца

Изворни код пројекта ThreeBody доступан је под лиценцом [Apache 2.0](LICENSE). За податке о орбитама и прилагођени решавач важе засебне лиценце наведене изнад.
