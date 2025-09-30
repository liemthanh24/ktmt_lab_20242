# 1: ĐỊNH NGHĨA CÁC HẰNG SỐ

# Các địa chỉ I/O để giao tiếp với bàn phím và màn hình
.eqv KEY_CODE 0xFFFF0004        # Địa chỉ đọc mã ASCII của phím được nhấn
.eqv KEY_READY 0xFFFF0000       # Địa chỉ kiểm tra xem có phím nào được nhấn không
.eqv DISPLAY_CODE 0xFFFF000C    # Địa chỉ xuất ký tự ra màn hình console
.eqv DISPLAY_READY 0xFFFF0008   # Địa chỉ kiểm tra màn hình console sẵn sàng
.eqv MONITOR_SCREEN 0x10010000  # Địa chỉ bắt đầu của màn hình bitmap (512x512)

# Định nghĩa màu sắc 
.eqv YELLOW 0x00FFFF00          # Màu vàng cho hình tròn
.eqv BLACK 0x00000000           # Màu đen(nền) để xóa hình tròn sau mỗi bước di chuyển

# Kích thước màn hình và thông số hình tròn
.eqv WIDTH 512                  # Chiều rộng màn hình (pixel)
.eqv HEIGHT 512                 # Chiều cao màn hình (pixel)
.eqv CENTER_X 256               # Tọa độ X ban đầu (chính giữa màn hình)
.eqv CENTER_Y 256               # Tọa độ Y ban đầu (chính giữa màn hình)
.eqv RADIUS 16                  # Bán kính hình tròn

# Thông số tốc độ di chuyển
.eqv MIN_SPEED 0                # Tốc độ tối thiểu (dừng)
.eqv MAX_SPEED 500              # Tốc độ tối đa
.eqv INITIAL_SPEED 20           # Tốc độ ban đầu

# Mã ASCII của các phím điều khiển 
.eqv KEY_A 97        # 'a' - di chuyển trái
.eqv KEY_D 100       # 'd' - di chuyển phải  
.eqv KEY_S 115       # 's' - di chuyển xuống
.eqv KEY_W 119       # 'w' - di chuyển lên
.eqv KEY_X 120       # 'x' - tăng tốc độ
.eqv KEY_Z 122       # 'z' - giảm tốc độ
.eqv KEY_A_UP 65     # 'A' - di chuyển trái (viết hoa)
.eqv KEY_D_UP 68     # 'D' - di chuyển phải (viết hoa)
.eqv KEY_S_UP 83     # 'S' - di chuyển xuống (viết hoa)
.eqv KEY_W_UP 87     # 'W' - di chuyển lên (viết hoa)
.eqv KEY_X_UP 88     # 'X' - tăng tốc độ (viết hoa)
.eqv KEY_Z_UP 90     # 'Z' - giảm tốc độ (viết hoa)
.eqv KEY_ESC 27      # ESC - thoát chương trình

# Hằng số biểu diễn hướng di chuyển
.eqv DIR_STOP 0      # Dừng
.eqv DIR_LEFT -1     # Trái
.eqv DIR_RIGHT 1     # Phải
.eqv DIR_UP -2       # Lên
.eqv DIR_DOWN 2      # Xuống

# 2: KHAI BÁO BIẾN TOÀN CỤC
.data
# Tọa độ hiện tại của hình tròn
current_x: .word CENTER_X       # Tọa độ X hiện tại
current_y: .word CENTER_Y       # Tọa độ Y hiện tại

# Tọa độ trước đó (để tối ưu việc xóa - chỉ xóa vị trí cũ thay vì toàn màn hình)
old_x: .word CENTER_X           # Tọa độ X trước đó
old_y: .word CENTER_Y           # Tọa độ Y trước đó

# Trạng thái di chuyển
direction: .word DIR_STOP       # Hướng di chuyển hiện tại
speed: .word INITIAL_SPEED      # Tốc độ di chuyển hiện tại

