# Does sorted data still run faster? Branch prediction and compiler optimisation

Reproducibility package for the paper *Does Sorted Data Still Run Faster? Branch Prediction and Compiler Optimisation on a Modern Processor* (Architecture of Computers, Student Research Challenge 2026/27, Vistula University).

The experiment times one C loop with a single if-statement on 14 inputs whose true/false results are controlled directly. The loop is compiled into 7 versions with GCC and Clang, and the generated assembly of every version is saved. The same experiment was run on four computers.

## Main results

| Machine | Processor | Cost of one wrong guess (ns, 95% range) | Slowdown, random vs predictable (branch kept) |
| --- | --- | --- | --- |
| A | Intel Core i7-12700K (desktop) | 5.4 (5.2-5.7) | 12.9x |
| B | Intel Core Ultra 5 225H (laptop) | 5.7 (5.6-5.8) | 13.2x |
| C | Intel Core Ultra 9 275HX (laptop) | 5.3 (5.2-5.4) | 13.2x |
| D | AMD Ryzen 7 4800H (laptop) | 5.9 (5.8-5.9) | 7.3x |

At -O2 and -O3 both compilers removed the if-statement (cmov or SIMD) on every machine, and the time no longer depended on the data. Full numbers: `analysis/machine_comparison.csv`.

## Repository layout

| Path | Contents |
| --- | --- |
| `kernel.c` | The measured loop, in its own file so its assembly can be read separately |
| `branch.c` | Input generation, true/false statistics, timing and CSV output (Windows) |
| `run.bat` | Extracts the compilers, builds all 7 versions, saves their assembly, records system information, runs all measurements |
| `analyze.py` | Summary statistics, cost-per-wrong-guess fit with bootstrap range, comparison table and figures |
| `requirements.txt` | Python packages used by `analyze.py` |
| `data/` | Raw measurements `results_machineX.csv`, system information `system_info_machineX.txt`, machine labels `machines.csv` |
| `asm/machineX/` | Generated assembly of the kernel for every version on every machine (identical on all four) |
| `figures/` | All figures (per machine and the four-machine comparison) |
| `analysis/` | Output of `analyze.py` |

## Versions

| Version | Flags |
| --- | --- |
| `gcc_O0`, `clang_O0` | `-O0` |
| `gcc_O2`, `clang_O2` | `-O2` |
| `gcc_O3`, `clang_O3` | `-O3` |
| `gcc_O2_keepbranch` | `-O2 -fno-if-conversion -fno-if-conversion2 -fno-tree-vectorize` |

All versions use `-std=c11` and the default x86-64 target (SSE2, no AVX). Compilers: GCC 16.2.0 (w64devkit 2.11.0) and Clang 23.1.6 (llvm-mingw 20261117).

## Inputs

| Pattern | Parameter | True/false results |
| --- | --- | --- |
| `bernoulli` | p = 0, 0.1, 0.25, 0.5, 0.75, 0.9, 1 | true independently with probability p |
| `alternating` | 0.5 | T, F, T, F, ... |
| `period4` | 0.75 | T, T, T, F repeated |
| `partial_random` | r = 0, 0.1, 0.25, 0.5, 1 | sorted values 0-255, a share r of positions replaced by random values |

Each array has 32,768 `int` values; the condition is true when the value is at least 128. Inputs come from a fixed-seed xorshift generator and are identical on every machine.

## Reproducing the measurements (64-bit Windows 10/11, x86-64)

1. Download the two portable toolchains:
   - `w64devkit-x64-2.11.0.7z.exe` from <https://github.com/skeeto/w64devkit/releases/tag/v2.11.0>
   - `llvm-mingw-20261117-ucrt-x86_64.zip` from <https://github.com/mstorsjo/llvm-mingw/releases/tag/20261117>
2. Extract both into a `tools` folder next to `run.bat`, so that these files exist:
   - `tools\w64devkit\bin\gcc.exe`
   - `tools\llvm-mingw-20261117-ucrt-x86_64\bin\x86_64-w64-mingw32-clang.exe`
3. Put the project folder outside OneDrive-synced folders (for example `C:\bench`), connect a laptop to power, choose the highest-performance power mode and close other programs.
4. Run `run.bat` and do not use the computer until it prints `DONE` (about 5-10 minutes).

If Windows blocks the compilers ("Device Guard" / Smart App Control), the computer's security settings do not allow unsigned programs; this has to be decided by the computer's owner.

Outputs: `results\results_<COMPUTERNAME>.csv`, `results\system_info_<COMPUTERNAME>.txt` and `asm\*.s`. Settings at the top of `run.bat`: `RUNS` (default 30), `REPS` (kernel calls per measurement, default 1000) and `CORE` (logical processor, default 2). Before publishing, replace the computer name with an anonymous label in the CSV and system-information files and add the label to `data/machines.csv`.

## CSV columns

| Column | Meaning |
| --- | --- |
| `machine` | anonymous machine label |
| `config` | version name |
| `compiler` | compiler version string |
| `core` | logical processor used |
| `pattern`, `param` | input pattern and its parameter |
| `taken_rate` | share of iterations in which the if-condition is true |
| `transitions` | number of iterations whose result differs from the previous one |
| `longest_run` | longest run of equal results |
| `run` | round number (1-30) |
| `ns_per_element` | measured time per loop iteration in nanoseconds |
| `checksum` | sum returned by the kernel (identical across versions and machines) |

## Analysis

```
pip install -r requirements.txt
python analyze.py data analysis
```

This writes `summary.csv`, `pattern_stats.csv`, `median_table.csv`, `penalty_fit.csv`, `machine_comparison.csv` and the figures into `analysis/`. The cost per wrong guess is the slope of a straight line through time per element against min(p, 1 - p) over all random-input runs; the 95% range comes from 2,000 bootstrap resamples (seed 42).

## Machines

| Label | Processor | Computer | Cores / threads | Power plan |
| --- | --- | --- | --- | --- |
| A | Intel Core i7-12700K | HP OMEN 40L desktop, 32 GB RAM | 12 / 20 | High performance |
| B | Intel Core Ultra 5 225H | ASUS Zenbook 14 laptop, 16 GB RAM | 14 / 14 | Balanced |
| C | Intel Core Ultra 9 275HX | MSI Crosshair 18 HX laptop, 32 GB RAM | 24 / 24 | Balanced |
| D | AMD Ryzen 7 4800H | ASUS ROG Strix G17 laptop, 16 GB RAM | 8 / 16 | Turbo (ASUS) |

All machines ran Windows 11; the laptops were connected to power.

## Limitations

- Only x86 processors with Windows were tested.
- Mispredictions were not counted with hardware counters; the cost per wrong guess is estimated from timing and is an upper estimate.
- Processor frequency and core type were not fixed. Machines A, B and C have fast and slow cores, and the core type the program ran on was not verified. Machines B and C showed occasional slow single measurements (2.7-3.6% of runs more than 20% above the median); results use medians.
- One small kernel and one version of each compiler.

## AI use

Generative AI (Claude, Anthropic) was used to help write the code, run the measurements on machine A, analyse the data and draft the paper. See the declaration in the paper.
