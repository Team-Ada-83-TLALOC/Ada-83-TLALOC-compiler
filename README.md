<p align="center">
  <img src="tlaloc_logo.png" alt="logo" width="300">
</p>

# TLALOC - Ada 83 Compiler

TLALOC is a full Ada 83 compiler, itself written in Ada 83, autohosted, whose aim is preserving the original Ada heritage by implementing the full MIL-STD standard using modern development tools.

**Preserving the legacy of Ada 83 (MIL-STD-1815A-1983)**

<p align="center">
<a href="quickstart.pdf">Quick Start</a>
</p>

---

## Why Ada 83 Matters

Ada 83 powered some of the most critical systems in computing history:

- **Aerospace**: Ariane 5 launcher, space missions
- **Aviation**: Boeing 777 flight control systems
- **Defense**: Military embedded systems worldwide
- **Industrial**: Real-time control systems


---

## Intended Features

- **Full Ada 83 Compliance**: Implements MIL-STD-1815A-1983 standard
- **DIANA 86 Representation**: Descriptive Intermediate Attributed Notation for Ada
- **Self Hosted**: Compiles and builts itself
- **Modern Bootstrap Toolchain**: Initially built with GNAT 13.3.0, can generate text FASM assembly or direct code for 3 processor types.
- **Separate Compilation**: Full library management with `.DCL`, `.BDY`, `.SUB` files
- **Debug-Friendly**: Multiple well separated compilation phases with inspection options
- **Portable Stack Machine Backend**: LLIR (Low Level Intermediate Representation) with code generation for x86-64/Linux, AArch64/Linux, risc-V64/Linux, and ARMv6/Linux (32 bits, profile without LONG_INTEGER).

---

## Architecture

```
Source Code (.ada)
        ↓
   [PAR_PHASE]  ──→  Lexical & Syntax Analysis
        ↓
   [LIB_PHASE]  ──→  Library & Dependencies
        ↓
   [SEM_PHASE]  ──→  Semantic Analysis (65% of compiler)
        ↓
   [EXPANDER]   ──→  LLIR/FASM Generation  ─────────────→  TARGET_CODE or FASM (fasmg)
        ↓                                                     ↓      
   [WRITE_LIB]  ──→  Library Output (.DCL/.BDY/.SUB)          ELF 64 Executable
```

### Key Components

| Module | Lines | Role |
|--------|-------|------|
| **SEM_PHASE** | 22,193 | Semantic analysis (28 subunits) |
| **EXPANDER** | 5,971 | Code generation to FASM LLIR stack machine |
| **PAR_PHASE** | 1,924 | Lexical and syntactic analysis |
| **LIB_PHASE** | 1,230 | Library and dependency management |
| **IDL** | 2,123 | DIANA graph management |

---

## Quick Start

Please read [quickstart.pdf](quickstart.pdf) 


---

## DIANA: The Heart of TLALOC

**DIANA** (Descriptive Intermediate Attributed Notation for Ada) is a standardized graph-based intermediate representation for Ada programs.

- **Nodes**: Represent language constructs (declarations, expressions, statements)
- **Attributes**: Semantic information attached to nodes
- **Graph Structure**: Captures program structure and dependencies
- **Storage**: Binary format in `ADA__LIB/$$$.TMP` during compilation

DIANA enables:
- Clear separation of compiler phases
- Easy debugging with `PRETTY_DIANA` tool
- Standardized intermediate format for Ada tools

---

## Project Structure

```
Ada83_TLALOC/
├── src/
│   ├── ada_comp/          # Main compiler driver
│   ├── cli/               # CLI parsing and command definition
│   ├── par_phase/         # Parsing (LEX, GRMR_OPS, GRMR_TBL)
│   ├── sem_phase/         # Semantic analysis (28 subunits!)
│   ├── expander/          # LLIR generation
│   ├── pretty/            # DIANA pretty-printer
│   ├── target_code/      # Code generation (X86, arm, riscv
│   └── communs/           # Shared utilities (IDL management)
├── bin/
│   └── idl_tools/         # DIANA node definitions
└── projects/              # Example Ada 83 programs
```

---

## Technical Details

### Target Platform
- **OS**: Linux (Ubuntu 24.04+)
- **Processors**: x86-64, arm AArch64, RISC-V64, arm 32 bits from ARMv6 on (Raspberry Pi B+)
- **Assembler**: fasmg (Flat Assembler) or TLALOC.TARGET_CODE
- **Output**: ELF 64 Linux executables
- **tested SBC**:

   Orange Pi 3B with armbian

   Starfive Visionfive 2 with Debian


### Compilation Statistics
- **Total code**: 34,344 lines
- **Number of files**: 85
- **Largest module**: SEM_PHASE (64.6% of codebase)
- **Frontend/Backend ratio**: 4.8:1 (typical for research compilers)

### Ada 83 Specifics
- Full separate compilation model
- Generic units and instantiation
- Tasking (concurrent programming)
- Representation clauses
- ❌ No Ada 95+ features (no child packages, protected types, etc.)

