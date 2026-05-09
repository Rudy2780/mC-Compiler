#include<stdio.h>
#include<stdlib.h>
#include<string.h>
#include "strtab.h"

const char *dataTypeStr[3] = {"int", "char", "void"};
const char *symbolTypeStr[3] = {"", "[]", "()"};

/* The symbolTable, which will be implemented as a hash table
  */
struct strEntry strTable[MAXIDS];

/* Provided is a hash function that you may call to get an integer back. */
int hash(unsigned char *str) {
  unsigned long hash = 5381;
  int c;
  while ((c = *str++)) {
    hash += (hash << 5) + c;
  }
  return hash % MAXIDS; // MAXIDS defined in strtab.h
}

int ST_insert(char *id, char *scope, int data_type, int symbol_type){
  // TODO: Concatenate the scope and id and use that to create the hash key
  char *idscope = malloc(strlen(id) + strlen(scope) + 1);
  strcpy(idscope, scope);
  strcat(idscope, id);
  int hashValue = hash(idscope);
  /* TODO: Use ST_lookup to check if the id is already in the symbol table.
    If yes, ST_lookup will return an index that is not -1.
    if index != -1, that means the variable is already in the hashtable.
    Hence, no need to insert that variable again.
    However, if index == -1,
      then use linear probing to find an empty spot and insert there.
    Then return that index.
    */
  int index = ST_lookup(id, scope); 
  if(index == -1){
    while(strTable[hashValue].id != NULL){
      hashValue = (hashValue + 1) % MAXIDS;
    }
    strTable[hashValue].id = id;
    strTable[hashValue].scope = scope;
    strTable[hashValue].data_type = data_type;
    strTable[hashValue].symbol_type = symbol_type;
    return hashValue;
  }
  else{
    return index;
  }
}

int ST_lookup(char *id, char *scope) {
  // TODO: Concatenate the scope and id and use that to create the hash key
  char *idscope = malloc(strlen(id) + strlen(scope) + 1);
  strcpy(idscope, scope);
  strcat(idscope, id);
  int hashValue = hash(idscope);

  /* TODO: Use the hash value to check if the index position has the "id".
    If not, keep looking for id until you find an empty spot.
    If you find "id", return that index.
    If you arrive at an empty spot, that means "id" is not there.
    Then return -1. 
    */
  while((strTable[hashValue].id != NULL)){
      if((strcmp(strTable[hashValue].id, id) == 0) && (strcmp(strTable[hashValue].scope, scope) == 0)){ 
        free(idscope);
        return hashValue;
    }
    hashValue = (hashValue + 1) % MAXIDS;
  }
  free(idscope);
  return -1;
}

void output_entry(int i){
  printf("%d: %s ", i, dataTypeStr[strTable[i].data_type]);
  printf("%s:%s%s\n",
    strTable[i].scope, strTable[i].id, symbolTypeStr[strTable[i].symbol_type]);
}
