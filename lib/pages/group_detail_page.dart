import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../dialogs/user_actions_sheet.dart';
import '../widgets/user_tile.dart';
import '../dialogs/edit_group_members_dialog.dart';
import '../widgets/skeleton.dart';
import 'user_page.dart';

class GroupDetailPage extends StatelessWidget {
  final String groupId;
  const GroupDetailPage({super.key, required this.groupId});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final db = FirebaseDatabase.instance.ref(uid);

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: StreamBuilder<DatabaseEvent>(
          stream: db.child('groups/$groupId/name').onValue,
          builder: (context, snapshot) {
            return Text(snapshot.data?.snapshot.value?.toString() ?? "Group");
          },
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_rounded),
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => EditGroupMembersDialog(groupId: groupId),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: StreamBuilder<DatabaseEvent>(
        stream: db.child('groups/$groupId').onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeletonLoading();
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: CircularProgressIndicator());
          }

          final group = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final members = Map<String, dynamic>.from(group['members'] ?? {});
          final totalBalance = group['totalBalance'] ?? 0;
          final memberIds = members.keys.toList();

          return Column(
            children: [
              _buildGroupSummary(group['name'] ?? "", totalBalance),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      "Group Members",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: StreamBuilder<DatabaseEvent>(
                  stream: db.child('users').onValue,
                  builder: (context, userSnap) {
                    if (userSnap.connectionState == ConnectionState.waiting) {
                      return ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        itemCount: 3,
                        itemBuilder: (context, index) => const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Skeleton(height: 80, borderRadius: 20),
                        ),
                      );
                    }

                    if (!userSnap.hasData || userSnap.data!.snapshot.value == null) {
                      return const SizedBox();
                    }

                    final allUsers = Map<String, dynamic>.from(userSnap.data!.snapshot.value as Map);

                    final usersInGroup = memberIds
                        .where((id) => allUsers.containsKey(id))
                        .map((id) {
                      final user = Map<String, dynamic>.from(allUsers[id]);
                      return {
                        'id': id,
                        'name': user['name'],
                        'balance': user['balance'] ?? 0,
                        'pinned': user['pinned'] == true,
                      };
                    }).toList();

                    usersInGroup.sort((a, b) {
                      final ap = a['pinned'] == true ? 1 : 0;
                      final bp = b['pinned'] == true ? 1 : 0;
                      return bp.compareTo(ap);
                    });

                    if (usersInGroup.isEmpty) {
                      return _buildEmptyMembers(context);
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                      itemCount: usersInGroup.length,
                      itemBuilder: (context, index) {
                        final user = usersInGroup[index];
                        return UserTile(
                          name: user['name'],
                          balance: user['balance'],
                          isPinned: user['pinned'],
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => UserPage(userId: user['id']),
                              ),
                            );
                          },
                          onLongPress: () {
                            showModalBottomSheet(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (_) => UserActionsSheet(
                                userId: user['id'],
                                currentName: user['name'],
                                isPinned: user['pinned'],
                                groupId: groupId,
                              ),
                            );
                          },
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(20),
          child: Skeleton(height: 160, borderRadius: 24),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Skeleton(height: 24, width: 150),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            itemCount: 5,
            itemBuilder: (context, index) => const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Skeleton(height: 80, borderRadius: 20),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildGroupSummary(String name, int balance) {
    final bool owesYou = balance >= 0;
    final Color color = owesYou ? const Color(0xFFFF4D4D) : const Color(0xFF00C853);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: owesYou 
            ? [const Color(0xFFFF6B6B), const Color(0xFFFF4D4D)]
            : [const Color(0xFF00E676), const Color(0xFF00C853)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            name.toUpperCase(),
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w900,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "₹${balance.abs()}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            owesYou ? "Total they owe you" : "Total you owe them",
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMembers(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person_off_rounded, size: 48, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            "No members in this group",
            style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.w500),
          ),
          TextButton(
            onPressed: () {
              showDialog(
                context: context,
                builder: (_) => EditGroupMembersDialog(groupId: groupId),
              );
            },
            child: const Text("Add Members"),
          ),
        ],
      ),
    );
  }
}
