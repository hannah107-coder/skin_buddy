# Skin Buddy｜膚溫日誌

Skin Buddy 是一款 Android 居家照護紀錄 App，給有異位性皮膚炎的患者，以及需要代為觀察或輪流照顧的家人使用。它把每位患者的皮膚觀察、照護完成情形與交接備註按日期整理，方便下一位照護者了解狀況，也方便回診時回顧。

## 主要功能

| 功能 | 操作與用途 |
| --- | --- |
| 皮膚觀察 | 在「拍照與皮膚問答」依顏色、腫起或凸點、抓痕、皮膚增厚四項觀察同一部位的變化，可填「無法判斷」。照護者觀察到的抓撓和患者自述的搔癢分開記。四項參考 EASI 的外觀徵象，App 沒有計算正式 EASI 分數。 |
| 帳號與多患者 | 驗證電子郵件並登入後，能新增、命名及切換多位患者，分開保存各人的紀錄與提醒設定。 |
| 日曆與照護交接卡 | 選日期可找回當天的觀察、飲食和照護紀錄。可勾選完成事項並記下時間、照護者暱稱及交接備註。尚未勾選的項目顯示「尚未確認」。 |
| 每日紀錄、飲食與提醒 | 可記搔癢自評、保濕、餐點及飯後反應；可設定保濕、用餐紀錄、拍照、吃藥或擦藥的 Android 通知。 |
| 分享與圖表 | 可分享當日照護摘要；有溫度資料時可查看趨勢，也可匯出手動登記的症狀事件 CSV。 |
| 選配藍牙測溫 | App 已實作接收藍牙讀數、保存趨勢和溫度變動提示。設計使用 XIAO ESP32-C3 與 MAX30205，實體裝置與 Android 手機的完整流程仍待實測。 |

## 如何執行

需要 Flutter（專案要求 Dart 3.13.3 或以上的 3.x 版本）、Android Studio 和 Android SDK。本專案的 Android 設定指定 NDK `30.0.16248370`；若 Gradle 回報缺少它，可在 Android Studio 的 SDK Manager 安裝指定的 NDK。已使用 Pixel 7 Pro API 36 模擬器開發。

用 Android Studio 開啟專案資料夾，在 Device Manager 啟動原本的模擬器，或連接啟用 USB 偵錯的 Android 手機。接著在專案根目錄開終端機：

```powershell
flutter pub get
flutter devices
flutter run -d emulator-5554
```

如果 `flutter devices` 顯示其他 Android 裝置 ID，用清單上的 ID 代替 `emulator-5554`。以上是**無需帳號的本機模式**。可用假資料從「今日 → 今日照護交接」勾選當天的照護、填寫備註，再到「照護日曆」點同一天確認能讀回。此流程不用拍照或連接感測器。

### 啟用登入與免費文字同步（選用）

1. 在自己的 Firebase 專案啟用 **Authentication → 電子郵件／密碼**，註冊網頁 App 以取得 `apiKey`。這個 Android 原型透過 REST 連線，無需執行網頁教學的 npm 指令。
2. 建立 **Realtime Database**，選鎖定模式，再發布本專案的 [database.rules.json](firebase/database.rules.json)。舊的感測示範資料庫與私人照護資料庫分開。
3. 將 [skin_buddy_cloud.example.json](skin_buddy_cloud.example.json) 複製成 `skin_buddy_cloud.local.json`。填入 `SKIN_BUDDY_FIREBASE_API_KEY` 與資料庫完整網址 `SKIN_BUDDY_CLOUD_DATABASE_URL`（不要加 `.json`）；`SKIN_BUDDY_FIREBASE_BUCKET` 留空字串。免費模式不需要 Cloud Storage。
4. 重新啟動 App，開啟「今日 → 登入／註冊」。第一次使用須註冊、點信箱裡的驗證連結，再回 App 按「已完成驗證」。登入後可用頁首的患者按鈕新增患者。

```powershell
flutter run -d emulator-5554 --dart-define-from-file=skin_buddy_cloud.local.json
```

本機設定、登入密碼及展示用病歷不得提交到 GitHub。測試和報告請使用虛構患者資料。

## 目前限制

