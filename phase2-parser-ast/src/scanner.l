/* definitions */

%{
#include <stdio.h>
#include <stdlib.h>
#include "../obj/y.tab.h"
int scancol = 1;
int yycol = 1;
int scanlineno = 1;

 /* char pointer to pass error messages to driver.c */
char **yyerror;

 /* functions to update line and column numbers */
void updateCol();
void countLines();
void countMultLineToken();

 /* function to process a string literal */
int processString();

%}
 /* necessary for compilation of scanner because of not having 
 flex runtime library installed on my machine */
%option noyywrap

newline         [\n]
whitespace      [ \t]+
integer        	0|[1-9][0-9]*
integerlead0    0[0-9]+
character       '([^\n'])'

 /* String can contain any characters between the double quotes */
 /* other than a newline or unescaped doublequotes */
string        \"([^\n"]|\\.)*\"


 /* If the end quote is not found in the same line the string is unterminated */
untermstring \"([^\"\n\\]|\\.)*

comment         \/\/([^\n])*
multlncomment   \/\*([^*]|\*+[^*/])*\*+\/
untermcomment   \/\*([^*]|\*+[^*\/])*

identifier      [a-zA-Z]([a-zA-Z0-9])*
illidentifier   [0-9]([a-zA-Z0-9])*

yylineno = 1;

%%

 /* rules */

 /* Keywords */

 /* Support for all keywords in mC */

"if" {updateCol(); return KWD_IF;}
"else" {updateCol(); return KWD_ELSE;}
"while" {updateCol(); return KWD_WHILE;}
"int" {updateCol(); return KWD_INT;}
"string" {updateCol(); return KWD_STRING;}
"char" {updateCol(); return KWD_CHAR;}
"return" {updateCol(); return KWD_RETURN;}
"void" {updateCol(); return KWD_VOID;}

 /* Operators */
 /* Support for all operators in mC */

"+" {updateCol(); return OPER_ADD;}
"-" {updateCol(); return OPER_SUB;}
"*" {updateCol(); return OPER_MUL;}
"/" {updateCol(); return OPER_DIV;}
"<" {updateCol(); return OPER_LT;}
">" {updateCol(); return OPER_GT;}
">=" {updateCol(); return OPER_GTE;}
"<=" {updateCol(); return OPER_LTE;}
"==" {updateCol(); return OPER_EQ;}
"!=" {updateCol(); return OPER_NEQ;}
"=" {updateCol(); return OPER_ASGN;}
"@" {updateCol(); return OPER_AT;}
"++" {updateCol(); return OPER_INC;}
"--" {updateCol(); return OPER_DEC;}
"&&" {updateCol(); return OPER_AND;}
"||" {updateCol(); return OPER_OR;}
"!" {updateCol(); return OPER_NOT;}
"%" {updateCol(); return OPER_MOD;}

 /* FINISH OPERATORS */

{integer}       {updateCol(); yylval.value = atoi(yytext); return INTCONST;}
{integerlead0}  {updateCol(); printf("error: line %d, col %d: Illegal token\n", yylineno, yycol); return ERROR;}

 /* Identifiers */;
{identifier}  {updateCol(); yylval.strval = strdup(yytext); return ID;}  
{illidentifier} {updateCol(); printf("error: line %d, col %d: Illegal token\n", yylineno, yycol); return ERROR;}

 /* Constants */;
{character}     {updateCol(); yylval.value = yytext[1]; return CHARCONST;}
{string}        {updateCol(); return processString();}
{untermstring}  {updateCol(); printf("error: line %d, col %d: Unterminated string constant\n", yylineno, yycol); return ERROR;}

 /* Comments */
{comment}       {updateCol();}
{untermcomment} {updateCol(); printf("error: line %d, col %d: Unterminated comment\n", yylineno, yycol); return ERROR;}
{multlncomment} {countMultLineToken();}

 /* Other */
"[" {updateCol(); return LSQ_BRKT;} 
"]" {updateCol(); return RSQ_BRKT;}
"{" {updateCol(); return LCRLY_BRKT;}
"}" {updateCol(); return RCRLY_BRKT;}
"(" {updateCol(); return LPAREN;}
")" {updateCol(); return RPAREN;}
"," {updateCol(); return COMMA;}
";" {updateCol(); return SEMICLN;}
{newline}       {countLines();}
{whitespace}    {updateCol();}
.               {return ILLEGAL_TOK;}

%%

/* user routines */

 /*
  This function is to keep track of column numbers
 */
void updateCol(){
    yycol = scancol;
    scancol += yyleng;
}

/* 
This function is to keep track of line numbers
*/
void countLines(){
    yycol=scancol;
    scancol = 1;
    ++yylineno;
}
 /* This function is used to update line and column count of multiline comments*/
void countMultLineToken(){
    for(size_t i = 0; i < yyleng; i++){
        if(yytext[i] == '\n'){
            ++yylineno;
            scancol = 1;
        } else{
            scancol++;
        }
    }
    yycol = scancol;
}

/*  
This function is to
check for illegal escape sequences in string literals
and convert valid escape sequences into escaped characters
(string[0] == '\\' and string[1] == 'n', then string[0] should be '\n')
*/
int processString(){
    char *newtxt = malloc(yyleng);
    int readi = 1;
    int writei = 0;
    
    for(; readi < yyleng - 1; readi++){
        if(yytext[readi] == '\\'){
            readi++;
            switch(yytext[readi]){
                case 'n': newtxt[writei++] = '\n'; break;
                case 't': newtxt[writei++] = '\t'; break;
                case '"': newtxt[writei++] = '"'; break;
                case '\\': newtxt[writei++] = '\\'; break;
                default:
                    free(newtxt);
                    *yyerror = "Unrecognized escape character in String";
                    return ERROR;
            }
        } else {
            newtxt[writei++] = yytext[readi];
        }
    }
    newtxt[writei] = '\0';
    strcpy(yytext, newtxt);
    free(newtxt);
    return STRCONST;
}
