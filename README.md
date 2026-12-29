# ⚠️ AI SLOP ⚠️
> This app is vibecoded as fuck. If you disgusted, get over it. Be honest with you, i'm disgusted too, but i have no choice, I'm no programmer.
<img height="180" src="https://github.com/user-attachments/assets/4ccabd63-6482-4a43-8895-723f234b749d" />
<img height="180" src="https://github.com/user-attachments/assets/1ef8d6d2-b035-4729-b862-c69f1352f652" />


# BlackBarCreator

[Русская версия](README_ru.md) · [Download the latest release](https://github.com/soshok51/BlackBarCreator/releases/latest) · [Builds](https://github.com/soshok51/BlackBarCreator/actions/workflows/build.yml) · [Report a bug](https://github.com/soshok51/BlackBarCreator/issues)

BlackBarCreator adds black bars around your video to fit a new aspect ratio. It keeps the entire picture in frame without stretching it. All processing happens on your device.

By default, the app uses the first language in your system preferences that it supports (English or Russian). It defaults to English if neither is listed.

![Selecting a portrait aspect ratio in BlackBarCreator](docs/desktop.png)

## How to use BlackBarCreator

1. Click **Select video**. A frame from your video replaces the sample image.
2. Choose **9:16**, **16:9**, **1:1**, **4:5**, **4:3**, **3:4**, or **21:9**. For a custom size, select **Custom** and enter the width and height in pixels. Use the arrow button to swap them.
3. The default **Add bars only** mode finds the smallest frame with even dimensions that fits the original picture at the selected aspect ratio. If you choose a fixed resolution, the app scales the picture up or down to fit.
4. Click **Export MP4** and keep the app open. When processing finishes, choose where to save the file. If you close the save dialog, you can still save the finished video until you change the settings or quit the app.

For example, to turn a 1920 × 1080 landscape video into a 9:16 portrait video for social media, choose 1080 × 1920. To keep the picture at its original width, choose **Add bars only**. In this example, the output is 1926 × 3424, with narrow bars on the sides to achieve an exact 9:16 aspect ratio.

## Language and appearance

Open **Settings** in the bottom navigation bar. Changes apply immediately and are saved on this device. Switching tabs keeps the current video and frame dimensions.

- **Language** follows your system preferences by default. Choose **English** or **Русский** to override them. Choose **System** to switch back.
- **Classic** uses the original purple palette. **Material You** uses the system accent on Android 12+, Windows and macOS, with a teal fallback if the accent is unavailable. Both themes support system, light and dark modes.
- **OLED** and **Material You OLED** always use a pure black background. Switching back to a regular theme restores your previous brightness setting.

![Settings with Material You OLED selected](docs/settings.png)

## Installation

| Platform | File from Releases |
| --- | --- |
| Android 7.0 or later | Install the signed `BlackBarCreator-Android.apk`. |
| Windows 10/11 x64 | Extract the entire `BlackBarCreator-Windows-x64.zip` archive and run `BlackBarCreator.exe`. Keep the DLLs and the `data` folder next to the executable. If you see an error about MSVCP140.dll or VCRUNTIME140.dll, install the [Microsoft Visual C++ Redistributable for x64](https://aka.ms/vs/17/release/vc_redist.x64.exe). |
| macOS 12 or later | Extract `BlackBarCreator-macOS.zip` and move the app to Applications. The build has an ad hoc signature. Apple has not notarized it. |

## Video codecs

BlackBarCreator uses FFprobe to identify the codec of the video stream. The file extension alone doesn't tell you which codec a video uses. For example, an MKV file containing HEVC video becomes an MP4 file containing HEVC video.

| Source video | MP4 output |
| --- | --- |
| H.264 / AVC | H.264 encoded with x264 |
| H.265 / HEVC | HEVC encoded with x265 and tagged `hvc1` |
| MPEG-4 Part 2, including Xvid | MPEG-4 Part 2 |
| Other codecs, such as VP9 | The app offers to switch to H.264. You can decline. |

Adding bars requires decoding and re-encoding the video. The profile, bit depth, and HDR metadata may change. In particular, the bundled x265 encoder on macOS may encode an 8-bit source as HEVC Main 10. Your playback device must support the resulting profile.

## How export works

- **Target file size.** BlackBarCreator aims to produce an MP4 about the same size as the original file. It reserves part of the total bitrate for audio and container overhead, then uses two-pass encoding to distribute the remaining bitrate based on motion. If the result exceeds the target by more than 0.5%, the app tries to repeat the second pass at a lower bitrate using the original video. After you save the file, the app shows both sizes.
- **Compression.** Encoding is lossy, and the final size can vary. Short clips, low-bitrate sources, and heavily upscaled videos may produce larger files. Simple scenes may take up less space. The app never shortens a video to meet the size target.
- **Picture dimensions.** **Add bars only** preserves the original picture dimensions when both sides have an even number of pixels and the pixels are square. For non-square pixels, the app uses the display width. It rounds odd dimensions up to even numbers. Choosing a specific resolution may scale the picture. Chroma alignment can cause the bars on opposite sides to differ by two pixels.
- **Audio.** The app copies the first audio track if it uses AAC or MP3 and converts other formats to AAC. Silent videos stay silent. The export omits additional audio tracks and subtitles.
- **Resolution limits.** Width and height must each be even numbers from 16 to 8192 pixels, with a maximum of 33,554,432 pixels per frame. Higher resolutions require more memory and processing time.
- **Storage.** Leave enough room for both the temporary file and the saved copy. Use different names for the source and output files.

## Building from source

BlackBarCreator uses Dart, Flutter, and Material 3. To reproduce the build, use Flutter 3.50.4 and the dependencies pinned in `pubspec.lock`. Android builds require the Android SDK and JDK 17. Windows builds require Visual Studio with the **Desktop development with C++** workload. macOS builds require Xcode on a Mac.

```sh
flutter pub get --enforce-lockfile
flutter analyze
flutter test
flutter run
```

Run the build command for your target platform.

```sh
flutter build apk --release
flutter build windows --release
flutter build macos --release
```

For additional checks, install FFmpeg 9.1 with libx264 and make sure both `ffmpeg` and `ffprobe` are on your `PATH`. Run `dart run tool/check.dart`. The test generates short clips, checks every pixel in the black bars, and verifies orientation, dimensions, and audio presence. For color clips in several pixel formats, it compares file sizes, measures luma PSNR with the bars removed, and compares AAC packets byte for byte.

[GitHub Actions](.github/workflows/build.yml) builds all three versions when you run the workflow manually or push a tag such as `v1.5.0`.

For Android builds in Actions, set the `ANDROID_KEYSTORE` secret to a Base64-encoded PKCS#12 keystore with the alias `blackbar`. Store the password in `ANDROID_STORE_PASSWORD`. For local builds, set `ANDROID_KEY_PATH` to the keystore path and `ANDROID_STORE_PASSWORD` to its password. Local builds use the debug signing key if you omit the keystore path.

## License

BlackBarCreator is distributed under the [GNU GPL v3](LICENSE). It includes [FFmpegKit Minimal GPL](https://pub.dev/packages/ffmpeg_kit_flutter_new_min_gpl/versions/4.0.2), [FFmpeg](https://ffmpeg.org/), and [x264](https://www.videolan.org/developers/x264.html). The package maintainer provides the [FFmpegKit source code and build instructions](https://github.com/sk3llo/ffmpeg_kit_flutter) and [native libraries with license notices](https://github.com/sk3llo/ffmpeg_kit_flutter/releases/tag/9.1.1-min-gpl). You can find the licenses for Flutter and Dart dependencies in the app's **About** dialog.

### Native dependency sources

- Android uses [FFmpegKit Min GPL 3.0.1 from Maven Central](https://repo.maven.apache.org/maven2/com/antonkarpenko/ffmpeg-kit-min-gpl/3.0.1/). Android and macOS use the [FFmpegKit 9.1.1 build scripts](https://github.com/sk3llo/ffmpeg-kit/tree/android-apple-9.1.1), [FFmpeg n9.1](https://github.com/FFmpeg/FFmpeg/tree/n9.1), [x264](https://github.com/arthenica/x264/tree/b35605ace3dd), and [x265](https://github.com/arthenica/x265/tree/4.2).
- In the Windows archive, see `licenses/ffmpeg_kit_flutter_new_min_gpl`.
- Each release includes `BlackBarCreator-Licenses.zip`. Its `NOTICE.txt` files list versions, source links, and changes for each platform.