- 這是照護紀錄與交接原型。它不提供臨床診斷、發炎機率，也不由飲食紀錄判定誘發原因。
- 免費設計同步**文字與數值紀錄**；原手機上的照片可照常查看，另一支手機只會讀到已同步的文字，不會取得照片。照片問答頁本身目前仍需加入當次照片；不使用照片的研究示範以文字備註和照護交接卡進行。
- 目前是**同一帳號**跨手機同步，沒有不同照護者帳號之間的邀請與授權。照護者暱稱是手動填寫。兩支手機同時修改時會保留各自的變更並提示衝突，不會自動合併。
- 溫度只用於提示照護者查看。本次量測基準與升溫提醒是原型規則，未驗證能判斷皮膚發炎。裝置斷線或 App 不在前景時，本版不保證持續收集或補回未收到的讀數。定時提醒須允許 Android 通知。

## 已有結果

- Flutter App 曾在 Pixel 7 Pro 模擬器啟動，專案已產生 Android 安裝檔。早期曾用 Wokwi 將模擬溫度寫進測試 Firebase；那不是實體 BLE 量測，也不是私人帳號同步的驗證。
- 離線測試已確認兩位患者的資料可分開儲存、模擬換機可讀回文字交接紀錄，以及未啟用照片儲存時，附照片的紀錄仍能同步文字。讀取舊 Firebase 資料的 **18 項**檢查和提醒排程的 **9 項**檢查也已通過。
- 實際 Firebase 註冊、跨手機同步、實體感測器連線、實機通知及使用者評估，尚未取得完整結果。離線測試結果不算實際照護成效。

從專案根目錄執行以下檢查，無需設定 Firebase 或連接感測器：

```powershell
flutter pub get
flutter analyze lib
dart tool/check_family.dart
dart tool/check_cloud.dart
dart tool/check_spark.dart
dart tool/check_firebase.dart
dart tool/check_reminders.dart
```

## 評估計畫

保留學習單原本的兩項研究問題。以下是預計進行的測試，目前沒有把計畫當作結果。

| 對應原研究問題 | 怎麼測 | 量什麼 |
| --- | --- | --- |
| App 的紀錄項目是否必要？會不會比直接問診花更多時間？ | 建立兩位虛構患者各數天的文字紀錄。先請 3～5 位同學扮演接手者，用難度相近的案例，交錯使用「模擬口頭問答」與「App 交接卡」。指定要找對患者與日期，再回答抓撓變化、擦乳液時間和待辦。請參與者標記哪些欄位有用。 | 記錄找齊重點的秒數、時間中位數、三項全答對率、找錯患者的次數，以及各欄位的認為有用人數。這是操作測試；若要判斷是否影響醫師的問診時間，還需由醫師參與。 |
| 溫度是否能部分反映皮膚狀況？被照護者是否願意佩戴？ | 先用穩定、持續升溫與中途斷線的資料測 App 提示，再用實體 Android 手機測 BLE。若日後進行佩戴測試，需取得同意，記下同一人、同一部位不同時間的溫度與照護觀察；佩戴接受度另行記錄。 | 技術測試記錄接收率、提醒延遲與誤觸發次數。佩戴測試記錄觀察和溫度是否同時變動、實際佩戴時間、提前取下的原因與舒適度。模擬資料只用來驗證程式，不回答人體皮膚狀況。 |

## 設計參考

- Hanifin 等（2022），[The Eczema Area and Severity Index—A Practical Guide](https://doi.org/10.1097/DER.0000000000000895)：四項外觀觀察的依據，未沿用臨床評分。
- Montero-Vilchez 等（2022），[Epidermal Barrier Function and Skin Homeostasis in Atopic Dermatitis: The Impact of Age](https://doi.org/10.3390/life12010132)：群體測溫資料的研究背景，未當成個人提醒門檻。
- Zvulunov 等（2025），[Mobile Health App as an Auxiliary Tool in Management of Atopic Dermatitis in Children](https://doi.org/10.2196/60479)：手機 App 做為居家照護輔助的研究先例。
- 實作文件：[Flutter Android 開發](https://docs.flutter.dev/platform-integration/android/setup)、[Firebase Auth REST](https://firebase.google.com/docs/reference/rest/auth)、[Firebase Realtime Database 安全規則](https://firebase.google.com/docs/database/security/rules-conditions)、[Seeed 的 XIAO ESP32-C3 BLE 文件](https://wiki.seeedstudio.com/XIAO_ESP32C3_Bluetooth_Usage/)及 [MAX30205 資料表](https://www.analog.com/media/en/technical-documentation/data-sheets/MAX30205.pdf)。
