# AutoClicker (macOS - SwiftUI + CGEvent)

Ứng dụng auto click gốc cho macOS (macOS 13+), hỗ trợ chọn chuột trái/phải, chỉnh chu kỳ click (ms) và bật/tắt nhanh bằng phím tắt **`Control + Shift + S`**.

## Cấu trúc dự án

- `Package.swift`: Khai báo Swift Package (không cần `.xcodeproj`).
- `Sources/AutoClicker/AutoClickerApp.swift`: Mã nguồn SwiftUI và xử lý `CGEvent`.
- `AppBundle/Info.plist`: Metadata để đóng gói thành `AutoClicker.app`.
- `scripts/package_app.sh`: Script build bản Release, ký ad-hoc và nén thành `dist/AutoClicker-macOS.zip`.
- `.github/workflows/build.yml`: Workflow GitHub Actions tự động build trên `macos-latest` và upload artifact `AutoClicker-macOS` mỗi lần `push`.

## Build tại máy (Local)

```bash
chmod +x scripts/package_app.sh
./scripts/package_app.sh
```

File kết quả sẽ nằm tại `dist/AutoClicker.app` và `dist/AutoClicker-macOS.zip`.

## Đẩy lên GitHub để build tự động

```bash
git init
git add .
git commit -m "Initial AutoClicker macOS app"
git branch -M main
git remote add origin <URL_REPO_CUA_BAN>
git push -u origin main
```

Mỗi lần `push` (hoặc chạy thủ công qua **Actions → Run workflow**), GitHub Actions sẽ tự động build và đính kèm file `AutoClicker-macOS.zip`. Để tải về, vào tab **Actions** → chọn lần chạy tương ứng → mục **Artifacts** → tải **`AutoClicker-macOS`**.

## Lưu ý khi mở app tải từ GitHub Actions

1. Nếu macOS cảnh báo ứng dụng chưa được định danh, chạy lệnh sau trong Terminal để bỏ thuộc tính quarantine:
   ```bash
   xattr -cr AutoClicker.app
   ```
2. Vào **System Settings → Privacy & Security → Accessibility** (và **Input Monitoring** nếu cần dùng phím tắt toàn cục) để cấp quyền cho `AutoClicker.app`, sau đó mở lại ứng dụng.
