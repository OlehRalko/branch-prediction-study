	.file	"kernel.c"
	.intel_syntax noprefix
	.text
	.p2align 4
	.globl	"kernel"
	.def	"kernel";	.scl	2;	.type	32;	.endef
	.seh_proc	"kernel"
"kernel":
	.seh_endprologue
	test	edx, edx
	jle	.L5
	mov	edx, edx
	lea	r9, [rcx+rdx*4]
	xor	edx, edx
	.p2align 5
	.p2align 4
	.p2align 3
.L4:
	movsxd	rax, DWORD PTR [rcx]
	cmp	eax, r8d
	jl	.L3
	add	rdx, rax
.L3:
	add	rcx, 4
	cmp	rcx, r9
	jne	.L4
	mov	rax, rdx
	ret
	.p2align 4,,10
	.p2align 3
.L5:
	xor	edx, edx
	mov	rax, rdx
	ret
	.seh_endproc
	.ident	"GCC: (GNU) 16.2.0"
