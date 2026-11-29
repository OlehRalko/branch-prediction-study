	.file	"kernel.c"
	.intel_syntax noprefix
	.text
	.p2align 4
	.globl	"kernel"
	.def	"kernel";	.scl	2;	.type	32;	.endef
	.seh_proc	"kernel"
"kernel":
	sub	rsp, 56
	.seh_stackalloc	56
	movaps	XMMWORD PTR [rsp], xmm6
	.seh_savexmm	xmm6, 0
	movaps	XMMWORD PTR 16[rsp], xmm7
	.seh_savexmm	xmm7, 16
	movaps	XMMWORD PTR 32[rsp], xmm8
	.seh_savexmm	xmm8, 32
	.seh_endprologue
	mov	r10, rcx
	mov	r9d, edx
	test	edx, edx
	jle	.L9
	lea	eax, -1[rdx]
	cmp	eax, 2
	jbe	.L10
	mov	ecx, edx
	movd	xmm2, r8d
	pxor	xmm7, xmm7
	mov	rax, r10
	shr	ecx, 2
	pshufd	xmm8, xmm2, 0
	movdqa	xmm2, xmm7
	mov	edx, ecx
	sal	rdx, 4
	add	rdx, r10
	.p2align 4
	.p2align 3
.L4:
	movdqu	xmm0, XMMWORD PTR [rax]
	movdqa	xmm1, xmm8
	add	rax, 16
	pcmpgtd	xmm1, xmm0
	movdqa	xmm4, xmm0
	movdqa	xmm3, xmm0
	psrad	xmm4, 31
	punpckldq	xmm3, xmm4
	punpckhdq	xmm0, xmm4
	pcmpeqd	xmm1, xmm7
	movdqa	xmm5, xmm1
	movdqa	xmm6, xmm1
	psrad	xmm5, 31
	punpckldq	xmm6, xmm5
	punpckhdq	xmm1, xmm5
	pand	xmm3, xmm6
	pand	xmm0, xmm1
	paddq	xmm2, xmm3
	paddq	xmm2, xmm0
	cmp	rax, rdx
	jne	.L4
	movdqa	xmm0, xmm2
	lea	edx, 0[0+rcx*4]
	psrldq	xmm0, 8
	paddq	xmm2, xmm0
	movq	rax, xmm2
	cmp	r9d, edx
	je	.L1
.L3:
	mov	r11d, edx
	movsxd	rcx, DWORD PTR [r10+r11*4]
	add	rcx, rax
	cmp	DWORD PTR [r10+r11*4], r8d
	cmovge	rax, rcx
	lea	ecx, 1[rdx]
	cmp	r9d, ecx
	jle	.L1
	movsxd	rcx, DWORD PTR 4[r10+r11*4]
	add	rcx, rax
	cmp	r8d, DWORD PTR 4[r10+r11*4]
	cmovle	rax, rcx
	add	edx, 2
	cmp	r9d, edx
	jle	.L1
	movsxd	rdx, DWORD PTR 8[r10+r11*4]
	mov	rcx, rdx
	add	rdx, rax
	cmp	r8d, ecx
	cmovle	rax, rdx
.L1:
	movaps	xmm6, XMMWORD PTR [rsp]
	movaps	xmm7, XMMWORD PTR 16[rsp]
	movaps	xmm8, XMMWORD PTR 32[rsp]
	add	rsp, 56
	ret
	.p2align 4,,10
	.p2align 3
.L9:
	xor	eax, eax
	jmp	.L1
.L10:
	xor	edx, edx
	xor	eax, eax
	jmp	.L3
	.seh_endproc
	.ident	"GCC: (GNU) 16.2.0"
