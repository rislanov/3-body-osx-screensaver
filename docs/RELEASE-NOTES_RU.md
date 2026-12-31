# ThreeBody 0.4.1 · Подпись и нотарификация для macOS

[English](RELEASE-NOTES.md) · [Русский](RELEASE-NOTES_RU.md) · [Srpski](RELEASE-NOTES_SR.md)

Это первый выпуск ThreeBody с подписью Developer ID и нотарификацией Apple. Установщик содержит билет нотарификации пакета. В ZIP у приложения для просмотра и заставки свои билеты. Сцены, управление и сохранённые настройки остались такими же, как в 0.4.0.

[Откройте New Year в браузере](https://rislanov.github.io/3-body-osx-screensaver/#new-year) или установите ThreeBody, чтобы увидеть ёлку на Mac.

![Три золотые звезды движутся по светящимся ветвям ёлки](https://raw.githubusercontent.com/rislanov/3-body-osx-screensaver/v0.4.1/docs/media/new-year.gif)

*Первые 12 секунд на стандартной скорости 2×. Кадры получены из Metal.*

## Как включить New Year

- **Заставка** — выберите ThreeBody в System Settings → Screen Saver. Откройте **Options** и выберите **Scenes → New Year**.
- **Просмотр** — откройте ThreeBodyPreview.app, нажмите **⌘,** и выберите **Scenes → New Year**. Клавиша **R** вернёт звёзды в начальные положения.

Приложение и заставка сохраняют настройки отдельно. Можно менять скорость (Speed), свечение (Glow) и качество (Quality). Ёлка остаётся на экране до смены сцены. При обновлении сохраняются настройки и перемешивание 150 орбит.

## Установка

Для сборки 26 нужны Apple Silicon и macOS 14 или новее. Перед обновлением остановите заставку. Если осталась старая версия, выйдите из учётной записи macOS и войдите снова, чтобы перезагрузить модуль.

- **ZIP** — для просмотра откройте ThreeBodyPreview.app. Для вызова системного диалога установки откройте ThreeBody.saver.
- **PKG** — с разрешения администратора установщик поместит ThreeBodyPreview.app в `/Applications`, а ThreeBody.saver в `/Library/Screen Savers`.

Для удаления выберите другую заставку и удалите только установленные ThreeBody.saver и ThreeBodyPreview.app.

Подписанные файлы доступны [на странице выпуска на GitHub](https://github.com/rislanov/3-body-osx-screensaver/releases/tag/v0.4.1). Локальные и промежуточные сборки для разработки используют подписи ad hoc.

Источник траекторий — [каталог Милована Шувакова](https://suvakov.github.io/three-body-catalogue/). Мы проинтегрировали уравнения движения, повернули кривые и пересчитали точки по лицензии [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Ссылки на статью и данные есть в [разделе об источниках](https://github.com/rislanov/3-body-osx-screensaver/blob/v0.4.1/README.md#scientific-background--credits).
