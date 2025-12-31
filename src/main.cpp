#include <iostream>
#include "../include/btree.h"
#include "../include/file_handler.h"
#include "../include/network.h" 

using namespace std;

int main() {
    cout << "--- CloudFS Indexer: Final System ---" << endl;
    cout << "Architecture: 2-Tier (Laptop -> Cloud)" << endl;

    // 1. B-Tree Banao
    BTree myIndex(3);

    // 2. Data Folder ka Path
    string folderPath = "data"; 

    FileHandler::indexDirectory(folderPath, myIndex);


    cout << "\n--- [Local Database]: B-Tree Structure ---" << endl;
    myIndex.display();

    // 5. Cloud Sync 
    cout << "\n--- [System]: Starting Cloud Synchronization ---" << endl;

    string serializedData = myIndex.serialize();

    if(serializedData == "") {
        cout << "[Info]: No files to sync (Folder empty?)." << endl;
    } else {
        cout << "[Internal]: Serializing B-Tree Data..." << endl;
        cout << "[Packet Size]: " << serializedData.length() << " bytes" << endl;
        
       
        uploadToCloud(serializedData);
    }

    return 0;
}