#ifndef BTREE_H
#define BTREE_H

#include <iostream>
#include <string>
#include <vector>

using namespace std;

// B-Tree Node Structure
struct BTreeNode {
    bool isLeaf;                    
    vector<string> fileNames;       
    vector<string> fileHashes;      
    vector<BTreeNode*> children;    
    BTreeNode(bool leaf);
};

// B-Tree Class
class BTree {
    BTreeNode* root;
    int t; // Minimum degree 

    // Helper functions
    void insertNonFull(BTreeNode* node, string fileName, string fileHash);
    void splitChild(BTreeNode* node, int i, BTreeNode* y);
    void traverse(BTreeNode* node);
    BTreeNode* search(BTreeNode* node, string fileName);

public:
    BTree(int _t);
    void insert(string fileName, string fileHash);
    void display();
    bool searchFile(string fileName);
    string serialize();
};

#endif