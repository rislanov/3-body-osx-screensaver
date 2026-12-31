# ThreeBody 0.5.3 · Настройки заставки и несколько мониторов

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Српски](RELEASE-NOTES_SR.md)

- ThreeBodyPreview подхватывает изменения из **Options** в системных настройках. **Load Saver** заменяет отдельный черновик последними известными настройками заставки. Перед заменой более новых настроек приложение запрашивает подтверждение.
- Частота ограничена 30 кадрами/с на каждом экране во всех режимах качества. На нескольких экранах высокого разрешения **Auto** снижает разрешение рендеринга. **High** сохраняет полное разрешение, а **Low** дополнительно снижает нагрузку на GPU.

Обновите и ThreeBodyPreview, и ThreeBody.saver. После обновления один раз откройте **Options** и вернитесь в ThreeBodyPreview. Если вы сохранили черновик, выберите **Customize Animation → Load Saver**, чтобы загрузить настройки заставки. Если после повторного входа в macOS значения устарели, снова откройте Options.

[Откройте New Year в браузере](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или установите ThreeBody, чтобы увидеть ёлку на Mac.

![Три золотые звезды движутся по светящимся ветвям ёлки](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.5.3/docs/media/new-year.gif)

*Первые 12 секунд на стандартной скорости 2×. Кадры получены из Metal.*

## Как включить New Year

- **PKG** — Откройте **ThreeBodyPreview** по ссылке на последнем экране установщика или из папки «Программы».
- **ZIP** — Чтобы посмотреть анимацию, откройте **ThreeBodyPreview.app** в распакованной папке. Чтобы заставка запускалась автоматически, откройте **ThreeBody.saver**, подтвердите установку и выберите ThreeBody в macOS.

Установщик сохраняет прежний выбор заставки. Если ThreeBody уже выбрана, пропустите шаг 1 ниже.

1. Нажмите **Choose Screen Saver in macOS**. Если есть переключатель «Настроить» (Custom), выберите его. Прокрутите вниз до «Другие» (Other) и нажмите «Показать все» (Show All). Снова прокрутите вниз и выберите **ThreeBody**. Укажите, через сколько минут бездействия запускать заставку, и нажмите «Готово».
2. В **ThreeBodyPreview → Customize Animation** (⌘,) выберите **Scenes → New Year**. Настройте скорость, свечение и качество, затем нажмите **Apply to Screen Saver**.

**Проверка по желанию.** Нажмите **Check in macOS**. Убедитесь, что выбрана ThreeBody. Щёлкните по миниатюре вверху, даже если она чёрная. Заставка откроется на весь экран.

**Всё ещё видна старая сцена?** Выйдите из полноэкранного просмотра и закройте «Системные настройки» через ⌘Q. В ThreeBodyPreview нажмите **Apply to Screen Saver**, затем **Check in macOS**. Если сцена не изменилась, [проверьте, нет ли второй копии ThreeBody](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASING.md#moving-from-a-per-user-installation).

**Apply to Screen Saver** сохраняет настройки анимации. Если ThreeBody 0.5.3 уже запущена, подождите несколько секунд, пока сцена обновится. ThreeBodyPreview можно закрыть. Если закрыть **Customize Animation** или выйти из приложения с новыми правками, появится выбор. **Apply to Screen Saver** применит настройки к заставке, **Keep in Preview** сохранит их только в приложении, **Cancel** вернёт к редактированию.

Чтобы применить черновик позже, снова откройте **Customize Animation** и нажмите **Apply to Screen Saver**.

## Установка

Для сборки 30 нужны Apple Silicon и macOS 14 или новее. Перед обновлением остановите заставку и закройте «Системные настройки» через ⌘Q. Установка PKG требует подтверждения администратора. Приложение появится в «Программах», а заставка в `/Library/Screen Savers`.

[Переход с установки для одного пользователя (EN)](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/docs/RELEASING.md#moving-from-a-per-user-installation)

Для удаления выберите другую заставку и удалите только установленные ThreeBody.saver и ThreeBodyPreview.app.

Подписанные файлы доступны [на странице выпуска на GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.5.3). Локальные и промежуточные сборки для разработки используют подписи ad hoc.

Источник траекторий — [каталог Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Мы проинтегрировали уравнения движения, повернули кривые и пересчитали точки по лицензии [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Ссылки на статью и данные есть в [разделе об источниках](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.3/README.md#scientific-background--credits).