dirty_left: .word 0            # Biên trái của vùng cần vẽ lại
dirty_right: .word 0           # Biên phải của vùng cần vẽ lại
dirty_top: .word 0             # Biên trên của vùng cần vẽ lại
dirty_bottom: .word 0          # Biên dưới của vùng cần vẽ lại

# 3: CHƯƠNG TRÌNH CHÍNH
.text
main:
    
    li s0, MONITOR_SCREEN        # s0 = địa chỉ bắt đầu của màn hình bitmap
    li s1, WIDTH                 # s1 = chiều rộng màn hình
    li s2, HEIGHT                # s2 = chiều cao màn hình
    li s3, RADIUS                # s3 = bán kính hình tròn
    
    # Vẽ hình tròn ban đầu tại vị trí trung tâm
    jal paint_circle_optimized
    
main_loop:
    # VÒNG LẶP CHÍNH - thực hiện liên tục 4 bước:
    # 1. Kiểm tra input từ bàn phím
    # 2. Cập nhật vị trí dựa trên hướng và tốc độ
    # 3. Vẽ lại hình tròn nếu vị trí đã thay đổi
    # 4. Delay để kiểm soát tốc độ animation

    jal check_keyboard          # Bước 1: Xử lý input từ người dùng
    jal update_position         # Bước 2: Tính toán vị trí mới
    jal redraw_if_moved         # Bước 3: Vẽ lại nếu cần thiết
    jal delay_loop          # Bước 4: Điều khiển tốc độ của bóng
    j main_loop                 # Lặp lại vô hạn

# 4: XỬ LÝ INPUT TỪ BÀN PHÍM

check_keyboard:
    # Hàm kiểm tra và xử lý phím được nhấn
    # Sử dụng polling method: kiểm tra xem có phím nào được nhấn không

    addi sp, sp, -8             # Cấp phát stack space
    sw ra, 4(sp)                # Lưu return address
    sw t0, 0(sp)                # Lưu register t0
    
    # Kiểm tra xem có phím nào được nhấn không
    li t0, KEY_READY            # Load địa chỉ KEY_READY
    lw t1, 0(t0)                # Đọc giá trị tại KEY_READY
    beq t1, zero, keyboard_end  # Nếu = 0, không có phím nào được nhấn
    
    # Có phím được nhấn, đọc mã ASCII
    li t0, KEY_CODE             # Load địa chỉ KEY_CODE
    lw t2, 0(t0)                # Đọc mã ASCII của phím được nhấn
    
    # PHÂN TÍCH PHÍM ĐƯỢC NHẤN
    
    # Kiểm tra phím A/a (di chuyển trái)
    li t3, KEY_A
    beq t2, t3, set_left        # Nếu là 'a'
    li t3, KEY_A_UP
    beq t2, t3, set_left        # Nếu là 'A'
    
    # Kiểm tra phím D/d (di chuyển phải)
    li t3, KEY_D
    beq t2, t3, set_right       # Nếu là 'd'
    li t3, KEY_D_UP
    beq t2, t3, set_right       # Nếu là 'D'
    
    # Kiểm tra phím W/w (di chuyển lên)
    li t3, KEY_W
    beq t2, t3, set_up          # Nếu là 'w'
    li t3, KEY_W_UP
    beq t2, t3, set_up          # Nếu là 'W'
    
    # Kiểm tra phím S/s (di chuyển xuống)
    li t3, KEY_S
    beq t2, t3, set_down        # Nếu là 's'
    li t3, KEY_S_UP
    beq t2, t3, set_down        # Nếu là 'S'
    
    # Kiểm tra phím X/x (tăng tốc độ)
    li t3, KEY_X
    beq t2, t3, increase_speed  # Nếu là 'x'
    li t3, KEY_X_UP
    beq t2, t3, increase_speed  # Nếu là 'X'
    
    # Kiểm tra phím Z/z (giảm tốc độ)
    li t3, KEY_Z
    beq t2, t3, decrease_speed  # Nếu là 'z'
    li t3, KEY_Z_UP
    beq t2, t3, decrease_speed  # Nếu là 'Z'
    
    # Kiểm tra phím ESC (thoát chương trình)
    li t3, KEY_ESC
    beq t2, t3, exit_program    # Nếu là ESC
    j keyboard_end              # Phím không được hỗ trợ, bỏ qua

