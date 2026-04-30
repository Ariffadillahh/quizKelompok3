import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  bool _isLoading = false;
  String? _base64Image;

  // Daftar URL avatar default (Bisa pakai link gambar dari internet atau Asset)
  final List<String> _defaultAvatars = [
    "https://cdn-icons-png.flaticon.com/512/4140/4140037.png",
    "https://cdn-icons-png.flaticon.com/512/4140/4140047.png",
    "https://cdn-icons-png.flaticon.com/512/4140/4140061.png",
    "https://cdn-icons-png.flaticon.com/512/4140/4140051.png",
  ];

  @override
  void initState() {
    super.initState();
    _loadProfileImage();
  }

  Future<void> _loadProfileImage() async {
    User? user = _auth.currentUser;
    if (user != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          setState(() {
            _base64Image = data['foto_base64'];
          });
        }
      } catch (e) {
        debugPrint("Gagal memuat foto: $e");
      }
    }
  }

  // FUNGSI BARU: Pilih dari Default
  void _selectDefaultAvatar() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Pilih Avatar Default"),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _defaultAvatars.length,
            itemBuilder: (context, index) {
              return GestureDetector(
                onTap: () {
                  Navigator.pop(context);
                  _saveDefaultToFirestore(_defaultAvatars[index]);
                },
                child: CircleAvatar(
                  backgroundImage: NetworkImage(_defaultAvatars[index]),
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  // Simpan link default ke Firestore (kita simpan linknya saja agar hemat memori)
  Future<void> _saveDefaultToFirestore(String url) async {
    User? user = _auth.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {
          'foto_base64': url, // Kita simpan linknya di field yang sama
        },
      );
      setState(() => _base64Image = url);
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    final XFile? pickedFile = await _picker.pickImage(
      source: source,
      imageQuality: 25,
    );
    if (pickedFile != null) {
      _saveImageToFirestore(File(pickedFile.path));
    }
  }

  Future<void> _saveImageToFirestore(File imageFile) async {
    User? user = _auth.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);

    try {
      final bytes = await imageFile.readAsBytes();
      String base64String = base64Encode(bytes);

      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'foto_base64': base64String},
      );

      setState(() => _base64Image = base64String);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Foto profil berhasil disimpan"),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _removePhoto() async {
    User? user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // Update Firestore menjadi null atau string kosong
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {'foto_base64': null},
      );

      setState(() {
        _base64Image = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Foto profil dihapus (Kembali ke Default)"),
          ),
        );
      }
    } catch (e) {
      debugPrint(e.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Tambahkan opsi di _showPicker
  void _showPicker(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (BuildContext bc) {
        return SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_library),
                title: const Text('Galeri'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera),
                title: const Text('Kamera'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImage(ImageSource.camera);
                },
              ),
              // OPSI DEFAULT (PP KOSONG)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Hapus Foto (Default)',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _removePhoto();
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile Screen (Personalisasi)')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                CircleAvatar(
                  radius: 60,
                  backgroundColor: Colors.grey[300],
                  // Logika Tampilan: Jika startsWith 'http' maka NetworkImage, jika tidak maka Base64
                  backgroundImage: _base64Image != null
                      ? (_base64Image!.startsWith('http')
                            ? NetworkImage(_base64Image!) as ImageProvider
                            : MemoryImage(base64Decode(_base64Image!)))
                      : null,
                  child: _base64Image == null
                      ? const Icon(Icons.person, size: 60, color: Colors.white)
                      : null,
                ),
                if (_isLoading)
                  const CircularProgressIndicator(color: Colors.blue),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isLoading ? null : () => _showPicker(context),
              child: Text(_isLoading ? 'Menyimpan...' : 'Ubah Avatar'),
            ),
          ],
        ),
      ),
    );
  }
}
