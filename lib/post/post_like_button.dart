import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class PostLikeButton extends StatefulWidget {
  final String postId;
  const PostLikeButton({super.key, required this.postId});

  @override
  State<PostLikeButton> createState() => _PostLikeButtonState();
}

class _PostLikeButtonState extends State<PostLikeButton> {
  int likeCount = 0;
  bool isLiked = false;
  bool loading = true;

  final supabase = Supabase.instance.client;

  Future<void> _loadLikes() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      // If not logged in, just load total likes
      final likesResponse = await supabase
          .from('likes')
          .select('id')
          .eq('post_id', widget.postId);
      setState(() {
        likeCount = (likesResponse as List).length;
        isLiked = false;
        loading = false;
      });
      return;
    }

    final likesResponse = await supabase
        .from('likes')
        .select('id')
        .eq('post_id', widget.postId);

    final userLikeResponse = await supabase
        .from('likes')
        .select('id')
        .eq('post_id', widget.postId)
        .eq('user_id', user.id);

    setState(() {
      likeCount = (likesResponse as List).length;
      isLiked = (userLikeResponse as List).isNotEmpty;
      loading = false;
    });
  }

  Future<void> _toggleLike() async {
    final user = supabase.auth.currentUser;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be logged in to like posts')),
      );
      return;
    }

    if (isLiked) {
      // remove like
      await supabase
          .from('likes')
          .delete()
          .eq('post_id', widget.postId)
          .eq('user_id', user.id);
    } else {
      // add like
      await supabase.from('likes').insert({
        'post_id': widget.postId,
        'user_id': user.id,
      });
    }
    // Re-fetch to update UI
    await _loadLikes();
  }

  @override
  void initState() {
    super.initState();
    _loadLikes();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }

    return Row(
      children: [
        IconButton(
          onPressed: _toggleLike,
          icon: Icon(
            isLiked ? Icons.favorite : Icons.favorite_border,
            color: isLiked ? Colors.red : Colors.grey[700],
          ),
        ),
        Text(
          '$likeCount',
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }
}