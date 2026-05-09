/*
codegen.c handles traversing the Abstract Syntax Tree (AST)
created by parser.y and generating MIPS assembly code.

codegen.c preforms a post-order traversal of the AST
it handles:
    expression evaluation: atithemetic, relational operations, array indexing
    control flow: if-else statments and while loops using labels for jumps
*/



#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "tree.h"
#include "strtab.h"

enum nodeTypes {
    PROGRAM, DECLLIST, DECL, VARDECL, TYPESPEC, FUNDECL,
    FORMALDECLLIST, FORMALDECL, FUNBODY, LOCALDECLLIST,
    STATEMENTLIST, STATEMENT, COMPOUNDSTMT, ASSIGNSTMT,
    CONDSTMT, LOOPSTMT, RETURNSTMT, EXPRESSION, RELOP,
    ADDEXPR, ADDOP, TERM, MULOP, FACTOR, FUNCCALLEXPR,
    ARGLIST, INTEGER, IDENTIFIER, VAR, ARRAYDECL, CHAR,
    FUNCTYPENAME
};

enum opType { ADD, SUB, MUL, DIV, LT, LTE, EQ, GTE, GT, NEQ };

static FILE *out;


static int next_offset = 0;
static int current_frame_size = 0;
static char current_func[128] = "";


static int regCounter = 0;

static int nextReg(void){
    return regCounter++;
}

static void resetRegs(void){
    regCounter = 0;
}

static const char* regName(int r){
    static char bufs[4][8];
    static int which = 0;
    which = (which + 1) % 4;
    sprintf(bufs[which], "$t%d", r % 10);
    return bufs[which];
}

static int labelCounter = 0;
 
static int newLabel(void) {
    return labelCounter++;
}

/*

expr(tree *node)

this function handles expression generation, it retruns the index of the
register contaitng the result of the expression.

constants: emits li
variables: emits lw using offset stored in symbol table
Arithmetic: Supports ADD, SUB, MUL, DIV
Comparisons: implements relational operations, using slt, beq, and bne
*/
static int expr(tree *node){
    if(node == NULL) return-1;
    int result, t1, t2;
    
    switch(node->nodeKind){
        case INTEGER:
            result = nextReg();
            fprintf(out, "\tli\t%s, %d\n", regName(result), node->val);
            return result;
        case CHAR:
            result = nextReg();
            fprintf(out, "\tli\t%s, %d\n", regName(result), node->val);
            return result;
        case VAR: {
            tree* idNode = getChild(node, 0);
            symEntry *entry = idNode->stentry;
          
            if(node->numChildren == 2 && entry != NULL){
                /* array access */
                int idx = expr(getChild(node, 1));
                result = nextReg();
                fprintf(out, "\tsll\t%s, %s, 2\n", regName(result), regName(idx));
                int t_base = nextReg();
                fprintf(out, "\taddiu\t%s, $fp, %d\n", regName(t_base), entry->offset);
                fprintf(out, "\taddu\t%s, %s, %s\n", regName(result), regName(t_base), regName(result));
                fprintf(out, "\tlw\t%s, 0(%s)\n", regName(result), regName(result));
            }
            else if (entry != NULL){
                /* scalar */
                result = nextReg();
                fprintf(out, "\tlw\t%s, %d($fp)\n", regName(result), entry->offset);
            }
            else{
                result = nextReg();
            }
            return result;
        }

        case ADDEXPR: {
            if(node->numChildren == 3){
                t1 = expr(getChild(node, 0));
                t2 = expr(getChild(node, 2));
                result = nextReg();
                int op = getChild(node, 1)->val;
                if(op == ADD){
                    fprintf(out, "\tadd\t%s, %s, %s\n", regName(result), regName(t1), regName(t2));
                }
                else{
                    fprintf(out, "\tsub\t%s, %s, %s\n", regName(result), regName(t1), regName(t2));
                }
                return result;
            }
            else{
                return expr(getChild(node, 0));
            }
        }

        case TERM: {
            if(node->numChildren == 3){
                t1 = expr(getChild(node, 0));
                t2 = expr(getChild(node, 2));
                result = nextReg();
                int op = getChild(node, 1)->val;
                if(op == MUL){
                    fprintf(out , "\tmul\t%s, %s, %s\n", regName(result), regName(t1), regName(t2));
                }
                else{
                    fprintf(out, "\tdiv\t%s, %s\n", regName(t1), regName(t2));
                    fprintf(out, "\tmflo\t%s\n", regName(result));
                }
                return result;
            }
            else{
                return expr(getChild(node, 0));
            }
        }

        case EXPRESSION:{
            t1 = expr(getChild(node, 0));
            t2 = expr(getChild(node, 2));
            result = nextReg();
            char *op = getChild(node, 1)->strval;

            if(strcmp(op, "<") == 0){
                fprintf(out, "\tslt\t%s, %s, %s\n", regName(result), regName(t1), regName(t2));
            }
            else if(strcmp(op, ">") == 0){
                fprintf(out, "\tslt\t%s, %s, %s\n", regName(result), regName(t2), regName(t1));
            }
            else if(strcmp(op, "<=") == 0){
                fprintf(out, "\tslt\t%s, %s, %s\n", regName(result), regName(t2), regName(t1));
                fprintf(out, "\txori\t%s, %s, 1\n", regName(result), regName(result));
            }
            else if(strcmp(op, ">=") == 0){
              fprintf(out, "\tslt\t%s, %s, %s\n", regName(result), regName(t1), regName(t2));
              fprintf(out, "\txori\t%s, %s, 1\n", regName(result), regName(result));
            }
            else if(strcmp(op, "==") == 0){
                int lbl_true = newLabel();
                int lbl_done = newLabel();
                fprintf(out, "\tbeq\t%s, %s, _L%d\n", regName(t1), regName(t2), lbl_true);
                fprintf(out, "\tli\t%s, 0\n", regName(result));
                fprintf(out, "\tj\t_L%d\n", lbl_done);
                fprintf(out, "_L%d:\n", lbl_true);
                fprintf(out, "\tli\t%s, 1\n", regName(result));
                fprintf(out, "_L%d:\n", lbl_done);
            }
             else if (strcmp(op, "!=") == 0) {
                int lbl_true = newLabel();
                int lbl_done = newLabel();
                fprintf(out, "\tbne\t%s, %s, _L%d\n", regName(t1), regName(t2), lbl_true);
                fprintf(out, "\tli\t%s, 0\n", regName(result));
                fprintf(out, "\tj\t_L%d\n", lbl_done);
                fprintf(out, "_L%d:\n", lbl_true);
                fprintf(out, "\tli\t%s, 1\n", regName(result));
                fprintf(out, "_L%d:\n", lbl_done);
            }
            return result;
        }

        default:
            return -1;
    }
}

