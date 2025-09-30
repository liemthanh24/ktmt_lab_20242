.data
    prompt: .asciz "Nhap xau: "
    input: .space 200 #vung bo nho de luu input
    current: .space 200	#vung bo nho de luu tu dang xet
    result: .space 200	#vung bo nho de luu ket qua
.text
main:
    li a7, 4
    la a0, prompt
    ecall
    li a7, 8 #doc du lieu tu ban phim
    la a0, input #lay dia chi cua input roi luu vao thanh ghi a0
    li a1, 200
    ecall

    la s0, input        # Con tro duyet input
    la s1, current      # Buffer tu hien tai
    la s2, result       # Buffer luu ket qua
    li s3, 0            # Do dai tu hien tai
    li s4, 0            # Do dai max
    li s5, 0            # Offset trong result ( offset dai dien cho vi tri hien tai can ghi vao trong thanh nho)

process:
    lb t0, 0(s0)        # Load ky tu va luu vao t0
    beqz t0, end        # Ket thuc neu null
    li t1, ' '
    beq t0, t1, handle_word  # xu li khi gap ' '
    li t6, '\n'
    beq t0, t6 ,handle_word # xu li khi gap '\n'

    #Luu ki tu vao current
    add t2, s1, s3 #tim vi tri tiep theo co the luu ki tu vao
    sb t0, 0(t2) # luu ki tu t0 vao dia chi t2
    addi s3, s3, 1 # tang do dai xau hien tai len 1 don vi
    addi s0, s0, 1 # dich con tro s0 sang ki tu ke tiep
    j process

handle_word:
    # bo qua neu do dai = 0
    beqz s3, next_char

    # sa sanh do dai
    blt s3, s4, next_word  # Nho hon thi bo qua
    bgt s3, s4, new_max    # Lon hon thi reset ket qua

    # Neu bang do dai max
    # Them space truoc tu (tru tu dau tien)
    beqz s5, append_word #kiem tra xem co phai tu dau tien khong, vi s5 la offset nen neu s5 == 0 thi la tu dau tien
    li t0, ' '
    add t1, s2, s5 # t1 la dia chi tiep sau result hien tai
    sb t0, 0(t1) # them dau space vao sau result
    addi s5, s5, 1 #tang offset len 1

append_word:
    # Copy tu current vao result
    li t2, 0 # chi so i
copy_loop:
    bge t2, s3, next_word # i > currentLength thi next_word
    add t3, s1, t2 # t3 : dia chi ki tu hien tai ( s1 + i)
    lb t4, 0(t3) # t4 luu ki tu hien tai
    add t5, s2, s5 #dia chi ket thuc tu hien tai
    sb t4, 0(t5) # tai len vi tri tiep theo trong result
    addi s5, s5, 1 # tang offset len 1
    addi t2, t2, 1 # tang chi so i len 1
    j copy_loop

new_max:
    # Cap nhat max moi
    mv s4, s3
    li s5, 0 #reset offset = 0 <=> ghi de result <=> xoa noi dung cu
    j append_word

next_word:
    li s3, 0 # currentLength = 0

next_char: 
    addi s0, s0, 1 # neu gap ' ' thi dich con tro sang phai 1 don vi
    j process

end:
    bnez s3, handle_word #xu li tu cuoi cung

    add t0, s2, s5
    sb zero, 0(t0) # them ki tu null(\0) de danh dau chuoi ket thuc

    li a7, 4  # In ket qua
    la a0, result
    ecall
    
    li a7, 10 #ket thuc chuong trinh
    ecall
