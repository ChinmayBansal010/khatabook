import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../dialogs/group_action_sheet.dart';
import 'group_detail_page.dart';
import '../dialogs/create_group_dialog.dart';
import '../widgets/skeleton.dart';

class GroupPage extends StatelessWidget {
  final String searchQuery;
  
  const GroupPage({
    super.key,
    this.searchQuery = "",
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final groupRef = FirebaseDatabase.instance.ref('$uid/groups');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<DatabaseEvent>(
        stream: groupRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeletonLoading();
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return _buildEmptyState(context);
          }

          final groups = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          
          final filteredGroups = groups.entries.where((entry) {
            final name = entry.value['name'].toString().toLowerCase();
            return name.contains(searchQuery.toLowerCase());
          }).toList();

          if (filteredGroups.isEmpty) {
            return _buildEmptyState(context, isSearching: searchQuery.isNotEmpty);
          }

          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
            itemCount: filteredGroups.length,
            itemBuilder: (context, index) {
              final entry = filteredGroups[index];
              final group = Map<String, dynamic>.from(entry.value);
              final balance = group['totalBalance'] ?? 0;
              final bool owesYou = balance >= 0;
              final Color accentColor = owesYou ? const Color(0xFFFF4D4D) : const Color(0xFF00C853);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFF1F5F9)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.02),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => GroupDetailPage(groupId: entry.key),
                        ),
                      );
                    },
                    onLongPress: () {
                      showModalBottomSheet(
                        context: context,
                        backgroundColor: Colors.transparent,
                        builder: (_) => GroupActionSheet(currentName: group['name'], groupId: entry.key),
                      );
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.group_rounded, color: Theme.of(context).primaryColor),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  group['name'],
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF1A1A1A),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  "${(group['members'] as Map?)?.length ?? 0} members",
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey[500],
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                "₹${balance.abs()}",
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                "Total Balance",
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey[400],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const CreateGroupDialog(),
          );
        },
        icon: const Icon(Icons.group_add_rounded),
        label: const Text("Create Group"),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
      itemCount: 6,
      physics: const NeverScrollableScrollPhysics(),
      itemBuilder: (context, index) => const Padding(
        padding: EdgeInsets.only(bottom: 12),
        child: Skeleton(height: 80, borderRadius: 20),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, {bool isSearching = false}) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              isSearching ? Icons.search_off_rounded : Icons.group_work_outlined, 
              size: 64, 
              color: Colors.grey[300]
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isSearching ? "No groups found" : "No groups yet",
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching ? "Try a different search term" : "Create a group to manage shared expenses",
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
