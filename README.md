# HAOTOOL — Blox Fruits Script

## Sự kiện Noel

Tab **Sự kiện Noel** nằm ngay dưới **Boss & Sự kiện**. Tab này tập hợp lịch quà, Kẹo và hộp quà, Festive Gacha, Santa và Krampus. Các cài đặt đã lưu vẫn được giữ nguyên. Nút quay Festive đã chuyển từ **Trái ác quỷ** sang đây.

Khi bật **Chỉ quay Festive Gacha**, chế độ quay Trái Ngẫu Nhiên 2 giờ sẽ tắt. Khi chưa đọc được số dư hoặc có dưới 250 Kẹo, lượt quay sẽ bị bỏ qua. Thông báo thành công cần xác nhận trừ đúng 250 Kẹo từ cùng nguồn số dư.

Các bảng trạng thái chỉ làm mới khi tab tương ứng đang hiển thị. Đóng menu hoặc chuyển tab sẽ dừng cập nhật các bảng đã ẩn. Hoạt động đang chạy vẫn giữ nguyên.

### Công cụ cửa sổ Windows

Chỉ dùng một cách điều khiển tại một thời điểm để tránh bấm trùng. Công cụ Windows chạy độc lập và không cần nạp tập lệnh Lua.

1. Nếu thiếu thư viện, chạy `python -m pip install -r noel_windows/requirements.txt` bằng Python 3.10 hoặc 3.11.
2. Mở `Noel.cmd` rồi chọn chế độ mong muốn. Đưa cửa sổ Roblox ra trước và nhấn **F6**. Nhấn **F8** hoặc chuyển cửa sổ để dừng.
3. Mở hội thoại Zioles. Công cụ chỉ chọn **Festive Gacha**, sau đó kiểm tra nút quay 250 Kẹo. Nút xám sẽ được bỏ qua. Khi không thấy số dư, công cụ chỉ bấm một lần trên nút xanh cho mỗi lần mở qua Zioles. Khi số dư hiển thị liên tục, công cụ có thể quay tiếp mỗi lần số dư giảm đúng 250 Kẹo.
4. Để đập quà, trang bị vũ khí, đóng hội thoại và đưa hộp quà vào tầm nhìn. Công cụ tìm nơ và ruy băng trên nhiều màu giấy gói, rồi dùng phím mũi tên, W và chuột trái để tiếp cận và đập hộp.

Công cụ ưu tiên hộp có đốm sáng. Nếu không tiến lại gần được hoặc đấm 3 lần liên tiếp mà hộp không đổi màu, công cụ tạm bỏ qua hộp trong 60 giây. Khi cảnh thay đổi, hộp mới ở cùng vị trí trên màn hình vẫn được xét.

Đóng khung chat trước khi chạy. Công cụ xử lý ảnh tại máy. Nếu giao diện, ánh sáng hoặc góc nhìn thay đổi, nhận diện có thể sai. Hãy theo dõi các lượt đầu.

## Cách chạy trong game (Roblox Executor)

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/NePreby/auto_farm/main/main.lua"))()
```

- **Ẩn / Hiện giao diện:** Phím `RightControl` (PC) hoặc nút tròn chữ `H` ở mép phải màn hình (Mobile/PC).
- **Tương thích:** Delta, Solara, Wave, Fluxus, Codex, Xeno.

## Cấu trúc mã nguồn (`src/`)

Code được tách thành các module gọn gàng để dễ sửa và nâng cấp, sau đó gộp ra đúng 1 file `main.lua` duy nhất để tải nhanh bằng 1 request:

```text
auto_farm/
├── build.ps1                 # Ghép src/ -> main.lua
├── main.lua                  # File build cuối cùng dùng trong executor
└── src/
    ├── modules/
    │   ├── 01_init.lua       # Khởi tạo, Services, chọn phe, nạp Fluent UI
    │   ├── 02_config.lua     # Cấu hình _G & lưu trạng thái Teleport
    │   ├── 03_database.lua   # Dữ liệu Quest, Đảo, Boss (Sea 1/2/3)
    │   ├── 04_movement.lua   # Noclip cache, dt-Heartbeat, Tween toTarget
    │   ├── 05_combat.lua     # Haki, RE/RegisterHit, attack(), Auto Skill, gom quái
    │   ├── 06_quests.lua     # Quest helpers, tìm mob/boss, Server Hop, Notify
    │   ├── 07_systems.lua    # Shop, Sea2Quest, SaberPuzzle, Fruit, Codes, Raid, Factory, Admin, GitUpdate
    │   ├── 08_esp.lua        # Hệ thống ESP (Highlight + Billboard)
    │   ├── 09_loops_farm.lua # Vòng lặp Farm Level, Mastery, Boss, SeaBeast, Factory, Fruit, Raid
    │   ├── 10_events.lua     # Auto Sự Kiện (Holiday, Pirate Raid, Cake Prince, Elite, Boss hiếm, Notifier)
    │   ├── 10b_race.lua      # Auto Nâng Tộc (Race V2 / V3 / V4, Mirage Blue Gear, Trial & Skill Tộc)
    │   ├── 11_loops_misc.lua # Vòng lặp Stats, Chest, Gacha, Speed/Jump, Anti-AFK, ESP, Dodge, Hop
    │   ├── 11b_ui_status.lua # Làm mới trạng thái theo tab đang hiển thị
    │   └── 12_ui.lua         # Giao diện Fluent 15 tab, nút nổi H & đồng bộ cấu hình
    ├── lib/
    │   └── fluent.lua        # Thư viện Fluent UI nhúng sẵn (tối ưu SelectTab 0ms)
    └── bootstrap.lua         # Lưu cache HaoToolHub & thực thi HAOTOOL_SOURCE
```

## Quy trình sửa code & build

1. Sửa file module tương ứng trong `src/modules/`.
2. Chạy lệnh build để tự động tạo lại `main.lua`:
   ```powershell
   .\build.ps1
   ```
3. Commit & push lên GitHub:
   ```powershell
   git add .
   git commit -m "Update HAOTOOL"
   git push origin main
   ```
