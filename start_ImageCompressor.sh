#!/bin/bash

# =================================================================================
# STARTZ IMAGE COMPRESSOR STARTUP SCRIPT (FIXED ROBUST VERSION)
# =================================================================================

# --- Cấu hình Port ---
START_PORT=5000
MAX_PORT_ATTEMPTS=10 # Sẽ kiểm tra từ 5000 đến 5009

# Biến toàn cục lưu Port đã tìm được
PORT=""

# ---------------------------------------------------------------------------
# PHẦN 1: KIỂM TRA VÀ TÌM PORT TRỐNG (PORT RESOLVER)
# ---------------------------------------------------------------------------

echo "================== Khởi động ứng dụng Nén Ảnh v2.0 =============="

# Kiểm tra xem file app.py có tồn tại không
if [ ! -f "app.py" ]; then
    echo "LỖI: Không tìm thấy file app.py. Vui lòng kiểm tra lại thư mục."
    exit 1
fi

# Tìm Port trống
echo "-> [SETUP] Đang kiểm tra cổng (Port) tự động..."

# Lặp qua các Port từ START_PORT đến START_PORT + MAX_PORT_ATTEMPTS - 1
for (( i=0; i < MAX_PORT_ATTEMPTS; i++ )); do
    CURRENT_PORT=$((START_PORT + i))
    
    # Sử dụng 'nc' (netcat) để kiểm tra xem Port đã bị chiếm hay chưa
    # `nc -z` trả về 0 khi có process đang lắng nghe, nên cần phủ định để tìm port trống.
    if ! nc -z -w 1 localhost "$CURRENT_PORT"; then
        echo "-> [SUCCESS] Tìm thấy Port trống: $CURRENT_PORT"
        PORT=$CURRENT_PORT
        break # Thoát khỏi vòng lặp ngay khi tìm thấy Port trống
    fi
done

# Kiểm tra Port sau khi vòng lặp kết thúc
if [ -z "$PORT" ]; then
    echo "================================================"
    echo "🛑 LỖI NGHIÊM TRỌNG: Không thể tìm thấy Port nào trống trong phạm vi $START_PORT đến $((START_PORT + MAX_PORT_ATTEMPTS - 1))."
    echo "Vui lòng kiểm tra xem bạn có thể thay đổi phạm vi Port hoặc tắt các chương trình nền đang chiếm Port không."
    exit 1
fi

echo "==============================================================="
echo "✅ Port được chọn: ${PORT}"

# 2. Setup Môi trường Ảo
if [ ! -d "venv" ]; then
    echo "-> [SETUP] Tạo môi trường ảo 'venv'..."
    python3 -m venv venv
else
    echo "-> [SETUP] Môi trường ảo 'venv' đã tồn tại."
fi

# 3. Cài đặt Dependencies
echo "-> [SETUP] Kiểm tra và cài đặt các thư viện (Flask và Pillow)..."

PYTHON_EXECUTABLE="./venv/bin/python"

if [ ! -x "$PYTHON_EXECUTABLE" ]; then
    echo "🛑 LỖI NGHIÊM TRỌNG: Không tìm thấy file python executable tại $PYTHON_EXECUTABLE."
    echo "Vui lòng kiểm tra lại tên thư mục venv và đảm bảo python3 đã được cài đặt."
    exit 1
fi

echo "-> Kiểm tra và cài đặt các thư viện..."
$PYTHON_EXECUTABLE -m pip show Flask &> /dev/null
if [ $? -ne 0 ]; then
    echo "-> Cài đặt các thư viện bằng cách gọi module pip..."
    $PYTHON_EXECUTABLE -m pip install Flask Pillow
    if [ $? -ne 0 ]; then
        echo "🛑 LỖI: Không thể cài đặt các thư viện. Vui lòng kiểm tra mạng hoặc quyền truy cập."
        exit 1
    fi
fi
echo "-> Hoàn tất cài đặt thư viện."


# 4. Khởi động ứng dụng Flask (Phần đã sửa hoàn toàn)
echo "==========================================================================="
echo "✨ Ứng dụng đã được khởi động thành công!"
echo "============================================================================"
echo "Thông báo: Ứng dụng sẽ chạy trên Port ${PORT}."
echo "Để truy cập, trình duyệt sẽ tự động mở tại: http://localhost:${PORT}"
echo "Nhấn Ctrl+C trên terminal này để dừng ứng dụng."

# --- BƯỚC KHỞI ĐỘNG ỨNG DỤNG VÀ CHỜ CHỜ LỖI ---
echo "-> [START] Khởi động Server Flask trên Port ${PORT}..."
export FLASK_PORT=$PORT # Quan trọng: Thiết lập biến môi trường PORT
$PYTHON_EXECUTABLE app.py & # Chạy Flask ở chế độ nền (Background)
FLASK_PID=$! # Lưu Process ID của server vào biến $FLASK_PID

# Kiểm tra PID để đảm bảo lệnh chạy thành công
if [ -z "$FLASK_PID" ]; then
    echo "LỖI: Không thể khởi động process Flask."
    exit 1
fi

# ------------------------------------------------------
# TẠO THỜI TRỄ NHỎ và MỞ TRÌNH DUYỆT
# ------------------------------------------------------------
sleep 3 # Chờ 3 giây để server khởi động ổn định

echo "-> [BROWSER] Mở trình duyệt tự động tại http://localhost:${PORT}"
open -a "Safari" "http://localhost:${PORT}" &

# Chờ đợi cho đến khi server bị dừng (lệnh này sẽ giữ script ở trạng thái chờ)
wait $FLASK_PID

# ------------------ DỌN DẸP VÀ KẾT THÚC ------------
echo ""
echo "=============================================================================="
echo "🛑 DETECTED: Server đã dừng (PID $FLASK_PID)."
echo "✅ Script kết thúc. Bạn có thể kiểm tra lại ứng dụng thủ công."

# Dọn dẹp biến môi trường
unset FLASK_PORT
