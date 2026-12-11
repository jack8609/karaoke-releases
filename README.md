# 歡喜唱 安裝檔

這裡只放歡喜唱（Google TV 卡拉 OK App）每一版的安裝檔（APK）和 `version.json`。
電視上的 App 會讀最新 Release 的 `version.json`，有新版就自己更新。

每一版用 `android/tools/publish_release.sh` 發布，不要手動改這裡的檔案。

## 開放原始碼授權

App 使用的第三方元件與授權列在 [`licenses/NOTICE.txt`](licenses/NOTICE.txt)，授權全文在 [`licenses/`](licenses/)。

其中 FFmpeg 依 **GNU LGPL 2.1 或更新版** 授權，對應的原始碼、編譯腳本與說明在
[`licenses/ffmpeg-source/`](licenses/ffmpeg-source/)。

（Release 頁面上 GitHub 自動附的「Source code」壓縮檔只是這個 repo 的內容，不是 App 的原始碼。）
