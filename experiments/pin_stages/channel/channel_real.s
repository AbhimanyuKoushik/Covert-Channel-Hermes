	.file	"channel_real.c"
	.text
	.type	M, @function
M:
.LFB0:
	.cfi_startproc
	pushq	%rbp
	.cfi_def_cfa_offset 16
	.cfi_offset 6, -16
	movq	%rsp, %rbp
	.cfi_def_cfa_register 6
	subq	$16, %rsp
	movq	%rdi, -8(%rbp)
	movq	%rsi, -16(%rbp)
	movq	-8(%rbp), %rax
	movq	-16(%rbp), %rsi
	movl	$0, %r9d
	movl	$-1, %r8d
	movl	$50, %ecx
	movl	$3, %edx
	movq	%rax, %rdi
	call	mmap@PLT
	leave
	.cfi_def_cfa 7, 8
	ret
	.cfi_endproc
.LFE0:
	.size	M, .-M
	.globl	main
	.type	main, @function
main:
.LFB1:
	.cfi_startproc
	endbr64
	pushq	%rbp
	.cfi_def_cfa_offset 16
	.cfi_offset 6, -16
	movq	%rsp, %rbp
	.cfi_def_cfa_register 6
	pushq	%rbx
	subq	$24, %rsp
	.cfi_offset 3, -24
	movl	$16777216, %esi
	movl	$536870912, %edi
	call	M
	movl	$16777216, %esi
	movl	$268435456, %edi
	call	M
	movl	$16777216, %esi
	movl	$1342177280, %edi
	call	M
	movl	$4096, %esi
	movl	$1879048192, %edi
	call	M
	movzbl	-17(%rbp), %eax
	movl	$1879050752, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536870977, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536875138, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536879299, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536883460, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536887621, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536891782, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536895943, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536900104, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536904265, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536908426, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536912587, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536916748, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536920909, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536925070, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536929231, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536933392, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536937553, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536941714, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536945875, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536950036, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536954197, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536958358, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536962519, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536966680, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536970841, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536975002, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536979163, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536983324, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536987485, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536991646, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536995807, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$536999968, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537004129, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537008290, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537012451, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537016612, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537020773, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537024934, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537029095, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537033256, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537037417, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537041578, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537045739, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537049900, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537054061, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537058222, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537062383, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537066544, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537070705, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537074866, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537079027, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537083188, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537087349, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537091510, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537095671, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537099832, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537103993, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537108154, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537112315, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
	movl	$537116476, %eax
	movzbl	(%rax), %eax
	movb	%al, -17(%rbp)
#APP
# 89 "channel_real.c" 1
	movabs $536870977, %r8
movabs $1879050752, %r10
movabs $268435521, %r11
mov $4, %ecx
.Lslot0:
  mov (%r8), %bl
mov $600, %edx
 .Ls1: dec %edx
 jnz .Ls1
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot0
movabs $536875138, %r8
movabs $1342181506, %r10
movabs $268439682, %r11
mov $4, %ecx
.Lslot1:
  mov (%r8), %bl
mov $600, %edx
 .Ls2: dec %edx
 jnz .Ls2
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot1
movabs $536879299, %r8
movabs $1879050752, %r10
movabs $268443843, %r11
mov $4, %ecx
.Lslot2:
  mov (%r8), %bl
mov $600, %edx
 .Ls3: dec %edx
 jnz .Ls3
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot2
movabs $536883460, %r8
movabs $1879050752, %r10
movabs $268448004, %r11
mov $4, %ecx
.Lslot3:
  mov (%r8), %bl
mov $600, %edx
 .Ls4: dec %edx
 jnz .Ls4
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot3
movabs $536887621, %r8
movabs $1342193989, %r10
movabs $268452165, %r11
mov $4, %ecx
.Lslot4:
  mov (%r8), %bl
mov $600, %edx
 .Ls5: dec %edx
 jnz .Ls5
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot4
movabs $536891782, %r8
movabs $1879050752, %r10
movabs $268456326, %r11
mov $4, %ecx
.Lslot5:
  mov (%r8), %bl
mov $600, %edx
 .Ls6: dec %edx
 jnz .Ls6
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot5
movabs $536895943, %r8
movabs $1879050752, %r10
movabs $268460487, %r11
mov $4, %ecx
.Lslot6:
  mov (%r8), %bl
mov $600, %edx
 .Ls7: dec %edx
 jnz .Ls7
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot6
movabs $536900104, %r8
movabs $1879050752, %r10
movabs $268464648, %r11
mov $4, %ecx
.Lslot7:
  mov (%r8), %bl
mov $600, %edx
 .Ls8: dec %edx
 jnz .Ls8
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot7
movabs $536904265, %r8
movabs $1879050752, %r10
movabs $268468809, %r11
mov $4, %ecx
.Lslot8:
  mov (%r8), %bl
