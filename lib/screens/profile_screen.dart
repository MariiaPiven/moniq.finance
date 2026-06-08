import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:file_picker/file_picker.dart';
import '../database_helper.dart';
import 'login_screen.dart'; 

class ProfileScreen extends StatefulWidget {
  final int userId;
  const ProfileScreen({super.key, required this.userId});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _userEmail = "Завантаження...";
  String _username = "Користувач";
  File? _imageFile;
  String? _savedAvatarPath; // Зберігаємо шлях у форматі рядка для БД
  bool _isLoading = true;
  
  bool _isEditing = false;
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  // Завантажуємо дані з бази MySQL
  Future<void> _loadUserData() async {
    final info = await DatabaseHelper.getUserInfo(widget.userId);
    if (info != null) {
      setState(() {
        _userEmail = info['email'] ?? "Не вказано";
        _username = info['username'] ?? "Користувач";
        _nameController.text = _username;
        
        // Перевіряємо, чи є збережений шлях до фото і чи існує цей файл на ПК
        _savedAvatarPath = info['avatar_path'];
        if (_savedAvatarPath != null && _savedAvatarPath!.isNotEmpty) {
          final file = File(_savedAvatarPath!);
          if (file.existsSync()) {
            _imageFile = file;
          }
        }
        _isLoading = false;
      });
    }
  }

  // Вибір фотографії з комп'ютера
  Future<void> _pickImage() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.image,
    );

    if (result != null && result.files.single.path != null) {
      setState(() {
        _savedAvatarPath = result.files.single.path!;
        _imageFile = File(_savedAvatarPath!);
      });
      
      // Якщо ми не в режимі редагування імені, фото зберігається одразу в базу
      if (!_isEditing) {
        await DatabaseHelper.updateProfile(widget.userId, _username, _savedAvatarPath);
      }
    }
  }

  // Збереження імені та фотографії кнопкою "Зберегти"
  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) return;

    setState(() => _isLoading = true);
    
    // Зберігаємо ВСЕ в MySQL
    bool success = await DatabaseHelper.updateProfile(
      widget.userId, 
      _nameController.text.trim(),
      _savedAvatarPath
    );

    if (success) {
      setState(() {
        _username = _nameController.text.trim();
        _isEditing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Профіль успішно збережено в базі!'), backgroundColor: Colors.green),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Помилка збереження даних'), backgroundColor: Colors.red),
      );
    }
    setState(() => _isLoading = false);
  }

  void _logout() {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF3E4E3A);

    return Scaffold(
      backgroundColor: const Color(0xFFE8F5E9),
      body: _isLoading 
        ? const Center(child: CircularProgressIndicator())
        : Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // --- КРУГЛИЙ АВАТАР ---
              Stack(
                children: [
                  CircleAvatar(
                    radius: 70,
                    backgroundColor: Colors.white,
                    backgroundImage: _imageFile != null ? FileImage(_imageFile!) : null,
                    child: _imageFile == null 
                        ? Icon(Icons.person, size: 80, color: primaryColor.withOpacity(0.5)) 
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.add_a_photo, color: Colors.white, size: 20),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // --- ТЕКСТ АБО ТЕКСТОВЕ ПОЛЕ ---
              if (!_isEditing) ...[
                Text(
                  _username,
                  style: GoogleFonts.inter(fontSize: 24, fontWeight: FontWeight.bold, color: primaryColor),
                ),
                const SizedBox(height: 8),
                Text(
                  _userEmail,
                  style: GoogleFonts.inter(fontSize: 16, color: Colors.grey[700]),
                ),
              ] else ...[
                SizedBox(
                  width: 300,
                  child: TextField(
                    controller: _nameController,
                    decoration: InputDecoration(
                      labelText: "Ім'я користувача",
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
              
              const SizedBox(height: 30),
              const Divider(thickness: 1, indent: 40, endIndent: 40),
              const SizedBox(height: 30),

              // --- КНОПКИ УПРАВЛІННЯ ---
              if (!_isEditing)
                _buildProfileButton(
                  icon: Icons.edit,
                  text: "Редагувати профіль",
                  onTap: () {
                    setState(() {
                      _isEditing = true;
                    });
                  },
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ElevatedButton(
                      onPressed: () {
                        setState(() {
                          _isEditing = false;
                          _nameController.text = _username;
                        });
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        foregroundColor: Colors.black87,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("Скасувати"),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _saveProfile,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: const Text("Зберегти"),
                    ),
                  ],
                ),
                
              const SizedBox(height: 12),
              
              if (!_isEditing)
                _buildProfileButton(
                  icon: Icons.logout,
                  text: "Вийти з акаунту",
                  onTap: _logout,
                  isDanger: true,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProfileButton({
    required IconData icon, 
    required String text, 
    required VoidCallback onTap, 
    bool isDanger = false
  }) {
    return SizedBox(
      width: 250,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDanger ? Colors.red[50] : Colors.white,
          foregroundColor: isDanger ? Colors.red : const Color(0xFF3E4E3A),
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: isDanger ? Colors.red.withOpacity(0.2) : Colors.transparent),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 20),
            const SizedBox(width: 12),
            Text(text, style: GoogleFonts.inter(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}