import 'package:flutter/material.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  bool isDarkMode = false;

  @override
  Widget build(BuildContext context) {
    // Catatan untuk Raka: Untuk membuat dark mode berlaku ke seluruh aplikasi,
    // nilai isDarkMode ini idealnya dikelola di level main.dart menggunakan
    // State Management (seperti Provider) atau ValueNotifier.
    // Di sini kita ubah tema khusus halaman ini saja sebagai simulasi UI.
    
    return Theme(
      data: isDarkMode ? ThemeData.dark() : ThemeData.light(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('About Aplikasi'),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const SizedBox(height: 40),
              Icon(Icons.flutter_dash, size: 100, color: isDarkMode ? Colors.white : Colors.blue),
              const SizedBox(height: 20),
              const Text(
                'Aplikasi Autentikasi Firebase',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              const Text(
                'Aplikasi ini dibuat untuk memenuhi Kuis 4 Pemrograman Mobile dengan studi kasus implementasi Firebase Authentication di lingkungan Politeknik Negeri Jakarta.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16),
              ),
              const SizedBox(height: 40),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.brightness_6),
                title: const Text('Dark Mode'),
                trailing: Switch(
                  value: isDarkMode,
                  onChanged: (value) {
                    setState(() {
                      isDarkMode = value;
                    });
                  },
                ),
              ),
              const Divider(),
              const Spacer(),
              const Text(
                'Versi 1.0.0',
                style: TextStyle(color: Colors.grey),
              )
            ],
          ),
        ),
      ),
    );
  }
}