static void genCode(tree *node);

static void gen_statementList(tree *node){
    if(node == NULL) return;
    for(int i =0; i<node->numChildren; i++){
        genCode(getChild(node, i));
    }
}


/*

genCode(tree *node)

handles statement-level generation: does not return value

ASSIGNSTMT: evaluates the RHS into a register and stores it into mem location of LHS
CONDSTMT: implements if and if-else logic using conditional branching and jumps
LOOPSTMT: implements while loop logic by placing a label at the start, evaluating
            the condition and jumping back at the end of the body
*/
static void genCode(tree *node){
    if(node == NULL) return;
    
    switch(node->nodeKind){
        case VARDECL:
            break;
        case ASSIGNSTMT: {
            resetRegs();
            tree *lhs = getChild(node, 0);
            tree *rhs = getChild(node, 1);

            int t1 = expr(rhs);

            tree *idNode = getChild(lhs, 0);
            symEntry *entry = idNode->stentry;

            if(lhs->numChildren == 2 && entry != NULL){
                int idx = expr(getChild(lhs, 1));
                int addr = nextReg();
                fprintf(out, "\tsll\t%s, %s, 2\n", regName(addr), regName(idx));
                int t_base = nextReg();
                fprintf(out, "\taddiu\t%s, $fp, %d\n", regName(t_base), entry->offset);
                fprintf(out, "\taddu\t%s, %s, %s\n", regName(addr), regName(t_base), regName(addr));
                fprintf(out, "\tsw\t%s, 0(%s)\n", regName(t1), regName(addr));
            }
            else if(entry != NULL){
                fprintf(out, "\tsw\t%s, %d($fp)\n", regName(t1), entry->offset);
            }
            break;
        }

        case CONDSTMT: {
            resetRegs();
            int t1 = expr(getChild(node, 0));   /* evaluate condition */
            int l1 = newLabel();
            int l2 = newLabel();
 
            if (node->numChildren == 3) {
                /* if-else */
                fprintf(out, "\tbeq\t%s, $zero, _L%d\n", regName(t1), l1);
                genCode(getChild(node, 1));     /* then */
                fprintf(out, "\tj\t_L%d\n", l2);
                fprintf(out, "_L%d:\n", l1);
                genCode(getChild(node, 2));     /* else */
                fprintf(out, "_L%d:\n", l2);
            } else {
                /* if only */
                fprintf(out, "\tbeq\t%s, $zero, _L%d\n", regName(t1), l1);
                genCode(getChild(node, 1));     /* then */
                fprintf(out, "_L%d:\n", l1);
            }
            break;
        }
 
        case COMPOUNDSTMT:
            gen_statementList(getChild(node, 0));
            break;

        case LOOPSTMT: {
            int l1 = newLabel();    
            int l2 = newLabel();    
 
            fprintf(out, "_L%d:\n", l1);
            resetRegs();
            int t1 = expr(getChild(node, 0));  
            fprintf(out, "\tbeq\t%s, $zero, _L%d\n", regName(t1), l2);
 
            genCode(getChild(node, 1));         
 
            fprintf(out, "\tj\t_L%d\n", l1);
            fprintf(out, "_L%d:\n", l2);
            break;
        }

        default:
            break;
    }
}

