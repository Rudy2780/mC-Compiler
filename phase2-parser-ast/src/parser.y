%{
#include<stdio.h>
#include<stdlib.h>
#include<string.h>
#include<../src/tree.h>
#include<../src/strtab.h>

extern int yylineno;
extern int yylex(void);

int yywarning(char *msg);
int yyerror(char *msg);


typedef struct treenode tree;
extern tree *ast;

/* nodeTypes refer to different types of internal and external nodes
  that can be part of the abstract syntax tree.
  */
enum nodeTypes {PROGRAM, DECLLIST, DECL, VARDECL, TYPESPEC, FUNDECL,
                FORMALDECLLIST, FORMALDECL, FUNBODY,
                STATEMENTLIST, STATEMENT, COMPOUNDSTMT, ASSIGNSTMT,
                CONDSTMT, LOOPSTMT, RETURNSTMT, EXPRESSION, RELOP,
                ADDEXPR, ADDOP, TERM, MULOP, FACTOR, FUNCCALLEXPR,
                ARGLIST, INTEGER, IDENTIFIER, VAR, ARRAYDECL, CHAR,
                FUNCTYPENAME};

enum opType {ADD, SUB, MUL, DIV, LT, LTE, EQ, GTE, GT, NEQ};

/* NOTE: mC has two kinds of scopes for variables : local and global.
  Variables declared outside any function are considered globals,
    whereas variables (and parameters) declared inside a function foo
    are local to foo.
  You should update the scope variable whenever you are inside a production
    that matches function definition (funDecl production).
  The rationale is that you are entering that function, so all variables,
    arrays, and other functions should be within this scope.
  You should pass this variable whenever you are
    calling the ST_insert or ST_lookup functions.
  This variable should be updated to scope = ""
    to indicate global scope whenever funDecl finishes.
  Treat these hints as helpful directions only.
  You may implement all of the functions as you like
    and not adhere to my instructions.
  As long as the directory structure is correct and the file names are correct,
    we are okay with it.
  */
char* scope = "";
int data_type;
%}

/* the union describes the fields available in the yylval variable */
%union
{
    int value;
    struct treenode *node;
    char *strval;
}

/*Add token declarations below.
  The type <value> indicates that the associated token will be
    of a value type such as integer, float etc.,
    and <strval> indicates that the associated token will be of string type.
  */
%token <strval> ID
%token <value> INTCONST
/* TODO: Add the rest of the tokens below.*/
%token <value> CHARCONST
%token <strval> STRCONST

%token KWD_IF 
%token KWD_ELSE
%token KWD_WHILE
%token KWD_INT
%token KWD_STRING
%token KWD_CHAR
%token KWD_RETURN
%token KWD_VOID

%token OPER_ADD
%token OPER_SUB
%token OPER_MUL
%token OPER_DIV
%token OPER_LT    
%token OPER_GT    
%token OPER_GTE    
%token OPER_LTE   
%token OPER_EQ    
%token OPER_NEQ    
%token OPER_ASGN   
%token OPER_AT    
%token OPER_INC   
%token OPER_DEC    
%token OPER_AND   
%token OPER_OR    
%token OPER_NOT    
%token OPER_MOD  

%token LSQ_BRKT    
%token RSQ_BRKT    
%token LCRLY_BRKT  
%token RCRLY_BRKT
%token LPAREN      
%token RPAREN     

%token COMMA
%token SEMICLN
%token ERROR
%token ILLEGAL_TOK

/* TODO: Declare non-terminal symbols as of type node.
  Provided below is one example.
  node is defined as 'struct treenode *node' in the above union data structure.
  This declaration indicates to parser that these non-terminal variables
    will be implemented using a 'treenode *' type data structure.
  Hence, the circles you draw when drawing a parse tree,
    the following lines are telling yacc that these
    will eventually become circles in an AST.
  This is one of the connections between the AST you draw by hand
    and how yacc implements code to concretize that.
  We provide with two examples:
    program and declList from the grammar. Make sure to add the rest.
  */

%type <node> program declList decl varDecl typeSpecifier funDecl
%type <node> formalDeclList formalDecl funBody statementList
%type <node> statement compoundStmt assignStmt condStmt loopStmt returnStmt var
%type <node> expression relop addExpr addop term mulop factor funCallExpr
%type <node> argList