# CÁC HÀM XỬ LÝ HƯỚNG DI CHUYỂN
set_left:
    li t0, DIR_LEFT             # Load hằng số hướng trái
    la t1, direction            # Load địa chỉ biến direction
    sw t0, 0(t1)                # Lưu hướng mới vào biến
    j keyboard_end
    
set_right:
    li t0, DIR_RIGHT            # Load hằng số hướng phải
    la t1, direction            # Load địa chỉ biến direction
    sw t0, 0(t1)                # Lưu hướng mới vào biến
    j keyboard_end
    
set_up:
    li t0, DIR_UP               # Load hằng số hướng lên
    la t1, direction            # Load địa chỉ biến direction
    sw t0, 0(t1)                # Lưu hướng mới vào biến
    j keyboard_end
    
set_down:
    li t0, DIR_DOWN             # Load hằng số hướng xuống
    la t1, direction            # Load địa chỉ biến direction
    sw t0, 0(t1)                # Lưu hướng mới vào biến
    j keyboard_end


# CÁC HÀM ĐIỀU CHỈNH TỐC ĐỘ
# Tăng/giảm tốc độ với kiểm tra giới hạn để tránh overflow

increase_speed:
    la t0, speed                # Load địa chỉ biến speed
    lw t1, 0(t0)                # Đọc tốc độ hiện tại
    li t2, MAX_SPEED            # Load tốc độ tối đa
    bge t1, t2, keyboard_end    # Nếu đã đạt tốc độ tối đa, bỏ qua
    addi t1, t1, 100              # Tăng tốc độ lên 1
    sw t1, 0(t0)                # Lưu tốc độ mới
    j keyboard_end

decrease_speed:
    la t0, speed                # Load địa chỉ biến speed
    lw t1, 0(t0)                # Đọc tốc độ hiện tại
    li t2, MIN_SPEED            # Load tốc độ tối thiểu
    ble t1, t2, keyboard_end    # Nếu đã đạt tốc độ tối thiểu, bỏ qua
    addi t1, t1, -100             # Giảm tốc độ xuống 1
    sw t1, 0(t0)                # Lưu tốc độ mới
    j keyboard_end

keyboard_end:
    # Khôi phục stack và return
    lw ra, 4(sp)                # Khôi phục return address
    lw t0, 0(sp)                # Khôi phục register t0
    addi sp, sp, 8              # Giải phóng stack space
    jr ra                       # Return về hàm gọi


# 5: CẬP NHẬT VỊ TRÍ VÀ XỬ LÝ VA CHẠM

update_position:
    # Hàm cập nhật vị trí của hình tròn dựa trên hướng và tốc độ
    # Bao gồm xử lý va chạm với biên màn hình (bouncing effect)

    addi sp, sp, -16            # Cấp phát stack space cho 4 registers
    sw ra, 12(sp)               # Lưu return address
    sw t0, 8(sp)                # Lưu các registers
    sw t1, 4(sp)
    sw t2, 0(sp)
    
    # Lưu vị trí cũ để sau này có thể xóa
    # Điều này giúp tối ưu hóa: chỉ cần xóa vị trí cũ thay vì xóa toàn màn hình

    la t0, current_x            # Load địa chỉ current_x
    la t1, old_x                # Load địa chỉ old_x
    lw t2, 0(t0)                # Đọc current_x
    sw t2, 0(t1)                # Lưu vào old_x
    
    la t0, current_y            # Load địa chỉ current_y
    la t1, old_y                # Load địa chỉ old_y
    lw t2, 0(t0)                # Đọc current_y
    sw t2, 0(t1)                # Lưu vào old_y
    

    # ĐỌC TRẠNG THÁI HIỆN TẠI

    la t0, direction            # Load địa chỉ biến direction
    lw t1, 0(t0)                # Đọc hướng di chuyển hiện tại
    la t0, speed                # Load địa chỉ biến speed
    lw t2, 0(t0)                # Đọc tốc độ hiện tại
    
    beq t1, zero, update_end    # Nếu direction = 0 (dừng), không di chuyển
    
    # XỬ LÝ DI CHUYỂN THEO TỪNG HƯỚNG
    # Sử dụng switch-case style để xử lý từng hướng

    li t3, DIR_LEFT
    beq t1, t3, move_left       # Nếu hướng trái
    li t3, DIR_RIGHT
    beq t1, t3, move_right      # Nếu hướng phải
    li t3, DIR_UP
    beq t1, t3, move_up         # Nếu hướng lên
    li t3, DIR_DOWN
    beq t1, t3, move_down       # Nếu hướng xuống
    j update_end                # Hướng không hợp lệ


