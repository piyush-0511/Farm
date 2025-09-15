import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../post/post_like_button.dart';
import '../services/user_cache.dart';
import '../post/new_post_page.dart';
import '../post/post_detail_page.dart';

class CommunityDetailPage extends StatefulWidget {
  final Map<String, dynamic> community;
  const CommunityDetailPage({super.key, required this.community});

  @override
  State<CommunityDetailPage> createState() => _CommunityDetailPageState();
}

class _CommunityDetailPageState extends State<CommunityDetailPage> {
  final supabase = Supabase.instance.client;
  bool _isMember = false;
  int _memberCount = 0;

  @override
  void initState() {
    super.initState();
    _loadMembership();
    _loadMemberCount();
  }

  Future<void> _loadMembership() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      setState(() => _isMember = false);
      return;
    }

    try {
      final res = await supabase
          .from('memberships')
          .select('user_id')
          .eq('community_id', widget.community['id'])
          .eq('user_id', uid);

      if (res is List) {
        setState(() => _isMember = res.isNotEmpty);
      } else {
        setState(() => _isMember = false);
      }
    } catch (e) {
      debugPrint('Error loading membership: $e');
      setState(() => _isMember = false);
    }
  }

  Future<void> _loadMemberCount() async {
    try {
      final res = await supabase
          .from('memberships')
          .select('user_id')
          .eq('community_id', widget.community['id']);

      if (res is List) {
        setState(() => _memberCount = res.length);
      } else {
        setState(() => _memberCount = 0);
      }
    } catch (e) {
      debugPrint('Error loading member count: $e');
      setState(() => _memberCount = 0);
    }
  }

  Future<void> _joinCommunity() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Please log in first')));
      return;
    }
    try {
      await supabase.from('memberships').insert({
        'user_id': uid,
        'community_id': widget.community['id'],
      });
      await _loadMembership();
      await _loadMemberCount();
    } catch (e) {
      debugPrint('Join failed: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to join: $e')));
    }
  }

  Future<void> _refreshCommunity() async {
    await _loadMembership();
    await _loadMemberCount();
    setState(() {}); // trigger rebuild so StreamBuilder restarts
  }

  Future<void> _leaveCommunity() async {
    final uid = supabase.auth.currentUser?.id;
    if (uid == null) return;
    try {
      await supabase
          .from('memberships')
          .delete()
          .eq('user_id', uid)
          .eq('community_id', widget.community['id']);
      await _loadMembership();
      await _loadMemberCount();
    } catch (e) {
      debugPrint('Leave failed: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to leave: $e')));
    }
  }

  String? _extractStoragePath(String? publicUrl) {
    if (publicUrl == null || publicUrl.isEmpty) return null;
    try {
      final uri = Uri.parse(publicUrl);
      final segs = uri.pathSegments;
      final idx = segs.indexOf('post_media');
      if (idx >= 0 && idx < segs.length - 1) {
        final pathSegs = segs.sublist(idx + 1);
        return pathSegs.join('/');
      }
      if (segs.length >= 2) {
        return segs.sublist(segs.length - 2).join('/');
      }
    } catch (e) {
      debugPrint('Failed to extract path from url: $e');
    }
    return null;
  }

  Future<void> _deletePost(String postId, String? mediaUrl) async {
    try {
      await supabase.from('posts').delete().eq('id', postId);
      final path = _extractStoragePath(mediaUrl);
      if (path != null) {
        try {
          await supabase.storage.from('post_media').remove([path]);
        } catch (e) {
          debugPrint('Failed to remove media from storage: $e');
        }
      }
    } catch (e) {
      debugPrint('Delete post failed: $e');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Failed to delete post: $e')));
    }
  }

  Stream<List<Map<String, dynamic>>> postsStream() {
    return supabase
        .from('posts')
        .stream(primaryKey: ['id'])
        .eq('community_id', widget.community['id'])
        .order('created_at', ascending: false)
        .map((rows) => List<Map<String, dynamic>>.from(rows));
  }

  Future<void> _navigateToNewPost({Map<String, dynamic>? editPost}) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NewPostPage(
          communityId: widget.community['id'],
          editPost: editPost,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = supabase.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.community['name'] ?? 'Community'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refreshCommunity,
            tooltip: "Refresh",
          ),
          TextButton.icon(
            onPressed: _isMember ? _leaveCommunity : _joinCommunity,
            icon: Icon(
              _isMember ? Icons.person_remove : Icons.person_add,
              color: _isMember ? Colors.red : Colors.white,
            ),
            label: Text(
              _isMember ? "Leave" : "Join",
              style: TextStyle(
                color: _isMember ? Colors.red : Colors.white,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              elevation: 6,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.community['name'] ?? '',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF4CAF50),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      widget.community['description'] ?? '',
                      style: const TextStyle(fontSize: 16),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(Icons.people, color: Colors.grey),
                        const SizedBox(width: 4),
                        Text(
                          "$_memberCount Members",
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: postsStream(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final posts = snapshot.data!;
                if (posts.isEmpty) {
                  return const Center(child: Text("No posts yet."));
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: posts.length,
                  itemBuilder: (context, index) {
                    final post = posts[index];
                    final isOwner = uid != null && post['user_id'] == uid;

                    DateTime? createdAt;
                    final raw = post['created_at'];
                    if (raw is String) createdAt = DateTime.tryParse(raw);
                    if (raw is DateTime) createdAt = raw;
                    if (raw is int) {
                      createdAt = DateTime.fromMillisecondsSinceEpoch(raw);
                    }
                    final timeText = createdAt != null
                        ? '${createdAt.day}/${createdAt.month} ${createdAt.hour}:${createdAt.minute.toString().padLeft(2, '0')}'
                        : '';

                    return FutureBuilder<String>(
                      future: UserCache.instance.getUserName(post['user_id']),
                      builder: (context, nameSnapshot) {
                        final author = nameSnapshot.data ?? '...';

                        return InkWell(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => PostDetailPage(post: post),
                              ),
                            );
                          },
                          child: Card(
                            elevation: 4,
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16)),
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        author,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                          color: Color(0xFF333333),
                                        ),
                                      ),
                                      Text(
                                        timeText,
                                        style: const TextStyle(
                                            color: Colors.grey, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  if (post['content'] != null &&
                                      post['content'].toString().isNotEmpty)
                                    Text(post['content']),
                                  if (post['media_url'] != null &&
                                      post['media_url'].toString().isNotEmpty)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 8),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.network(
                                          post['media_url'],
                                          errorBuilder: (context, error, stackTrace) {
                                            return const Icon(Icons.broken_image, size: 50);
                                          },
                                          loadingBuilder: (context, child, loadingProgress) {
                                            if (loadingProgress == null) {
                                              return child;
                                            }
                                            return const Center(child: CircularProgressIndicator());
                                          },
                                        ),
                                      ),
                                    ),
                                  Row(
                                    children: [
                                      PostLikeButton(postId: post['id']),
                                      const Spacer(),
                                      if (isOwner) ...[
                                        IconButton(
                                          icon: const Icon(Icons.edit, color: Colors.blue),
                                          onPressed: () => _navigateToNewPost(editPost: post),
                                        ),
                                        IconButton(
                                          icon: const Icon(Icons.delete, color: Colors.red),
                                          onPressed: () => _deletePost(post['id'], post['media_url']),
                                        ),
                                      ]
                                    ],
                                  ),
                                ],
                              ),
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
          if (_isMember)
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () => _navigateToNewPost(),
                        icon: const Icon(Icons.edit),
                        label: const Text("Write a new post..."),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Theme.of(context).colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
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