---

## Documentation

- **[Ada 83 Memory Wiki](https://ada83.org/wiki/)**: Language reference and tutorials
- **[Project Documentation](docs/)**: Compiler internals and architecture
- **[MIL-STD-1815A-1983](https://ada83.org/)**: Official Ada 83 standard (~270 pages)

### Key Documents
- `structure_TLALOC_compiler.md`: Module-by-module breakdown
- `RESUME_ANALYSE_TLALOC.txt`: Statistical analysis and metrics
- `doc_mise_en_place.md`: Project organization and setup

---

## Contributing

TLALOC is a heritage preservation project. Contributions are welcome!

### Areas for Contribution
- **Testing**: Ada 83 validation suite
- **Documentation**: User guides, tutorials
- **Bug fixes**: Compiler issues
- **Features**: Optimization passes, better diagnostics
- **Education**: Teaching materials for compiler construction

**Note**: TLALOC targets Ada 83 only. Please do not submit features from later Ada standards (Ada 95, 2005, 2012, 2022).

---

## Educational Value

TLALOC serves as an excellent resource for:
- **Compiler Construction**: Clear phase separation, well-documented passes
- **Programming Language Theory**: Ada's type system, generics, tasking
- **Software Archaeology**: Understanding 1980s compiler technology
- **Formal Methods**: Ada's design-by-contract philosophy

### Code Quality
- **Modular Design**: 99 well-organized files
- **Clear Responsibilities**: Each subunit has a focused purpose
- **Extensive Comments**: Comprehensive inline documentation
- **Research-Grade**: Academic-quality implementation

---

## Related Resources

- **[Ada 83 Official Site](https://ada83.org/)**: Language resources and community
- **[Framagit Mirror](https://framagit.org/VMo/ada-83-compiler-tools)**: Alternative repository
- **[Ada Information Clearinghouse](http://www.adaic.org/)**: Historical Ada information
- **[Ada 83 LRM](https://ada83.org/wiki/)**: Language Reference Manual

---

## Historical Context

Ada 83 was developed by the U.S. Department of Defense in the early 1980s to address the "software crisis" in embedded systems. Named after Augusta Ada Lovelace, the world's first programmer, Ada introduced revolutionary concepts:

- **Strong Typing**: Catch errors at compile-time
- **Generics**: Reusable, type-safe templates
- **Tasking**: Built-in concurrent programming
- **Packages**: Modular program organization
- **Exceptions**: Structured error handling

TLALOC preserves this heritage by providing a working implementation of the original 1983 standard.

---

## Project Status

**Current State**: Functional experimental bootstrapped compiler self hosted (compiles itself to executable).

- Parsing and lexical analysis complete
- Semantic analysis fully implemented
- LLIR code generation to FASM working
- Library management operational
- Auto compilation of all system ok (gnat not necessary anymore)
- Ongoing: Bug fixes and validation
- Ongoing: Documentation improvements

---

## 🙏 Acknowledgments

- **Vincent Morin**: Project maintainer and primary developer
- **Jelle Hermsen**: Ada 83 Memory website collaboration
- **Ada Community**: For keeping the Ada legacy alive
- **Historical Compilers**: DEC Ada, Verdix Ada, Alsys Adaworld, Ada/Ed, Ada-minus - inspirations for this work
- **Starter Compiler**: GNAT with -gnat83 flag

---

## Contact & Community

- **Website**: [https://ada83.org](https://ada83.org)

Repository
- **GitHub**: [https://https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler](https://https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler)

---

## License


TLALOC/Ada 83 uses SPDX license identifiers in its maintained source files.

The compiler sources and runtime are licensed under GPL-3.0-or-later, with the
GCC Runtime Library Exception 3.1 where applicable.

The development repository may contain archival, experimental, or research
material that is not part of the official distribution. Official release archives
are intended to contain only files with explicit licensing information.

See directory [LICENSES](LICENSES) and files for details.

---


**TLALOC** - *The Lonesome Ada Loving Ol'timers Compiler*

*Preserving 1980s software engineering excellence for future generations*

**[Explore the Code](https://https://github.com/Team-Ada-83-TLALOC/Ada-83-TLALOC-compiler))** 

---

Made by _one_ person with ❤️ and AI help (Claude and ChatGPT) for Ada and software heritage preservation

---


```
                            |
                         \\ | //
                       \\ u ^ u //                 /-------_______------\
                     \ )Y|Y|Y|Y|Y( /               |  T  h e            |
                       / /o o o\ \                 |  L  o n e s o m e  |
                      \|H|H|H|H|H|/                |  A  d a            |
                     G))  Q   Q  ((G               |  L  o v i n g      |
                      / \   "   / \                |  O  l't i m e r's  |
                     /_/  \V¨V/  \_\               |  C  o m p i l e r  |
                         \vvvvv/                   \-------______-------/
                       \ooooooooo/
```
