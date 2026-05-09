#include<stdio.h>
#include<stdlib.h>
#include<string.h>
#include "strtab.h"

param *working_list_head = NULL;      
param *working_list_end = NULL;       
table_node* current_scope = NULL;     

char* get_symbol_id(int index) { return "unknown"; }  

const char *dataTypeStr[3] = {"int", "char", "void"};
const char *symbolTypeStr[3] = {"", "[]", "()"};


/* Provided is a hash function that you may call to get an integer back. */
int hash(unsigned char *str) {
  unsigned long hash = 5381;
  int c;
  while ((c = *str++)) {
    hash += (hash << 5) + c;
  }
  return hash % MAXIDS; // MAXIDS defined in strtab.h
}

symEntry* ST_insert(char *id, int data_type, int symbol_type, char *scope){
  int hashValue = hash((unsigned char *)id);

  while (current_scope->strTable[hashValue] != NULL){
    symEntry *occupied = current_scope->strTable[hashValue];
    if((strcmp(occupied->id, id) == 0)){
        return NULL;
    }
    hashValue = (hashValue + 1) % MAXIDS;
  }

  symEntry *entry = calloc(1, sizeof(symEntry));
  entry->id = strdup(id);
  entry->scope = strdup(scope);
  entry->data_type = data_type;
  entry->symbol_type = symbol_type;

  current_scope->strTable[hashValue] = entry;
  return entry;
}

symEntry* ST_lookup(char *id) {
  table_node *node = current_scope;

  while (node != NULL){
    int hashValue = hash((unsigned char *)id);

    while(node->strTable[hashValue] != NULL){
        if(strcmp(node->strTable[hashValue]->id, id) == 0){
            return node->strTable[hashValue];
        }
        hashValue = (hashValue + 1) % MAXIDS;
    }
    node = node->parent;
  }
  return NULL;
}

void add_param(int data_type, int symbol_type){
    param *paramNode = malloc(sizeof(param));
    paramNode->data_type = data_type;
    paramNode->symbol_type = symbol_type;
    paramNode->next = NULL;
    if(working_list_head == NULL){
        working_list_head = paramNode;
        working_list_end = paramNode;
    } 
    else{
        working_list_end->next = paramNode;
        working_list_end = paramNode;
    }
}

/*connect_params is called after the funBody is processed in parser.y. 
At this point, the parser has already seen all the formal parameter declaration
 and has built the entire list of parameters to the function. 
 This list is pointed to by the working_list_head pointer. 
 current_scope->parent->strTable[index]->params should point to the header of that parameter list. */
void connect_params(symEntry *func_entry, int num_params){
    func_entry->params = working_list_head;
    func_entry->size = num_params;
    working_list_head = NULL;
    working_list_end = NULL;
}

// Creates a new scope within the current scope and sets that as the current scope.
void new_scope(){
    table_node *newTableNode = calloc(1, sizeof(table_node));
    newTableNode->parent = current_scope;
    
    if (current_scope != NULL){
        if (current_scope->first_child == NULL){
            current_scope->first_child = newTableNode;
            current_scope->last_child = newTableNode;
        }
        else {
            current_scope->last_child->next = newTableNode; 
            current_scope->last_child = newTableNode;
        }
        current_scope->numChildren++;
    }

    current_scope = newTableNode;
}

// Moves towards the root of the sym table tree.
void up_scope(){
    if (current_scope != NULL && current_scope->parent != NULL){
        current_scope = current_scope->parent;
    } 
}

static void print_entry(symEntry *entry) {
    if (entry->symbol_type == FUNCTION) {
        // Function: print return type, then name, then param list
        printf("%s %s:%s(", dataTypeStr[entry->data_type], entry->scope, entry->id);
        param *p = entry->params;
        while (p != NULL) {
            printf("%s%s", dataTypeStr[p->data_type], symbolTypeStr[p->symbol_type]);
            if (p->next != NULL) printf(", ");
            p = p->next;
        }
        printf(")\n");
    } else {
        // Variable or array
        printf("%s %s:%s%s\n",
            dataTypeStr[entry->data_type],
            entry->scope,
            entry->id,
            symbolTypeStr[entry->symbol_type]);
    }
}

static void print_scope(table_node *node){
    if (node == NULL) return;

    for(int i = 0; i < MAXIDS; i++){
        if(node->strTable[i] != NULL){
            print_entry(node->strTable[i]);
        }
    }

    table_node *child = node->first_child;
    while(child != NULL){
        print_scope(child);
        child = child->next;
    }
} 

void print_sym_tab(){
    table_node *root = current_scope;
    while (root != NULL && root->parent != NULL){
        root = root->parent;
    }
    print_scope(root);
}