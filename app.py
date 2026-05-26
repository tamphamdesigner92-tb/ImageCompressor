from flask import Flask, request, jsonify, send_file, render_template
from werkzeug.utils import secure_filename
from PIL import Image
import io
import zipfile
import os
import shutil # Cần import thư viện shutil

app = Flask(__name__)

# Xóa thư mục temp_processed_files nếu nó tồn tại để đảm bảo sạch sẽ
# (Dù ta không dùng nó nữa, giữ lại để phòng trường hợp debug)
if os.path.exists('temp_processed_files'):
    shutil.rmtree('temp_processed_files')
# KHÔNG cần tạo thư mục này nữa nếu ta làm việc hoàn toàn trong RAM

@app.route('/')
def index():
    return render_template('index.html')

@app.route('/process', methods=['POST'])
def process_images():
    if 'files' not in request.files:
        return jsonify({"error": "Không nhận được file nào"}), 400

    files = request.files.getlist('files')
    
    try:
        quality = int(request.form.get('quality', 80))
    except (ValueError, TypeError):
        quality = 80

    # Danh sách các buffer ảnh đã xử lý (giữ trong RAM)
    processed_buffers = []

    # 2. Xử lý từng file và lưu vào bộ nhớ
    for file in files:
        if file and file.filename.lower().endswith(('.png', '.jpg', '.jpeg')):
            try:
                original_img = Image.open(io.BytesIO(file.read()))
                
                save_format = 'JPEG'
                original_name = secure_filename(file.filename)

                # 1. Tạo buffer chứa ảnh nén
                output_buffer = io.BytesIO()
                save_params = {}
                
                save_params['quality'] = quality
                save_params['optimize'] = True
                
                original_img.save(output_buffer, format=save_format, **save_params)
                
                # *** LỖI SỬA: Reset con trỏ buffer về đầu ngay sau khi lưu ảnh ***
                output_buffer.seek(0)
                
                # Lưu trữ buffer và tên file
                processed_buffers.append({
                    'name': original_name,
                    'buffer': output_buffer
                })
                
            except Exception as e:
                print(f"Lỗi xử lý file {file.filename}: {e}")
                continue

    # 3. Tạo ZIP file hoàn toàn trong bộ nhớ (RAM)
    zip_buffer = io.BytesIO()
    
    try:
        with zipfile.ZipFile(zip_buffer, 'w', zipfile.ZIP_DEFLATED) as zf:
            for item in processed_buffers:
                # Ghi nội dung buffer ảnh vào ZIP file trong bộ nhớ
                # read() sẽ đọc toàn bộ nội dung
                zf.writestr(item['name'], item['buffer'].read())
                
                # *** LỖI SỬA: Reset con trỏ buffer về đầu sau khi đã đọc nội dung ***
                item['buffer'].seek(0) 
        
        # Đưa con trỏ ZIP buffer về đầu để trả về client
        zip_buffer.seek(0)

        # 4. Trả về buffer ZIP
        return send_file(
            zip_buffer, 
            mimetype='application/zip',
            as_attachment=True,
            download_name='compressed_images.zip'
        )

    except Exception as e:
        print(f"Lỗi tạo ZIP: {e}")
        return jsonify({"error": f"Lỗi hệ thống khi đóng gói file: {str(e)}"}), 500

if __name__ == '__main__':
    app.run(debug=True)
