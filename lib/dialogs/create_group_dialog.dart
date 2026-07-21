import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../services/group_service.dart';

class CreateGroupDialog extends StatefulWidget {
  const CreateGroupDialog({super.key});

  @override
  State<CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<CreateGroupDialog> {
  final TextEditingController groupNameController = TextEditingController();
  final Map<String, bool> selectedUsers = {};
  final uid = FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    final userRef = FirebaseDatabase.instance.ref('$uid/users');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.7,
        ),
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
                  child: Icon(Icons.group_add_rounded, color: Theme.of(context).primaryColor),
                ),
                const SizedBox(width: 16),
                const Text(
                  "New Group",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            TextField(
              controller: groupNameController,
              decoration: const InputDecoration(
                labelText: "Group Name",
                hintText: "e.g., Flatmates, Goa Trip",
                prefixIcon: Icon(Icons.edit_rounded),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              "Select Members",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: userRef.onValue,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                    return Center(
                      child: Text(
                        "No users available",
                        style: TextStyle(color: Colors.grey[500]),
                      ),
                    );
                  }

                  final users = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
                  final availableUsers = users.entries.where((e) => e.value['groupId'] == null).toList();

                  if (availableUsers.isEmpty) {
                    return Center(
                      child: Text(
                        "All users are already in groups",
                        style: TextStyle(color: Colors.grey[500], fontSize: 13),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: availableUsers.length,
                    itemBuilder: (context, index) {
                      final entry = availableUsers[index];
                      final userId = entry.key;
                      final user = Map<String, dynamic>.from(entry.value);

                      selectedUsers.putIfAbsent(userId, () => false);

                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          user['name'],
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                        secondary: CircleAvatar(
                          radius: 18,
                          backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          child: Text(
                            user['name'][0].toUpperCase(),
                            style: TextStyle(color: Theme.of(context).primaryColor, fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                        ),
                        value: selectedUsers[userId],
                        onChanged: (val) {
                          setState(() {
                            selectedUsers[userId] = val ?? false;
                          });
                        },
                        checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                        activeColor: Theme.of(context).primaryColor,
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("Cancel", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: createGroup,
                    child: const Text("Create"),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> createGroup() async {
    final name = groupNameController.text.trim();
    if (name.isEmpty) return;

    final members = <String, bool>{};
    selectedUsers.forEach((key, value) {
      if (value) members[key] = true;
    });

    if (members.isEmpty) return;

    final db = FirebaseDatabase.instance.ref(uid);
    final groupId = db.child('groups').push().key!;

    await db.child('groups/$groupId').set({
      "name": name,
      "members": members,
      "totalBalance": 0,
    });

    for (final userId in members.keys) {
      await db.child('users/$userId/groupId').set(groupId);
    }

    await updateGroupTotalBalance(groupId);
    if (mounted) Navigator.pop(context);
  }
}
