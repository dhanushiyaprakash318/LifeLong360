import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../models/contact.dart';
import '../../widgets/custom_button.dart';
import '../../widgets/custom_text_field.dart';

class AddContactScreen extends StatefulWidget {
  const AddContactScreen({super.key});

  @override
  State<AddContactScreen> createState() => _AddContactScreenState();
}

class _AddContactScreenState extends State<AddContactScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _relationController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final firestoreService = FirestoreService();
    final uid = authProvider.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Add Contact')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              children: [
                CustomTextField(
                  controller: _nameController,
                  labelText: 'Contact Name',
                  validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _phoneController,
                  labelText: 'Phone Number',
                  keyboardType: TextInputType.phone,
                  validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 20),
                CustomTextField(
                  controller: _relationController,
                  labelText: 'Relation (e.g. Son, Daughter, Friend)',
                  validator: (value) => value == null || value.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 40),
                CustomButton(
                  text: 'Save Contact',
                  isLoading: _isLoading,
                  onPressed: () async {
                    if (_formKey.currentState!.validate() && uid != null) {
                      setState(() => _isLoading = true);
                      final contact = EmergencyContact(
                        id: '',
                        name: _nameController.text.trim(),
                        phone: _phoneController.text.trim(),
                        relation: _relationController.text.trim(),
                      );
                      await firestoreService.addContact(uid, contact);
                      if (mounted) {
                        setState(() => _isLoading = false);
                        Navigator.pop(context);
                      }
                    }
                  },
                )
              ],
            ),
          ),
        ),
      ),
    );
  }
}
