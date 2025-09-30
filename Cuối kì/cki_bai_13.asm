.data 0x10040000
.eqv IN_ADDRESS_HEXA_KEYBOARD  0xFFFF0012   #Dia chi ban phim
.eqv OUT_ADDRESS_HEXA_KEYBOARD 0xFFFF0014

# Ma mau
.eqv RED            0x00FF0000
.eqv GREEN          0x0000FF00
.eqv BLUE           0x000000FF
.eqv YELLOW         0x00FFFF00
.eqv DARK_RED       0x00800000
.eqv DARK_GREEN     0x00008000
.eqv DARK_BLUE      0x00000080
.eqv DARK_YELLOW    0x00808000

.eqv key_1          0x00000021  # Mau 0 (RED)
.eqv key_2          0x00000041  # Mau 1 (GREEN)
.eqv key_3          0xFFFFFF81  # Mau 2 (BLUE)
.eqv key_4          0x00000012  # Mau 3 (YELLOW)

# Mang luu gia tri
color_table:
    .word RED, GREEN, BLUE, YELLOW
dark_color_table:
    .word DARK_RED, DARK_GREEN, DARK_BLUE, DARK_YELLOW
position_table:
    .word 0x10010000, 0x10010004, 0x10010008, 0x1001000C

# Mang luu chuoi random
sequence_array:
    .space 120          # Toi da 30 move

#Msg
game_over_msg:
    .asciz "\n--- GAME OVER ---\n"
msg_result:
    .asciz "Diem cua ban: "

.text
.main
main:
    li   t0, 1           # t0 la current length, bat dau bang 1
    
    # to 4 mau toi cho man hinh
    li   a0, 0x10010000
    la   t2, dark_color_table
    lw   t3, 0(t2)
    sw   t3, 0(a0)
    lw   t3, 4(t2)
    sw   t3, 4(a0)
    lw   t3, 8(t2)
    sw   t3, 8(a0)
    lw   t3, 12(t2)
    sw   t3, 12(a0)

game_loop:
    li   t1, 0           # Reset chi so nhap

    # random 0-3 moi vong, luu vao sequence_array
    li   a0, 0
    li   a1, 4
    li   a7, 42
    ecall
    
    la   t4, sequence_array
    slli t5, t0, 2       # offset = length * 4
    addi t5, t5, -4      # index(length - 1)
    add  t6, t4, t5
    sw   a0, 0(t6)       # luu vao cuoi chuoi

# hien thi chuoi bang cach nhay den
    li   t2, 0           # i = 0
show_loop: # nhay den theo chuoi da sinh tu ham random o tren
    la   t4, sequence_array
    slli t5, t2, 2       # offset = i*4
    add  t6, t4, t5
    lw   s7, 0(t6)       # s7 = sequence[i] (lay chi so mau)

    la   t4, position_table
    slli t5, s7, 2
    add  t6, t4, t5
    lw   t3, 0(t6)       # t3 = dia chi pixel can ve

    la   t4, color_table # lay mau sang
    slli t5, s7, 2
    add  t6, t4, t5
    lw   t1, 0(t6)
    sw   t1, 0(t3)       # bat den
    jal  ra, delay

    la   t4, dark_color_table # lay mau toi
    slli t5, s7, 2
    add  t6, t4, t5
    lw   t1, 0(t6)
    sw   t1, 0(t3)       # tat den
    jal  ra, delay

    addi t2, t2, 1
    blt  t2, t0, show_loop # i<lenght -> lap lai

    # Bat dau nhap chuoi
    li   t2, 0           # t2 = so phim nhap dung
collect_next_key:
    jal  ra, wait_key    # lay ma phim 
    mv   t1, a0          # t1 = ma phim nhap vao

    # Chuyen ma phim -> chi so (0-3)
    li   t4, key_1
    beq  t1, t4, key0_map
    li   t4, key_2
    beq  t1, t4, key1_map
    li   t4, key_3
    beq  t1, t4, key2_map
    li   t4, key_4
    beq  t1, t4, key3_map
    j    collect_next_key # phim khong hop le, bo qua

key0_map:
    li t1, 0
    j store_and_check_key
key1_map:
    li t1, 1
    j store_and_check_key
key2_map:
    li t1, 2
    j store_and_check_key
key3_map:
    li t1, 3
