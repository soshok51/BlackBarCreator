# BlackBarCreator

[Скачать последнюю версию](https://github.com/soshok51/BlackBarCreator/releases/latest) · [Сборки](https://github.com/soshok51/BlackBarCreator/actions/workflows/build.yml) · [Сообщить об ошибке](https://github.com/soshok51/BlackBarCreator/issues)

BlackBarCreator добавляет чёрные полосы по краям видео. Картинка остаётся целой и сохраняет свои пропорции. Всё обрабатывается на устройстве. FFmpeg уже входит в приложение.

![Выбор вертикального кадра в BlackBarCreator](docs/desktop.png)

## Как пользоваться

1. Нажмите **Выбрать видео**. На месте примера появится кадр из вашего ролика.
2. Выберите **9:16**, **16:9**, **1:1**, **4:5**, **4:3**, **3:4** или **21:9**. Для своего размера нажмите **Свой** и введите ширину и высоту в пикселях. Кнопка со стрелками меняет их местами.
3. Выберите разрешение и качество. В режиме **Только добавить поля** программа подберёт минимальный чётный размер с нужными пропорциями, в который помещается исходная картинка. При фиксированном разрешении программа впишет картинку в кадр, при необходимости уменьшив или увеличив её.
4. Нажмите **Экспортировать MP4** и оставьте приложение открытым. По окончании обработки выберите, куда сохранить файл. Если закрыть окно сохранения, готовый ролик можно сохранить повторно до смены настроек или выхода из приложения.

Например, для горизонтального видео 1920 × 1080 и вертикального формата 9:16 выберите 1080 × 1920 для соцсетей. Если нужно сохранить исходную ширину картинки, выберите **Только добавить поля**. Получится 1926 × 3424 с небольшими дополнительными полями по бокам для точного соотношения сторон.

## Установка

| Система | Файл из Releases |
| --- | --- |
| Android 7.0 и новее | Установите подписанный `BlackBarCreator-Android.apk`. |
| Windows 10/11 x64 | Распакуйте весь архив `BlackBarCreator-Windows-x64.zip` и откройте `BlackBarCreator.exe`. Оставьте библиотеки и папку data рядом с программой. При ошибке MSVCP140.dll или VCRUNTIME140.dll установите [Microsoft Visual C++ Redistributable x64](https://aka.ms/vs/17/release/vc_redist.x64.exe). |
| macOS 12 и новее | Распакуйте `BlackBarCreator-macOS.zip` и перенесите приложение в «Программы». У сборки локальная подпись ad hoc, без нотариального заверения Apple. |

## Особенности экспорта

- Выходной файл — MP4 с H.264 (x264, 8 бит, 4:2:0). Первая звуковая дорожка кодируется в AAC с целевым битрейтом 192 кбит/с. Видео без звука останется без звука. Другие дорожки и субтитры не переносятся.
- Даже при добавлении одних полей видео перекодируется. Качество «Высокое», «Обычное» и «Компактное» соответствует CRF 18, 21 и 26. Для HDR не предусмотрено отдельное преобразование цветов.
- Допустимы чётные размеры от 16 до 8192 пикселей по каждой стороне, до 33 554 432 пикселей в кадре. Большие разрешения требуют больше оперативной памяти и времени.
- Обработка использует временный файл. Оставьте место для него и для сохранённой копии. Для исходника и результата выбирайте разные имена.

## Сборка из исходников

Проект написан на Dart с Flutter и Material 3. Для воспроизведения сборки используйте Flutter 3.50.4 и зависимости из `pubspec.lock`. Для Android нужны Android SDK и JDK 17, для Windows — Visual Studio с C++ для настольных приложений, для macOS — Xcode на Mac.

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run
```

Команды для соответствующих систем сборки

```sh
flutter build apk --release
flutter build windows --release
flutter build macos --release
```

Для дополнительной проверки установите FFmpeg 9.1 с libx264 и ffprobe в PATH и выполните `dart run tool/check.dart`. Тест создаёт короткие клипы и проверяет каждый пиксель полей, ориентацию, размер и наличие звука.

[GitHub Actions](.github/workflows/build.yml) собирает три варианта при ручном запуске или отправке тега вида `v1.0.0`. Для Android в Actions задайте секреты `ANDROID_KEYSTORE` (PKCS#12 в Base64 с псевдонимом blackbar) и `ANDROID_STORE_PASSWORD`. При локальной сборке задайте путь к этому файлу в `ANDROID_KEY_PATH` и пароль в `ANDROID_STORE_PASSWORD`. Без пути к ключу локальная сборка использует отладочную подпись.

## Лицензия

BlackBarCreator распространяется по [GNU GPL v3](LICENSE). В приложение входят [FFmpegKit Minimal GPL](https://pub.dev/packages/ffmpeg_kit_flutter_new_min_gpl/versions/4.0.2), [FFmpeg](https://ffmpeg.org/) и [x264](https://www.videolan.org/developers/x264.html). [Исходники и инструкции сборки FFmpegKit](https://github.com/sk3llo/ffmpeg_kit_flutter) и [нативные библиотеки с уведомлениями о лицензиях](https://github.com/sk3llo/ffmpeg_kit_flutter/releases/tag/9.1.1-min-gpl) доступны у разработчика пакета. Лицензии Flutter и Dart-зависимостей доступны через «О приложении».

### Исходники нативных зависимостей

- Для Android используется [FFmpegKit Min GPL 3.0.1 из Maven Central](https://repo.maven.apache.org/maven2/com/antonkarpenko/ffmpeg-kit-min-gpl/3.0.1/). Android и macOS используют [скрипты сборки FFmpegKit 9.1.1](https://github.com/sk3llo/ffmpeg-kit/tree/android-apple-9.1.1), [FFmpeg n9.1](https://github.com/FFmpeg/FFmpeg/tree/n9.1) и [x264](https://github.com/arthenica/x264/tree/b35605ace3dd).
- В архиве с версией для Windows смотрите папку `licenses/ffmpeg_kit_flutter_new_min_gpl`.
- В релизе есть архив `BlackBarCreator-Licenses.zip`. Файлы `NOTICE.txt` содержат версии, ссылки на исходники и список изменений для каждой платформы.