/*This node type is to help track the scope of functions when the are declared */
%type <node> funcTypeName




%start program

%%
/* TODO: Your grammar and semantic actions go here.
  We provide with two example productions
    and their associated code for adding non-terminals to the AST.
  */

program         : declList
                 {
                  tree *progNode = maketree(PROGRAM);
                  addChild(progNode, $1);
                  ast = progNode;
                 }
                ;

declList        : decl
                 {
                  tree* declListNode = maketree(DECLLIST);
                  addChild(declListNode, $1);
                  $$ = declListNode;
                 }
                | declList decl
                 {
                  addChild($1,$2);
                  $$ = $1;                             
                 }
                ;


decl            : varDecl
                 {  
                  tree* declNode = maketree(DECL);
                  addChild(declNode, $1);
                  $$ = declNode;
                 }
                | funDecl
                 {
                  tree* declNode = maketree(DECL);
                  addChild(declNode, $1);
                  $$ = declNode;
                 }
                ;

varDecl         : typeSpecifier ID LSQ_BRKT INTCONST RSQ_BRKT SEMICLN
                 {
                  tree* varDeclNode = maketree(VARDECL);
                  addChild(varDeclNode, $1);
                  tree* idNode = maketreeWithVal(IDENTIFIER, ST_insert($2, scope, data_type, ARRAY));
                  idNode->strval = strdup($2);
                  addChild(varDeclNode, idNode);
                  addChild(varDeclNode, maketreeWithVal(INTEGER, $4));
                  $$ = varDeclNode;
                 }
                | typeSpecifier ID SEMICLN
                 {
                  tree* varDeclNode = maketree(VARDECL);
                  addChild(varDeclNode, $1);
                  tree* idNode = maketreeWithVal(IDENTIFIER, ST_insert($2, scope, data_type, SCALAR));
                  idNode->strval = strdup($2);
                  addChild(varDeclNode, idNode);
                  $$ = varDeclNode;
                 }
                ;

typeSpecifier   : KWD_INT
                 {
                  data_type = INT_TYPE;
                  $$ = maketreeWithVal(TYPESPEC, INT_TYPE);
                 }
                | KWD_CHAR
                 {
                  data_type = CHAR_TYPE;
                  $$ = maketreeWithVal(TYPESPEC, CHAR_TYPE);
                 } 
                | KWD_VOID
                 {
                  data_type = VOID_TYPE;
                  $$ = maketreeWithVal(TYPESPEC, VOID_TYPE);
                 }
                ;

funDecl         : funcTypeName LPAREN formalDeclList RPAREN funBody
                 {
                  tree* funDeclNode = maketree(FUNDECL);
                  addChild(funDeclNode, $1);
                  addChild(funDeclNode, $3);
                  addChild(funDeclNode, $5);
                  $$ = funDeclNode;
                  scope = "";
                 }
                | funcTypeName LPAREN RPAREN funBody
                 {
                  tree* funDeclNode = maketree(FUNDECL);
                  addChild(funDeclNode, $1);
                  addChild(funDeclNode, $4);
                  $$ = funDeclNode;
                  scope = "";
                 }
                ;
/*Added this production to help track the scope of functions*/
funcTypeName    : typeSpecifier ID
                 {
                  tree* funcTypeNameNode = maketree(FUNCTYPENAME);
                  addChild(funcTypeNameNode, $1);
                  tree* idNode = maketreeWithVal(IDENTIFIER, ST_insert($2, scope, data_type, FUNCTION));
                  idNode->strval = strdup($2);
                  scope = strdup($2);
                  addChild(funcTypeNameNode, idNode);
                  $$ = funcTypeNameNode;
                 }
                ;

formalDeclList  : formalDecl
                 {
                  tree* formalDeclListNode = maketree(FORMALDECLLIST);
                  addChild(formalDeclListNode, $1);
                  $$ = formalDeclListNode;
                 }
                | formalDeclList COMMA formalDecl
                 {
                  addChild($1, $3);
                  $$ = $1;
                 }
                ;

