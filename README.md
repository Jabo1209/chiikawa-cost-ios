# 敗家紀錄（ChiikawaCost）

ChiikawaCost 是一個完全原生的 iOS 購買紀錄與花費統計 App，以 SwiftUI 與 UIKit 開發，用來追蹤網購商品的下單日、付款方式、預計到貨月與每月花費。

舊版需要在桌面瀏覽器開啟 `index.html` 的網頁版已經移除，本專案現在**完全不是網頁**，也不需要瀏覽器、Excel 或自行部署伺服器，所有功能都在 iPhone App 內完成。

## 功能

- **購買紀錄管理**：新增、編輯、刪除紀錄，可填寫平台、商品、連結、圖片、下單日、預計到貨月、付款方式、數量及價格明細（刷卡總價、商品價格、已匯款金額、到付金額、運費等）。
- **搜尋、篩選與排序**：可依商品、平台、付款方式搜尋，依狀態與付款方式篩選，並按下單日或到貨月排序。
- **互動式日曆**：可翻頁切換月份，顯示每日下單筆數記號與「當月總花費」，點選日期即可篩選當天的紀錄。
- **每月花費統計**：
  - 刷卡金額與匯款金額計入下單月份。
  - 到付金額與運費計入預計到貨月份，跨年時會正確歸到隔年。
  - 「未購買」的項目不列入花費。
  - 顯示每月平均、各月份刷卡／匯款／到付＋運費明細與長條圖，並可進入單月明細查看每筆紀錄的貢獻金額。
- **手勢操作**：卡片右滑可改為「已購買」或「已收到」；左滑刪除的紀錄會移到「最近刪除」，保留 30 天內可復原。
- **本機資料儲存**：紀錄以 JSON 存在 App 沙盒內，每次新增、修改、刪除都會自動儲存，不需要網路即可使用。
- **Excel 匯入／匯出**：可匯入 `.xlsx` 活頁簿取代目前資料，也可將紀錄匯出成 Excel 備份並透過 iOS 分享選單儲存或傳送。
- **外觀**：完整支援淺色與深色模式。

## 資料與備份

- 刪除 App 會一併刪除手機內的紀錄，刪除前請先使用「匯出 Excel」備份。
- 匯入 Excel 會取代手機內目前的資料，操作前建議先匯出現有備份。
- 已刪除的紀錄只會保留 30 天，逾期後永久移除。

## 專案結構

```text
ios/ChiikawaCost.xcodeproj   Xcode 專案
ios/ChiikawaCost/            SwiftUI / UIKit 原始碼與資源
.github/workflows/           GitHub Actions 建置流程
outputs/                     建置產物（unsigned IPA 等）
```

## 建置與安裝

### 在 Mac 上使用 Xcode

以支援 iOS 27 SDK 的 Xcode 開啟 `ios/ChiikawaCost.xcodeproj`，選擇 `ChiikawaCost` scheme，設定自己的 Team 與 Bundle Identifier 後即可建置並安裝到 iPhone。

### GitHub Actions

`.github/workflows/ios-build.yml` 會在 `main` 分支推送 `ios/**` 變更或手動觸發時，於 GitHub 的 macOS runner 執行 `xcodebuild`，產出未簽章的 `ChiikawaCost-unsigned.ipa` artifact。

未簽章的 IPA 僅供建置驗證，無法直接安裝到一般 iPhone；若要安裝到實機，仍需使用 Apple Developer 憑證簽署。另請注意，private repo 使用 macOS runner 會消耗付費額度，public repo 的標準 runner 則免費。

## 第三方資源

App 內使用的圖示為 Pulso Icon，授權資訊見 `ios/ChiikawaCost/PulsoIcon-LICENSE.txt`。