# XỬ LÝ DI CHUYỂN TRÁI VÀ VA CHẠM BIÊN TRÁI

move_left:
    la t0, current_x            # Load địa chỉ current_x
    lw t1, 0(t0)                # Đọc tọa độ x hiện tại
    sub t1, t1, t2              # x = x - speed (di chuyển trái)
    
    # Kiểm tra va chạm với biên trái màn hình
    li t3, RADIUS               # Load bán kính
    blt t1, t3, bounce_right_from_left  # Nếu x < radius, va chạm biên trái
    sw t1, 0(t0)                # Lưu tọa độ x mới
    j update_end

bounce_right_from_left:
    # Xử lý va chạm: đặt vị trí tại biên và đổi hướng
    li t1, RADIUS               # Đặt x = radius (không cho đi vào trong biên)
    sw t1, 0(t0)                # Lưu tọa độ x đã điều chỉnh
    li t1, DIR_RIGHT            # Đổi hướng sang phải
    la t0, direction            # Load địa chỉ biến direction
    sw t1, 0(t0)                # Lưu hướng mới
    j update_end


# XỬ LÝ DI CHUYỂN PHẢI VÀ VA CHẠM BIÊN PHẢI

move_right:
    la t0, current_x            # Load địa chỉ current_x
    lw t1, 0(t0)                # Đọc tọa độ x hiện tại
    add t1, t1, t2              # x = x + speed (di chuyển phải)
    
    # Kiểm tra va chạm với biên phải màn hình
    li t3, WIDTH                # Load chiều rộng màn hình
    li t4, RADIUS               # Load bán kính
    sub t3, t3, t4              # t3 = WIDTH - RADIUS (giới hạn phải)
    bgt t1, t3, bounce_left_from_right  # Nếu x > WIDTH-RADIUS, va chạm biên phải
    sw t1, 0(t0)                # Lưu tọa độ x mới
    j update_end

bounce_left_from_right:
    # Xử lý va chạm: đặt vị trí tại biên và đổi hướng
    li t3, WIDTH                # Load chiều rộng
    li t4, RADIUS               # Load bán kính
    sub t1, t3, t4              # x = WIDTH - RADIUS
    sw t1, 0(t0)                # Lưu tọa độ x đã điều chỉnh
    li t1, DIR_LEFT             # Đổi hướng sang trái
    la t0, direction            # Load địa chỉ biến direction
    sw t1, 0(t0)                # Lưu hướng mới
    j update_end


# XỬ LÝ DI CHUYỂN LÊN VÀ VA CHẠM BIÊN TRÊN

move_up:
    la t0, current_y            # Load địa chỉ current_y
    lw t1, 0(t0)                # Đọc tọa độ y hiện tại
    sub t1, t1, t2              # y = y - speed (di chuyển lên, y giảm)
    
    # Kiểm tra va chạm với biên trên màn hình
    li t3, RADIUS               # Load bán kính
    blt t1, t3, bounce_down_from_up  # Nếu y < radius, va chạm biên trên
    sw t1, 0(t0)                # Lưu tọa độ y mới
    j update_end

