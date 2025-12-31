import 'package:flutter/material.dart';
import '../api/auth_api.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _namaC = TextEditingController();
  final _emailC = TextEditingController();
  final _usernameC = TextEditingController();
  final _passwordC = TextEditingController();

  final _api = AuthApi();

  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _namaC.dispose();
    _emailC.dispose();
    _usernameC.dispose();
    _passwordC.dispose();
    super.dispose();
  }

  Future<void> _doRegister() async {
    setState(() { _loading = true; _error = null; });

    try {
      await _api.register(
        nama: _namaC.text.trim(),
        email: _emailC.text.trim(),
        username: _usernameC.text.trim(),
        password: _passwordC.text,
      );

      if (!mounted) return;
      Navigator.pop(context, true); // balik ke login, bawa status sukses
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Register")),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              TextField(controller: _namaC, decoration: const InputDecoration(labelText: "Nama")),
              const SizedBox(height: 12),
              TextField(controller: _emailC, decoration: const InputDecoration(labelText: "Email")),
              const SizedBox(height: 12),
              TextField(controller: _usernameC, decoration: const InputDecoration(labelText: "Username")),
              const SizedBox(height: 12),
              TextField(controller: _passwordC, obscureText: true, decoration: const InputDecoration(labelText: "Password")),
              const SizedBox(height: 14),

              if (_error != null) Text(_error!, style: const TextStyle(color: Colors.red)),
              const SizedBox(height: 10),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: ElevatedButton(
                  onPressed: _loading ? null : _doRegister,
                  child: _loading
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text("Register"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
