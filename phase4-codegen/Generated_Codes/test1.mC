	.data
	.text
	.globl main

main:
	addiu	$sp, $sp, -16
	sw	$fp, 12($sp)
	sw	$ra, 8($sp)
	addiu	$fp, $sp, 16
	li	$t0, 12
	sw	$t0, -16($fp)
	lw	$t0, -16($fp)
	li	$t1, 10
	add	$t2, $t0, $t1
	sw	$t2, -16($fp)
	li	$t0, 99
	sw	$t0, -12($fp)
main_end:
	lw	$ra, -8($fp)
	lw	$fp, -4($fp)
	addiu	$sp, $sp, 16
	li	$v0, 10
	syscall
