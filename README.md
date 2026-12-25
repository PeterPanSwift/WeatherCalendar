<h1 align="center">🦊 WeatherCalendar · 晴日手帳</h1>

<p align="center">
  <a href="#english"><strong>English</strong></a> ·
  <a href="#traditional-chinese"><strong>繁體中文</strong></a>
</p>

<p align="center">
  <img alt="iOS 17+" src="https://img.shields.io/badge/iOS-17%2B-192F46?logo=apple&logoColor=white">
  <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI-FF6946?logo=swift&logoColor=white">
  <img alt="SwiftData" src="https://img.shields.io/badge/SwiftData-1969B8">
  <img alt="App Intents" src="https://img.shields.io/badge/App%20Intents-7259BB">
  <img alt="Shortcuts" src="https://img.shields.io/badge/Shortcuts-008776">
</p>

<p align="center">Seven days of weather and plans, illustrated by an Arctic fox.</p>

<p align="center">
  <strong>iCloud Shortcuts</strong><br>
  <a href="https://www.icloud.com/shortcuts/2a928e4f07f140848810979d65066fab">① 更新晴日手帳</a> ·
  <a href="https://www.icloud.com/shortcuts/f1b685ae03724762853958d88cacdaec">② 開啟晴日手帳自動更新</a>
</p>

<p align="center">
  <a href="Docs/WeatherCalendar.png"><img src="Docs/WeatherCalendar.png" width="340" alt="WeatherCalendar on iPhone showing drizzle, an Arctic fox in a yellow raincoat and six color-coded events"></a>
</p>

<p align="center">
  <a href="Docs/WeatherMotion.mp4">▶️ Watch the demo</a> ·
  <a href="Docs/NextDays.png">📅 More days</a> ·
  <a href="Shortcuts/更新晴日手帳.shortcut">⬇️ Download .shortcut</a>
</p>

<a name="english"></a>

## English

