import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:pocketkhata/services/group_service.dart';
import 'remove_member_dialog.dart';

class GroupActionSheet extends StatelessWidget {
  final String currentName;
  final String groupId;
  const GroupActionSheet({super.key, required this.currentName, required this.groupId});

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
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.group_rounded, color: Theme.of(context).primaryColor),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      currentName,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
            const Divider(),
            _buildActionItem(
              context,
              icon: Icons.edit_outlined,
              label: "Rename Group",
              onTap: () => _showRenameDialog(context, db),
            ),
            _buildActionItem(
              context,
              icon: Icons.person_remove_outlined,
              label: "Remove Member",
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (_) => RemoveMemberDialog(groupId: groupId),
                );
              },
            ),
            _buildActionItem(
              context,
              icon: Icons.layers_clear_outlined,
              label: "Ungroup (Keep Users)",
              onTap: () {
                Navigator.pop(context);
                _confirmUngroup(context, db);
              },
            ),
            _buildActionItem(
              context,
              icon: Icons.delete_outline_rounded,
              label: "Delete Group & Users",
              color: Colors.redAccent,
              onTap: () {
                Navigator.pop(context);
                _confirmDeleteAll(context, db);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionItem(BuildContext context, {required IconData icon, required String label, required VoidCallback onTap, Color? color}) {
    return ListTile(
      leading: Icon(icon, color: color ?? Colors.grey[700]),
      title: Text(
        label,
        style: TextStyle(
          color: color ?? const Color(0xFF1A1A1A),
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: onTap,
      contentPadding: const EdgeInsets.symmetric(horizontal: 24),
    );
  }

  void _showRenameDialog(BuildContext context, DatabaseReference db) {
    Navigator.pop(context);
    final controller = TextEditingController(text: currentName);
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Rename Group"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: "New Name"),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final newName = controller.text.trim();
              if (newName.isNotEmpty) {
                await db.child('groups/$groupId/name').set(newName);
              }
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Save"),
          ),
        ],
      ),
    );
  }

  void _confirmUngroup(BuildContext context, DatabaseReference db) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Ungroup Users?"),
        content: const Text("This will remove the group but keep all users and their data."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final membersSnap = await db.child('groups/$groupId/members').get();
              if (membersSnap.value != null) {
                final members = Map<String, dynamic>.from(membersSnap.value as Map);
                for (final userId in members.keys) {
                  await db.child('users/$userId/groupId').remove();
                }
              }
              await db.child('groups/$groupId').remove();
              updateGroupTotalBalance(groupId);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Ungroup"),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteAll(BuildContext context, DatabaseReference db) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text("Delete Everything?"),
        content: const Text("This will permanently delete the group, all its members, and all transactions. This cannot be undone."),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              final membersSnap = await db.child('groups/$groupId/members').get();
              if (membersSnap.value != null) {
                final members = Map<String, dynamic>.from(membersSnap.value as Map);
                for (final userId in members.keys) {
                  await db.child('users/$userId').remove();
                }
              }
              await db.child('groups/$groupId').remove();
              if (dialogContext.mounted) Navigator.pop(dialogContext);
            },
            child: const Text("Delete"),
          ),
        ],
      ),
    );
  }
}