mov $600, %edx
 .Ls9: dec %edx
 jnz .Ls9
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot8
movabs $536908426, %r8
movabs $1342214794, %r10
movabs $268472970, %r11
mov $4, %ecx
.Lslot9:
  mov (%r8), %bl
mov $600, %edx
 .Ls10: dec %edx
 jnz .Ls10
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot9
movabs $536912587, %r8
movabs $1342218955, %r10
movabs $268477131, %r11
mov $4, %ecx
.Lslot10:
  mov (%r8), %bl
mov $600, %edx
 .Ls11: dec %edx
 jnz .Ls11
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot10
movabs $536916748, %r8
movabs $1879050752, %r10
movabs $268481292, %r11
mov $4, %ecx
.Lslot11:
  mov (%r8), %bl
mov $600, %edx
 .Ls12: dec %edx
 jnz .Ls12
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot11
movabs $536920909, %r8
movabs $1879050752, %r10
movabs $268485453, %r11
mov $4, %ecx
.Lslot12:
  mov (%r8), %bl
mov $600, %edx
 .Ls13: dec %edx
 jnz .Ls13
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot12
movabs $536925070, %r8
movabs $1342231438, %r10
movabs $268489614, %r11
mov $4, %ecx
.Lslot13:
  mov (%r8), %bl
mov $600, %edx
 .Ls14: dec %edx
 jnz .Ls14
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot13
movabs $536929231, %r8
movabs $1879050752, %r10
movabs $268493775, %r11
mov $4, %ecx
.Lslot14:
  mov (%r8), %bl
mov $600, %edx
 .Ls15: dec %edx
 jnz .Ls15
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot14
movabs $536933392, %r8
movabs $1342239760, %r10
movabs $268497936, %r11
mov $4, %ecx
.Lslot15:
  mov (%r8), %bl
mov $600, %edx
 .Ls16: dec %edx
 jnz .Ls16
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot15
movabs $536937553, %r8
movabs $1879050752, %r10
movabs $268502097, %r11
mov $4, %ecx
.Lslot16:
  mov (%r8), %bl
mov $600, %edx
 .Ls17: dec %edx
 jnz .Ls17
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot16
movabs $536941714, %r8
movabs $1342248082, %r10
movabs $268506258, %r11
mov $4, %ecx
.Lslot17:
  mov (%r8), %bl
mov $600, %edx
 .Ls18: dec %edx
 jnz .Ls18
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot17
movabs $536945875, %r8
movabs $1342252243, %r10
movabs $268510419, %r11
mov $4, %ecx
.Lslot18:
  mov (%r8), %bl
mov $600, %edx
 .Ls19: dec %edx
 jnz .Ls19
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot18
movabs $536950036, %r8
movabs $1342256404, %r10
movabs $268514580, %r11
mov $4, %ecx
.Lslot19:
  mov (%r8), %bl
mov $600, %edx
 .Ls20: dec %edx
 jnz .Ls20
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot19
movabs $536954197, %r8
movabs $1879050752, %r10
movabs $268518741, %r11
mov $4, %ecx
.Lslot20:
  mov (%r8), %bl
mov $600, %edx
 .Ls21: dec %edx
 jnz .Ls21
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot20
movabs $536958358, %r8
movabs $1879050752, %r10
movabs $268522902, %r11
mov $4, %ecx
.Lslot21:
  mov (%r8), %bl
mov $600, %edx
 .Ls22: dec %edx
 jnz .Ls22
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot21
movabs $536962519, %r8
movabs $1342268887, %r10
movabs $268527063, %r11
mov $4, %ecx
.Lslot22:
  mov (%r8), %bl
mov $600, %edx
 .Ls23: dec %edx
 jnz .Ls23
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot22
movabs $536966680, %r8
movabs $1879050752, %r10
movabs $268531224, %r11
mov $4, %ecx
.Lslot23:
  mov (%r8), %bl
mov $600, %edx
 .Ls24: dec %edx
 jnz .Ls24
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot23
movabs $536970841, %r8
movabs $1879050752, %r10
movabs $268535385, %r11
mov $4, %ecx
.Lslot24:
  mov (%r8), %bl
mov $600, %edx
 .Ls25: dec %edx
 jnz .Ls25
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot24
movabs $536975002, %r8
movabs $1342281370, %r10
movabs $268539546, %r11
mov $4, %ecx
.Lslot25:
  mov (%r8), %bl
mov $600, %edx
 .Ls26: dec %edx
 jnz .Ls26
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot25
movabs $536979163, %r8
movabs $1342285531, %r10
movabs $268543707, %r11
mov $4, %ecx
.Lslot26:
  mov (%r8), %bl
