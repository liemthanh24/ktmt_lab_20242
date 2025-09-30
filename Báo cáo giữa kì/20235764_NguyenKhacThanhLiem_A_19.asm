.data
    result: .asciz "So nguyen to nho nhat lon hon N la:  "
.text
main:   
    li a7, 5	# nhap N
    ecall
    add t0, a0, zero
    li t1, 2     
    blt a0, t1, print_2 # Neu N < 2 thi in ra so 2 luon
    addi t0, t0, 1    # t0 = N + 1 (bat dau kiem tra tu N+1)  
kiem_tra_so_nguyen_to:
    li t2, 2          # t2 la so chia

check_loop:
    mul t3, t2, t2    
    bgt t3, t0, is_prime # neu sochia^2 > t1 => thoat vong lap, tim duoc so nguyen to thoa man

    rem t4, t0, t2    # tim so du khi chia t0 cho t2
    beqz t4, not_prime # neu so du bang 0 thi khong phai so nguyen to

    addi t2, t2, 1    # sochia
    j check_loop

is_prime:
	
    li a7, 4
    la a0, result
    ecall
    
    mv a0, t0 #in ket qua
    li a7, 1
    ecall

    li a7, 10 #exit
    ecall

not_prime:
    addi t0, t0, 1    # tang so bi chia len 1
    j kiem_tra_so_nguyen_to
print_2:
    # In thong bao
    li a7, 4
    la a0, result
    ecall

    # In so 2
    li a0, 2
    li a7, 1
    ecall

    # Thoat chuong trinh
    li a7, 10
    ecall

