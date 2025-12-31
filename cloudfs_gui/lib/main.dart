import 'package:flutter/material.dart';
import 'dart:io';
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart'; 
import 'package:crypto/crypto.dart'; 
import 'package:open_filex/open_filex.dart'; 

void main() {
  runApp(const CloudFSMobileApp());
}

class CloudFSMobileApp extends StatelessWidget {
  const CloudFSMobileApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'CloudFS Secure',
      theme: ThemeData.dark().copyWith(
        primaryColor: Colors.teal,
        scaffoldBackgroundColor: const Color(0xFF121212),
        cardColor: const Color(0xFF1E1E1E),
        colorScheme: ColorScheme.fromSwatch().copyWith(secondary: Colors.tealAccent),
      ),
      home: const LoginScreen(),
    );
  }
}

// --- DATA MODEL ---
class FileModel {
  final String name;
  final String content;
  final String? path; 

  FileModel({required this.name, required this.content, this.path});
}

// --- AUTHENTICATION MANAGER ---
class AuthManager {
  String hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<String> _getFilePath() async {
    final directory = await getApplicationDocumentsDirectory();
    return '${directory.path}/user_data.txt';
  }

  Future<String> registerUser(String username, String password) async {
    try {
      final path = await _getFilePath();
      final file = File(path);
      String hashedPassword = hashPassword(password);
      await file.writeAsString('$username,$hashedPassword');
      return "Success";
    } catch (e) {
      return "Error: $e";
    }
  }

  Future<bool> loginUser(String username, String password) async {
    try {
      final path = await _getFilePath();
      final file = File(path);
      if (!await file.exists()) return false;

      String content = await file.readAsString();
      List<String> parts = content.split(',');

      if (parts.length < 2) return false;

      String storedUser = parts[0];
      String storedHash = parts[1];
      String inputHash = hashPassword(password);

      if (username == storedUser && inputHash == storedHash) {
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }
}

// --- SCREEN 1: LOGIN ---
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _userController = TextEditingController();
  final TextEditingController _passController = TextEditingController();
  // AWS Public IP
  final TextEditingController _ipController = TextEditingController(text: "13.60.157.140");
  
  final AuthManager _auth = AuthManager();
  bool _isLoading = false;

  void _handleLogin() async {
    setState(() => _isLoading = true);
    bool isValid = await _auth.loginUser(_userController.text, _passController.text);
    setState(() => _isLoading = false);

    if (isValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("✅ Login Successful!"), backgroundColor: Colors.green)
      );
      _navigateToDashboard();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Invalid Credentials"), backgroundColor: Colors.red)
      );
    }
  }

  void _navigateToDashboard() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (context) => DriveDashboard(
          username: _userController.text,
          laptopIP: _ipController.text,
        ),
      ),
    );
  }

  void _showRegisterDialog() {
    final TextEditingController regUser = TextEditingController();
    final TextEditingController regPass = TextEditingController();
    bool isRegistering = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateDialog) {
          return AlertDialog(
            backgroundColor: const Color(0xFF2A2A2A),
            title: const Text("Create New Account", style: TextStyle(color: Colors.tealAccent)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Enter details to register securely.", style: TextStyle(color: Colors.grey, fontSize: 12)),
                const SizedBox(height: 20),
                TextField(
                  controller: regUser,
                  decoration: InputDecoration(
                    labelText: "New Username",
                    prefixIcon: const Icon(Icons.person, color: Colors.teal),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                  ),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: regPass,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: "New Password",
                    prefixIcon: const Icon(Icons.lock, color: Colors.teal),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    filled: true,
                    fillColor: const Color(0xFF1E1E1E),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel", style: TextStyle(color: Colors.grey)),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.teal),
                onPressed: isRegistering ? null : () async {
                  if (regUser.text.isEmpty || regPass.text.isEmpty) return;
                  setStateDialog(() => isRegistering = true);
                  String result = await _auth.registerUser(regUser.text, regPass.text);
                  setStateDialog(() => isRegistering = false);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(result == "Success" ? "✅ Registered! Please Login." : "Error: $result"), backgroundColor: Colors.blueAccent)
                    );
                  }
                },
                child: isRegistering 
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)) 
                  : const Text("Register", style: TextStyle(color: Colors.white)),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(30.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.security, size: 80, color: Colors.teal),
              const SizedBox(height: 20),
              const Text("Secure CloudFS", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              const Text("Local Hashing Authentication", style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 40),
              TextField(
                controller: _userController,
                decoration: InputDecoration(labelText: "Username", prefixIcon: const Icon(Icons.person), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: const Color(0xFF1E1E1E)),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _passController,
                obscureText: true,
                decoration: InputDecoration(labelText: "Password", prefixIcon: const Icon(Icons.lock), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: const Color(0xFF1E1E1E)),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _ipController,
                decoration: InputDecoration(labelText: "Laptop IP", prefixIcon: const Icon(Icons.computer), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: const Color(0xFF1E1E1E)),
                keyboardType: TextInputType.number,
              ),
              const SizedBox(height: 30),
              _isLoading 
                ? const CircularProgressIndicator(color: Colors.teal) 
                : Column(
                    children: [
                      SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: _handleLogin, style: ElevatedButton.styleFrom(backgroundColor: Colors.teal), child: const Text("LOGIN", style: TextStyle(color: Colors.white, fontSize: 16)))),
                      const SizedBox(height: 15),
                      TextButton.icon(onPressed: _showRegisterDialog, icon: const Icon(Icons.app_registration, color: Colors.tealAccent), label: const Text("New User? Register Here", style: TextStyle(color: Colors.tealAccent)))
                    ],
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