bounce_down_from_up:
    # Xử lý va chạm: đặt vị trí tại biên và đổi hướng
    li t1, RADIUS               # Đặt y = radius
    sw t1, 0(t0)                # Lưu tọa độ y đã điều chỉnh
    li t1, DIR_DOWN             # Đổi hướng sang xuống
    la t0, direction            # Load địa chỉ biến direction
    sw t1, 0(t0)                # Lưu hướng mới
    j update_end


# XỬ LÝ DI CHUYỂN XUỐNG VÀ VA CHẠM BIÊN DƯỚI

move_down:
    la t0, current_y            # Load địa chỉ current_y
    lw t1, 0(t0)                # Đọc tọa độ y hiện tại
    add t1, t1, t2              # y = y + speed (di chuyển xuống, y tăng)
    
    # Kiểm tra va chạm với biên dưới màn hình
    li t3, HEIGHT               # Load chiều cao màn hình
    li t4, RADIUS               # Load bán kính
    sub t3, t3, t4              # t3 = HEIGHT - RADIUS (giới hạn dưới)
    bgt t1, t3, bounce_up_from_down  # Nếu y > HEIGHT-RADIUS, va chạm biên dưới
    sw t1, 0(t0)                # Lưu tọa độ y mới
    j update_end

bounce_up_from_down:
    # Xử lý va chạm: đặt vị trí tại biên và đổi hướng
    li t3, HEIGHT               # Load chiều cao
    li t4, RADIUS               # Load bán kính
    sub t1, t3, t4              # y = HEIGHT - RADIUS
    sw t1, 0(t0)                # Lưu tọa độ y đã điều chỉnh
    li t1, DIR_UP               # Đổi hướng sang lên
    la t0, direction            # Load địa chỉ biến direction
    sw t1, 0(t0)                # Lưu hướng mới
    j update_end

update_end:
    # Khôi phục stack và return
    lw ra, 12(sp)               # Khôi phục return address
    lw t0, 8(sp)                # Khôi phục các registers
    lw t1, 4(sp)
    lw t2, 0(sp)
    addi sp, sp, 16             # Giải phóng stack space
    jr ra                       # Return về hàm gọi


# 6: QUẢN LÝ VẼ LẠI MÀN HÌNH 
redraw_if_moved:

    # Hàm tối ưu hóa: chỉ vẽ lại khi vị trí thực sự thay đổi
    # Điều này giúp tiết kiệm tài nguyên CPU và tăng hiệu suất

    addi sp, sp, -8             # Cấp phát stack space
    sw ra, 4(sp)                # Lưu return address
    sw t0, 0(sp)                # Lưu register t0
    
    # SO SÁNH VỊ TRÍ CŨ VÀ MỚI
    # Chỉ vẽ lại nếu có sự thay đổi về tọa độ X hoặc Y
    
    # So sánh tọa độ X
    la t0, current_x            # Load địa chỉ current_x
    lw t1, 0(t0)                # Đọc current_x
    la t0, old_x                # Load địa chỉ old_x
    lw t2, 0(t0)                # Đọc old_x
    bne t1, t2, position_changed # Nếu X thay đổi, cần vẽ lại
    
    # So sánh tọa độ Y
    la t0, current_y            # Load địa chỉ current_y
    lw t1, 0(t0)                # Đọc current_y
    la t0, old_y                # Load địa chỉ old_y
    lw t2, 0(t0)                # Đọc old_y
    bne t1, t2, position_changed # Nếu Y thay đổi, cần vẽ lại
    
    j redraw_end                # Không có thay đổi, bỏ qua việc vẽ lại

