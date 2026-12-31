# ThreeBody 0.5.1 · Настройка заставки в ThreeBodyPreview

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Српски](RELEASE-NOTES_SR.md)

В конце установки появилась ссылка на **ThreeBodyPreview**. Кнопка **Choose Screen Saver in macOS** помогает выбрать ThreeBody, а **Customize Animation** открывает настройки анимации.

[Откройте New Year в браузере](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или установите ThreeBody, чтобы увидеть ёлку на Mac.

![Три золотые звезды движутся по светящимся ветвям ёлки](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.5.1/docs/media/new-year.gif)

*Первые 12 секунд на стандартной скорости 2×. Кадры получены из Metal.*

## Как включить New Year

1. Откройте **ThreeBodyPreview** по ссылке на последнем экране установщика или из папки «Программы».
2. Нажмите **Choose Screen Saver in macOS**. Выберите **Custom**, если есть. Прокрутите вниз до «Другие» (Other) и нажмите «Показать все» (Show All). Снова прокрутите вниз, выберите **ThreeBody** и нажмите «Готово».
3. В **ThreeBodyPreview → Customize Animation** (⌘,) выберите **Scenes → New Year**. Настройте скорость, свечение и качество, затем нажмите **Apply to Screen Saver**.
4. После сохранения нажмите **Check in macOS**. Убедитесь, что выбрана ThreeBody. Щёлкните по миниатюре вверху, чтобы запустить заставку на весь экран, даже если миниатюра чёрная или показывает прежнюю сцену. Если на весь экран открылась старая сцена, выйдите из просмотра и щёлкните по миниатюре ещё раз. Если это не помогло, закройте панель, выйдите из системных настроек через ⌘Q и откройте их снова.

**Apply to Screen Saver** сохраняет анимацию для следующего запуска заставки. ThreeBodyPreview можно закрыть. Если закрыть **Customize Animation** или выйти из приложения с новыми правками, появится выбор. **Apply to Screen Saver** применит настройки к заставке, **Keep in Preview** сохранит их только в приложении, **Cancel** вернёт к редактированию.

## Установка

Для сборки 28 нужны Apple Silicon и macOS 14 или новее. Перед обновлением остановите заставку. Если осталась старая версия, выйдите из учётной записи macOS и войдите снова, чтобы перезагрузить модуль.

- **ZIP** — для просмотра откройте ThreeBodyPreview.app. Для вызова системного диалога установки откройте ThreeBody.saver.
- **PKG** — с разрешения администратора установщик поместит ThreeBodyPreview.app в `/Applications`, а ThreeBody.saver в `/Library/Screen Savers`.

Для удаления выберите другую заставку и удалите только установленные ThreeBody.saver и ThreeBodyPreview.app.

Подписанные файлы доступны [на странице выпуска на GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.5.1). Локальные и промежуточные сборки для разработки используют подписи ad hoc.

Источник траекторий — [каталог Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Мы проинтегрировали уравнения движения, повернули кривые и пересчитали точки по лицензии [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Ссылки на статью и данные есть в [разделе об источниках](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.5.1/README.md#scientific-background--credits).
