#!/bin/bash
# 歡喜唱：自編 LGPL 精簡版 FFmpeg 聲音解碼器（取代 Jellyfin 的 GPL v3 套件，2026-12-07）。
#
# 做法照 Media3 1.9.4 官方 libraries/decoder_ffmpeg/src/main/jni/build_ffmpeg.sh：
#   同樣的 configure 參數（--disable-everything，只開需要的解碼器；沒有 --enable-gpl／version3／nonfree ＝ LGPL 2.1+），
#   只是改成只編 armeabi-v7a（電視）＋x86（模擬器），並直接用 clang++ 編 JNI（ffmpeg_jni.cc），不需要 CMake。
#   編好的 libffmpegJNI.so 複製到 src/main/jniLibs/<abi>/，平常 build App 不需要 NDK。
#
# 用法（MSYS2 bash，或 Linux）：
#   android/ffmpeg/build_ffmpeg.sh <FFmpeg 原始碼資料夾> <NDK 資料夾> [暫存資料夾]
# 這台電腦：
#   D:/Tools/msys64/usr/bin/bash.exe -lc "/d/apps/android/Karaoke/android/ffmpeg/build_ffmpeg.sh \
#     /d/apps/android/Karaoke/.work/ffmpeg/src/ffmpeg /d/Tools/android-ndk-r26b"
# 版本（和 Jellyfin 1.9.0+1 相同，A/B 比較才公平）：FFmpeg release/6.0 commit 37c90f55d8b6c3948c79449b04755527b4ae1351（6.0.2 之後）、
#   NDK r26b（26.1.10909125）、API 23。
set -eu

HERE="$(cd "$(dirname "$0")" && pwd)"
FFSRC="$(cd "$1" && pwd)"
NDK="$(cd "$2" && pwd)"
WORK="${3:-$HERE/../../.work/ffmpeg/build}"
mkdir -p "$WORK"; WORK="$(cd "$WORK" && pwd)"

API=23
# mp3＝MP1／MP2／MP3（Media3 把 audio/mpeg-L2 也交給 "mp3"）；ac3＝DVD；aac＝mp4（YouTube 下載）；opus＝YouTube 偶爾會給。
# eac3 一定要跟 ac3 一起開：沒有它時 ac3 解碼器遇到 bsid>10 的音框（串流開頭沒對齊的資料）會回 ENOSYS 整個失敗，
# 不會略過繼續（2026-12-07 模擬器實測 DVD AC3 量音量失敗，加了就好）。
DECODERS=(mp3 ac3 eac3 aac opus)

case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) HOST=windows-x86_64; EXE=.exe ;;
  Linux) HOST=linux-x86_64; EXE= ;;
  Darwin) HOST=darwin-x86_64; EXE= ;;
esac
TC="$NDK/toolchains/llvm/prebuilt/$HOST/bin"
[[ -x "$TC/clang$EXE" ]] || { echo "找不到 $TC/clang$EXE"; exit 1; }
JOBS="$(nproc 2>/dev/null || echo 4)"

COMMON=(
  --target-os=android --enable-cross-compile
  --enable-static --disable-shared --disable-doc --disable-programs --disable-everything
  --disable-avdevice --disable-avformat --disable-swscale --disable-postproc --disable-avfilter
  --disable-symver --enable-swresample --disable-v4l2-m2m --disable-vulkan
  --nm="$TC/llvm-nm$EXE" --ar="$TC/llvm-ar$EXE" --ranlib="$TC/llvm-ranlib$EXE" --strip="$TC/llvm-strip$EXE"
  --cc="$TC/clang$EXE" --cxx="$TC/clang++$EXE" --ld="$TC/clang$EXE"
)
for d in "${DECODERS[@]}"; do COMMON+=("--enable-decoder=$d"); done

# build_abi <abi> <clang target> <其他 configure 參數…>
build_abi() {
  local abi="$1" target="$2"; shift 2
  local B="$WORK/$abi"
  echo "===== $abi（$target）====="
  rm -rf "$B"; mkdir -p "$B"; cd "$B"
  "$FFSRC/configure" --prefix="$B/install" "${COMMON[@]}" "$@" | tee "$B/configure.log"
  make -j"$JOBS" >"$B/make.log" 2>&1 || { tail -40 "$B/make.log"; exit 1; }
  make install-libs install-headers >>"$B/make.log" 2>&1
  # JNI 包裝（Media3 的 CMakeLists.txt：連結 swresample avcodec avutil android log、16 KB 分頁）
  "$TC/clang++$EXE" --target="$target" -std=c++11 -O2 -fPIC -shared \
    -I"$B/install/include" "$HERE/src/main/jni/ffmpeg_jni.cc" \
    -L"$B/install/lib" -lswresample -lavcodec -lavutil -landroid -llog -lm \
    -static-libstdc++ -Wl,--gc-sections -Wl,--exclude-libs,ALL -Wl,-z,max-page-size=16384 $JNI_LDFLAGS \
    -o "$B/libffmpegJNI.so"
  "$TC/llvm-strip$EXE" --strip-unneeded "$B/libffmpegJNI.so"
  mkdir -p "$HERE/src/main/jniLibs/$abi"
  cp "$B/libffmpegJNI.so" "$HERE/src/main/jniLibs/$abi/"
  ls -l "$HERE/src/main/jniLibs/$abi/libffmpegJNI.so"
}

# armeabi-v7a：和 Media3 一樣 -march=armv7-a -mfloat-abi=softfp；NEON 組語由 FFmpeg 自動偵測（configure.log 的 NEON enabled 要是 yes）。
JNI_LDFLAGS="-Wl,--fix-cortex-a8"
build_abi armeabi-v7a "armv7a-linux-androideabi$API" \
  --arch=arm --cpu=armv7-a \
  --extra-cflags="--target=armv7a-linux-androideabi$API -march=armv7-a -mfloat-abi=softfp" \
  --extra-ldflags="--target=armv7a-linux-androideabi$API -Wl,--fix-cortex-a8"

# x86：只給模擬器用（Media3 一樣 --disable-asm，免裝 nasm）。
JNI_LDFLAGS=""
build_abi x86 "i686-linux-android$API" \
  --arch=x86 --cpu=i686 --disable-asm \
  --extra-cflags="--target=i686-linux-android$API" \
  --extra-ldflags="--target=i686-linux-android$API"

echo "完成。授權檢查：grep -h 'License:' $WORK/*/configure.log"
