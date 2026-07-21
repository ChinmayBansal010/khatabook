import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class MoveToGroupSheet extends StatelessWidget {
  final String userId;
  final String currentGroupId;

  const MoveToGroupSheet({
    super.key,
    required this.userId,
    required this.currentGroupId,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[200],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Text(
                "Move to Group",
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
              ),
            ),
            const Divider(),
            StreamBuilder<DatabaseEvent>(
              stream: db.child('groups').onValue,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(),
                  );
                }

                if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Text("No other groups available"),
                  );
                }

                final groups = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
                final otherGroups = groups.entries.where((e) => e.key != currentGroupId).toList();

                if (otherGroups.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Text("No other groups available", style: TextStyle(color: Colors.grey)),
                  );
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: otherGroups.length,
                  itemBuilder: (context, index) {
                    final entry = otherGroups[index];
                    final groupId = entry.key;
                    final group = Map<String, dynamic>.from(entry.value);

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 4),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.group_rounded, color: Theme.of(context).primaryColor, size: 20),
                      ),
                      title: Text(
                        group['name'],
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
                      ),
                      onTap: () async {
                        await db.child('groups/$currentGroupId/members/$userId').remove();
                        await db.child('groups/$groupId/members/$userId').set(true);
                        await db.child('users/$userId/groupId').set(groupId);

                        await _updateGroupTotal(currentGroupId);
                        await _updateGroupTotal(groupId);

                        if (context.mounted) Navigator.pop(context);
                      },
                    );
                  },
                );
              },
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Future<void> _updateGroupTotal(String groupId) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);
    final groupSnap = await db.child('groups/$groupId').get();
    if (groupSnap.value == null) return;

    final group = Map<String, dynamic>.from(groupSnap.value as Map);
    final members = Map<String, dynamic>.from(group['members'] ?? {});

    int total = 0;
    for (final userId in members.keys) {
      final balSnap = await db.child('users/$userId/balance').get();
      total += int.tryParse(balSnap.value.toString()) ?? 0;
    }

    await db.child('groups/$groupId/totalBalance').set(total);
  }
}
