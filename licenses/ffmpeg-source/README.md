# FFmpeg 原始碼（GNU LGPL 2.1 或更新版）

歡喜唱 APK 裡的 `lib/<abi>/libffmpegJNI.so` 包含 FFmpeg 的聲音解碼器，依 LGPL 2.1+ 提供對應的原始碼：

| 檔案 | 內容 |
|---|---|
| `ffmpeg-37c90f55.tar.xz` | FFmpeg `release/6.0` 分支 commit `37c90f55d8b6c3948c79449b04755527b4ae1351` 的完整原始碼，**未修改**（`git archive` 產生）。上游：https://github.com/FFmpeg/FFmpeg/commit/37c90f55d8b6c3948c79449b04755527b4ae1351 |
| `build_ffmpeg.sh` | 編譯腳本：configure 參數（`--disable-everything`，只開 mp3／ac3／eac3／aac／opus 解碼器，未使用 `--enable-gpl`／`--enable-version3`／`--enable-nonfree`）與連結方式 |
| `media3-ffmpeg-wrapper/` | AndroidX Media3 1.9.4 `libraries/decoder_ffmpeg` 的 Java 與 JNI（`ffmpeg_jni.cc`），原樣未改，Apache License 2.0 |

編譯環境：Android NDK r26b（26.1.10909125）、API 23、`armeabi-v7a` 與 `x86`。

```
tar xf ffmpeg-37c90f55.tar.xz
bash build_ffmpeg.sh ffmpeg-37c90f55 <NDK 資料夾> <暫存資料夾>
```

（腳本原本放在 App 專案的 `android/ffmpeg/` 下，`ffmpeg_jni.cc` 預期在 `src/main/jni/`；要單獨使用請照腳本開頭說明調整路徑。）

`libffmpegJNI.so` 是獨立的動態函式庫，可以換成自己編譯的版本（JNI 函式名稱須與 Media3 1.9.4 的 Java 對應）。
授權全文見上一層的 `LGPL-2.1.txt`。