/*

gen_funcDecl(tree *node)

handles the function prologue and epilogue
Calculates the stack space for local vars and params

Prologue:
    sub current_frame_size from $sp
    saves the old $fp and $ra
    sets new $fp
    copies incoming args onto stack

Epilogue:
    restores $ra and $fp
    cleans stacj by add the frame size back to $sp
    emits jr $ra

*/
static void gen_funcDecl(tree *node){
    tree *funcTypeName = getChild(node, 0);
    tree *idNode = getChild(funcTypeName, 1);
    char *fname = idNode->strval;
    strncpy(current_func, fname, sizeof(current_func) -1);

    next_offset = 0;

    tree *formalsNode = NULL;
    tree *bodyNode = NULL;
    if(node->numChildren == 3){
        formalsNode = getChild(node, 1);
        bodyNode = getChild(node, 2);
    }
    else{
        bodyNode = getChild(node, 1);
    }

    int num_params = 0;
    if(formalsNode != NULL){
        num_params = formalsNode->numChildren;
        for(int i = 0; i < num_params; i ++){
            tree *formalDecl = getChild(formalsNode, i);
            tree *fid = getChild(formalDecl, 1);
            symEntry *entry = fid->stentry;
            if(entry != NULL){
                next_offset += 4;
                entry->offset = -(8 + next_offset);
            }
        }
    }

    tree *stmtList = getChild(bodyNode, 0);
    for(int i = 0; i <stmtList->numChildren; i++){
        tree *stmt = getChild(stmtList, i);
        if(stmt->nodeKind == VARDECL){
            tree *idN = getChild(stmt, 1);
            symEntry *entry = idN->stentry;
            if(entry != NULL){
                if(entry->symbol_type == ARRAY){
                    next_offset += entry->size * 4;
                }
                else{
                    next_offset += 4;
                }
                entry->offset = -(8 + next_offset);
            }
        }
    }

    current_frame_size = 8 + next_offset;
    if(current_frame_size % 4 != 0){
        current_frame_size += (4 - current_frame_size % 4);
    }

    fprintf(out, "%s:\n", fname);
    fprintf(out, "\taddiu\t$sp, $sp, -%d\n", current_frame_size);
    fprintf(out, "\tsw\t$fp, %d($sp)\n", current_frame_size - 4);
    fprintf(out, "\tsw\t$ra, %d($sp)\n", current_frame_size - 8);
    fprintf(out, "\taddiu\t$fp, $sp, %d\n", current_frame_size);

    if(formalsNode != NULL){
        for(int i =0; i < num_params && i<4; i++){
            tree* formalDecl = getChild(formalsNode,i);
            tree *fid = getChild(formalDecl, 1);
            symEntry *entry = fid->stentry;
            if(entry != NULL){
                fprintf(out, "\tsw\t$a%d, %d($fp)\n", i, entry->offset);
            }
        }
    }

    gen_statementList(stmtList);

    fprintf(out, "%s_end:\n", fname);
    fprintf(out, "\tlw\t$ra, -8($fp)\n");
    fprintf(out, "\tlw\t$fp, -4($fp)\n");
    fprintf(out, "\taddiu\t$sp, $sp, %d\n", current_frame_size);
    if(strcmp(fname, "main") == 0){
        fprintf(out, "\tli\t$v0, 10\n");
        fprintf(out, "\tsyscall\n");
    } else {
        fprintf(out, "\tjr\t$ra\n");
    }
}

static void gen_decl(tree *node){
    tree *child = getChild(node, 0);
    if (child->nodeKind == FUNDECL){
        gen_funcDecl(child);
    }
}

static void gen_declList(tree *node){
    for(int i = 0; i < node->numChildren; i++){
        gen_decl(getChild(node, i));
    }
}

static void gen_program(tree *node){
    for(int i = 0; i < node->numChildren; i++){
        gen_declList(getChild(node, i));
    }
}

/* Entry point */
void codegen(tree *root, const char *outfile) {
    out = fopen(outfile, "w");
    if (!out) {
        fprintf(stderr, "codegen: cannot open %s\n", outfile);
        exit(1);
    }
 
    /* Data section */
    fprintf(out, "\t.data\n");
 
    /* Text section */
    fprintf(out, "\t.text\n");
    fprintf(out, "\t.globl main\n\n");
 
    gen_program(root);
 
    fclose(out);
    printf("Code generation complete. Output: %s\n", outfile);
}
