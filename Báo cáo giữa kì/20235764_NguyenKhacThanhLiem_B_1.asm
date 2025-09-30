.data
    prompt_a:     .asciz "Nhap so luong phan tu: "
    prompt_elem:  .asciz "Nhap phan tu: "
    inp_m:  	 .asciz "Nhap M: "
    inp_n:        .asciz "Nhap N: "
    err_msg:      .asciz "M phai nho hon N. Nhap lai!\n"
.text
main:
nhap_so_luong:
    li a7, 4
    la a0, prompt_a
    ecall

    li a7, 5    # Nhập số phần tử a
    ecall
    ble a0, zero, nhap_so_luong   # Nếu a < 0 thì nhập lại
    mv s0, a0    # s0 = a

    li t1, 4
    mul t1, s0, t1      
    sub sp, sp, t1	# cap phat vung nho cho stack
    mv s1, sp		# luu giu lai vi tri dau tien cua stack

    li t0, 0             # i = 0

nhap_loop:
    bge t0, s0, nhap_m_n   # nếu i >= a → thoát
    
    li a7, 4	# In "Nhap phan tu: "
    la a0, prompt_elem
    ecall

    li a7, 5	# Nhap mang
    ecall

    li t2, 4
    mul t3, t0, t2
    add t3, s1, t3
    sw a0, 0(t3) # Luu vào stack

    addi t0, t0, 1
    j nhap_loop
nhap_m_n:
    li a7, 4
    la a0, inp_m
    ecall

    li a7, 5
    ecall
    mv s2, a0       # s2 = M

    li a7, 4
    la a0, inp_n
    ecall

    li a7, 5
    ecall
    mv s3, a0       # s3 = N

    bge s2, s3, nhap_lai	#kiem tra neu M >= N thi nhap lai
    j tiep_tuc 

nhap_lai:
    li a7, 4
    la a0, err_msg
    ecall
    j nhap_m_n

tiep_tuc:
	li t0, 0 #dat lai gia tri i = 0
	li t4, 0 # t4 = count 
check:
	li t1, 4
	bge t0, s0, ket_thuc    # neu i >= a thi thoat
    	mul t5, t0, t1
    	add t5, s1, t5         # t5 = dia chi phan tu i
    	lw t6, 0(t5)           # t6 = A[i]
    	ble t6, s2, tiep       # neu t6 <= M thi bo qua
   	bge t6, s3, tiep       # neu t6 >= N thi bo qua
    	addi t4, t4, 1         # count++
tiep:
	addi t0,t0,1
	j check
ket_thuc:
    mul t1, s0, t1
    add sp, sp, t1 #giai phong vung bo nho da dung
    
    add a0, t4,  zero #in ket qua
    li a7, 1
    ecall

    li a7, 10
    ecall
