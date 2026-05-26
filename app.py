from flask import Flask, request, jsonify, send_file, render_template, Response
from werkzeug.utils import secure_filename
from PIL import Image
import io
import zipfile
import os
import shutil 
from pathlib import Path

app = Flask(__name__)

# --- Route Trang Chủ ---
@app.route('/')
def index():
    # Cần truyền qua ngữ cảnh để render template
    return render_template('index.html')

# --- Route Xử Lý Ảnh (API POST) ---
@app.route('/process', methods=['POST'])
def process_images():
    # ... (Kiểm tra file và quality - Giữ nguyên logic) ...
    if 'files' not in request.files:
        return jsonify({"error": "Không nhận được file nào"}), 400

    files = request.files.getlist('files')
    
    try:
        quality = int(request.form.get('quality', 80))
    except (ValueError, TypeError):
        quality = 80

    processed_buffers = []

    # 2. Xử lý từng file và lưu vào bộ nhớ
    for file in files:
        # Cải tiến: Kiểm tra loại file an toàn hơn, không chỉ giới hạn extension
        if file and file.content_type.startswith('image/'):
            try:
                # Pillow có thể mở nhiều định dạng hơn chỉ là jpg/png
                original_img = Image.open(io.BytesIO(file.read()))
                
                original_name = secure_filename(file.filename)

                # 1. Giữ nguyên định dạng gốc nếu Pillow hỗ trợ lưu định dạng đó
                source_ext = Path(original_name).suffix.lower()
                source_format = (original_img.format or "").upper()
                format_map = {
                    ".jpg": "JPEG",
                    ".jpeg": "JPEG",
                    ".png": "PNG",
                    ".webp": "WEBP",
                    ".gif": "GIF",
                    ".bmp": "BMP",
                    ".tif": "TIFF",
                    ".tiff": "TIFF",
                }
                output_format = format_map.get(source_ext, source_format or "PNG")

                # 2. Tạo buffer chứa ảnh nén theo định dạng gốc
                output_buffer = io.BytesIO()
                save_params = {}

                if output_format == "JPEG":
                    if original_img.mode not in ("RGB", "L"):
                        original_img = original_img.convert("RGB")
                    save_params = {"quality": quality, "optimize": True}
                elif output_format == "PNG":
                    # PNG mặc định là nén lossless, nên giảm quality không làm nhỏ file nhiều như JPEG.
                    # Để PNG giảm mạnh hơn theo thanh quality, áp dụng lượng tử màu (palette quantization).
                    # quality thấp -> ít màu hơn -> file nhỏ hơn nhưng có thể giảm chất lượng hiển thị.
                    compress_level = round((100 - quality) * 9 / 90)
                    compress_level = max(0, min(9, compress_level))

                    if quality <= 35:
                        colors = 64
                    elif quality <= 55:
                        colors = 128
                    elif quality <= 75:
                        colors = 192
                    else:
                        colors = 256

                    # Preserve alpha nếu có bằng RGBA + FASTOCTREE
                    if original_img.mode not in ("RGB", "RGBA", "P", "L", "LA"):
                        original_img = original_img.convert("RGBA")
                    elif original_img.mode == "LA":
                        original_img = original_img.convert("RGBA")

                    original_img = original_img.convert(
                        "P",
                        palette=Image.Palette.ADAPTIVE,
                        colors=colors
                    )
                    save_params = {"optimize": True, "compress_level": compress_level}
                elif output_format == "WEBP":
                    save_params = {"quality": quality, "method": 6}
                elif output_format in ("GIF", "TIFF"):
                    save_params = {"optimize": True}
                else:
                    save_params = {}

                original_img.save(output_buffer, format=output_format, **save_params)
                
                output_buffer.seek(0)
                
                # Giữ nguyên phần mở rộng gốc để đúng định dạng đầu ra
                output_name = original_name

                processed_buffers.append({
                    'name': output_name,
                    'buffer': output_buffer
                })
                
            except Exception as e:
                print(f"Lỗi xử lý file {file.filename}: {e}")
                continue

    # 3. Tạo ZIP file và lưu buffer vào đó
    zip_buffer = io.BytesIO()
    
    try:
        with zipfile.ZipFile(zip_buffer, 'w', zipfile.ZIP_DEFLATED) as zf:
            for item in processed_buffers:
                zf.writestr(item['name'], item['buffer'].read())
                item['buffer'].seek(0) 
        
        zip_buffer.seek(0)

        # 4. Trả về dữ liệu ZIP (Dạng Bytes)
        # Thay vì send_file(), ta trả về Response object chứa dữ liệu
        return Response(
            zip_buffer.getvalue(),
            mimetype='application/zip',
            headers={
                'Content-Disposition': 'attachment; filename=compressed_images.zip'
            }
        )

    except Exception as e:
        print(f"Lỗi tạo ZIP: {e}")
        return jsonify({"error": f"Lỗi hệ thống khi đóng gói file: {str(e)}"}), 500

# ... (Các code khác giữ nguyên) ...

if __name__ == '__main__':
    # Lấy Port từ biến môi trường, mặc định là 5000
    # Flask sẽ ưu tiên sử dụng biến môi trường PORT
    import os 
    PORT = int(os.environ.get('FLASK_PORT', 5000))
    
    print(f"\n[INFO] Ứng dụng đang chạy trên Port {PORT}...")
    
    # Thay vì dùng app.run() trực tiếp, ta truyền port vào hàm run
    app.run(debug=True, host='0.0.0.0', port=PORT)
