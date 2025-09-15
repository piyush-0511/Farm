import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'post_like_button.dart';
import '../services/user_cache.dart';


class PostDetailPage extends StatefulWidget {
  final Map<String, dynamic> post;
  const PostDetailPage({super.key, required this.post});

  @override
  State<PostDetailPage> createState() => _PostDetailPageState();
}

class _PostDetailPageState extends State<PostDetailPage> {
  final supabase = Supabase.instance.client;
  final commentController = TextEditingController();

  late Stream<List<Map<String, dynamic>>> _commentStream;
  int _refreshKey = 0;

  Stream<List<Map<String, dynamic>>> _commentsStream() {
    return supabase
        .from('comments')
        .stream(primaryKey: ['id'])
        .eq('post_id', widget.post['id'])
        .order('created_at')
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> _addComment() async {
    if (commentController.text.trim().isEmpty) return;
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please log in')));
      return;
    }

    try {
      await supabase.from('comments').insert({
        'post_id': widget.post['id'],
        'user_id': user.id,
        'content': commentController.text.trim(),
      });
      commentController.clear();
    } catch (e) {
      debugPrint('Add comment failed: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to comment: $e')));
    }
  }

  void _refreshComments() {
    setState(() {
      _refreshKey++;
      _commentStream = _commentsStream();
    });
  }

  @override
  void initState() {
    super.initState();
    _commentStream = _commentsStream();
  }

  @override
  void dispose() {
    commentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final post = widget.post;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Post Details"),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshComments,
            tooltip: "Refresh",
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Post header
                  Card(
                    elevation: 4,
                    margin: const EdgeInsets.all(16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            post['content'] ?? '',
                            style: const TextStyle(fontSize: 16),
                          ),
                          if (post['media_url'] != null &&
                              post['media_url'].toString().isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.only(top: 12),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  post['media_url'],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  loadingBuilder: (context, child, loadingProgress) {
                                    if (loadingProgress == null) return child;
                                    return const Center(child: CircularProgressIndicator());
                                  },
                                  errorBuilder: (context, error, stackTrace) {
                                    return const Icon(Icons.broken_image, size: 50);
                                  },
                                ),
                              ),
                            ),
                          const SizedBox(height: 12),
                          PostLikeButton(postId: post['id']),
                        ],
                      ),
                    ),
                  ),

                  const Divider(height: 1, indent: 24, endIndent: 24),
                  const SizedBox(height: 8),

                  // Comments list
                  StreamBuilder<List<Map<String, dynamic>>>(
                    key: ValueKey(_refreshKey),
                    stream: _commentStream,
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final comments = snapshot.data!;
                      if (comments.isEmpty) {
                        return const Center(child: Text("No comments yet."));
                      }

                      return ListView.builder(
                        shrinkWrap: true, // crucial for fixing overflow when nested
                        physics: const NeverScrollableScrollPhysics(), // prevents ListView from trying to take up infinite space
                        itemCount: comments.length,
                        itemBuilder: (context, index) {
                          final comment = comments[index];
                          return FutureBuilder<String>(
                            future: UserCache.instance.getUserName(comment['user_id']),
                            builder: (context, nameSnap) {
                              final authorName = nameSnap.data ?? '...';
                              return Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                child: Card(
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  child: ListTile(
                                    leading: const CircleAvatar(
                                      backgroundColor: Color(0xFF8BC34A),
                                      child: Icon(Icons.person, color: Colors.white),
                                    ),
                                    title: Text(comment['content'] ?? ''),
                                    subtitle: Text(authorName),
                                  ),
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          ),

          // Add comment input
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: commentController,
                      decoration: InputDecoration(
                        hintText: "Write a comment...",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  FloatingActionButton(
                    mini: true,
                    onPressed: _addComment,
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    child: const Icon(Icons.send, color: Colors.white),
                  )
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}