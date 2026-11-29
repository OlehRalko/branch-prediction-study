	.def	@feat.00;
	.scl	3;
	.type	0;
	.endef
	.globl	@feat.00
@feat.00 = 0
	.intel_syntax noprefix
	.file	"kernel.c"
	.def	kernel;
	.scl	2;
	.type	32;
	.endef
	.text
	.globl	kernel                          # -- Begin function kernel
	.p2align	4
kernel:                                 # @kernel
# %bb.0:
	test	edx, edx
	jle	.LBB0_1
# %bb.2:
	mov	r9d, edx
	xor	r10d, r10d
	cmp	edx, 4
	jae	.LBB0_4
# %bb.3:
	xor	edx, edx
	xor	eax, eax
	jmp	.LBB0_7
.LBB0_1:
	xor	eax, eax
	ret
.LBB0_4:
	mov	edx, r9d
	and	edx, 2147483644
	movd	xmm0, r8d
	pshufd	xmm0, xmm0, 0                   # xmm0 = xmm0[0,0,0,0]
	mov	eax, r9d
	shr	eax, 2
	and	eax, 536870911
	shl	rax, 4
	pxor	xmm1, xmm1
	xor	r11d, r11d
	pxor	xmm2, xmm2
	.p2align	4
.LBB0_5:                                # =>This Inner Loop Header: Depth=1
	movq	xmm3, qword ptr [rcx + r11]     # xmm3 = mem[0],zero
	movq	xmm4, qword ptr [rcx + r11 + 8] # xmm4 = mem[0],zero
	movdqa	xmm5, xmm0
	pcmpgtd	xmm5, xmm3
	pandn	xmm5, xmm3
	movdqa	xmm3, xmm0
	pcmpgtd	xmm3, xmm4
	pandn	xmm3, xmm4
	pxor	xmm4, xmm4
	pcmpgtd	xmm4, xmm5
	punpckldq	xmm5, xmm4              # xmm5 = xmm5[0],xmm4[0],xmm5[1],xmm4[1]
	paddq	xmm2, xmm5
	pxor	xmm4, xmm4
	pcmpgtd	xmm4, xmm3
	punpckldq	xmm3, xmm4              # xmm3 = xmm3[0],xmm4[0],xmm3[1],xmm4[1]
	paddq	xmm1, xmm3
	add	r11, 16
	cmp	rax, r11
	jne	.LBB0_5
# %bb.6:
	paddq	xmm1, xmm2
	pshufd	xmm0, xmm1, 238                 # xmm0 = xmm1[2,3,2,3]
	paddq	xmm0, xmm1
	movq	rax, xmm0
	cmp	edx, r9d
	je	.LBB0_8
	.p2align	4
.LBB0_7:                                # =>This Inner Loop Header: Depth=1
	mov	r11d, dword ptr [rcx + 4*rdx]
	cmp	r11d, r8d
	cmovl	r11d, r10d
	movsxd	r11, r11d
	add	rax, r11
	inc	rdx
	cmp	r9, rdx
	jne	.LBB0_7
.LBB0_8:
	ret
                                        # -- End function
	.section	.debug$S,"dr"
	.p2align	2, 0x0
	.long	4                               # Debug section magic
	.long	241
	.long	.Ltmp1-.Ltmp0                   # Subsection size
.Ltmp0:
	.short	.Ltmp3-.Ltmp2                   # Record length
.Ltmp2:
	.short	4353                            # Record kind: S_OBJNAME
	.long	0                               # Signature
	.byte	0                               # Object name
	.p2align	2, 0x0
.Ltmp3:
	.short	.Ltmp5-.Ltmp4                   # Record length
.Ltmp4:
	.short	4412                            # Record kind: S_COMPILE3
	.long	0                               # Flags and language
	.short	208                             # CPUType
	.short	23                              # Frontend version
	.short	1
	.short	6
	.short	0
	.short	23016                           # Backend version
	.short	0
	.short	0
	.short	0
	.asciz	"clang version 23.1.6 (https://github.com/llvm/llvm-project.git 5b10d2d74929eae78912771222c9855af97496f4)" # Null-terminated compiler version string
	.p2align	2, 0x0
.Ltmp5:
.Ltmp1:
	.p2align	2, 0x0
	.addrsig
