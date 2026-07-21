import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../dialogs/add_user_dialog.dart';
import '../dialogs/user_actions_sheet.dart';
import '../widgets/user_tile.dart';
import '../widgets/skeleton.dart';
import 'user_page.dart';

class HomePage extends StatelessWidget {
  final ScrollController scrollController;
  final String searchQuery;
  
  const HomePage({
    super.key, 
    required this.scrollController,
    this.searchQuery = "",
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final dbRef = FirebaseDatabase.instance.ref('$uid/users');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: StreamBuilder<DatabaseEvent>(
        stream: dbRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return _buildSkeletonLoading();
          }

          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return _buildEmptyState(context);
          }

          final users = Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          
          // Filter by search query and groupId
          var userList = users.entries.where((entry) {
            final name = entry.value['name'].toString().toLowerCase();
            return entry.value['groupId'] == null && name.contains(searchQuery.toLowerCase());
          }).toList();

          if (userList.isEmpty) {
            return _buildEmptyState(context, isSearching: searchQuery.isNotEmpty);
          }

          userList.sort((a, b) {
            final ap = a.value['pinned'] == true ? 1 : 0;
            final bp = b.value['pinned'] == true ? 1 : 0;
            return bp.compareTo(ap);
          });

          int totalOwedToYou = 0;
          int totalYouOwe = 0;

          for (var entry in userList) {
            final int balance = entry.value['balance'] ?? 0;
            if (balance > 0) {
              totalOwedToYou += balance;
            } else {
              totalYouOwe += balance.abs();
            }
          }

          return ListView(
            controller: scrollController,
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
            children: [
              if (searchQuery.isEmpty) ...[
                _buildSummaryCard(context, totalOwedToYou, totalYouOwe),
                const SizedBox(height: 24),
              ],
              Text(
                searchQuery.isEmpty ? "Your Contacts" : "Search Results",
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 16),
              ...userList.map((entry) {
                final userId = entry.key;
                final user = Map<String, dynamic>.from(entry.value);
                return UserTile(
                  name: user['name'],
                  balance: user['balance'] ?? 0,
                  isPinned: user['pinned'] == true,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => UserPage(userId: userId),
                      ),
                    );
                  },
                  onLongPress: () {
                    showModalBottomSheet(
                      context: context,
                      backgroundColor: Colors.transparent,
                      builder: (_) => UserActionsSheet(
                        userId: userId,
                        currentName: user['name'],
                        isPinned: user['pinned'] == true,
                      ),
                    );
                  },
                );
              }),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          showDialog(
            context: context,
            builder: (_) => const AddUserDialog(),
          );
        },
        icon: const Icon(Icons.person_add_rounded),
        label: const Text("Add User"),
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        elevation: 4,
      ),
    );
  }

  Widget _buildSkeletonLoading() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 100),
      physics: const NeverScrollableScrollPhysics(),
      children: [
        const Skeleton(height: 160, borderRadius: 24),
        const SizedBox(height: 24),
        const Skeleton(height: 24, width: 150),
        const SizedBox(height: 16),
        ...List.generate(5, (index) => const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Skeleton(height: 80, borderRadius: 20),
        )),
      ],
    );
  }

  Widget _buildSummaryCard(BuildContext context, int owedToYou, int youOwe) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Theme.of(context).primaryColor, Theme.of(context).primaryColor.withValues(alpha: 0.7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          const Text(
            "Net Balance",
            style: TextStyle(color: Colors.white70, fontSize: 16, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Text(
            "₹${owedToYou - youOwe}",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 36,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: _buildBalanceItem(
                  "You'll Get",
                  "₹$owedToYou",
                  Icons.arrow_downward_rounded,
                  Colors.white,
                ),
              ),
              Container(width: 1, height: 40, color: Colors.white24),
              Expanded(
                child: _buildBalanceItem(
                  "You'll Give",
                  "₹$youOwe",
                  Icons.arrow_upward_rounded,
                  Colors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceItem(String label, String amount, IconData icon, Color color) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 14, color: Colors.white70),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          amount,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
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
              isSearching ? Icons.search_off_rounded : Icons.people_outline_rounded, 
              size: 64, 
              color: Colors.grey[300]
            ),
          ),
          const SizedBox(height: 24),
          Text(
            isSearching ? "No results found" : "No contacts yet",
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Color(0xFF1A1A1A)),
          ),
          const SizedBox(height: 8),
          Text(
            isSearching ? "Try a different search term" : "Add users to start tracking your khata",
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }
}
