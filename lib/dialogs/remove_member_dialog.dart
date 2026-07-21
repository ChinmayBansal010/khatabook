import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pocketkhata/services/group_service.dart';

class RemoveMemberDialog extends StatelessWidget {
  final String groupId;
  const RemoveMemberDialog({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Container(
        padding: const EdgeInsets.all(24),
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.6,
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
                    color: Colors.redAccent.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(Icons.person_remove_rounded, color: Colors.redAccent),
                ),
                const SizedBox(width: 16),
                const Text(
                  "Remove Member",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              "Select a member to remove from this group. Their transaction history will remain intact.",
              style: TextStyle(fontSize: 13, color: Colors.grey, height: 1.4),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: db.child('groups/$groupId/members').onValue,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                    return Center(child: Text("No members found", style: TextStyle(color: Colors.grey[400])));
                  }

                  final members = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);

                  return ListView.builder(
                    itemCount: members.keys.length,
                    itemBuilder: (context, index) {
                      final userId = members.keys.elementAt(index);
                      return StreamBuilder<DatabaseEvent>(
                        stream: db.child('users/$userId').onValue,
                        builder: (context, snap) {
                          if (!snap.hasData || snap.data!.snapshot.value == null) {
                            return const SizedBox();
                          }

                          final user = Map<String, dynamic>.from(snap.data!.snapshot.value as Map);

                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Colors.grey[50],
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              leading: CircleAvatar(
                                backgroundColor: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                                child: Text(
                                  user['name'][0].toUpperCase(),
                                  style: TextStyle(color: Theme.of(context).primaryColor, fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(
                                user['name'],
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.remove_circle_outline_rounded, color: Colors.redAccent),
                                onPressed: () async {
                                  await db.child('groups/$groupId/members/$userId').remove();
                                  await db.child('users/$userId/groupId').remove();
                                  updateGroupTotalBalance(groupId);
                                  if (context.mounted) Navigator.pop(context);
                                },
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            const SizedBox(height: 20),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text("Close", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }
}
