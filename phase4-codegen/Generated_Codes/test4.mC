	.data
	.text
	.globl main

main:
	addiu	$sp, $sp, -12
	sw	$fp, 8($sp)
	sw	$ra, 4($sp)
	addiu	$fp, $sp, 12
	li	$t0, 10
	li	$t1, 15
	slt	$t2, $t0, $t1
	beq	$t2, $zero, _L0
	li	$t0, 0
	sw	$t0, -12($fp)
	j	_L1
_L0:
	li	$t0, 5
	sw	$t0, -12($fp)
_L1:
main_end:
	lw	$ra, -8($fp)
	lw	$fp, -4($fp)
	addiu	$sp, $sp, 12
	li	$v0, 10
	syscall
