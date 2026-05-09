	.data
	.text
	.globl main

main:
	addiu	$sp, $sp, -12
	sw	$fp, 8($sp)
	sw	$ra, 4($sp)
	addiu	$fp, $sp, 12
_L0:
	lw	$t0, -12($fp)
	li	$t1, 10
	slt	$t2, $t0, $t1
	beq	$t2, $zero, _L1
	lw	$t0, -12($fp)
	li	$t1, 1
	add	$t2, $t0, $t1
	sw	$t2, -12($fp)
	j	_L0
_L1:
main_end:
	lw	$ra, -8($fp)
	lw	$fp, -4($fp)
	addiu	$sp, $sp, 12
	li	$v0, 10
	syscall
