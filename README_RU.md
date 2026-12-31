# ThreeBody

[English](README.md) · [Русский](README_RU.md) · [Српски](README_SR.md) · [Как участвовать](CONTRIBUTING_RU.md)

[![CI для main](https://img.shields.io/github/actions/workflow/status/rislanov/3-body-osx-screensaver/ci.yml?branch=main&label=CI&logo=github)](https://github.com/rislanov/3-body-osx-screensaver/actions/workflows/ci.yml?query=branch%3Amain)
[![Последний выпуск](https://img.shields.io/github/v/release/rislanov/3-body-osx-screensaver?color=ea7c32)](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)
[![Swift 5.9+](https://img.shields.io/badge/Swift-5.9%2B-f05138?logo=swift&logoColor=f97348)](Package.swift)
[![macOS 14+ на Apple Silicon](https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20Silicon-6264ce?logo=apple)](#установка)
[![Лицензия Apache 2.0](https://img.shields.io/badge/license-Apache%202.0-147cb3)](LICENSE)

[![Скачать последний установщик ThreeBody для macOS (.pkg)](https://img.shields.io/badge/%D0%A1%D0%BA%D0%B0%D1%87%D0%B0%D1%82%D1%8C_%D0%B4%D0%BB%D1%8F_macOS-.pkg-198754?style=for-the-badge&logo=apple&logoColor=white)](https://rislanov.github.io/3-body-osx-screensaver/download.html)
[![Открыть интерактивное демо](https://img.shields.io/badge/%D0%9E%D1%82%D0%BA%D1%80%D1%8B%D1%82%D1%8C_%D0%B4%D0%B5%D0%BC%D0%BE-4657b6?style=for-the-badge)](https://rislanov.github.io/3-body-osx-screensaver/)

ThreeBody — **заставка для macOS**. Три звезды движутся друг за другом по одной орбите и рисуют стрекозу, хризантему и ещё 148 фигур. Заставка написана на Swift, использует Metal и работает без интернета.

[![Три звезды рисуют крылья и хвост стрекозы в режиме Cinematic](docs/media/dragonfly.gif)](https://rislanov.github.io/3-body-osx-screensaver/#dragonfly)

*Dragonfly · Cinematic · ускоренное воспроизведение. [Посмотрите восемь орбит и новогоднюю ёлку в браузере](https://rislanov.github.io/3-body-osx-screensaver/).*

## Установка

**Apple Silicon · macOS 14 или новее**

1. [Скачайте последнюю версию установщика](https://rislanov.github.io/3-body-osx-screensaver/download.html). Перед обновлением остановите заставку.
2. Откройте `.pkg` и подтвердите установку. ThreeBodyPreview появится в папке «Программы», а ThreeBody — в `/Library/Screen Savers`.

**Скачали 0.4.1?** Версия указана в имени файла. В 0.4.1 откройте ThreeBodyPreview из «Программ», нажмите **Open Screen Saver Settings**, выберите ThreeBody и настройте заставку через **Options** в macOS. Кнопка **Settings** в приложении меняет только предпросмотр. Если Options не открывается, закройте панель заставки, выйдите из системных настроек через ⌘Q и откройте их снова.

### Настройка ThreeBody 0.5.1

Установщик сохраняет прежний выбор заставки. Если ThreeBody уже выбрана, пропустите шаг 2 ниже.

1. Откройте **ThreeBodyPreview** по ссылке на последнем экране установщика или из папки «Программы».
2. Нажмите **Choose Screen Saver in macOS**. Если есть переключатель «Настроить» (Custom), выберите его. Прокрутите вниз до «Другие» (Other) и нажмите «Показать все» (Show All). Снова прокрутите вниз и выберите **ThreeBody**. Укажите, через сколько минут бездействия запускать заставку, и нажмите «Готово».
3. Вернитесь в ThreeBodyPreview, нажмите **Customize Animation** (⌘,), выберите сцену и нажмите **Apply to Screen Saver**.

**Проверка по желанию.** Нажмите **Check in macOS**. Убедитесь, что выбрана ThreeBody. Щёлкните по миниатюре вверху, даже если она чёрная. Заставка откроется на весь экран.

**Всё ещё видна старая сцена?** Выйдите из полноэкранного просмотра и нажмите на миниатюру ещё раз. Если это не помогло, закройте панель, выйдите из системных настроек через ⌘Q и откройте их снова. Если после обновления проблема осталась, сохраните свою работу, выйдите из учётной записи macOS и войдите снова.

**[ZIP](https://github.com/rislanov/3-body-osx-screensaver/releases/latest)** — Чтобы посмотреть анимацию, откройте **ThreeBodyPreview.app** в распакованной папке. Чтобы заставка запускалась автоматически, откройте **ThreeBody.saver**, подтвердите установку и выберите ThreeBody в macOS.

Начиная с 0.4.1 официальные выпуски подписаны сертификатами Developer ID и прошли нотарификацию Apple. К установщику прикреплён билет нотарификации всего пакета. В ZIP у приложения и заставки есть отдельные билеты.

[Переход с установки для одного пользователя](docs/RELEASING_RU.md#переход-с-установки-для-одного-пользователя) · [Проверка и удаление](docs/RELEASING_RU.md#файлы-и-установка)

## Одна орбита в двух режимах

Орбита Chrysanthemum в один и тот же момент. В каждой галерее можно посмотреть все 150 орбит.

| [Cinematic](docs/gallery_RU.md) | [Gravity Fabric](docs/gallery-fabric_RU.md) |
| :---: | :---: |
| [![Три звезды рисуют десять лепестков на фоне тёмного неба](docs/media/orbits/cinematic/chrysanthemum.webp)](docs/gallery_RU.md) | [![Те же лепестки над сеткой, которая прогибается вокруг каждой звезды](docs/media/orbits/fabric/chrysanthemum.webp)](docs/gallery-fabric_RU.md) |

## Хореография

По умолчанию заставка запускается в режиме **Cinematic** на скорости **2×**. В сцене **Scenes → Choreography** три звезды движутся по одной замкнутой траектории с интервалом в треть периода. Следы постепенно гаснут, оставляя тонкий контур. Через полный период появляется следующая орбита. За один цикл все 150 орбит показываются в случайном порядке без повторов.

Эти траектории рассчитаны заранее. Для моделирования движения по законам Ньютона в реальном времени выберите **Auto**, **Chaotic** или **Figure Eight**.

## Новый год

[![Три золотые звезды зажигают огни на ветвях ёлки](docs/media/new-year.png)](https://rislanov.github.io/3-body-osx-screensaver/#new-year)

Выберите **Scenes → New Year** или [откройте сцену в браузере](https://rislanov.github.io/3-body-osx-screensaver/#new-year). У каждой звезды своя траектория на [орбите 21.542p1-D1-36-1](https://suvakov.github.io/three-body-catalogue/#21.542p1-D1-36-1). Сцена повторяется отдельно от общей подборки, а ветви продолжают светиться.

## Управление и настройки

**Apply to Screen Saver** сохраняет анимацию для следующего запуска заставки. ThreeBodyPreview можно закрыть. Если закрыть **Customize Animation** или выйти из приложения с новыми правками, появится выбор. **Apply to Screen Saver** применит настройки к заставке, **Keep in Preview** сохранит их только в приложении, **Cancel** вернёт к редактированию.

Чтобы применить черновик позже, снова откройте **Customize Animation** и нажмите **Apply to Screen Saver**.

Можно по-прежнему пользоваться **Options**. Изменения там действуют до следующего нажатия **Apply to Screen Saver**. Если Options не открывается, настройте заставку через ThreeBodyPreview или закройте панель заставок, выйдите из системных настроек через ⌘Q и откройте их снова. Экспорт и импорт JSON позволяют повторить сцену.

| Клавиша в приложении | Действие |
| --- | --- |
| Пробел | Пауза или продолжение |
| N / R | Следующая сцена / начать заново |
| F / H | Переключить полноэкранный режим / скрыть панель управления |
| D | Включить или выключить диагностику |

## Как устроена заставка

На кадрах из Metal двигались три звезды, а macOS показывала чёрный экран. [Как мы искали причину](docs/ENGINEERING_RU.md) — от первого пропавшего кадра до второй заставки, которая работала за первой.

## Сборка и запуск

На Mac с Apple Silicon, Xcode, Swift 5.9 или новее и Python 3 выполните из корня репозитория следующие команды.

```sh
./script/build_and_run.sh
swift test -c release
```

[Руководство разработчика](docs/DEVELOPMENT_RU.md) · [Упаковка и подпись](docs/RELEASING_RU.md) · [История изменений](CHANGELOG_RU.md) · [Результаты проверок](docs/validation/README_RU.md) · [Что осталось проверить на Mac](docs/ACCEPTANCE_RU.md)

## Научная основа и благодарности

Благодарим **Милована Шувакова** за открытый [каталог орбит задачи трёх тел](https://suvakov.github.io/three-body-catalogue/) и [данные и инструменты на GitHub](https://github.com/suvakov/three-body-catalogue). Исследование, на котором основан каталог, описано в статье [*A catalogue of over a million periodic orbits of the planar three-body problem*](https://arxiv.org/abs/2612.44942).

- **Данные об орбитах** © 2026 Milovan Šuvakov, лицензия [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Мы выбрали 150 наборов начальных условий, численно проинтегрировали уравнения движения, повернули кривые и заново выбрали точки для автономного воспроизведения. В [списке источников](Resources/Orbits.txt) рядом с каждым именем указаны идентификатор в каталоге и, где применимо, предыдущие публикации.
- Для **New Year** взята [отдельная запись каталога](script/new_year.csv). В сборку входят все три траектории и маски их свечения.
- **Численный решатель** адаптирован из `data/check_orbit.py` Шувакова по [лицензии MIT](https://opensource.org/license/mit). В автономном генераторе `script/make_orbits.py` сохранены исходные сведения об авторских правах и лицензии.

## Лицензия

Исходный код ThreeBody распространяется по лицензии [Apache 2.0](LICENSE). Для данных об орбитах и адаптированного решателя действуют отдельные лицензии, указанные выше.