mov $600, %edx
 .Ls27: dec %edx
 jnz .Ls27
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot26
movabs $536983324, %r8
movabs $1879050752, %r10
movabs $268547868, %r11
mov $4, %ecx
.Lslot27:
  mov (%r8), %bl
mov $600, %edx
 .Ls28: dec %edx
 jnz .Ls28
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot27
movabs $536987485, %r8
movabs $1342293853, %r10
movabs $268552029, %r11
mov $4, %ecx
.Lslot28:
  mov (%r8), %bl
mov $600, %edx
 .Ls29: dec %edx
 jnz .Ls29
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot28
movabs $536991646, %r8
movabs $1342298014, %r10
movabs $268556190, %r11
mov $4, %ecx
.Lslot29:
  mov (%r8), %bl
mov $600, %edx
 .Ls30: dec %edx
 jnz .Ls30
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot29
movabs $536995807, %r8
movabs $1879050752, %r10
movabs $268560351, %r11
mov $4, %ecx
.Lslot30:
  mov (%r8), %bl
mov $600, %edx
 .Ls31: dec %edx
 jnz .Ls31
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot30
movabs $536999968, %r8
movabs $1342306336, %r10
movabs $268564512, %r11
mov $4, %ecx
.Lslot31:
  mov (%r8), %bl
mov $600, %edx
 .Ls32: dec %edx
 jnz .Ls32
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot31
movabs $537004129, %r8
movabs $1879050752, %r10
movabs $268568673, %r11
mov $4, %ecx
.Lslot32:
  mov (%r8), %bl
mov $600, %edx
 .Ls33: dec %edx
 jnz .Ls33
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot32
movabs $537008290, %r8
movabs $1342314658, %r10
movabs $268572834, %r11
mov $4, %ecx
.Lslot33:
  mov (%r8), %bl
mov $600, %edx
 .Ls34: dec %edx
 jnz .Ls34
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot33
movabs $537012451, %r8
movabs $1342318819, %r10
movabs $268576995, %r11
mov $4, %ecx
.Lslot34:
  mov (%r8), %bl
mov $600, %edx
 .Ls35: dec %edx
 jnz .Ls35
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot34
movabs $537016612, %r8
movabs $1879050752, %r10
movabs $268581156, %r11
mov $4, %ecx
.Lslot35:
  mov (%r8), %bl
mov $600, %edx
 .Ls36: dec %edx
 jnz .Ls36
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot35
movabs $537020773, %r8
movabs $1879050752, %r10
movabs $268585317, %r11
mov $4, %ecx
.Lslot36:
  mov (%r8), %bl
mov $600, %edx
 .Ls37: dec %edx
 jnz .Ls37
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot36
movabs $537024934, %r8
movabs $1342331302, %r10
movabs $268589478, %r11
mov $4, %ecx
.Lslot37:
  mov (%r8), %bl
mov $600, %edx
 .Ls38: dec %edx
 jnz .Ls38
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot37
movabs $537029095, %r8
movabs $1879050752, %r10
movabs $268593639, %r11
mov $4, %ecx
.Lslot38:
  mov (%r8), %bl
mov $600, %edx
 .Ls39: dec %edx
 jnz .Ls39
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot38
movabs $537033256, %r8
movabs $1342339624, %r10
movabs $268597800, %r11
mov $4, %ecx
.Lslot39:
  mov (%r8), %bl
mov $600, %edx
 .Ls40: dec %edx
 jnz .Ls40
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot39
movabs $537037417, %r8
movabs $1879050752, %r10
movabs $268601961, %r11
mov $4, %ecx
.Lslot40:
  mov (%r8), %bl
mov $600, %edx
 .Ls41: dec %edx
 jnz .Ls41
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot40
movabs $537041578, %r8
movabs $1342347946, %r10
movabs $268606122, %r11
mov $4, %ecx
.Lslot41:
  mov (%r8), %bl
mov $600, %edx
 .Ls42: dec %edx
 jnz .Ls42
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot41
movabs $537045739, %r8
movabs $1342352107, %r10
movabs $268610283, %r11
mov $4, %ecx
.Lslot42:
  mov (%r8), %bl
mov $600, %edx
 .Ls43: dec %edx
 jnz .Ls43
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot42
movabs $537049900, %r8
movabs $1342356268, %r10
movabs $268614444, %r11
mov $4, %ecx
.Lslot43:
  mov (%r8), %bl
mov $600, %edx
 .Ls44: dec %edx
 jnz .Ls44
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot43
movabs $537054061, %r8
movabs $1879050752, %r10
movabs $268618605, %r11
mov $4, %ecx
.Lslot44:
  mov (%r8), %bl
