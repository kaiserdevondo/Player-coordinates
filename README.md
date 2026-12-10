<div align="center">

<img src="logo.svg" alt="Player Coordinates logo" width="160" height="160">

# 📍 PLAYER COORDINATES

### Bảng hiển thị & sao chép tọa độ nhân vật cho Roblox

*Xem tọa độ `X, Y, Z` theo thời gian thực — bấm **Copy** là xong.*

![Lua](https://img.shields.io/badge/Lua-Roblox-5A44D8?style=for-the-badge&logo=lua&logoColor=white)
![](https://img.shields.io/badge/VERSION-v2.0.0-blue?style=for-the-badge)
[](https://img.shields.io/badge/LUA-2C2D72?style=for-the-badge)
![](https://img.shields.io/badge/LICENSE-MIT-green?style=for-the-badge)
![](https://img.shields.io/badge/STATUS-ACTIVE-success?style=for-the-badge)
![](https://img.shields.io/badge/MAINTAINED-YES-success?style=for-the-badge)

![Made by](https://img.shields.io/badge/Made%20by-kaiserdevondo-8E75FF?style=for-the-badge)
</div>



---

> [!CAUTION]
> ## ⚠️ CẢNH BÁO
> - Script chỉ dùng cho mục đích học tập và nghiên cứu.
> - Việc sử dụng script/executor trong Roblox có thể vi phạm **[điều khoản của Roblox](https://en.help.roblox.com/hc/vi/articles/115004647846-%C4%90i%E1%BB%81u-kho%E1%BA%A3n-S%E1%BB%AD-d%E1%BB%A5ng-c%E1%BB%A7a-Roblox)**. Hãy cân nhắc và **tự chịu trách nhiệm** khi sử dụng.


## 🤖 Về dự án

- Script này được tạo với mục đích làm công cụ hỗ trợ xây dựng script cho dự án **[Slap-Tower-Script](https://github.com/kaiserdevondo/Slap-Tower-Script)** - giúp lấy nhanh tọa độ trong game để dùng cho teleport, đặt vị trí,... Vì nó hay, dùng ngon, ổn nên mình up lên Github với **[License MIT](https://github.com/kaiserdevondo/Player-coordinates/blob/main/LICENSE)** cho tất cả mọi người sử dụng.
- Các phiên bản cũ sau khi mình update sẽ không biến mất, mà nõ vẫn được lưu trữ trong Repo.


## 🚀 Cách sử dụng
 
Chỉ cần **một** loadstring duy nhất, dán vào executor của bạn và chạy:
 
```
loadstring(game:HttpGet("https://raw.githubusercontent.com/kaiserdevondo/Player-coordinates/main/PlayerCoordinates-Loader.lua"))()
```
 
> [!TIP]
> ### 🔗 Vì sao nên dùng Loader?
>
> Đây là **Loader trung gian** giữa bạn và các phiên bản của script. Loadstring của từng phiên bản luôn trỏ cứng tới một file, nên khi repo ra bản mới, ai còn dùng link cũ vẫn chạy bản cũ và phải tự đi tìm link mới.
>
> Loader thì khác: link không bao giờ đổi. Mỗi lần chạy, nó tự quét repo, tìm phiên bản cao nhất rồi chạy giúp bạn. Dán một lần, lần sau luôn là bản mới nhất.
 
|                    | Loadstring từng phiên bản          | Loader                                  |
| ------------------ | ---------------------------------- | --------------------------------------- |
| Link               | Đổi theo mỗi phiên bản             | Cố định, không bao giờ đổi              |
| Khi có bản mới     | Phải tự tìm và thay link           | Tự động chạy bản mới nhất               |
| Muốn dùng bản cũ   | Dán đúng link của bản đó           | Bấm **Nâng cao** và chọn trong danh sách |

Chi tiết thông tin về Loader: **[PlayerCoordinates-LoaderInfo](https://github.com/kaiserdevondo/Player-coordinates/blob/main/PlayerCoordinates-LoaderInfo.md)**

> [!NOTE]
> ## Loadstring script riêng 1 phiên bản ở đâu? Tính năng mới, cách sử dụng ở đâu?...
> Chi tiết loadstring script, các tính năng, cách sử dụng,... sẽ được ghi trong **[Releases](https://github.com/kaiserdevondo/Player-coordinates/releases)**.

Giúp tác giả tìm lỗi ở script: **[Issues](https://github.com/kaiserdevondo/Player-coordinates/issues)**, đó là những đóng góp lớn giúp script phát triển hơn!
## 👤 Tác giả

- GitHub: [@kaiserdevondo](https://github.com/kaiserdevondo)
> [!TIP]
> Vô Github của mình để xem các dự án khác nha! Trong đó có **[Slap-Tower-Script](https://github.com/kaiserdevondo/Slap-Tower-Script)** đấy! Ủng hộ mình 1 Star nha! Làm ơn đó T_T