formalDecl      : typeSpecifier ID
                 {
                  tree* formalDeclNode = maketree(FORMALDECL);
                  addChild(formalDeclNode, $1);
                  tree* idNode = maketreeWithVal(IDENTIFIER, ST_insert($2, scope, data_type, SCALAR));
                  idNode->strval = strdup($2);
                  addChild(formalDeclNode, idNode);
                  $$ = formalDeclNode;
                 }
                | typeSpecifier ID LSQ_BRKT RSQ_BRKT
                 {
                  tree* formalDeclNode = maketree(FORMALDECL);
                  addChild(formalDeclNode, $1);
                  tree* idNode = maketreeWithVal(IDENTIFIER, ST_insert($2, scope, data_type, ARRAY));
                  idNode->strval = strdup($2);
                  addChild(formalDeclNode, idNode);
                  $$ = formalDeclNode;
                 }
                ;

funBody         : LCRLY_BRKT statementList RCRLY_BRKT
                 {
                  tree* funBodyNode = maketree(FUNBODY);
                  addChild(funBodyNode, $2);
                  $$ = funBodyNode;
                 }
                ;

statementList   : 
                 {
                  $$ = maketree(STATEMENTLIST);
                 }
                | statementList statement 
                 {
                  if($2 != NULL){
                    addChild($1, $2);
                  }
                  $$ = $1;
                 }
                ;

statement       : SEMICLN
                 {
                  $$ = NULL;
                 }
                | varDecl
                 {
                  $$ = $1;
                 }
                | compoundStmt
                 {
                  $$ = $1;
                 }
                | assignStmt
                 {
                  $$ = $1;
                 }
                | condStmt
                 {
                  $$ = $1;
                 }
                | loopStmt
                 {
                  $$ = $1;
                 }
                | returnStmt
                 {
                  $$ = $1;
                 }
                ;

compoundStmt     : LCRLY_BRKT statementList RCRLY_BRKT
                 {
                  tree* compoundStmtNode = maketree(COMPOUNDSTMT);
                  addChild(compoundStmtNode, $2);
                  $$ = compoundStmtNode;
                 }
                ;
assignStmt      : var OPER_ASGN expression SEMICLN
                 {
                  tree* assignStmtNode = maketree(ASSIGNSTMT);
                  addChild(assignStmtNode, $1);
                  addChild(assignStmtNode, $3);
                  $$ = assignStmtNode;
                 }
                | expression SEMICLN
                 {
                  $$ = $1;
                 }
                ;

condStmt        : KWD_IF LPAREN expression RPAREN statement
                 {
                  tree* condStmtNode = maketree(CONDSTMT);
                  addChild(condStmtNode, $3);
                  addChild(condStmtNode, $5);
                  $$ = condStmtNode;
                 }
                | KWD_IF LPAREN expression RPAREN statement KWD_ELSE statement
                 {
                  tree* condStmtNode = maketree(CONDSTMT);
                  addChild(condStmtNode, $3);
                  addChild(condStmtNode, $5);
                  addChild(condStmtNode, $7);
                  $$ = condStmtNode;
                 }
                ;

loopStmt        : KWD_WHILE LPAREN expression RPAREN statement
                 {
                  tree* loopStmtNode = maketree(LOOPSTMT);
                  addChild(loopStmtNode, $3);
                  addChild(loopStmtNode, $5);
                  $$ = loopStmtNode;
                 }
                ;

returnStmt      : KWD_RETURN SEMICLN
                 {
                  tree* returnStmtNode = maketree(RETURNSTMT);
                  $$ = returnStmtNode;
                 }
                | KWD_RETURN expression SEMICLN
                 {
                  tree* returnStmtNode = maketree(RETURNSTMT);
                  addChild(returnStmtNode, $2);
                  $$ = returnStmtNode;
                 }
                ;
  
var             : ID
                 {
                  tree* varNode = maketree(VAR);
                  int index = ST_lookup($1, scope);
                  if (index == -1){
                    index = ST_lookup($1, "");
                  }
                  if (index == -1){
                    yywarning("undeclared variable");
                  }
                  tree* idNode = maketreeWithVal(IDENTIFIER, index);
                  idNode->strval = strdup($1);
                  addChild(varNode, idNode);
                  $$ = varNode;
                 }
                | ID LSQ_BRKT addExpr RSQ_BRKT
                 {
                  tree* varNode = maketree(VAR);
                  int index = ST_lookup($1, scope);
                  if (index == -1){
                    index = ST_lookup($1, "");
                  }
                  if(index == -1){
                    yywarning("undeclared variable");
                  }
                  tree* idNode = maketreeWithVal(IDENTIFIER, index);
                  idNode->strval = strdup($1);
                  addChild(varNode, idNode);
                  addChild(varNode, $3);
                  $$ = varNode;
                 }
                ;

