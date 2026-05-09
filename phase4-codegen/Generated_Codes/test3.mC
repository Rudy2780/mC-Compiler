	.data
	.text
	.globl main

main:
	addiu	$sp, $sp, -72
	sw	$fp, 68($sp)
	sw	$ra, 64($sp)
	addiu	$fp, $sp, 72
	li	$t0, 15
	li	$t1, 5
	sll	$t2, $t1, 2
	addiu	$t3, $fp, -68
	addu	$t2, $t3, $t2
	sw	$t0, 0($t2)
	li	$t0, 10
	li	$t1, 0
	sll	$t2, $t1, 2
	addiu	$t3, $fp, -28
	addu	$t2, $t3, $t2
	sw	$t0, 0($t2)
	li	$t0, 5
	sll	$t1, $t0, 2
	addiu	$t2, $fp, -68
	addu	$t1, $t2, $t1
	lw	$t1, 0($t1)
	li	$t3, 0
	sll	$t4, $t3, 2
	addiu	$t5, $fp, -28
	addu	$t4, $t5, $t4
	lw	$t4, 0($t4)
	add	$t6, $t1, $t4
	sw	$t6, -72($fp)
main_end:
	lw	$ra, -8($fp)
	lw	$fp, -4($fp)
	addiu	$sp, $sp, 72
	li	$v0, 10
	syscall
