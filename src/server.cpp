#include <iostream>
#include <winsock2.h>
#include <fstream>
#include <sstream>
#include <vector>
#include <ctime>
#include <algorithm> 

using namespace std;

#pragma comment(lib, "ws2_32.lib")

// --- B-TREE & DB ENGINE ---
struct BTreeNode {
    bool isLeaf;
    vector<string> fileHashes; 
    vector<string> fileNames; 
    vector<BTreeNode*> children;
    BTreeNode(bool leaf) { isLeaf = leaf; }
};

class BTree {
    BTreeNode* root;
    int t; 
public:
    BTree(int _t) { root = nullptr; t = _t; }

    bool search(string hash) {
        return (root == nullptr) ? false : searchRecursive(root, hash);
    }

    bool searchRecursive(BTreeNode* node, string hash) {
        int i = 0;
        while (i < node->fileHashes.size() && hash > node->fileHashes[i]) i++;
        if (i < node->fileHashes.size() && node->fileHashes[i] == hash) return true;
        if (node->isLeaf) return false;
        return searchRecursive(node->children[i], hash);
    }

    void insert(string hash, string name) {
        if (root == nullptr) {
            root = new BTreeNode(true);
            root->fileHashes.push_back(hash);
            root->fileNames.push_back(name);
        } else {
            if (root->fileHashes.size() == 2 * t - 1) {
                BTreeNode* s = new BTreeNode(false);
                s->children.push_back(root);
                splitChild(s, 0, root);
                int i = 0;
                if (s->fileHashes[0] < hash) i++;
                insertNonFull(s->children[i], hash, name);
                root = s;
            } else {
                insertNonFull(root, hash, name);
            }
        }
    }

private:
    void insertNonFull(BTreeNode* node, string hash, string name) {
        int i = node->fileHashes.size() - 1;
        if (node->isLeaf) {
            node->fileHashes.push_back(""); node->fileNames.push_back(""); 
            while (i >= 0 && node->fileHashes[i] > hash) {
                node->fileHashes[i + 1] = node->fileHashes[i];
                node->fileNames[i + 1] = node->fileNames[i];
                i--;
            }
            node->fileHashes[i + 1] = hash; node->fileNames[i + 1] = name;
        } else {
            while (i >= 0 && node->fileHashes[i] > hash) i--;
            if (node->children[i + 1]->fileHashes.size() == 2 * t - 1) {
                splitChild(node, i + 1, node->children[i + 1]);
                if (node->fileHashes[i + 1] < hash) i++;
            }
            insertNonFull(node->children[i + 1], hash, name);
        }
    }

    void splitChild(BTreeNode* node, int i, BTreeNode* y) {
        BTreeNode* z = new BTreeNode(y->isLeaf);
        for (int j = 0; j < t - 1; j++) {
            z->fileHashes.push_back(y->fileHashes[j + t]);
            z->fileNames.push_back(y->fileNames[j + t]);
        }
        if (!y->isLeaf) {
            for (int j = 0; j < t; j++) z->children.push_back(y->children[j + t]);
        }
        y->fileHashes.resize(t - 1); y->fileNames.resize(t - 1);
        if(!y->isLeaf) y->children.resize(t);
        node->children.insert(node->children.begin() + i + 1, z);
        node->fileHashes.insert(node->fileHashes.begin() + i, y->fileHashes[t - 1]);
        node->fileNames.insert(node->fileNames.begin() + i, y->fileNames[t - 1]);
    }
};

class CloudDB {
    string dbFileName;
    BTree* index;

public:
    CloudDB(string filename) {
        dbFileName = filename;
        index = new BTree(3);
        loadDataIntoBTree();
    }

    // --- FIX 1: SAFE LOADING (Skip Garbage Lines) ---
    void loadDataIntoBTree() {
        ifstream db(dbFileName);
        if (!db.good()) {
            ofstream create(dbFileName);
            create << "--- CLOUDFS INDEXER v1.0 DATABASE ---" << endl;
            create.close();
            return;
        }

        string line;
        cout << "[System]: Loading B-Tree from Disk..." << endl;
        while (getline(db, line)) {
            // Agar line mein '|' nahi hai ya line bohot choti hai (Garbage), to SKIP karo
            if (line.find('|') == string::npos || line.length() < 10) continue;
            
            size_t lastPipe = line.find_last_of('|');
            size_t secondLastPipe = line.find_last_of('|', lastPipe - 1);
            
            if (lastPipe != string::npos && secondLastPipe != string::npos) {
                string hash = line.substr(secondLastPipe + 1, lastPipe - secondLastPipe - 1);
                string name = line.substr(lastPipe + 1);
                
                // Cleanup
                hash.erase(remove(hash.begin(), hash.end(), ' '), hash.end());
                size_t first = name.find_first_not_of(' ');
                if(first != string::npos) name = name.substr(first);

                index->insert(hash, name);
            }
        }
        cout << "[System]: B-Tree Built Successfully!" << endl;
    }