// --- SCREEN 2: DASHBOARD ---
class DriveDashboard extends StatefulWidget {
  final String username;
  final String laptopIP;

  const DriveDashboard({super.key, required this.username, required this.laptopIP});

  @override
  State<DriveDashboard> createState() => _DriveDashboardState();
}

class _DriveDashboardState extends State<DriveDashboard> {
  List<FileModel> _allFiles = [];
  List<FileModel> _filteredFiles = []; 
  String _statusMessage = "Connecting to Cloud...";
  bool _isUploading = false;
  
  // Storage Variables
  double _totalSpace = 100.0; // 100 MB Total
  double _usedSpace = 0.0;

  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchFilesFromServer();
  }

  // --- NEW: STORAGE CALCULATOR ---
  void _calculateStorage() {
    setState(() {
      // Har file ko 5 MB maante hain (Simulation)
      _usedSpace = (_allFiles.length * 5.0).clamp(0.0, _totalSpace);
    });
  }

  // --- NEW: DELETE FILE FUNCTION ---
  void _deleteFile(FileModel file) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF2A2A2A),
        title: const Text("Delete File?", style: TextStyle(color: Colors.redAccent)),
        content: Text("Are you sure you want to delete '${file.name}'?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Cancel", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              setState(() {
                _allFiles.remove(file); // List se hatao
                _filterFiles(_searchController.text); // Search update karo
                _calculateStorage(); // Storage kam karo
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text("File Deleted"), backgroundColor: Colors.orange)
              );
            }, 
            child: const Text("Delete", style: TextStyle(color: Colors.white))
          ),
        ],
      ),
    );
  }

  void _logout() {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Logged Out Successfully"), backgroundColor: Colors.orange)
    );
  }

  Future<void> _fetchFilesFromServer() async {
    setState(() => _statusMessage = "Fetching files from Cloud...");

    try {
      Socket socket = await Socket.connect(widget.laptopIP, 8080, timeout: const Duration(seconds: 5));
      socket.write("FETCH");

      socket.listen((List<int> event) {
        String response = utf8.decode(event);
        List<String> fileNames = response.split(',');
        
        setState(() {
          _allFiles.clear(); 
          for (var name in fileNames) {
            if (name.trim().isNotEmpty) {
              _allFiles.add(FileModel(
                name: name.trim(), 
                content: "Synced from Cloud Database", 
                path: null
              ));
            }
          }
          _filteredFiles = List.from(_allFiles);
          _statusMessage = "Sync Complete!";
          _calculateStorage(); // Update Storage
        });
        socket.destroy();
      }, onError: (e) {
        setState(() => _statusMessage = "Sync Failed");
      });

    } catch (e) {
      setState(() => _statusMessage = "Server Not Reachable");
    }
  }

  void _filterFiles(String query) {
    setState(() {
      if (query.isEmpty) {
        _filteredFiles = List.from(_allFiles);
      } else {
        String search = query.toLowerCase();
        _filteredFiles = _allFiles.where((file) {
          bool nameMatch = file.name.toLowerCase().contains(search);
          bool contentMatch = file.content.toLowerCase().contains(search);
          return nameMatch || contentMatch;
        }).toList();
      }
    });
  }

  void _openFile(FileModel file) {
    if (file.path != null) {
      OpenFilex.open(file.path!);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Opening File..."), duration: Duration(seconds: 1), backgroundColor: Colors.teal)
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("⬇️ File is on Cloud. Downloading... (Simulated)"), backgroundColor: Colors.blueAccent)
      );
    }
  }

  Future<void> _pickAndUploadFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles();

    if (result != null) {
      String fileName = result.files.single.name;
      String? filePath = result.files.single.path;

      bool exists = _allFiles.any((f) => f.name == fileName);
      if (exists) {
         ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("⚠️ File already exists!"), backgroundColor: Colors.orange),
        );
        return;
      }

      setState(() { _isUploading = true; _statusMessage = "Uploading $fileName..."; });

      try {
        Socket socket = await Socket.connect(widget.laptopIP, 8080, timeout: const Duration(seconds: 5));
        String fakeHash = "Hash_${fileName.hashCode}";
        String packet = "UPLOAD|$fileName|$fakeHash";
        socket.write(packet);

        socket.listen((List<int> event) {
          String response = utf8.decode(event);
          setState(() {
            _allFiles.add(FileModel(
              name: fileName, 
              content: "Uploaded just now.", 
              path: filePath 
            ));
            
            if (_searchController.text.isEmpty) { _filteredFiles = List.from(_allFiles); } 
            else { _filterFiles(_searchController.text); }
            _isUploading = false;
            _statusMessage = "Uploaded Successfully!";
            _calculateStorage(); // Update Storage
          });
          socket.destroy();
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Server: $response"), backgroundColor: Colors.green));
        }, onError: (e) {
          setState(() { _isUploading = false; _statusMessage = "Upload Failed"; });
        });

      } catch (e) {
        setState(() { _isUploading = false; _statusMessage = "Connection Error"; });
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Server Not Found!"), backgroundColor: Colors.red));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF2A2A2A),
        elevation: 0,
        title: Container(
          height: 45,
          decoration: BoxDecoration(color: const Color(0xFF181818), borderRadius: BorderRadius.circular(25)),
          child: TextField(
            controller: _searchController,
            onChanged: _filterFiles,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: "Search files or content...",
              hintStyle: TextStyle(color: Colors.grey),
              prefixIcon: Icon(Icons.search, color: Colors.grey),
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(vertical: 10),
            ),
          ),
        ),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), tooltip: "Sync", onPressed: _fetchFilesFromServer),
          IconButton(icon: const Icon(Icons.logout, color: Colors.redAccent), tooltip: "Logout", onPressed: _logout),
          const SizedBox(width: 10),
          CircleAvatar(backgroundColor: Colors.teal, radius: 18, child: Text(widget.username[0].toUpperCase())),
          const SizedBox(width: 15),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // --- NEW: STORAGE BAR UI ---
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.fromLTRB(10, 10, 10, 0),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFF1E1E1E), Color(0xFF252525)]),
              borderRadius: BorderRadius.circular(15),
              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 5)]
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text("Cloud Storage", style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold)),
                    Text("${_usedSpace.toStringAsFixed(1)} MB / $_totalSpace MB", style: const TextStyle(color: Colors.tealAccent, fontSize: 12)),
                  ],
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (_usedSpace / _totalSpace).clamp(0.0, 1.0),
                  backgroundColor: Colors.grey[800],
                  color: _usedSpace > 80 ? Colors.red : Colors.teal,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(5),
                ),
              ],
            ),
          ),

          if (_statusMessage != "Ready")
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(8),
              margin: const EdgeInsets.only(top: 10),
              color: _isUploading ? Colors.blue.withOpacity(0.2) : Colors.green.withOpacity(0.2),
              child: Text(_statusMessage, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: Colors.white)),
            ),
          
          const Padding(padding: EdgeInsets.fromLTRB(20, 20, 20, 10), child: Text("My Files (Cloud)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
          
          Expanded(
            child: _filteredFiles.isEmpty
                ? const Center(child: Text("No files found", style: TextStyle(color: Colors.grey)))
                : GridView.builder(
                    padding: const EdgeInsets.all(15),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2, crossAxisSpacing: 15, mainAxisSpacing: 15, childAspectRatio: 1.0,
                    ),
                    itemCount: _filteredFiles.length,
                    itemBuilder: (context, index) { return _fileCard(_filteredFiles[index]); },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _pickAndUploadFile,
        backgroundColor: Colors.white,
        icon: const Icon(Icons.add, color: Colors.teal, size: 28),
        label: const Text("New", style: TextStyle(color: Colors.teal, fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _fileCard(FileModel file) {
    IconData icon = Icons.insert_drive_file;
    Color color = Colors.grey;
    String fileName = file.name;

    if (fileName.toLowerCase().endsWith(".pdf")) { icon = Icons.picture_as_pdf; color = Colors.redAccent; }
    else if (fileName.toLowerCase().endsWith(".jpg") || fileName.toLowerCase().endsWith(".png")) { icon = Icons.image; color = Colors.purpleAccent; }
    else if (fileName.toLowerCase().endsWith(".mp4")) { icon = Icons.play_circle_fill; color = Colors.orange; }
    else if (fileName.toLowerCase().endsWith(".doc")) { icon = Icons.description; color = Colors.blue; }
    else if (fileName.toLowerCase().endsWith(".dat")) { icon = Icons.storage; color = Colors.green; }

    return GestureDetector(
      onTap: () => _openFile(file),
      onLongPress: () => _deleteFile(file), // <-- NEW: Long Press to Delete
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFF2A2A2A),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5.0),
              child: Text(fileName, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, color: Colors.white70, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 5),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5.0),
              child: Text(
                file.content, 
                textAlign: TextAlign.center, 
                maxLines: 2, 
                overflow: TextOverflow.ellipsis, 
                style: const TextStyle(fontSize: 9, color: Colors.grey)
              ),
            ),
          ],
        ),
      ),
    );
  }
}