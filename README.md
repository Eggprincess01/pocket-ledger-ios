# 口袋記帳 (PocketLedger) - iOS 原生記帳 App

專為個人記帳設計的原生 SwiftUI iOS App（支援 iOS 17+），所有資料皆安全儲存在本機裝置，免註冊登入，並支援 JSON 完整備份與 CSV 匯出。

## 核心功能

- **快速記帳**：支援支出、收入、帳戶間轉帳，內建常用分類圖示與顏色，並可隨時新增自訂分類。
- **多帳戶管理**：預設包含現金錢包、銀行卡、信用卡、行動支付，自動計算各帳戶餘額與總淨資產。
- **統計圖表與月報表**：使用 Apple 原生 `Charts` 框架繪製分類佔比圓餅圖與每日收支趨勢長條圖。
- **預算設定與超支提醒**：可設定每月總預算及各分類預算，達 80% 顯示橘色提醒、超過 100% 顯示紅色超支警示。
- **本機儲存與備份**：資料以 JSON 儲存在 App 本機文件目錄，並支援匯出/還原 JSON 備份與匯出 CSV 報表。

## 透過 GitHub Actions 雲端編譯（免 Mac）

本專案已包含 `project.yml`（XcodeGen）與 `.github/workflows/ios-build.yml`：

1. 在 GitHub 建立一個新的 Repository，並將本資料夾內容推送上去：
   ```bash
   git init
   git add .
   git commit -m "Initial PocketLedger iOS app"
   git branch -M main
   git remote add origin <您的 GitHub Repo URL>
   git push -u origin main
   ```
2. 前往 GitHub Repository 的 **Actions** 分頁，即可看到 `Build iOS App` 自動在 `macos-latest` 執行：
   - 自動安裝 XcodeGen 並產生 `PocketLedger.xcodeproj`
   - 在 iOS 模擬器上執行 `PocketLedgerTests` 單元測試
   - 編譯產出 `PocketLedger-unsigned.ipa`
3. 編譯完成後，在該次 Workflow Run 最下方的 **Artifacts** 下載 `PocketLedger-unsigned-ipa`。
4. 使用 **AltStore**、**Sideloadly**（Windows/Mac 皆可用）或個人 Apple Developer 憑證簽名後，即可安裝到您的 iPhone 使用。
