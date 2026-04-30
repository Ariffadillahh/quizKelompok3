import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _namaController = TextEditingController();
  final _nimController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // VARIABEL BARU UNTUK LOADING
  bool _isLoading = false;

  Future<void> register() async {
    // Validasi form dulu
    if (!_formKey.currentState!.validate()) return;

    // Nyalakan state loading
    setState(() {
      _isLoading = true;
    });

    try {
      // 1. Buat akun di Firebase Authentication
      UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      // 2. Simpan Nama Mahasiswa ke profil Firebase Auth
      await userCredential.user?.updateDisplayName(_namaController.text.trim());
      
      // 3. Simpan data lengkap ke Cloud Firestore
      await FirebaseFirestore.instance.collection('users').doc(userCredential.user!.uid).set({
        'nama': _namaController.text.trim(),
        'nim': _nimController.text.trim(),
        'email': _emailController.text.trim(),
        'role': 'mahasiswa',
        'createdAt': FieldValue.serverTimestamp(),
      });
      
      // 4. Kirim email verifikasi (dibungkus try-catch terpisah agar kalau gagal, tidak membatalkan suksesnya registrasi)
      try {
        await userCredential.user?.sendEmailVerification();
      } catch (emailError) {
        debugPrint("Gagal kirim email verifikasi: $emailError");
        // Kita abaikan error email ini karena akun dan firestore sudah berhasil dibuat
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Registrasi berhasil. Data tersimpan di Firestore!"),
            backgroundColor: Colors.green,
          )
        );
        // Kembali ke Sign In
        Navigator.pop(context); 
      }
    } on FirebaseAuthException catch (e) {
      // Tangkap error khusus dari Firebase Auth (misal: email sudah terpakai)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Terjadi kesalahan pada Authentication"), backgroundColor: Colors.red,)
        );
      }
    } catch (e) {
      // Tangkap error lainnya (misal: internet putus)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: ${e.toString()}"), backgroundColor: Colors.red,)
        );
      }
    } finally {
      // Matikan state loading, entah prosesnya berhasil atau gagal
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Register')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              TextFormField(
                controller: _namaController,
                decoration: const InputDecoration(labelText: 'Nama Mahasiswa'),
                validator: (val) => val!.isEmpty ? 'Nama tidak boleh kosong' : null,
              ),
              TextFormField(
                controller: _nimController,
                decoration: const InputDecoration(labelText: 'NIM'),
                keyboardType: TextInputType.number,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'NIM tidak boleh kosong';
                  if (!RegExp(r'^[0-9]{10}$').hasMatch(val)) return 'NIM harus berupa 10 digit angka';
                  return null;
                },
              ),
              TextFormField(
                controller: _emailController,
                decoration: const InputDecoration(labelText: 'Email'),
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Email tidak boleh kosong';
                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(val)) return 'Format email tidak valid';
                  return null;
                },
              ),
              TextFormField(
                controller: _passwordController,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Password'),
                validator: (val) {
                  if (val == null || val.isEmpty) return 'Password tidak boleh kosong';
                  if (!RegExp(r'^(?=.*[A-Za-z])(?=.*\d)(?=.*[@$!%*#?&])[A-Za-z\d@$!%*#?&]{6,}$').hasMatch(val)) {
                    return 'Min 6 karakter, mengandung huruf, angka, dan karakter spesial';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 30),
              
              // LOGIKA TOMBOL LOADING
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  // Jika _isLoading true, tombol didisable (onPressed = null)
                  onPressed: _isLoading ? null : register,
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text('Register', style: TextStyle(fontSize: 18)),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }
}