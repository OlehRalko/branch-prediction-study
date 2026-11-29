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
.seh_proc kernel
# %bb.0:
	sub	rsp, 32
	.seh_stackalloc 32
	.seh_endprologue
	mov	qword ptr [rsp + 24], rcx
	mov	dword ptr [rsp + 20], edx
	mov	dword ptr [rsp + 16], r8d
	mov	qword ptr [rsp + 8], 0
	mov	dword ptr [rsp + 4], 0
.LBB0_1:                                # =>This Inner Loop Header: Depth=1
	mov	eax, dword ptr [rsp + 4]
	cmp	eax, dword ptr [rsp + 20]
	jge	.LBB0_6
# %bb.2:                                #   in Loop: Header=BB0_1 Depth=1
	mov	rax, qword ptr [rsp + 24]
	movsxd	rcx, dword ptr [rsp + 4]
	mov	eax, dword ptr [rax + 4*rcx]
	cmp	eax, dword ptr [rsp + 16]
	jl	.LBB0_4
# %bb.3:                                #   in Loop: Header=BB0_1 Depth=1
	mov	rax, qword ptr [rsp + 24]
	movsxd	rcx, dword ptr [rsp + 4]
	movsxd	rax, dword ptr [rax + 4*rcx]
	add	rax, qword ptr [rsp + 8]
	mov	qword ptr [rsp + 8], rax
.LBB0_4:                                #   in Loop: Header=BB0_1 Depth=1
	jmp	.LBB0_5
.LBB0_5:                                #   in Loop: Header=BB0_1 Depth=1
	mov	eax, dword ptr [rsp + 4]
	add	eax, 1
	mov	dword ptr [rsp + 4], eax
	jmp	.LBB0_1
.LBB0_6:
	mov	rax, qword ptr [rsp + 8]
	.seh_startepilogue
	add	rsp, 32
	.seh_endepilogue
	ret
	.seh_endproc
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
