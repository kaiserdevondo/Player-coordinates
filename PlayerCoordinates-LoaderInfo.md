<p align="center">
  <img src="logo.svg" alt="Player Coordinates logo" width="128" height="128">
</p>

<h1 align="center">Player Coordinates Loader</h1>

<p align="center">
  Thông báo nhỏ ở góc dưới bên phải, tự tìm và chạy phiên bản mới nhất của <b>Player Coordinates</b>.
</p>

## ✨ Tính năng

|    | Tính năng            | Mô tả                                                                                   |
| --- | -------------------- | --------------------------------------------------------------------------------------- |
| 🔍  | Tự tìm bản mới nhất  | Quét repo, nhận diện các file `PlayerCoordinates-vX.Y.Z.lua` trong `Lua Script` và chọn phiên bản cao nhất      |
| ⏱️ | Tự chạy sau 3 giây   | Thanh thời gian ở đáy thẻ đếm ngược, hết giờ tự tải và chạy bản đã chọn                 |
| 🎚️ | Chọn phiên bản khác  | Bấm **Nâng cao**, chọn bản trong danh sách (bản đầu có nhãn **MỚI NHẤT**) rồi bấm **Chạy** |
| 🛑  | Tắt script           | Trong mục **Nâng cao** có nút **Tắt script** để đóng thông báo, không chạy phiên bản nào |
| 🛟  | Dự phòng khi API lỗi | Không gọi được GitHub API thì hỏi bạn có muốn **Quét HTML** trang repo không            |
| ⏸️ | Bộ đếm thông minh    | Tạm dừng khi rê chuột vào thẻ, mở Nâng cao, đang quét, đang chạy hoặc đang hỏi quét HTML |
| 🎨  | Giao diện động       | Thẻ gradient, viền sáng chạy vòng, hiệu ứng trượt vào/ra, nút có hover và nhấn          |
| 🖼️ | Logo gốc             | Logo repo nhúng sẵn trong script, giải mã đúng ảnh gốc, không vẽ lại, không chỉnh sửa   |
| 🚦  | Chấm trạng thái      | Đổi màu theo tình trạng: đang xử lý, thành công, lỗi                                    |

## 👀 Preview

<img width="332" height="75" alt="image" src="https://github.com/user-attachments/assets/916ce96e-9aba-489d-a530-a82b29ada125" /> 
<img width="334" height="74" alt="image" src="https://github.com/user-attachments/assets/c1cf0f08-e9de-4083-bc79-477bcde04709" />
<img width="331" height="191" alt="image" src="https://github.com/user-attachments/assets/b10ca8d1-c259-4333-8cbc-64f1a5ce2679" />
<img width="332" height="141" alt="image" src="https://github.com/user-attachments/assets/e41168ae-c889-4cb4-b30d-ae30de16a91a" />

## 🚀 Cách sử dụng

Chạy đoạn loadstring dưới đây trong executor của bạn:

```
loadstring(game:HttpGet("https://raw.githubusercontent.com/kaiserdevondo/Player-coordinates/main/PlayerCoordinates-Loader.lua"))()
```


## 🕹️ Hướng dẫn

1. Chạy loadstring ở trên, thông báo trượt vào ở góc dưới bên phải và bắt đầu quét phiên bản.
2. **Dùng bản mới nhất:** không cần làm gì, hết 3 giây loader tự chạy rồi đóng lại.
3. **Chọn bản khác:** bấm **Nâng cao**, mở danh sách phiên bản, chọn bản cần dùng rồi bấm **Chạy**. Bấm **Hủy** để thu gọn lại, hoặc **Tắt script** để đóng thông báo mà không chạy gì.
4. **Khi API lỗi:** thẻ hiện câu hỏi quét HTML. Bấm **Quét HTML** để tìm phiên bản trong trang repo, hoặc **Hủy** để dừng.
5. **Muốn có thêm thời gian:** rê chuột vào thẻ để tạm dừng bộ đếm.

### Chấm trạng thái

| Màu                 | Ý nghĩa                                   |
| ------------------- | ----------------------------------------- |
| 🟣 Tím nhấp nháy    | Đang quét hoặc đang tải phiên bản         |
| 🟢 Xanh             | Tìm thấy phiên bản hoặc đang thực thi     |
| 🔴 Đỏ               | Lỗi kết nối, lỗi tải hoặc lỗi biên dịch   |

> [!WARNING]
> ## ⚠️ Lưu ý
>
> - Loader cần executor hỗ trợ `game:HttpGet` và `loadstring`.
> - Logo cần `writefile` và `getcustomasset` (hoặc `getsynasset`). Nếu executor không hỗ trợ, logo sẽ ẩn đi, phần còn lại vẫn chạy bình thường.
> - Script tải từ repo được chạy trực tiếp bằng `loadstring`, chỉ dùng với nguồn bạn tin tưởng.

---

## 🔧 Code

Mở file loader, các giá trị nằm ở đầu file:

```
local REPO_OWNER = "kaiserdevondo"       -- chủ repo GitHub
local REPO_NAME = "Player-coordinates"   -- tên repo

local DURATION = 3                       -- số giây đếm ngược trước khi tự chạy

local LOGO_ROBLOX_ASSET = ""             -- dự phòng cho logo, ví dụ "rbxassetid://123456789"
```

**Cách hoạt động của việc tìm phiên bản:**

- Loader gọi **GitHub API** trước. Nếu thành công, danh sách phiên bản lấy từ đó.
- Nếu API lỗi, loader hỏi bạn và chỉ quét **HTML** trang repo khi bạn đồng ý.
- Chỉ file ở thư mục gốc nhánh `main` có tên đúng mẫu `PlayerCoordinates-v<MAJOR>.<MINOR>.<PATCH>.lua` mới được nhận, ví dụ `PlayerCoordinates-v2.0.0.lua`. File khác tên bị bỏ qua.
- Phiên bản được so sánh theo số, nên `v10.0.0` lớn hơn `v9.0.0`.

**Về logo:**

- Ảnh PNG 512×512 xuất từ `logo.svg` được nhúng trong script dưới dạng base64.
- Khi chạy, loader giải mã rồi ghi ra file `PlayerCoordinates_logo.png` trong workspace của executor và hiển thị bằng `getcustomasset`.
- Nếu executor không hỗ trợ, upload `logo.png` lên Roblox rồi điền `rbxassetid://ID` vào `LOGO_ROBLOX_ASSET`.
