@echo off
REM Thiết lập Console Code Page sang UTF-8 để hiển thị tiếng Việt chuẩn
chcp 65001 > nul

echo.
echo ====================================================================
echo  🚀 Khởi động Ứng dụng Nén Ảnh AI
echo  (Vui lòng kiểm tra cửa sổ Terminal này để lấy đường link)
echo =====================================================================
echo.

REM *************** BƯỚC 1: KHỞI TẠO SERVER FLASK ***************
echo [+] Đang khởi động Flask server...
REM Chạy ứng dụng Flask trong chế độ Background (sẽ chạy ở chế độ cửa sổ mới)
REM Ta dùng 'start' để chạy server và cho phép script tiếp tục thực thi
start cmd /k "python -m flask run --debug"

echo.
echo =====================================================================
echo [!] Ứng dụng đã khởi động thành công!
echo [!] LƯU Ý QUAN TRỌNG:
echo [!] 1. Một cửa sổ Terminal MỚI đã được mở và đang chạy Server.
echo [!] 2. Bạn PHẢI truy cập địa chỉ này bằng trình duyệt của bạn:
echo [!]     http://127.0.0.1:5000/
echo [!] 3. (Lỗi Tải ảnh: Bạn cần xóa thư mục tạm thời để clean up hệ thống)
echo =====================================================================

pause