position_changed:

    # VỊ TRÍ ĐÃ THAY ĐỔI - THỰC HIỆN VẼ LẠI
    # Bước 1: Xóa hình tròn tại vị trí cũ (vẽ màu đen)
    # Bước 2: Vẽ hình tròn tại vị trí mới (vẽ màu vàng)
    
    # Xóa vị trí cũ bằng cách vẽ hình tròn màu đen
    la t0, old_x                # Load địa chỉ old_x
    lw a0, 0(t0)                # a0 = old_x (tham số center_x)
    la t0, old_y                # Load địa chỉ old_y
    lw a1, 0(t0)                # a1 = old_y (tham số center_y)
    li a2, BLACK                # a2 = BLACK (tham số color)
    jal paint_circle_at_position # Gọi hàm vẽ hình tròn
    
    # Vẽ vị trí mới bằng cách vẽ hình tròn màu vàng
    la t0, current_x            # Load địa chỉ current_x
    lw a0, 0(t0)                # a0 = current_x (tham số center_x)
    la t0, current_y            # Load địa chỉ current_y
    lw a1, 0(t0)                # a1 = current_y (tham số center_y)
    li a2, YELLOW               # a2 = YELLOW (tham số color)
    jal paint_circle_at_position # Gọi hàm vẽ hình tròn

redraw_end:
    # Khôi phục giá trị return address từ stack
    # Stack được sử dụng để lưu trữ tạm thời các giá trị quan trọng
    # khi gọi hàm con để tránh bị ghi đè
    lw ra, 4(sp)                 # Lấy return address từ vị trí offset 4 trên stack
    lw t0, 0(sp)                 # Lấy giá trị t0 đã lưu từ vị trí offset 0 trên stack
    addi sp, sp, 8               # Điều chỉnh stack pointer về vị trí ban đầu (+8 bytes)
                                 # Việc này "giải phóng" 8 bytes đã sử dụng trên stack
    jr ra                        # Jump về địa chỉ return (quay về hàm đã gọi redraw_if_moved)

# 7: QUẢN LÝ VẼ MÀN HÌNH 

paint_circle_optimized:
    # Lấy tọa độ x hiện tại từ memory và đưa vào register a0 (tham số đầu tiên)
    la t0, current_x
    lw a0, 0(t0)
    
    # Lấy tọa độ y hiện tại từ memory và đưa vào register a1 (tham số thứ hai)
    la t0, current_y
    lw a1, 0(t0)
    
    # Đặt màu vàng cho hình tròn vào register a2 (tham số thứ ba)
    li a2, YELLOW
    
    # Jump trực tiếp đến hàm vẽ thực sự (không cần jal vì không cần quay lại)
    j paint_circle_at_position


# HÀM VẼ HÌNH TRÒN TẠI VỊ TRÍ CỤ THể VỚI MÀU VÀNG

# Tham số đầu vào:
# a0 = center_x (tọa độ x của tâm hình tròn)
# a1 = center_y (tọa độ y của tâm hình tròn) 
# a2 = color (màu sắc để vẽ hình tròn)