[繁體中文 ↓](#traditional-chinese)

**WeatherCalendar** puts the forecast next to your plans for today and the following six days. Each day has a full-width Arctic fox illustration. The app and shortcut use Traditional Chinese, so the setup steps include the exact names to look for.

### 🌤️ Explore the week

- See the current temperature today and the high, low and chance of rain for each day.
- Tap an agenda heading to collapse its events. Overnight events appear on each day they overlap.
- Tap the fox for floating hearts. Rain, snow and glints move with the weather and respect Reduce Motion.
- Read the last successful update offline. If an import fails, the previous week stays on screen.

### 🚀 Run on iPhone

1. Open [WeatherCalendar.xcodeproj](WeatherCalendar.xcodeproj) in Xcode 27.3. Select your signing team and a unique bundle ID, then run on an iPhone with iOS 17 or later. Tap **先看七天範例** for a preview.
2. On your iPhone, open [更新晴日手帳](https://www.icloud.com/shortcuts/2a928e4f07f140848810979d65066fab) in iCloud and tap **Add Shortcut**. Keep the original name. You can also [download the .shortcut file](Shortcuts/更新晴日手帳.shortcut) from GitHub.
3. Run it once and grant the requested location, weather, calendar and data-sharing permissions. If the last action is missing after signing with your team, add **晴日手帳 → 匯入七天天氣與行程** and pass the preceding **Text** result as JSON. [See the action](Docs/Shortcut.png).
4. Return to the app and check **最後更新**. The gear menu shows import counts and calendar colors.

### ⚡ Refresh on open

After running the first shortcut, add [開啟晴日手帳自動更新](https://www.icloud.com/shortcuts/f1b685ae03724762853958d88cacdaec). Check that opening **晴日手帳** runs **更新晴日手帳**.

If the trigger is missing, set it up manually. In Shortcuts, create a personal automation for **App → 晴日手帳 → Is Opened**. Choose **Run Immediately** if available. If you see **Enabled** and **Notify** instead, leave **Enabled** on. Add **Run Shortcut → 更新晴日手帳**, then save. Switch to another app and back to test it. Avoid adding an Open App action, which can trigger the automation again.

### 🏗️ System architecture

```mermaid
flowchart TD
    A["📱 Open or return to WeatherCalendar"]
    B["⚡ Personal automation"]
    C["🔗 Run 更新晴日手帳"]
    D["🌤️ Current weather"]
    E["🌦️ Seven-day forecast"]
    F["📅 Calendar events"]
    G["📦 Build JSON"]
    H["🧩 App Intents<br/>ImportWeekIntent"]
    I["⚙️ Week.parse<br/>Validate, convert, deduplicate and sort"]
    J[("💾 SwiftData<br/>SavedWeek")]
    K["🔄 @Query"]
    L["🎨 SwiftUI<br/>Refresh the screen"]

    A --> B
    A --> K
    B --> C
    C --> D
    C --> E
    C --> F
    D --> G
    E --> G
    F --> G
    G --> H
    H --> I
    I -->|Valid| J
    I -->|Invalid| M["Keep the previous snapshot"]
    J --> K
    K --> L

    style A fill:#D6EBFF,stroke:#438BCE,color:#183753
    style C fill:#E5D9FF,stroke:#9264D8,color:#43276A
    style G fill:#FFF0CC,stroke:#E5A42B,color:#765214
    style H fill:#FFDCC8,stroke:#F48242,color:#803810
    style J fill:#D3F5E3,stroke:#32A66B,color:#185C39
    style L fill:#D6EBFF,stroke:#438BCE,color:#183753
```

### 🛠️ How it works

Shortcuts reads Weather and Calendar and sends a seven-day JSON snapshot to [ImportWeekIntent](WeatherCalendar/ImportWeekIntent.swift). The app validates dates and counts, removes duplicate events and saves a single SwiftData snapshot. SwiftUI observes it with `@Query`. The app uses no WeatherKit, EventKit or custom backend.

Calendar colors are matched by name. You can adjust them in the app or run `swift Shortcuts/RefreshColors.swift` on your Mac before building to import a local palette. Personal palettes are excluded from Git.

Run `Tests/run.sh` on macOS. To regenerate the signed shortcut for your app, use [the builder](Shortcuts/build.py).

```sh
python3 Shortcuts/build.py --bundle YOUR_BUNDLE_ID --team YOUR_TEAM_ID
```

[Artwork notes](Docs/Illustrations.md) · [Calendar diagnostic shortcut](Shortcuts/檢查手帳行事曆.shortcut) · [Back to English ↑](#english)

---

<a name="traditional-chinese"></a>

## 繁體中文

[English ↑](#english)

**晴日手帳**把今天和接下來六天的天氣、行程放在一起。每天都有一張北極狐大圖，往下滑就能看完一週。

### 🌤️ 看看這一週

- 今天顯示即時溫度，每天都能查看最高溫、最低溫和降雨機率。
- 點行程標題可收合清單，跨日行程會分別列在涵蓋的日期。
- 點北極狐會飄出愛心。雨絲、雪花和微光會隨天氣變化，也支援「減少動態效果」。
- 開啟時先顯示本機資料。即使離線或更新失敗，仍能查看上次成功匯入的內容。

### 🚀 安裝到 iPhone

1. 用 Xcode 27.3 開啟 [WeatherCalendar.xcodeproj](WeatherCalendar.xcodeproj)，選取自己的 Team，設定專屬 Bundle ID，選擇 iOS 17 以上的 iPhone，按 **⌘R**。首次開啟可點「先看七天範例」。
2. 在 iPhone 點開 iCloud 連結 [更新晴日手帳](https://www.icloud.com/shortcuts/2a928e4f07f140848810979d65066fab)，選「加入捷徑」並保留原名。也可從 GitHub [下載 .shortcut 檔案](Shortcuts/更新晴日手帳.shortcut)。
3. 手動執行一次，依提示允許使用定位、天氣、行事曆及分享資料。若更換簽署設定後找不到最後的動作，請重新加入「晴日手帳 → 匯入七天天氣與行程」，把前一個「文字」動作的結果指定為 JSON。[查看動作截圖](Docs/Shortcut.png)。
4. 回到手帳確認「最後更新」時間。點齒輪可核對匯入筆數、調整行事曆顏色。

### ⚡ 開啟或切回 App 時自動更新

先手動執行一次「更新晴日手帳」，再加入 [開啟晴日手帳自動更新](https://www.icloud.com/shortcuts/f1b685ae03724762853958d88cacdaec)。確認打開「晴日手帳」時會執行「更新晴日手帳」。

若沒有看到觸發條件，請手動設定。在「捷徑」新增個人自動化，選「App → 晴日手帳 → 已打開」。有「立即執行」時選取它。若只看到「已啟用」和「通知」，保持「已啟用」開啟即可。加入「執行捷徑 → 更新晴日手帳」並儲存。切換到其他 App 再切回手帳確認更新。請避免加入「打開 App」，以免重複觸發。

### 🏗️ 系統架構圖

```mermaid
flowchart TD
    A["📱 開啟或切回晴日手帳"]
    B["⚡ 捷徑個人自動化"]
    C["🔗 更新晴日手帳捷徑"]
    D["🌤️ 取得目前天氣"]
    E["🌦️ 取得七天天氣預報"]
    F["📅 尋找行事曆行程"]
    G["📦 組合 JSON"]
    H["🧩 App Intents<br/>ImportWeekIntent"]
    I["⚙️ Week.parse<br/>驗證、轉換、去重、排序"]
    J[("💾 SwiftData<br/>SavedWeek")]
    K["🔄 @Query"]
    L["🎨 SwiftUI<br/>更新畫面"]

    A --> B
    A --> K
    B --> C
    C --> D
    C --> E
    C --> F
    D --> G
    E --> G
    F --> G
    G --> H
    H --> I
    I -->|驗證成功| J
    I -->|驗證失敗| M["保留原有資料"]
    J --> K
    K --> L

    style A fill:#D6EBFF,stroke:#438BCE,color:#183753
    style C fill:#E5D9FF,stroke:#9264D8,color:#43276A
    style G fill:#FFF0CC,stroke:#E5A42B,color:#765214
    style H fill:#FFDCC8,stroke:#F48242,color:#803810
    style J fill:#D3F5E3,stroke:#32A66B,color:#185C39
    style L fill:#D6EBFF,stroke:#438BCE,color:#183753
```

### 🛠️ 資料與開發

內建捷徑讀取天氣和行事曆，把七天 JSON 傳給 [ImportWeekIntent](WeatherCalendar/ImportWeekIntent.swift)。App 驗證日期與筆數、移除重複行程，再以 SwiftData 儲存整週資料。SwiftUI 透過 `@Query` 更新畫面。App 無須 WeatherKit、EventKit 或自建伺服器。

配色依行事曆名稱比對。可在手帳中手動選色，或在 Mac 執行 `swift Shortcuts/RefreshColors.swift` 後重新編譯，匯入 Mac 行事曆配色。個人配色檔已排除於 Git 之外。

在 macOS 執行 `Tests/run.sh` 可跑本機測試。如需依自己的簽署設定重建捷徑，請執行以下指令。

```sh
python3 Shortcuts/build.py --bundle YOUR_BUNDLE_ID --team YOUR_TEAM_ID
```

[完整設定與疑難排解](Docs/Guide.zh-Hant.md) · [插圖製作紀錄](Docs/Illustrations.md) · [檢查手帳行事曆](Shortcuts/檢查手帳行事曆.shortcut) · [English ↑](#english)
