	.data
	.text
	.globl main

main:
	addiu	$sp, $sp, -12
	sw	$fp, 8($sp)
	sw	$ra, 4($sp)
	addiu	$fp, $sp, 12
	li	$t0, 2
	li	$t1, 3
	li	$t2, 5
	mul	$t3, $t1, $t2
	li	$t4, 7
	div	$t3, $t4
	mflo	$t5
	add	$t6, $t0, $t5
	sw	$t6, -12($fp)
	lw	$t0, -12($fp)
	li	$t1, 1
	add	$t2, $t0, $t1
	sw	$t2, -12($fp)
main_end:
	lw	$ra, -8($fp)
	lw	$fp, -4($fp)
	addiu	$sp, $sp, 12
	li	$v0, 10
	syscall
