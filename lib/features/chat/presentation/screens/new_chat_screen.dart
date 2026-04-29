import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../services/api_service.dart';
import '../../../auth/data/models/user_model.dart';
import '../widgets/vaani_avatar.dart';

class NewChatScreen extends ConsumerStatefulWidget {
  const NewChatScreen({super.key});

  @override
  ConsumerState<NewChatScreen> createState() =>
      _NewChatScreenState();
}

class _NewChatScreenState extends ConsumerState<NewChatScreen> {
  final _searchController = TextEditingController();
  List<UserModel> _results = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.trim().isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isSearching = true);
    try {
      final res = await ref.read(apiServiceProvider).get(
        '/users/search',
        queryParameters: {'q': query.trim()},
      );

      final data = res.data['data'] as Map<String, dynamic>;
      final rawList = data['items'] as List<dynamic>? ?? [];

      final users = rawList
          .map((u) => UserModel.fromJson(u as Map<String, dynamic>))
          .toList();

      setState(() => _results = users);
    } catch (e) {
      print('Search error: $e');
      setState(() => _results = []);
    } finally {
      setState(() => _isSearching = false);
    }
  }

  Future<void> _startChat(UserModel user) async {
    try {
      final res = await ref.read(apiServiceProvider).post(
        '/conversations',
        data: {'targetUserId': user.id},
      );

      // ADD THIS
      print('Create conversation response: ${res.data}');

      final convId =
      res.data['data']['conversation']['_id'] as String;
      if (mounted) context.pushReplacement('/chat/$convId');
    } catch (e) {
      print('Start chat error: $e');  // ADD THIS
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('$e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Chat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchController,
              autofocus: true,
              onChanged: _search,
              decoration: const InputDecoration(
                hintText: 'Search by username...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _isSearching
                ? const Center(
              child: CircularProgressIndicator(
                  color: AppColors.sentBubble),
            )
                : ListView.builder(
              itemCount: _results.length,
              itemBuilder: (context, index) {
                final user = _results[index];
                return ListTile(
                  leading: VaaniAvatar(
                    url: user.profilePhoto,
                    name: user.displayName ??
                        user.username,
                    isOnline: user.isOnline,
                  ),
                  title: Text(
                    user.displayName ?? user.username,
                    style: const TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    '@${user.username}',
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontFamily: 'Nunito',
                      fontSize: 12,
                    ),
                  ),
                  onTap: () => _startChat(user),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}