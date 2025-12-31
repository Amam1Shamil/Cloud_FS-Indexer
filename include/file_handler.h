#ifndef FILE_HANDLER_H
#define FILE_HANDLER_H

#include <string>
#include <vector>
#include "btree.h" 

using namespace std;

class FileHandler {
public:
  
    static string generateHash(string filePath);
    static void indexDirectory(string directoryPath, BTree& btree);
};

#endif