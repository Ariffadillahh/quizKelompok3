import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'signin_screen.dart';
import 'about_screen.dart';
import 'profile_screen.dart';

class UserInfoScreen extends StatefulWidget {
  const UserInfoScreen({super.key});

  @override
  State<UserInfoScreen> createState() => _UserInfoScreenState();
}

class _UserInfoScreenState extends State<UserInfoScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  User? user;
  bool isVerified = false;
  bool _isSendingVerification = false;
  bool _isFetching = true; // State baru untuk loading data awal

  String? _base64Image;

  @override
  void initState() {
    super.initState();
    _loadUser();
  }

  Future<void> _loadUser() async {
    setState(() => _isFetching = true); // Mulai loading

    user = _auth.currentUser;
    await user?.reload();
    user = _auth.currentUser;

    if (user != null) {
      try {
        DocumentSnapshot doc = await FirebaseFirestore.instance
            .collection('users')
            .doc(user!.uid)
            .get();
        if (doc.exists && doc.data() != null) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          _base64Image = data['foto_base64'];
        }
      } catch (e) {
        debugPrint("Gagal memuat foto: $e");
      }
    }

    if (mounted) {
      setState(() {
        isVerified = user?.emailVerified ?? false;
        _isFetching = false; // Loading selesai
      });
    }
  }

  Future<void> _sendVerification() async {
    setState(() {
      _isSendingVerification = true;
    });

    try {
      // Pastikan user di-reload untuk mendapatkan status terbaru
      await user?.reload();
      user = FirebaseAuth.instance.currentUser;

      if (user != null && !user!.emailVerified) {
        await user?.sendEmailVerification();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Email verifikasi telah dikirim. Cek inbox/spam Anda.',
              ),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Email sudah diverifikasi.')),
          );
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(e.message ?? "Gagal mengirim email."),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingVerification = false;
        });
      }
    }
  }

  Future<void> _signOut() async {
    try {
      await _auth.signOut();
      if (mounted) {
        // Menggunakan pushReplacement agar user tidak bisa "Back" lagi ke halaman UserInfo
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const SignInScreen()),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Gagal logout: ${e.toString()}")),
        );
      }
    }
  }

  // ... (Fungsi _sendVerification dan _signOut tetap sama)

  // Widget bantuan untuk membuat baris Skeleton
  Widget _buildSkeletonLine(double width, double height) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.grey.shade300,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Info'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const AboutScreen()),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: _isFetching
              ? _buildSkeletonUI() // Tampilkan Skeleton jika sedang fetch
              : _buildMainContent(), // Tampilkan Konten asli jika selesai
        ),
      ),
    );
  }

  // Tampilan Utama
  Widget _buildMainContent() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
            _loadUser();
          },
          child: CircleAvatar(
            radius: 50,
            backgroundColor: Colors.blue.shade100,
            backgroundImage: (_base64Image != null && _base64Image!.isNotEmpty)
                ? (_base64Image!.startsWith('http')
                      ? NetworkImage(_base64Image!) as ImageProvider
                      : MemoryImage(base64Decode(_base64Image!)))
                : null,
            child: (_base64Image == null || _base64Image!.isEmpty)
                ? const Icon(Icons.account_circle, size: 80, color: Colors.blue)
                : null,
          ),
        ),
        const SizedBox(height: 10),
        TextButton.icon(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            );
            _loadUser();
          },
          icon: const Icon(Icons.edit),
          label: const Text('Edit Profile'),
        ),
        const SizedBox(height: 20),
        Text(
          'Nama: ${user?.displayName ?? "Belum diatur"}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Text('Email: ${user?.email}', style: const TextStyle(fontSize: 16)),
        const SizedBox(height: 20),
        // ... (sisanya tetap sama)
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isVerified ? Colors.green.shade100 : Colors.red.shade100,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isVerified
                ? 'Kondisi 2: Email is verified'
                : 'Kondisi 1: Email is not verified',
            style: TextStyle(
              color: isVerified ? Colors.green.shade800 : Colors.red.shade800,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (!isVerified)
          ElevatedButton.icon(
            onPressed: _isSendingVerification ? null : _sendVerification,
            icon: _isSendingVerification
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.mark_email_unread),
            label: Text(
              _isSendingVerification ? 'Mengirim...' : 'Verify Email',
            ),
          ),
        const SizedBox(height: 10),
        ElevatedButton(
          onPressed: _loadUser,
          child: const Text('Refresh Status Verifikasi'),
        ),
        const Spacer(),
        ElevatedButton.icon(
          style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: _signOut,
          icon: const Icon(Icons.logout, color: Colors.white),
          label: const Text('Sign Out', style: TextStyle(color: Colors.white)),
        ),
      ],
    );
  }

  // Tampilan Skeleton (Loading)
  Widget _buildSkeletonUI() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CircleAvatar(radius: 50, backgroundColor: Colors.grey.shade300),
        const SizedBox(height: 20),
        _buildSkeletonLine(150, 20), // Placeholder tombol edit
        const SizedBox(height: 30),
        _buildSkeletonLine(200, 25), // Placeholder Nama
        const SizedBox(height: 15),
        _buildSkeletonLine(180, 18), // Placeholder Email
        const SizedBox(height: 30),
        _buildSkeletonLine(250, 45), // Placeholder Status Box
        const SizedBox(height: 20),
        _buildSkeletonLine(140, 40), // Placeholder Tombol Verify
        const Spacer(),
        _buildSkeletonLine(120, 45), // Placeholder Tombol Sign Out
      ],
    );
  }
}
