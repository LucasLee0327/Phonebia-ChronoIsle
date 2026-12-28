# Chrono Isle（微縮奇蹟島）— Phonebia Plan B (iOS)

> **把每次奪回的專注時間，變成浮空島上的一棟真實獨立建築物件。**

`Chrono Isle` 是 Phonebia Plan B 的獨立 iOS 專案，完整涵蓋 **Reels 版（v2.1.33）的所有防線、學習導流、閃卡贖回、洞察與 Widgets 功能**，並可與 Reels 版並存於同一支 iPhone 上。

- **Bundle ID**：`com.phonebia.isle`（獨立並存，不覆蓋 `com.phonebia.app`）
- **App Group**：`group.com.phonebia.isle`
- **URL Scheme**：`phonebiaisle://`
- **SideStore 自動更新源（`apps.json`）**：`https://raw.githubusercontent.com/LucasLee0327/Phonebia-ChronoIsle/main/apps.json`

---

## 核心特色

### 1. 雙渲染引擎自由切換（皆為獨立程式化物件，非貼圖）
- **方案 A：3D 浮空奇蹟島（`SceneKit`）**
  - 硬體 Z-buffer 渲染、零破圖，含懸浮岩底、邊緣瀑布粒子與漂浮碎石衛星。
  - **嚴格俯視仰角鎖定**（`elevation` 數學限制於 `24°–62°`，預設 `38°`），支援 360° 旋轉與縮放，保證永遠從高處俯瞰島嶼。
- **方案 B：2.5D 移軸微縮海島（`SpriteKit`）**
  - 紀念碑谷式銳利 2:1 等角切面、單調遞增 `zPosition`（零重疊破圖），含海岸泡沫、小帆船與散步居民。
- 兩套引擎皆支援 **四段日夜光影自動切換（黎明 / 晴空 / 黃昏 / 霓虹夜景）**，每棟建築皆可獨立點擊、開箱、移動搬家、收回倉庫、變廢墟與免費重建。

### 2. 42 座奇蹟建築圖鑑 ＋ 四階稀有度保底開箱
- **25 種純程式幾何原型**：燈塔、風車、櫻花木屋、天文亭、拉麵攤、摩天輪、玻璃圖書館、麵包坊、溫泉、黃金手機紀念碑，以及鐘樓、電車站、熱氣球、旋轉木馬、五重塔、雲上城堡、火箭、雪球、大帆船、樹屋、鳥居神社、蘑菇屋、錦鯉庭園、運河街屋、星空營帳。
- **一份造型、兩種引擎**：每棟建築都由 `ChronoIsle/Art` 的程式模型產生，3D 直接用網格，2.5D、圖鑑、開箱與明信片則用內建的軟體繪圖器畫出，全程沒有外部圖檔。預覽：[島嶼](docs/art/islands.jpg)、[白天圖鑑](docs/art/buildings-day.jpg)、[夜晚圖鑑](docs/art/buildings-night.jpg)。
- **四階稀有度（`ED.I` – `ED.IV`）與保底機制**：依專注分鐘、連勝天數與保底計數提升機率。
- **16 座條件限定彩蛋**，例如：凌晨守住掉落「深夜大拇指拉麵攤」、清晨開工掉落「晨霧露天溫泉旅館」、導流讀書 ≥5 次掉落「漂浮玻璃圖書館」、連勝 7 天零廢墟掉落「黃金手機紀念碑」。

### 3. 完整對齊 Phonebia v2.1.33 全功能
- **開工建造計時器**：15 / 25 / 45 / 60 分鐘或自訂 5–180 分鐘、Quick Lock、動態島 Live Activity、控制中心一鍵開工、iOS 26 `AlarmKit` 條件提醒。
- **L0–L4 防麻木階梯與 B 級災難片攔截**：紅黃 `BREAKING NEWS` 跑馬燈、2.0s 引爆倒數、L3 原創巨型大拇指怪獸登陸踩成冒煙廢墟（絕不永久刪除）、獨立自訂媒體與極限全紅濾鏡疊加、耳機／夜間靜音強震動。
- **代價練習與贖回**：4-4-4-4 方塊呼吸、5-4-3-2-1 著陸練習、多來源閃卡匯入（Anki `.apkg`/`.txt`、Quizlet、RFC 4180/Big5 CSV、Markdown）＋ SM-2 複習、衝動導流學習 App（≥180 秒防刷分＋免費修廢墟）、L4 實體 QR Code 鑰匙＋180 秒容錯倒數。
- **市長與行為洞察**：高危觸發熱點一鍵加排程、衝動導流漏斗、誠實對帳漂移、離線自適應防麻木、專注生理時鐘、學習紅利、4000 週年鑑、年度島嶼回顧與 9:16 夜景明信片。
- **系統整合**：會議靜音模式（1h/2h/4h）、PIN 設定鎖、SideStore 描述檔到期自動偵測、21:30 待拆禮盒／廢墟提醒、`ChronoIsleWidgets` 與 `ChronoIsleSafariExtension`。

---

## CI 建置與測試

專案透過 GitHub Actions（`macos-15` / Xcode 26 / `XcodeGen`）自動執行：
- 全量單元測試（`ChronoIsleTests`）
- 模擬器多畫面截圖 Artifact（`home_3d`、`home_25d`、`defense`、`catalog`、`profile`、`yearreview`、`breach`）
- `claude/**` 開發分支另有唯讀的 `branch-check.yml`：只編譯、測試、拍截圖，不發布
- Release 未簽署 `.ipa` 打包、GitHub Release 發布與 `apps.json` 自動同步

> 本專案故意留待未來擴充：Ultra 任務 App 唯讀連動（Plan B Phase 6）。
