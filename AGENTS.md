# Chrono Isle — 專注養島 App（iOS）

由 Phonebia 分出來的獨立 App，兩者可以同時裝在同一支手機。
本檔寫給任何 agent；「你」指讀到本檔的 agent。功能說明在 `README.md`。

## 會出大事的地方

- **推到 `main` 就會發布。** CI 會建立 GitHub Release，並更新使用者手機安裝用的 `apps.json`。所以一律開分支、開 PR；PR 只跑測試與打包，不發布。合併前先取得使用者同意。只改文件時，合併的 commit 訊息加上 `[skip ci]`，否則也會發布一個新版本。
- **使用者的紀錄只存在手機裡。** 改儲存格式時：新欄位要能讀舊資料（用 `decodeIfPresent` 加預設值），並補一個用舊格式資料的測試。讀不到或解不開舊資料時，不得用空白狀態覆寫。
- **識別碼必須和 Phonebia 不同**：Bundle ID `com.phonebia.isle`、App Group `group.com.phonebia.isle`、URL Scheme `phonebiaisle://`。從 Phonebia 搬程式碼過來時逐一檢查，否則兩個 App 會共用或弄混資料。修共用部分的 bug 時，也檢查 Phonebia 是否有同樣問題並回報。

## 這台電腦不能編譯

- 本機是 Windows，沒有 Xcode。Swift 改完只能靠 PR 的 CI 驗證（`.github/workflows/build-ipa.yml`）。CI 沒過之前，回報要寫「未編譯、未測試」。
- 專案檔由 XcodeGen 產生：改 `project.yml`，不要建立或修改 `.xcodeproj`。最低支援 iOS 18，用到更新的 API 要做版本判斷。
- 發布版本由 CI 決定：前兩碼取自 `project.yml` 的 `MARKETING_VERSION`，第三碼是 CI 的執行編號。平常不用改版本號；要升前兩碼時先問使用者。目前發布的版本看 Release 或 `apps.json`。
- `apps.json` 由 CI 更新，不要手改。

## 完成的標準

- 測試在 `ChronoIsleTests/`，修 bug 要附一個改之前會失敗的測試。
- commit 前給使用者看 diff 與訊息。訊息格式沿用現有的 `fix(範圍): …`、`feat(範圍): …`。
- 給使用者的說明用繁體中文、白話。