expression      : addExpr
                 {
                 $$ = $1; 
                 }
                | expression relop addExpr
                 {
                  tree* expressionNode = maketree(EXPRESSION);
                  addChild(expressionNode, $1);
                  addChild(expressionNode, $2);
                  addChild(expressionNode, $3);
                  $$ = expressionNode;
                 }
                ;

relop           : OPER_LTE
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup("<=");
                  $$ = relopNode;
                 }
                | OPER_LT
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup("<");
                  $$ = relopNode;
                 }
                | OPER_GTE
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup(">=");
                  $$ = relopNode;
                 }
                | OPER_GT
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup(">");
                  $$ = relopNode;
                 }
                | OPER_EQ
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup("==");
                  $$ = relopNode;
                 }
                | OPER_NEQ
                 {
                  tree* relopNode = maketree(RELOP);
                  relopNode->strval = strdup("!=");
                  $$ = relopNode;
                 }
                ;

addExpr         : term
                 {
                  $$ = $1;
                 }
                | addExpr addop term
                 {
                  tree* addExprNode = maketree(ADDEXPR);
                  addChild(addExprNode, $1);
                  addChild(addExprNode, $2);
                  addChild(addExprNode, $3);
                  $$ = addExprNode;
                 }
                ;

addop           : OPER_ADD
                 {
                  tree* addopNode = maketree(ADDOP);
                  addopNode->strval = strdup("+");
                  $$ = addopNode;
                 }
                | OPER_SUB
                 {
                  tree* addopNode = maketree(ADDOP);
                  addopNode->strval = strdup("-");
                  $$ = addopNode;
                 }
                ;

term            : factor
                 {
                  $$ = $1;
                 }
                | term mulop factor
                 {
                  tree* termNode = maketree(TERM);
                  addChild(termNode, $1);
                  addChild(termNode, $2);
                  addChild(termNode, $3);
                  $$ = termNode;
                 }
                ;

mulop           : OPER_MUL
                 {
                  tree* mulopNode = maketree(MULOP);
                  mulopNode->strval = strdup("*");
                  $$ = mulopNode;
                 }
                | OPER_DIV
                 {
                  tree* mulopNode = maketree(MULOP);
                  mulopNode->strval = strdup("/");
                  $$ = mulopNode;
                 }
                ;

factor          : LPAREN expression RPAREN
                 {
                  $$ = $2;
                 }
                | var
                 {
                  $$ = $1;
                 }
                | funCallExpr
                 {
                  $$ = $1;
                 }
                | INTCONST
                 {
                  $$ = maketreeWithVal(INTEGER, $1);
                 }
                | CHARCONST
                 {
                  $$ = maketreeWithVal(CHAR, $1);
                 }
                ;

funCallExpr     : ID LPAREN argList RPAREN
                 {
                  tree* funCallExprNode = maketree(FUNCCALLEXPR);
                  int index = ST_lookup($1, "");
                  if (index == -1){
                    yywarning("undeclared variable");
                  }
                  tree* idNode = maketreeWithVal(IDENTIFIER, index);
                  idNode->strval = strdup($1);
                  addChild(funCallExprNode, idNode);
                  addChild(funCallExprNode, $3);
                  $$ = funCallExprNode;
                 }
                | ID LPAREN RPAREN
                 {
                  tree* funCallExprNode = maketree(FUNCCALLEXPR);
                  int index = ST_lookup($1, "");
                  if (index == -1){
                    yywarning("undeclared variable");
                  }
                  tree* idNode = maketreeWithVal(IDENTIFIER, index);
                  idNode->strval = strdup($1);
                  addChild(funCallExprNode, idNode);
                  $$ = funCallExprNode;
                 }
                ;

argList         : expression
                 {
                  tree* argListNode = maketree(ARGLIST);
                  addChild(argListNode, $1);
                  $$ = argListNode;
                 }
                | argList COMMA expression
                 {
                  addChild($1,$3);
                  $$ = $1;
                 }
                ;
%% 

int yywarning(char *msg){
  printf("warning: line %d: %s\n", yylineno, msg);
  return 0;
}

int yyerror(char * msg){
  printf("error: line %d: %s\n", yylineno, msg);
  return 0;
}