mov $600, %edx
 .Ls45: dec %edx
 jnz .Ls45
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot44
movabs $537058222, %r8
movabs $1879050752, %r10
movabs $268622766, %r11
mov $4, %ecx
.Lslot45:
  mov (%r8), %bl
mov $600, %edx
 .Ls46: dec %edx
 jnz .Ls46
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot45
movabs $537062383, %r8
movabs $1342368751, %r10
movabs $268626927, %r11
mov $4, %ecx
.Lslot46:
  mov (%r8), %bl
mov $600, %edx
 .Ls47: dec %edx
 jnz .Ls47
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot46
movabs $537066544, %r8
movabs $1342372912, %r10
movabs $268631088, %r11
mov $4, %ecx
.Lslot47:
  mov (%r8), %bl
mov $600, %edx
 .Ls48: dec %edx
 jnz .Ls48
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot47
movabs $537070705, %r8
movabs $1879050752, %r10
movabs $268635249, %r11
mov $4, %ecx
.Lslot48:
  mov (%r8), %bl
mov $600, %edx
 .Ls49: dec %edx
 jnz .Ls49
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot48
movabs $537074866, %r8
movabs $1879050752, %r10
movabs $268639410, %r11
mov $4, %ecx
.Lslot49:
  mov (%r8), %bl
mov $600, %edx
 .Ls50: dec %edx
 jnz .Ls50
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot49
movabs $537079027, %r8
movabs $1342385395, %r10
movabs $268643571, %r11
mov $4, %ecx
.Lslot50:
  mov (%r8), %bl
mov $600, %edx
 .Ls51: dec %edx
 jnz .Ls51
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot50
movabs $537083188, %r8
movabs $1879050752, %r10
movabs $268647732, %r11
mov $4, %ecx
.Lslot51:
  mov (%r8), %bl
mov $600, %edx
 .Ls52: dec %edx
 jnz .Ls52
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot51
movabs $537087349, %r8
movabs $1879050752, %r10
movabs $268651893, %r11
mov $4, %ecx
.Lslot52:
  mov (%r8), %bl
mov $600, %edx
 .Ls53: dec %edx
 jnz .Ls53
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot52
movabs $537091510, %r8
movabs $1879050752, %r10
movabs $268656054, %r11
mov $4, %ecx
.Lslot53:
  mov (%r8), %bl
mov $600, %edx
 .Ls54: dec %edx
 jnz .Ls54
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot53
movabs $537095671, %r8
movabs $1879050752, %r10
movabs $268660215, %r11
mov $4, %ecx
.Lslot54:
  mov (%r8), %bl
mov $600, %edx
 .Ls55: dec %edx
 jnz .Ls55
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot54
movabs $537099832, %r8
movabs $1342406200, %r10
movabs $268664376, %r11
mov $4, %ecx
.Lslot55:
  mov (%r8), %bl
mov $600, %edx
 .Ls56: dec %edx
 jnz .Ls56
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot55
movabs $537103993, %r8
movabs $1879050752, %r10
movabs $268668537, %r11
mov $4, %ecx
.Lslot56:
  mov (%r8), %bl
mov $600, %edx
 .Ls57: dec %edx
 jnz .Ls57
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot56
movabs $537108154, %r8
movabs $1879050752, %r10
movabs $268672698, %r11
mov $4, %ecx
.Lslot57:
  mov (%r8), %bl
mov $600, %edx
 .Ls58: dec %edx
 jnz .Ls58
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot57
movabs $537112315, %r8
movabs $1879050752, %r10
movabs $268676859, %r11
mov $4, %ecx
.Lslot58:
  mov (%r8), %bl
mov $600, %edx
 .Ls59: dec %edx
 jnz .Ls59
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot58
movabs $537116476, %r8
movabs $1879050752, %r10
movabs $268681020, %r11
mov $4, %ecx
.Lslot59:
  mov (%r8), %bl
mov $600, %edx
 .Ls60: dec %edx
 jnz .Ls60
  dec %ecx
  cmp $2, %ecx
  cmove %r10, %r8
  cmp $1, %ecx
  cmove %r11, %r8
  test %ecx, %ecx
  jnz .Lslot59

# 0 "" 2
#NO_APP
	movl	$0, %eax
	movq	-8(%rbp), %rbx
	leave
	.cfi_def_cfa 7, 8
	ret
	.cfi_endproc
.LFE1:
	.size	main, .-main
	.ident	"GCC: (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0"
	.section	.note.GNU-stack,"",@progbits
	.section	.note.gnu.property,"a"
	.align 8
	.long	1f - 0f
	.long	4f - 1f
	.long	5
0:
	.string	"GNU"
1:
	.align 8
	.long	0xc0000002
	.long	3f - 2f
2:
	.long	0x3
3:
	.align 8
4:
