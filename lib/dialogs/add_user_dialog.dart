import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class AddUserDialog extends StatefulWidget {
  const AddUserDialog({super.key});

  @override
  State<AddUserDialog> createState() => _AddUserDialogState();
}

class _AddUserDialogState extends State<AddUserDialog> {
  final TextEditingController nameController = TextEditingController();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  late final DatabaseReference db = FirebaseDatabase.instance.ref(uid);

  Future<void> addUser() async {
    final name = nameController.text.trim();
    if (name.isEmpty) return;

    final userId = db.child('users').push().key!;

    await db.child('users/$userId').set({
      "name": name,
      "balance": 0,
      "transactions": {},
      "groupId": null,
    });

    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(Icons.person_add_rounded, color: Theme.of(context).primaryColor),
                ),
                const SizedBox(width: 16),
                const Text(
                  "Add New User",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: nameController,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: "Name",
                hintText: "Enter person's name",
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              onSubmitted: (_) => addUser(),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: Text("Cancel", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: addUser,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 50),
                    ),
                    child: const Text("Add User"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
