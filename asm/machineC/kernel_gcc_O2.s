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
	lea	r10, [rcx+rdx*4]
	xor	edx, edx
	.p2align 5
	.p2align 4
	.p2align 3
.L4:
	movsxd	rax, DWORD PTR [rcx]
	mov	r9, rax
	add	rax, rdx
	cmp	r8d, r9d
	cmovle	rdx, rax
	add	rcx, 4
	cmp	r10, rcx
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