    string getAllFiles() {
        ifstream db(dbFileName);
        string line, fileList = "";
        while (getline(db, line)) {
            // Garbage Check here too
            if (line.find('|') == string::npos || line.length() < 10) continue;

            size_t lastPipe = line.find_last_of('|');
            if (lastPipe != string::npos) {
                string filename = line.substr(lastPipe + 1);
                size_t first = filename.find_first_not_of(' ');
                if(first != string::npos) filename = filename.substr(first);
                fileList += filename + ",";
            }
        }
        return fileList;
    }

    void insertRecord(string rawData) {
        stringstream ss(rawData);
        string segment;
        
        while (getline(ss, segment, ';')) {
            if (segment.find("UPLOAD|") != string::npos) {
                size_t firstPipe = segment.find('|');
                size_t secondPipe = segment.find('|', firstPipe + 1);

                if (firstPipe != string::npos && secondPipe != string::npos) {
                    string fileName = segment.substr(firstPipe + 1, secondPipe - firstPipe - 1);
                    string fileHash = segment.substr(secondPipe + 1);

                    if (index->search(fileHash)) {
                        cout << "[B-Tree]: Duplicate Found (O(log n)). Skipping..." << endl;
                    } else {
                        index->insert(fileHash, fileName);
                        
                        ofstream db(dbFileName, ios::app);
                        db << rand() % 9000 + 1000 << " | " 
                           << "TIMESTAMP" << " | " 
                           << fileHash << " | " 
                           << fileName << endl;
                        
                        cout << "[B-Tree]: Inserted -> " << fileName << endl;
                    }
                }
            }
        }
    }
};

int main() {
    cout << "--- Cloud Tier 2: Secure Database Server ---" << endl;
    CloudDB myDB("CloudFS_Storage.dat");

    WSADATA wsaData;
    SOCKET serverSocket, clientSocket;
    struct sockaddr_in serverAddr, clientAddr;
    int addrLen = sizeof(clientAddr);
    char buffer[4096];

    WSAStartup(MAKEWORD(2, 2), &wsaData);
    serverSocket = socket(AF_INET, SOCK_STREAM, 0);
    serverAddr.sin_family = AF_INET;
    serverAddr.sin_addr.s_addr = INADDR_ANY;
    serverAddr.sin_port = htons(8080);

    bind(serverSocket, (struct sockaddr*)&serverAddr, sizeof(serverAddr));
    listen(serverSocket, 3);

    cout << "[Server]: Listening on Port 8080..." << endl;

    while (true) {
        clientSocket = accept(serverSocket, (struct sockaddr*)&clientAddr, &addrLen);
        if (clientSocket != INVALID_SOCKET) {
            cout << "\n[Network]: Connection Request Received..." << endl;
            int valread = recv(clientSocket, buffer, 4096, 0);
            if (valread > 0) {
                buffer[valread] = '\0';
                string request = buffer;

                // --- FIX 2: SECURITY FILTER (BLOCK BOTS) ---
                // Agar request hamare format ki nahi hai, to reject karo
                bool isValid = false;
                if (request.find("FETCH") == 0) isValid = true;
                if (request.find("UPLOAD|") == 0) isValid = true;
                if (request.find("MOBILE_CLIENT") == 0) isValid = true;

                if (!isValid) {
                    cout << "[SECURITY]: Blocked Junk Request from Bot." << endl;
                    closesocket(clientSocket);
                    continue; // Loop ke start par jao
                }

                // Process Valid Request
                if (request.find("FETCH") == 0) {
                    string files = myDB.getAllFiles();
                    send(clientSocket, files.c_str(), files.length(), 0);
                    cout << "[Sent]: File list sent to Mobile." << endl;
                } else {
                    myDB.insertRecord(request);
                    string response = "Server: B-Tree Index Updated.";
                    send(clientSocket, response.c_str(), response.length(), 0);
                }
            }
            closesocket(clientSocket);
        }
    }
    closesocket(serverSocket);
    WSACleanup();
    return 0;
}