paint_circle_at_position:
    # Lưu trữ các register quan trọng lên stack để tránh bị ghi đè
    # Cần lưu nhiều register vì thuật toán Bresenham sử dụng nhiều biến tạm
    addi sp, sp, -32             # Cấp phát 32 bytes trên stack (8 registers x 4 bytes)
    sw ra, 28(sp)                # Lưu return address
    sw s0, 24(sp)                # Lưu s0 (sẽ chứa center_x)
    sw s1, 20(sp)                # Lưu s1 (sẽ chứa center_y)
    sw s2, 16(sp)                # Lưu s2 (sẽ chứa color)
    sw s3, 12(sp)                # Lưu s3 (sẽ chứa x trong thuật toán)
    sw s4, 8(sp)                 # Lưu s4 (sẽ chứa y trong thuật toán)
    sw s5, 4(sp)                 # Lưu s5 (sẽ chứa decision parameter)
    sw s6, 0(sp)                 # Lưu s6 (sẽ chứa base address của màn hình)
    
    # KHỞI TẠO THUẬT TOÁN BRESENHAM CHO VẼ HÌNH TRÒN
    # Thuật toán Bresenham được tối ưu hóa để vẽ hình tròn bằng cách:
    # 1. Chỉ tính toán 1/8 hình tròn (octant đầu tiên)
    # 2. Sử dụng tính đối xứng để vẽ 8 điểm cùng lúc
    # 3. Sử dụng số nguyên thay vì số thực để tăng tốc độ
    
    mv s0, a0                    # s0 = center_x (lưu tọa độ x của tâm)
    mv s1, a1                    # s1 = center_y (lưu tọa độ y của tâm)
    mv s2, a2                    # s2 = color (lưu màu sắc)
    li s3, 0                     # s3 = x = 0 (bắt đầu từ điểm (0, radius))
    li s4, RADIUS                # s4 = y = radius (bán kính hình tròn)
    
    # Tính toán decision parameter ban đầu cho thuật toán Bresenham
    # Formula: decision = 3 - 2*radius
    # Đây là công thức toán học để quyết định điểm tiếp theo nên vẽ
    
    li t0, 3                     # t0 = 3
    li t1, RADIUS                # t1 = radius
    slli t1, t1, 1               # t1 = 2 * radius (shift left 1 bit = nhân 2)
    sub s5, t0, t1               # s5 = decision = 3 - 2*radius
    
    li s6, MONITOR_SCREEN        # s6 = base address của video memory

# VÒNG LẶP CHÍNH CỦA THUẬT TOÁN BRESENHAM

circle_loop:
    # Điều kiện dừng: khi y < x, ta đã vẽ xong 1/8 hình tròn đầu tiên
    # Phần còn lại được tạo bởi tính đối xứng
    blt s4, s3, circle_end       # if y < x, kết thúc vòng lặp
   
    # VẼ 8 ĐIỂM ĐỐI XỨNG CHO MỖI ĐIỂM (x,y) ĐƯỢC TÍNH TOÁN
    
    # Điểm 1: (x0+x, y0+y) - Góc phần tư thứ nhất
    add t0, s1, s4               # t0 = y0 + y (tọa độ y trên màn hình)
    li t1, WIDTH                 # t1 = WIDTH (chiều rộng màn hình)
    mul t0, t0, t1               # t0 = (y0+y) * WIDTH (offset theo hàng)
    add t1, s0, s3               # t1 = x0 + x (tọa độ x trên màn hình)
    add t0, t0, t1               # t0 = offset cuối cùng trong video memory
    slli t0, t0, 2               # t0 *= 4 (mỗi pixel 4 bytes cho RGBA)
    add t0, s6, t0               # t0 = địa chỉ cuối cùng trong video memory
    sw s2, 0(t0)                 # Ghi màu vào pixel
    
    # Điểm 2: (x0-x, y0+y) - Đối xứng qua trục y
    add t0, s1, s4               # t0 = y0 + y
    li t1, WIDTH
    mul t0, t0, t1               # t0 = (y0+y) * WIDTH
    sub t1, s0, s3               # t1 = x0 - x (đối xứng trục y)
    add t0, t0, t1               # t0 = offset
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 3: (x0+x, y0-y) - Đối xứng qua trục x
    sub t0, s1, s4               # t0 = y0 - y (đối xứng trục x)
    li t1, WIDTH
    mul t0, t0, t1
    add t1, s0, s3               # t1 = x0 + x
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 4: (x0-x, y0-y) - Đối xứng qua cả hai trục
    sub t0, s1, s4               # t0 = y0 - y
    li t1, WIDTH
    mul t0, t0, t1
    sub t1, s0, s3               # t1 = x0 - x
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 5: (x0+y, y0+x) - Hoán đổi x và y
    add t0, s1, s3               # t0 = y0 + x (hoán đổi vai trò x,y)
    li t1, WIDTH
    mul t0, t0, t1
    add t1, s0, s4               # t1 = x0 + y
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 6: (x0-y, y0+x) - Hoán đổi x,y và đối xứng trục y
    add t0, s1, s3               # t0 = y0 + x
    li t1, WIDTH
    mul t0, t0, t1
    sub t1, s0, s4               # t1 = x0 - y
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 7: (x0+y, y0-x) - Hoán đổi x,y và đối xứng trục x
    sub t0, s1, s3               # t0 = y0 - x
    li t1, WIDTH
    mul t0, t0, t1
    add t1, s0, s4               # t1 = x0 + y
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # Điểm 8: (x0-y, y0-x) - Hoán đổi x,y và đối xứng cả hai trục
    sub t0, s1, s3               # t0 = y0 - x
    li t1, WIDTH
    mul t0, t0, t1
    sub t1, s0, s4               # t1 = x0 - y
    add t0, t0, t1
    slli t0, t0, 2
    add t0, s6, t0
    sw s2, 0(t0)
    
    # CẬP NHẬT DECISION PARAMETER CHO BƯỚC TIẾP THEO
    blt s5, zero, decision_negative
    
