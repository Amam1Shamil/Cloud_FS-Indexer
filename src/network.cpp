#include "../include/network.h"
#include <winsock2.h>
#include <ws2tcpip.h>
#include <iostream>

#pragma comment(lib, "ws2_32.lib")

using namespace std;

// Yeh function B-Tree ka data Cloud pe bhejega
void uploadToCloud(string dataToSend) {
    WSADATA wsaData;
    SOCKET sock = INVALID_SOCKET;
    struct sockaddr_in serv_addr;
    char buffer[1024] = {0};

    // 1. Start Winsock
    if (WSAStartup(MAKEWORD(2, 2), &wsaData) != 0) {
        cout << "Networking Error: WSAStartup failed" << endl;
        return;
    }

    // 2. Create Socket
    if ((sock = socket(AF_INET, SOCK_STREAM, 0)) == INVALID_SOCKET) {
        cout << "Networking Error: Socket creation failed" << endl;
        return;
    }

    serv_addr.sin_family = AF_INET;
    serv_addr.sin_port = htons(8080); // Wahi port jo server ka hai

    // 3. Connect to Server (127.0.0.1 filhal Localhost hai)
    // Jab AWS pe jayenge to yahan AWS ka IP ayega.
    serv_addr.sin_addr.s_addr = inet_addr("127.0.0.1");

    if (connect(sock, (struct sockaddr*)&serv_addr, sizeof(serv_addr)) < 0) {
        cout << "\n[Cloud Error]: Server Offline hai! (Is Server running?)" << endl;
        return;
    }

    // 4. Send Data
    cout << "\n[Sync]: Sending Data to Cloud..." << endl;
    send(sock, dataToSend.c_str(), dataToSend.length(), 0);

    // 5. Receive Confirmation
    int valread = recv(sock, buffer, 1024, 0);
    cout << "[Cloud Response]: " << buffer << endl;

    closesocket(sock);
    WSACleanup();
}