store_and_check_key:
    # t1: phim da chuyen doi (0-3)
    # t2: chi so phim can kiem tra (phim so 1, 2,..)
    # t0: current lenght cua chuoi

    # lay gia tri tu chuoi de kiem tra
    la   t4, sequence_array
    slli t5, t2, 2
    add  t6, t4, t5
    lw   t3, 0(t6)       # t3 = gia tri tai vi tri t2

    # so sanh
    bne  t1, t3, game_over #sai -> Game Over

    # Dung -> tang so phim neu so phim < current lenght
    addi t2, t2, 1  
    # tien trinh t2/t0
    addi sp, sp, -8
    sw   a0, 0(sp)
    sw   t0, 4(sp)
    mv   a0, t2
    li   a7, 1
    ecall
    li   a0, '/'
    li   a7, 11
    ecall
    lw   a0, 4(sp)
    li   a7, 1
    ecall
    li   a0, ' '
    li   a7, 11
    ecall
    lw   t0, 4(sp)
    lw   a0, 0(sp)
    addi sp, sp, 8
    
    # Kiem tra xem du chua
    blt  t2, t0, collect_next_key

    # Nhap dung het -> luot tiep theo
    li   a0, '\n'       
    li   a7, 11
    ecall
    addi t0, t0, 1       # lenght + 1
    j    game_loop

# game over
game_over:
    la   a0, game_over_msg
    li   a7, 4
    ecall
    la   a0, msg_result
    li   a7, 4
    ecall

    addi a0, t0, -1      # Score = length - 1
    li   a7, 1
    ecall
    li   a7, 10         
    ecall

# Cac ham con
# Ham cho nguoi dung nhan phim va phan hoi bang den
# Output: a0 = ma phim
wait_key:
    addi sp, sp, -28     
    sw   ra, 0(sp)
    sw   t0, 4(sp)
    sw   t1, 8(sp)
    sw   t2, 12(sp)
    sw   t3, 16(sp)
    sw   t4, 20(sp)
    sw   t5, 24(sp)

polling_loop: #bat dau quet tung hang cua ban phim hex
    li   t3, 0           # chi so hang
    li   t4, 1           # row_select_value
scan_rows_loop:
    li   t5, IN_ADDRESS_HEXA_KEYBOARD
    sb   t4, 0(t5)       # Chon hang
    li   t5, OUT_ADDRESS_HEXA_KEYBOARD
    lb   t0, 0(t5)      # Kiem tra hang co nut duoc nhan khong
    bnez t0, key_pressed_action # Xu ly neu co phim nhan

    slli t4, t4, 1
    addi t3, t3, 1
    li   t5, 4
    blt  t3, t5, scan_rows_loop
    j    polling_loop

key_pressed_action:
    # Nhay den phim duoc nhan
    mv   t1, t0 # sao chep phim vua nhan vao t1
    li   t2, key_1
    beq  t1, t2, key0_for_flash
    li   t2, key_2
    beq  t1, t2, key1_for_flash
    li   t2, key_3
    beq  t1, t2, key2_for_flash
    li   t2, key_4
    beq  t1, t2, key3_for_flash
    j    after_flash_logic

key0_for_flash:
    li t1, 0
    j do_the_flash
key1_for_flash:
    li t1, 1
    j do_the_flash
key2_for_flash:
    li t1, 2
    j do_the_flash
key3_for_flash:
    li t1, 3

do_the_flash:
    mv   a0, t1
    jal  ra, flash_light

after_flash_logic:
    # Cho nguoi dung nha phim
wait_release:
    li   t5, IN_ADDRESS_HEXA_KEYBOARD
    sb   t4, 0(t5)       # Quet lai hang vua co phim nhan
    li   t5, OUT_ADDRESS_HEXA_KEYBOARD
    lb   t1, 0(t5)
    bnez t1, wait_release# Lap lai neu phim chua duoc nha

    mv   a0, t0          # Tra ve ma phim trong t0
    
    # khoi phuc thanh ghi
    lw   ra, 0(sp)
    lw   t0, 4(sp)
    lw   t1, 8(sp)
    lw   t2, 12(sp)
    lw   t3, 16(sp)
    lw   t4, 20(sp)
    lw   t5, 24(sp)
    addi sp, sp, 28
    ret #quay ve collect_next_key

# Ham nhay den khi nguoi dung nhap
# Input: a0 = chi so mau (0-3)
flash_light:
    addi sp, sp, -20
    sw   ra, 0(sp)
    sw   t1, 4(sp)
    sw   t2, 8(sp)
    sw   t3, 12(sp)
    sw   t4, 16(sp)

    mv   t1, a0          # t1 = chi so mau
    
    # t2 = dia chi pixel
    la   t2, position_table
    slli t3, t1, 2
    add  t4, t2, t3
    lw   t2, 0(t4)
    
    # t3 = mau sang
    la   t3, color_table
    slli t4, t1, 2
    add  t4, t3, t4
    lw   t3, 0(t4)
    
    # t4 = mau toi
    la   t4, dark_color_table
    slli t1, t1, 2
    add  t1, t4, t1
    lw   t4, 0(t1)

    sw   t3, 0(t2)       # bat den
    jal  ra, delay
    sw   t4, 0(t2)       # tat den

    lw   ra, 0(sp)
    lw   t1, 4(sp)
    lw   t2, 8(sp)
    lw   t3, 12(sp)
    lw   t4, 16(sp)
    addi sp, sp, 20
    ret

# Ham delay giua cac lan hien thi
delay:
    li   a0, 200        
    li   a7, 32
    ecall
    ret
