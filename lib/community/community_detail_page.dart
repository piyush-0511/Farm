import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityDetailPage extends StatefulWidget {
  final Map<String, dynamic> community;
  const CommunityDetailPage({super.key, required this.community});

  @override
  State<CommunityDetailPage> createState() => _CommunityDetailPageState();
}

class _CommunityDetailPageState extends State<CommunityDetailPage> {
  final postController = TextEditingController();
  bool posting = false;
  List<Map<String, dynamic>> posts = [];
  RealtimeChannel? _channel;

  Future<void> addPost() async {
    if (postController.text.trim().isEmpty) return;
    setState(() => posting = true);

    try {
      final supabase = Supabase.instance.client;
      final user = supabase.auth.currentUser;

      if (user == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You must be logged in to post')),
        );
        return;
      }

      await supabase.from('posts').insert({
        'community_id': widget.community['id'],
        'user_id': user.id,
        'content': postController.text.trim(),
      });

      postController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to add post: $e')),
      );
    } finally {
      setState(() => posting = false);
    }
  }

  Future<void> _reloadPosts() async {
    final supabase = Supabase.instance.client;
    final data = await supabase
        .from('posts')
        .select('id, content, created_at, users(name)')
        .eq('community_id', widget.community['id'])
        .order('created_at', ascending: false);

    setState(() {
      posts = List<Map<String, dynamic>>.from(data);
    });
  }

  void _subscribeToRealtime() {
    final supabase = Supabase.instance.client;
    _channel = supabase.channel('posts_channel_${widget.community['id']}')
      ..onPostgresChanges(
        event: PostgresChangeEvent.insert,
        schema: 'public',
        table: 'posts',
        filter: PostgresChangeFilter(
          column: 'community_id',
          type: PostgresChangeFilterType.eq,
          value: widget.community['id'],
        ),
        callback: (payload) {
          final newPost = Map<String, dynamic>.from(payload.newRecord);
          setState(() => posts.insert(0, newPost));
        },
      )
      ..subscribe();
  }

  @override
  void initState() {
    super.initState();
    _reloadPosts();
    _subscribeToRealtime();
  }

  @override
  void dispose() {
    postController.dispose();
    if (_channel != null) {
      Supabase.instance.client.removeChannel(_channel!);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.community['name'] ?? 'Community')),
      body: Column(
        children: [
          // --- Community header ---
          Card(
            margin: const EdgeInsets.all(12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.community['name'] ?? '',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.community['description'] ?? '',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ),

          // --- Posts list ---
          Expanded(
            child: posts.isEmpty
                ? const Center(child: Text('No posts yet. Be the first!'))
                : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: posts.length,
              itemBuilder: (context, index) {
                final post = posts[index];
                final author = post['users']?['name'] ?? 'Unknown';
                final content = post['content'] ?? '';
                final createdAt = DateTime.tryParse(post['created_at'] ?? '');
                final timeText = createdAt != null
                    ? '${createdAt.day}/${createdAt.month} ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
                    : '';

                return Card(
                  margin: const EdgeInsets.symmetric(vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(author, style: const TextStyle(fontWeight: FontWeight.bold)),
                            Text(timeText, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(content, style: const TextStyle(fontSize: 15)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          // --- Add post input ---
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: postController,
                      decoration: const InputDecoration(
                        hintText: 'Write a post...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                      minLines: 1,
                      maxLines: 3,
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: posting ? null : addPost,
                    style: ElevatedButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.all(14),
                    ),
                    child: posting
                        ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
