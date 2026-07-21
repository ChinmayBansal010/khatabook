import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:async/async.dart';
import '../services/group_service.dart';

class EditGroupMembersDialog extends StatefulWidget {
  final String groupId;
  const EditGroupMembersDialog({super.key, required this.groupId});

  @override
  State<EditGroupMembersDialog> createState() => _EditGroupMembersDialogState();
}

class _EditGroupMembersDialogState extends State<EditGroupMembersDialog> {
  final Map<String, bool> selected = {};

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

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
                  "Edit Members",
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Select users to include in this group. Removing a user will move them back to your main list.",
              style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<List<DatabaseEvent>>(
                stream: StreamZip([
                  db.child('users').onValue,
                  db.child('groups/${widget.groupId}').onValue,
                ]),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData) {
                    return const Center(child: Text("No data available"));
                  }

                  final usersSnap = snapshot.data![0].snapshot;
                  final groupSnap = snapshot.data![1].snapshot;

                  final users = usersSnap.value != null
                      ? Map<String, dynamic>.from(usersSnap.value as Map)
                      : {};

                  final group = Map<String, dynamic>.from(groupSnap.value as Map);
                  final members = Map<String, dynamic>.from(group['members'] ?? {});

                  for (final id in users.keys) {
                    selected.putIfAbsent(id, () => members.containsKey(id));
                  }

                  final userList = users.entries.toList();

                  return ListView.builder(
                    itemCount: userList.length,
                    itemBuilder: (context, index) {
                      final entry = userList[index];
                      final userId = entry.key;
                      final user = Map<String, dynamic>.from(entry.value);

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
                        value: selected[userId],
                        onChanged: (v) {
                          setState(() {
                            selected[userId] = v ?? false;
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
                    onPressed: () async {
                      final Map<String, bool> newMembers = {};
                      selected.forEach((userId, isSelected) {
                        if (isSelected) newMembers[userId] = true;
                      });

                      final groupSnap = await db.child('groups/${widget.groupId}/members').get();
                      final Map<String, dynamic> oldMembers = groupSnap.value != null
                          ? Map<String, dynamic>.from(groupSnap.value as Map)
                          : {};

                      final oldMemberIds = oldMembers.keys.toSet();
                      final newMemberIds = newMembers.keys.toSet();

                      for (final userId in oldMemberIds.difference(newMemberIds)) {
                        await db.child('users/$userId/groupId').remove();
                      }

                      for (final userId in newMemberIds.difference(oldMemberIds)) {
                        await db.child('users/$userId/groupId').set(widget.groupId);
                      }

                      await db.child('groups/${widget.groupId}/members').set(newMembers);
                      await updateGroupTotalBalance(widget.groupId);

                      if (mounted) Navigator.pop(context);
                    },
                    child: const Text("Save Changes"),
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
