#include "../include/btree.h"

// Constructor
BTreeNode::BTreeNode(bool leaf) {
    isLeaf = leaf;
}

BTree::BTree(int _t) {
    root = nullptr;
    t = _t;
}

// Tree ko print karne ka function
void BTree::traverse(BTreeNode* node) {
    int i;
    for (i = 0; i < node->fileNames.size(); i++) {
        if (!node->isLeaf)
            traverse(node->children[i]);
        cout << "File: " << node->fileNames[i] << " | Hash: " << node->fileHashes[i] << endl;
    }
    if (!node->isLeaf)
        traverse(node->children[i]);
}

void BTree::display() {
    if (root != nullptr) traverse(root);
    else cout << "Tree is Empty." << endl;
}

// Search Logic
BTreeNode* BTree::search(BTreeNode* node, string fileName) {
    int i = 0;
    while (i < node->fileNames.size() && fileName > node->fileNames[i])
        i++;

    if (i < node->fileNames.size() && node->fileNames[i] == fileName)
        return node;

    if (node->isLeaf)
        return nullptr;

    return search(node->children[i], fileName);
}

bool BTree::searchFile(string fileName) {
    return (root == nullptr) ? false : (search(root, fileName) != nullptr);
}

// Insert Logic (Sab se mushkil part)
void BTree::insert(string fileName, string fileHash) {
    if (root == nullptr) {
        root = new BTreeNode(true);
        root->fileNames.push_back(fileName);
        root->fileHashes.push_back(fileHash);
    } else {
        if (root->fileNames.size() == 2 * t - 1) {
            BTreeNode* s = new BTreeNode(false);
            s->children.push_back(root);
            splitChild(s, 0, root);
            int i = 0;
            if (s->fileNames[0] < fileName)
                i++;
            insertNonFull(s->children[i], fileName, fileHash);
            root = s;
        } else {
            insertNonFull(root, fileName, fileHash);
        }
    }
}

void BTree::insertNonFull(BTreeNode* node, string fileName, string fileHash) {
    int i = node->fileNames.size() - 1;

    if (node->isLeaf) {
        node->fileNames.push_back(""); // Placeholder
        node->fileHashes.push_back("");
        
        while (i >= 0 && node->fileNames[i] > fileName) {
            node->fileNames[i + 1] = node->fileNames[i];
            node->fileHashes[i + 1] = node->fileHashes[i];
            i--;
        }
        node->fileNames[i + 1] = fileName;
        node->fileHashes[i + 1] = fileHash;
    } else {
        while (i >= 0 && node->fileNames[i] > fileName)
            i--;
        
        if (node->children[i + 1]->fileNames.size() == 2 * t - 1) {
            splitChild(node, i + 1, node->children[i + 1]);
            if (node->fileNames[i + 1] < fileName)
                i++;
        }
        insertNonFull(node->children[i + 1], fileName, fileHash);
    }
}

void BTree::splitChild(BTreeNode* node, int i, BTreeNode* y) {
    BTreeNode* z = new BTreeNode(y->isLeaf);
    
    // Aadhay keys naye node z mein daalo
    for (int j = 0; j < t - 1; j++) {
        z->fileNames.push_back(y->fileNames[j + t]);
        z->fileHashes.push_back(y->fileHashes[j + t]);
    }

    if (!y->isLeaf) {
        for (int j = 0; j < t; j++)
            z->children.push_back(y->children[j + t]);
    }

    // Resize y
    y->fileNames.resize(t - 1);
    y->fileHashes.resize(t - 1);
    // Children resize logic simplified for vector use
    if(!y->isLeaf) y->children.resize(t);

    node->children.insert(node->children.begin() + i + 1, z);
    node->fileNames.insert(node->fileNames.begin() + i, y->fileNames[t - 1]); // Median key move up
    node->fileHashes.insert(node->fileHashes.begin() + i, y->fileHashes[t - 1]);
}

// Helper to gather data
void getAllData(BTreeNode* node, string& dataBuffer) {
    int i;
    for (i = 0; i < node->fileNames.size(); i++) {
        if (!node->isLeaf)
            getAllData(node->children[i], dataBuffer);
        
        // Format: Filename | Hash ; (Separator)
        dataBuffer += node->fileNames[i] + "|" + node->fileHashes[i] + ";";
    }
    if (!node->isLeaf)
        getAllData(node->children[i], dataBuffer);
}

// Public function to export data
string BTree::serialize() {
    string data = "";
    if (root != nullptr) {
        getAllData(root, data);
    }
    return data;
}