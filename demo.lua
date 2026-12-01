--[[
  MEIZU LIBRARY v3.2 — DEMO CƠ BẢN
  Chạy file này trong executor để xem các tính năng chính của thư viện.
  Mỗi khối bên dưới có tiêu đề "== Tính năng: ... ==" để bạn tìm đoạn code cần học.

  Nạp thư viện (file tự thử lần lượt):
    1) getgenv().MeizuLibrary đã có sẵn
    2) file MeizuLibrary.lua nằm trong thư mục workspace của executor
    3) tải từ URL: đổi LIB_URL ngay dưới đây
]]
local LIB_URL = "https://raw.githubusercontent.com/Nttp1721/rbl/refs/heads/main/lib.lua"

local function LoadLibrary()
    local genv = getgenv and getgenv()
    if genv and genv.MeizuLibrary then return genv.MeizuLibrary end
    if readfile and isfile and isfile("MeizuLibrary.lua") then return loadstring(readfile("MeizuLibrary.lua"))() end
    return loadstring(game:HttpGet(LIB_URL))()
end
local Library = LoadLibrary()

-- == Tính năng: dịch chữ của riêng hub (đổi ngôn ngữ là chữ đổi theo; chuỗi nào không khai báo thì giữ nguyên) ==
for _, row in ipairs({
    {"Điều khiển", "Controls"}, {"Giao diện", "Look & feel"}, {"Phản hồi", "Feedback"},
    {"Tự động farm", "Auto farm"}, {"Tốc độ", "Speed"}, {"Tốc độ hiện tại", "Current speed"}, {"Vũ khí", "Weapon"},
    {"Kỹ năng", "Skills"}, {"Độ khó", "Difficulty"}, {"Số lượng", "Amount"}, {"Tên nhân vật", "Character name"},
    {"Phím tắt farm", "Farm hotkey"}, {"Màu ESP", "ESP colour"},
}) do Library:AddTranslation(row[1], {vi = row[1], en = row[2]}) end

-- == Tính năng: cửa sổ (theme, phím ẩn/hiện) và tab (có icon / không icon + huy hiệu) ==
local Window = Library:CreateWindow({
    Title = "Meizu Demo", SubTitle = "Tính năng cơ bản", Theme = "Dark",
    ToggleKeybind = Enum.KeyCode.RightControl,         -- phím ẩn/hiện UI
})
local Controls = Window:CreateTab("Điều khiển", "rbxassetid://7733960981")
local Looks    = Window:CreateTab("Giao diện")         -- không có icon -> hiện chữ cái đầu trong ô vuông
local Feedback = Window:CreateTab("Phản hồi")
Feedback:SetBadge(2)                                   -- huy hiệu đỏ (true = chấm, nil = ẩn)

-- == Tính năng: các element cơ bản ==
local Basic = Controls:CreateSection("Cơ bản")
local AutoFarm = Basic:CreateToggle({
    Title = "Tự động farm", Description = "Công tắc bật / tắt", Flag = "farm", Default = false,
    Callback = function(on)
        Library:Notify({Title = "Tự động farm", Content = on and "Đã bật" or "Đã tắt", Type = on and "success" or "info", Duration = 2})
    end,
})
local Speed = Basic:CreateSlider({
    Title = "Tốc độ", Min = 0, Max = 100, Default = 40, Suffix = " %", Flag = "speed",
    Throttle = 0.1,                                    -- tối đa 10 lần gọi / giây, luôn nhận giá trị cuối
})
local Gauge = Basic:CreateProgress({Title = "Tốc độ hiện tại", Min = 0, Max = 100, Default = 40})
Speed:OnChanged(function(v) Gauge.SetValue(v) end)     -- nối element này với element khác (kéo thanh trượt để thấy)
Basic:CreateLabel("Kéo thanh trượt: thanh tiến độ bên dưới chạy theo.")
Basic:CreateDivider()
Basic:CreateDropdown({Title = "Vũ khí", Options = {"Kiếm", "Súng", "Trái Ác Quỷ"}, Default = "Kiếm", Flag = "weapon"})
Basic:CreateMultiDropdown({Title = "Kỹ năng", Options = {"Z", "X", "C", "V"}, Default = {"Z"}, Flag = "skills"})
Basic:CreateSegmented({Title = "Độ khó", Options = {"Dễ", "Vừa", "Khó"}, Default = "Vừa", Flag = "difficulty"})
Basic:CreateStepper({Title = "Số lượng", Min = 1, Max = 10, Default = 3, Flag = "amount"})

-- == Tính năng: section thu gọn sẵn + ô nhập, phím tắt, bảng màu ==
local More = Controls:CreateSection("Nhập liệu (thu gọn sẵn)", true)     -- true = đóng sẵn, bấm tiêu đề để mở
More:CreateInput({Title = "Tên nhân vật", Placeholder = "Nhập tên...", Flag = "charname"})
More:CreateKeybind({Title = "Phím tắt farm", Default = Enum.KeyCode.F, Flag = "farmkey",
    Callback = function() AutoFarm.Value = not AutoFarm.Value end})        -- gán .Value = như người dùng bấm công tắc
