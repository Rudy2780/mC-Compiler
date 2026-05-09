# mC Language Compiler

Full compiler pipeline for the **mC language** written in C. Covers all 4 phases: lexical analysis (Flex), parsing + AST construction (Bison), semantic analysis with type/scope checking, and MIPS assembly code generation validated on SPIM.

Built for **CS 4318 — Compiler Construction** at Texas State University.

> **Authors:** Rudy Rutiaga & Devin Suskic

---

## Project Structure

```
mC-Compiler/
├── phase1-lexer/               # Flex-based lexical scanner
│   ├── src/
│   │   ├── scanner.l           # Flex scanner rules
│   │   ├── driver.c            # Entry point
│   │   └── tokendef.h          # Token type definitions
│   ├── test_one.txt            # Comprehensive token test
│   ├── test_two.txt            # Error handling test
│   └── Makefile
│
├── phase2-parser-ast/          # Bison parser + AST construction
│   ├── src/
│   │   ├── parser.y            # Bison grammar rules + AST building
│   │   ├── tree.c / tree.h     # AST node structs (maketree, addChild, printAst)
│   │   ├── strtab.c / strtab.h # Symbol table (ST_insert, ST_lookup)
│   │   ├── scanner.l           # Scanner (carries over from Phase 1)
│   │   └── driver.c
│   ├── test/                   # 11 test cases with expected outputs
│   └── Makefile
│
├── phase3-semantic-analysis/   # Semantic checks on the AST
│   ├── src/
│   │   ├── parser.y            # Grammar + semantic action rules
│   │   ├── strtab.c / strtab.h # Extended symbol table with scoping
│   │   ├── tree.c / tree.h
│   │   └── driver.c
│   ├── test/
│   │   ├── cases/              # 7 semantic error test programs
│   │   └── exp/                # Expected output for each test
│   └── Makefile
│
└── phase4-codegen/             # MIPS assembly code generation
    ├── src/
    │   ├── codegen.c           # AST traversal + MIPS emission
    │   ├── codegen.h
    │   ├── parser.y            # Full grammar with codegen hooks
    │   ├── strtab.c / strtab.h
    │   ├── tree.c / tree.h
    │   ├── scanner.l
    │   └── driver.c
    ├── Generated_Codes/        # 5 sample mC programs used for testing
    ├── Sample_Test/            # Expected .asm output for each test
    ├── zeus_screenshots/       # SPIM simulator output screenshots
    └── Makefile
```

---

## The Four Phases

### Phase 1 — Lexical Analysis (Flex Scanner)
The scanner tokenizes mC source code into a stream of typed tokens. It recognizes all keywords (`int`, `char`, `void`, `string`, `if`, `else`, `while`, `return`), identifiers, integer/character/string constants, operators, and punctuation. It tracks line and column numbers for every token and reports detailed errors for illegal tokens, unrecognized escape sequences, and unterminated strings/comments.

**My contributions:** operators, keywords, identifiers, error handling, line/column tracking.

**Build & run:**
```bash
cd phase1-lexer
make clean && make
./obj/scanner < test_one.txt   # comprehensive token test
./obj/scanner < test_two.txt   # error handling test
```

**Sample output:**
```
<KEYWORD, int> : (1:1)
<ID, main> : (1:5)
<PUNCTUATION, (> : (1:9)
<KEYWORD, void> : (1:10)
<INTEGER, 0> : (2:13)
<ERROR, Unterminated string constant> : (8:1)
```

---

### Phase 2 — Parsing + AST Construction (Bison)
The parser implements a full context-free grammar for mC using Bison. It builds an Abstract Syntax Tree (AST) from the token stream and populates a symbol table with all variable and function declarations.

Key components:
- **`tree.c`** — `maketree`, `maketreeWithVal`, `addChild`, `printAst` for building and printing the AST
- **`strtab.c`** — `ST_insert` and `ST_lookup` for managing a flat symbol table

**My contributions:** `tree.c` implementation (maketree, maketreeWithVal, addChild, printAst) and grammar rules for expressions and statements in `parser.y`.

**Build & run:**
```bash
cd phase2-parser-ast
make clean && make
./obj/mcc input.mC
```

**Sample input/output:**
```c
int add(int a, int b) {
    return a + b;
}
```
```
program
  declList
    decl
      funDecl
        funcTypeName
          typeSpecifier,int
          identifier,add
        formalDeclList
          formalDecl
            typeSpecifier,int
            identifier,a
        funBody
          statementList
            returnStmt
              addExpr
                var,a  addop,+  var,b
SYMBOL TABLE:
30: int :add()
87: int add:a
88: int add:b
```

---

### Phase 3 — Semantic Analysis
The semantic analyzer performs type checking and scope validation on the AST by embedding semantic action rules directly into the Bison grammar. The symbol table was extended with full scoping support.

**Errors detected:**
- Undeclared variables and functions
- Multiply declared variables/functions in the same scope
- Type mismatches in assignments and expressions
- Array index type violations
- Function call argument count and type mismatches

Variable shadowing is handled correctly — a local variable with the same name as a global is valid in a new scope.

**My contributions:** type propagation through expressions, array indexing checks, function call mismatch checks, type mismatch in assignments, and the `eval_const` helper in `parser.y`.

**Build & run:**
```bash
cd phase3-semantic-analysis
make clean && make
./obj/mcc [--ast] [--sym] input.mC
```

**Sample error output:**
```
error: line 10: Argument type mismatch in function call.
error: line 11: Undeclared variable
Compilation finished.
```

---

### Phase 4 — MIPS Code Generation
The final phase traverses the AST in post-order and emits MIPS assembly code. The output is written to a `.asm` file and validated using the SPIM simulator.

**Supported constructs:**
- Integer and character constants (`li`)
- Variable loads/stores (`lw`, `sw`) using frame pointer offsets from the symbol table
- Arithmetic: `ADD`, `SUB`, `MUL`, `DIV`
- Relational operators: `<`, `<=`, `==`, `!=`, `>=`, `>`
- Array indexing with pointer arithmetic (`sll`, `addu`, `lw`)
- Conditional statements (`if`/`else`) using branch instructions
- Iterative statements (`while`) with label-based jumps
- Stack frame setup and teardown per function

**My contributions:** conditional (`if`/`else`) and iterative (`while`) control flow code generation in `codegen.c`.

**Build & run:**
```bash
cd phase4-codegen
make clean && make
./obj/mcc <source_file>.mC        # compiles to <source_file>.asm
spim -file <source_file>.asm      # run on SPIM simulator
```

**Sample mC input:**
```c
int main(void) {
    int x;
    x = 5;
    while (x > 0) {
        x = x - 1;
    }
    return x;
}
```

---

## Dependencies

| Tool | Purpose |
|------|---------|
| `flex` | Lexical scanner generation |
| `bison` | Parser generation |
| `gcc` | C compilation |
| `make` | Build system |
| `spim` | MIPS simulator for validating Phase 4 output |

**Install on Ubuntu/Debian:**
```bash
sudo apt-get install flex bison gcc make
sudo apt-get install spim
```

**Install on macOS:**
```bash
brew install flex bison
brew install spim
```

---

## Language Overview

mC is a simplified, C-like language supporting:
- Primitive types: `int`, `char`, `void`
- Global and local variable declarations
- Array declarations and indexing
- Function declarations with typed parameters
- Arithmetic and relational expressions
- `if`/`else` conditional statements
- `while` loop statements
- `return` statements
- Single-line (`//`) and multi-line (`/* */`) comments