decision_positive:
    # Khi decision >= 0: di chuyển theo đường chéo (tăng x, giảm y)
    # Formula: decision += 4*(x-y) + 10
    sub t0, s3, s4               # t0 = x - y
    slli t0, t0, 2               # t0 = 4*(x-y) (shift left 2 = nhân 4)
    add s5, s5, t0               # decision += 4*(x-y)
    addi s5, s5, 10              # decision += 10
    addi s4, s4, -1              # y-- (di chuyển về phía trong)
    j decision_continue
    
decision_negative:
    # Khi decision < 0: chỉ di chuyển theo x (tăng x)
    # Formula: decision += 4*x + 6
    slli t0, s3, 2               # t0 = 4*x
    add s5, s5, t0               # decision += 4*x
    addi s5, s5, 6               # decision += 6
    j decision_continue
    
decision_continue:
    addi s3, s3, 1               # x++ (luôn tăng x mỗi bước)
    j circle_loop                # Tiếp tục vòng lặp


# KẾT THÚC THUẬT TOÁN VẼ HÌNH TRÒN - KHÔI PHỤC STACK

circle_end:
    # Khôi phục tất cả các register đã lưu từ stack theo thứ tự ngược lại
    lw ra, 28(sp)                # Khôi phục return address
    lw s0, 24(sp)                # Khôi phục s0
    lw s1, 20(sp)                # Khôi phục s1
    lw s2, 16(sp)                # Khôi phục s2
    lw s3, 12(sp)                # Khôi phục s3
    lw s4, 8(sp)                 # Khôi phục s4
    lw s5, 4(sp)                 # Khôi phục s5
    lw s6, 0(sp)                 # Khôi phục s6
    addi sp, sp, 32              # Giải phóng 32 bytes đã sử dụng trên stack
    jr ra                        # Return về hàm gọi


# 8: HÀM DELAY ĐỂ ĐIỀU CHỈNH TỐC ĐỘ ANIMATION
# Tạo độ trễ để làm chậm tốc độ di chuyển của hình tròn
# Nếu không có delay, hình tròn sẽ di chuyển quá nhanh
delay_loop:
    li t0, 100000                 # Số lần lặp để tạo delay (có thể điều chỉnh)
                                 # Giá trị càng lớn, delay càng lâu
delay_inner:
    addi t0, t0, -1              # Giảm counter
    bnez t0, delay_inner         # Lặp cho đến khi t0 = 0
    jr ra                        # Return về hàm gọi

# 9: HÀM THOÁT CHƯƠNG TRÌNH 
exit_program:
    # Xóa hình tròn cuối cùng bằng cách vẽ đè với màu đen
    la t0, current_x
    lw a0, 0(t0)
    la t0, current_y
    lw a1, 0(t0)             
    li a2, BLACK               
    jal paint_circle_at_position # Gọi hàm vẽ để xóa hình tròn
    
    # Gọi system call để thoát chương trình
    li a7, 10                
    ecall

