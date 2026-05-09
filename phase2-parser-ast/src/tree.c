#include<tree.h>
#include<strtab.h>
#include<stdio.h>
#include<stdlib.h>
#include<string.h>

typedef struct treenode tree;

enum nodeTypes {PROGRAM, DECLLIST, DECL, VARDECL, TYPESPEC, FUNDECL,
                FORMALDECLLIST, FORMALDECL, FUNBODY,
                STATEMENTLIST, STATEMENT, COMPOUNDSTMT, ASSIGNSTMT,
                CONDSTMT, LOOPSTMT, RETURNSTMT, EXPRESSION, RELOP,
                ADDEXPR, ADDOP, TERM, MULOP, FACTOR, FUNCCALLEXPR,
                ARGLIST, INTEGER, IDENTIFIER, VAR, ARRAYDECL, CHAR,
                FUNCTYPENAME};

enum opType {ADD, SUB, MUL, DIV, LT, LTE, EQ, GTE, GT, NEQ};

// the root of the ast
tree *ast;

tree *maketree(int kind) {
  tree *node = (tree *)malloc(sizeof(tree));
  node->nodeKind = kind;
  node->numChildren = 0;
  node->val = 0;
  node->strval = NULL;
  node->parent = NULL;
  return node;
}
tree *maketreeWithVal(int kind, int val) {
  tree *node = maketree(kind);
  node->val = val;
  return node;
}
void addChild(tree *parent, tree *child) {
  if (parent == NULL || child == NULL) return;
  parent->children[parent->numChildren] = child;
  child->parent = parent;
  parent->numChildren++;
}
void printAst(tree *root, int nestLevel) {

  if (!root) return;

  printf("%*s", nestLevel * 2, "");

  switch(root->nodeKind) {
    
    case PROGRAM:
      printf("program\n");
      break;

    case DECLLIST:
      printf("declList\n");
      break;

    case DECL:
      printf("decl\n");
      break;

    case VARDECL:
      printf("varDecl\n");
      break;

    case FUNDECL:
      printf("funDecl\n");
      break;

    case FUNCTYPENAME:
      printf("funcTypeName\n");
      break;

    case FUNBODY:
      printf("funBody\n");
      break;

    case FORMALDECLLIST:
      printf("formalDeclList\n");
      break;

    case FORMALDECL:
      printf("formalDecl\n");
      break;
      
    case STATEMENTLIST:
      printf("statementList\n");
      break;

    case STATEMENT:
      printf("statement\n");
      break;
    
    case COMPOUNDSTMT:
      printf("compoundStmt\n");
      break;

    case ASSIGNSTMT:
      printf("assignStmt\n");
      break;

    case CONDSTMT:
      printf("condStmt\n");
      break;

    case LOOPSTMT:
      printf("loopStmt\n");
      break;

    case RETURNSTMT:
      printf("returnStmt\n");
      break;

    case EXPRESSION:
      printf("expression\n");
      break;

    case ADDEXPR:
      printf("addExpr\n");
      break;

    case TERM:
      printf("term\n");
      break;

    case FACTOR:
      printf("factor\n");
      break;

    case FUNCCALLEXPR:
      printf("funcCallExpr\n");
      break;

    case ARGLIST:
      printf("argList\n");
      break;

    case VAR:
      printf("var\n");
      break;

    case INTEGER:
      printf("integer,%d\n", root->val);
      break;

    case CHAR:
      printf("char,%d\n", root->val);
      break;

    case IDENTIFIER:
      printf("identifier,%s\n", root->strval);
      break;

    case TYPESPEC:
      if (root->val == 0){
        printf("typeSpecifier,int\n");
      }
      else if (root->val == 1) {
        printf("typeSpecifier,char\n");
      }
      else
        printf("typeSpecifier,void\n");
      break;

    case RELOP:
      printf("relop,%s\n", root->strval);
      break;

    case ADDOP:
      printf("addop,%s\n", root->strval);
      break;

    case MULOP:
      printf("mulop,%s\n", root->strval);
      break;
  }

  for (int i = 0; i < root->numChildren; i++) {
    printAst(root->children[i], nestLevel+1);
  }
}