More:CreateColorPicker({Title = "Màu ESP", Default = Color3.fromRGB(10, 132, 255), Flag = "esp"})

-- == Tính năng: điều khiển giao diện bằng code (theme, ngôn ngữ, màu nhấn, thanh bên, kính mờ, tiết kiệm, FPS/Ping) ==
-- Tiêu đề bằng tiếng Anh dưới đây là chuỗi có sẵn của thư viện nên tự dịch sang 6 ngôn ngữ.
local Look = Looks:CreateSection("Thiết lập giao diện")
local themeNames = {}
for name in pairs(Library.Themes) do themeNames[#themeNames + 1] = name end
table.sort(themeNames)
Look:CreateDropdown({Title = "Theme", Options = themeNames, Default = Library.Theme, Flag = "ui.theme",
    Callback = function(name) Library:ApplyTheme(name) end})
Look:CreateSegmented({Title = "Language", Options = {"vi", "en", "es", "pt", "id", "ru"}, Default = Library.Language, Flag = "ui.lang",
    Callback = function(code) Library:SetLanguage(code) end})
Look:CreateColorPicker({Title = "Accent Color", Default = Library.Accent, Throttle = 0.05,
    Callback = function(color) Library:SetAccent(color) end})
Look:CreateToggle({Title = "Compact sidebar", Default = not Window:IsRailExpanded(),
    Callback = function(on) Window:SetRailExpanded(not on) end})
Look:CreateToggle({Title = "Glass Window", Default = Library.GlassWindow == true,
    Callback = function(on) Library:SetGlassWindow(on) end})
Look:CreateToggle({Title = "Performance Mode", Default = Library.PerfMode == true,
    Callback = function(on) Library:SetPerformanceMode(on) end})
Look:CreateToggle({Title = "Watermark (FPS / Ping)", Default = Library.WatermarkOn == true,
    Callback = function(on) Library:SetWatermark(on) end})

-- == Tính năng: thông báo, hộp thoại ==
local Notes = Feedback:CreateSection("Thông báo và hộp thoại")
for _, t in ipairs({{"success", "Thông báo thành công"}, {"warning", "Thông báo cảnh báo"}, {"error", "Thông báo lỗi"}}) do
    Notes:CreateButton({Title = t[2], Callback = function()
        Library:Notify({Title = "Meizu Demo", Content = "Đây là thông báo loại " .. t[1], Type = t[1], Duration = 4})
    end})
end
Notes:CreateButton({Title = "Mở hộp thoại", Description = "Hộp thoại chặn UI phía sau cho đến khi bạn chọn", Callback = function()
    Window:Dialog({Title = "Xác nhận", Content = "Bạn có muốn tiếp tục không?", Buttons = {
        {Title = "Cancel"},
        {Title = "OK", Callback = function() Library:Notify({Title = "Hộp thoại", Content = "Bạn đã chọn OK", Type = "success"}) end},
    }})
end})

-- == Tính năng: lưu / tải cấu hình (mọi element có Flag được lưu), đọc thông số UI ==
local Cfg = Feedback:CreateSection("Cấu hình và thông số")
Cfg:CreateButton({Title = "Lưu cấu hình demo", Callback = function()
    local ok = Library:SaveSettings("demo")
    Library:Notify({Title = "Cấu hình", Content = ok and "Đã lưu cấu hình 'demo'." or "Executor không hỗ trợ lưu file.", Type = ok and "success" or "error"})
end})
Cfg:CreateButton({Title = "Tải cấu hình demo", Callback = function()
    local ok = Library:LoadSettings("demo")
    Library:Notify({Title = "Cấu hình", Content = ok and "Đã tải cấu hình 'demo'." or "Chưa có cấu hình 'demo' — hãy lưu trước.", Type = ok and "success" or "warning"})
end})
Cfg:CreateButton({Title = "Xem thông số UI", Callback = function()
    local s = Library:Stats()
    Library:Notify({Title = "Thông số UI", Content = ("%d Instance · %d UIStroke · %d UIGradient"):format(s.Instances, s.UIStroke, s.UIGradient), Duration = 6})
end})
Cfg:CreateParagraph({Title = "Mẹo", Content = "• <b>RightControl</b>: ẩn / hiện UI\n• <b>↑ / ↓</b>: chuyển tab\n• Nút mũi tên ở mép thanh bên: thu gọn / mở rộng\n• Kéo thanh tiêu đề để di chuyển, kéo góc dưới phải để đổi cỡ"})

Library:Notify({Title = "Meizu Demo", Content = "Thử đổi Theme / Language ở tab Giao diện!", Type = "info", Duration = 6})
