# 敗家紀錄｜本機 Excel 版

用桌面 Chrome 或 Edge 直接開啟 `index.html`，選擇現有 Excel 或建立新檔。瀏覽器取得檔案讀寫授權後，新增、修改、刪除與合併都會直接寫回該 Excel，不需要 Google 帳號、API Key 或部署。

- 下單日預設舊到新。
- 勾選一起寄送的紀錄，可合成一筆，商品內容、數量及金額加總，運費只計一次。
- 取消合併會還原合併當時的紀錄；合併後的編輯不會套用到還原紀錄。
- 已收到與尚未收到的紀錄不能混合合併，避免未付款估計誤算。
- 未付款估計不含刷卡及已匯款金額；按月統計使用合併後的到貨月。
- L、M 欄保留，N～V 欄用於價格明細及合併資料。
- 「另存目前副本」可下載 Excel 備份。

Excel 若正在 Microsoft Excel 開啟而被鎖定，請先關閉再儲存。請保留個人 Excel 備份；不要將實際購買紀錄加入 Git。

## iPhone App

`ios/` 內是完全原生的 SwiftUI iOS App，不使用 WebView。iPhone 版以 App 沙盒內的 JSON 作為本機資料庫，每次增刪改會自動儲存，不需要網路：

- 第一次開啟會自動建立手機內資料。
- 「匯入 Excel」會把活頁簿內容轉成手機內資料並取代目前紀錄。
- 「匯出 Excel」會開啟 iOS 分享選單，可存到「檔案」或傳送備份。
- 刪除 App 也會刪除手機內資料，刪除前請先匯出備份。

在 macOS 以 Xcode 開啟 `ios/ChiikawaCost.xcodeproj`，設定自己的 Team 與 Bundle Identifier 後即可安裝至 iPhone。`.github/workflows/ios-build.yml` 會在 GitHub 的 macOS runner 產出 unsigned IPA；若要安裝到實機，仍需使用 Apple Developer 憑證簽署。
