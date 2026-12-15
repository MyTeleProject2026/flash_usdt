import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:my_app/bottomnavigationbar.dart';
import 'package:my_app/provider/authprovider.dart';
import 'package:provider/provider.dart';

class CreateAccountScreen extends StatefulWidget {
  const CreateAccountScreen({super.key});

  @override
  State<CreateAccountScreen> createState() => _CreateAccountScreenState();
}

class _CreateAccountScreenState extends State<CreateAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _name = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _name.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    try {
      await context.read<authprovider>().register(
        _name.text, _email.text, _password.text,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => HomePage()),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.toString().replaceFirst('Exception: ', ''))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;
    return isIOS
        ? CupertinoPageScaffold(
            navigationBar: const CupertinoNavigationBar(
              middle: Text('Create Account'),
            ),
            child: SafeArea(child: _buildForm(isIOS: true)),
          )
        : Scaffold(
            appBar: AppBar(title: const Text('Create Account')),
            body: _buildForm(isIOS: false),
          );
  }

  Widget _buildForm({required bool isIOS}) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Create your account', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              const SizedBox(height: 20),
              if (isIOS)
                CupertinoTextFormFieldRow(
                  controller: _name,
                  placeholder: 'Name',
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter your name' : null,
                )
              else
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(labelText: 'Name', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter your name' : null,
                ),
              const SizedBox(height: 14),
              if (isIOS)
                CupertinoTextFormFieldRow(
                  controller: _email,
                  placeholder: 'Email',
                  keyboardType: TextInputType.emailAddress,
                  validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null,
                )
              else
                TextFormField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email', border: OutlineInputBorder()),
                  validator: (v) => v == null || !v.contains('@') ? 'Enter a valid email' : null,
                ),
              const SizedBox(height: 14),
              if (isIOS)
                CupertinoTextFormFieldRow(
                  controller: _password,
                  placeholder: 'Password (at least 8 characters)',
                  obscureText: true,
                  validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null,
                )
              else
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Password (at least 8 characters)', border: OutlineInputBorder()),
                  validator: (v) => v == null || v.length < 8 ? 'Use at least 8 characters' : null,
                ),
              const SizedBox(height: 24),
              Consumer<authprovider>(
                builder: (context, auth, _) => isIOS
                    ? CupertinoButton.filled(
                        onPressed: auth.isLoading ? null : _register,
                        child: auth.isLoading ? const CupertinoActivityIndicator() : const Text('Create Account'),
                      )
                    : SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: auth.isLoading ? null : _register,
                          child: auth.isLoading ? const CircularProgressIndicator() : const Text('Create Account'),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
