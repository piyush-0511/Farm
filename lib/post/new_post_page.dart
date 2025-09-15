import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

class NewPostPage extends StatefulWidget {
  final String? communityId;
  final Map<String, dynamic>? editPost;

  const NewPostPage({super.key, this.communityId, this.editPost});

  @override
  State<NewPostPage> createState() => _NewPostPageState();
}

class _NewPostPageState extends State<NewPostPage> {
  final supabase = Supabase.instance.client;
  final contentController = TextEditingController();
  File? _selectedFile;
  Uint8List? _webImage; // For web image bytes
  bool saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.editPost != null) {
      contentController.text = widget.editPost!['content'] ?? '';
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked != null) {
      if (kIsWeb) {
        // On web, read the file as bytes
        final bytes = await picked.readAsBytes();
        setState(() {
          _webImage = bytes;
          _selectedFile = null;
        });
      } else {
        // On mobile, use File
        setState(() {
          _selectedFile = File(picked.path);
          _webImage = null;
        });
      }
    }
  }

  Future<String?> _uploadMedia() async {
    final user = supabase.auth.currentUser;
    if (user == null) return null;

    final fileName = "${user.id}_${DateTime.now().millisecondsSinceEpoch}.jpg";
    final path = "posts/$fileName";

    try {
      if (kIsWeb && _webImage != null) {
        // Upload bytes for web
        await supabase.storage.from('post_media').uploadBinary(path, _webImage!);
      } else if (_selectedFile != null) {
        // Upload file for mobile
        await supabase.storage.from('post_media').upload(path, _selectedFile!);
      } else {
        return null;
      }

      final publicUrl = supabase.storage.from('post_media').getPublicUrl(path);
      return publicUrl;
    } catch (e) {
      debugPrint("Upload failed: $e");
      return null;
    }
  }

  Future<void> _savePost() async {
    if (contentController.text.trim().isEmpty && _selectedFile == null && _webImage == null) return;

    setState(() => saving = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Please log in')));
        return;
      }

      String? mediaUrl = widget.editPost?['media_url'];
      if (_selectedFile != null || _webImage != null) {
        final uploaded = await _uploadMedia();
        if (uploaded != null) mediaUrl = uploaded;
      }

      if (widget.editPost != null) {
        await supabase.from('posts').update({
          'content': contentController.text.trim(),
          'media_url': mediaUrl,
        }).eq('id', widget.editPost!['id']);
      } else {
        await supabase.from('posts').insert({
          'community_id': widget.communityId,
          'user_id': user.id,
          'content': contentController.text.trim(),
          'media_url': mediaUrl,
        });
      }

      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('Save post failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error saving post: $e')));
      }
    } finally {
      setState(() => saving = false);
    }
  }

  Widget _buildImagePreview() {
    if (kIsWeb && _webImage != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(_webImage!, height: 200, fit: BoxFit.cover),
      );
    } else if (_selectedFile != null) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.file(_selectedFile!, height: 200, fit: BoxFit.cover),
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.editPost != null;
    final hasImage = _selectedFile != null || _webImage != null;

    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? "Edit Post" : "Create New Post")),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(
              controller: contentController,
              maxLines: 4,
              decoration: const InputDecoration(
                hintText: "What's on your mind, farmer?",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            if (hasImage) _buildImagePreview(),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: _pickImage,
                    icon: const Icon(Icons.image),
                    label: const Text("Add Image"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF8BC34A),
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                ElevatedButton.icon(
                  onPressed: saving ? null : _savePost,
                  icon: saving
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                  )
                      : const Icon(Icons.send),
                  label: Text(isEdit ? "Update" : "Post"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Colors.white,
                  ),
                )
              ],
            )
          ],
        ),
      ),
    );
  }
}