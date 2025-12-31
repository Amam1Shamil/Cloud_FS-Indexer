#include "../include/file_handler.h"
#include <fstream>
#include <iostream>
#include <dirent.h> // Old style directory reading (Works on MinGW 8.1.0)
#include <cstring>

// Hash Generator Function
string FileHandler::generateHash(string filePath) {
    ifstream file(filePath, ios::binary);
    if (!file) return "";

    unsigned long long hash = 5381;
    char c;
    while (file.get(c)) {
        hash = ((hash << 5) + hash) + c; 
    }
    return to_string(hash);
}

// Folder Scanning Logic (Using dirent.h library)
void FileHandler::indexDirectory(string directoryPath, BTree& btree) {
    cout << "Scanning Directory: " << directoryPath << " ..." << endl;

    DIR *dir;
    struct dirent *ent;

    // Attempt to open the specified directory
    if ((dir = opendir(directoryPath.c_str())) != NULL) {
        // Iterate through each file in the directory
        while ((ent = readdir(dir)) != NULL) {
            string name = ent->d_name;

            // Ignore system pointers "." (current) and ".." (parent) directories
            if (name == "." || name == "..") continue;

            // Construct the full file path
            string fullPath = directoryPath + "/" + name;

            // Generate unique hash for the file content
            string fileHash = generateHash(fullPath);
            
            // If hash is valid (ensures it is a file, not a sub-folder)
            if(fileHash != "") {
                btree.insert(name, fileHash);
                cout << "[Scanned]: " << name << " -> Hash: " << fileHash << endl;
            }
        }
        closedir(dir);
    } else {
        // Error handling if directory is not found
        cout << "Error: Could not open directory " << directoryPath << endl;
    }
}