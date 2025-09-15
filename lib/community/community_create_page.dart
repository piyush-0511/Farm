import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CommunityCreatePage extends StatefulWidget {
  const CommunityCreatePage({super.key});

  @override
  State<CommunityCreatePage> createState() => _CommunityCreatePageState();
}

class _CommunityCreatePageState extends State<CommunityCreatePage> {
  final nameController = TextEditingController();
  final descriptionController = TextEditingController();
  final supabase = Supabase.instance.client;
  bool loading = false;

  Future<void> createCommunity() async {
    setState(() => loading = true);
    try {
      final user = supabase.auth.currentUser;
      if (user == null) throw Exception('Not logged in');

      final response = await supabase.from('communities').insert({
        'name': nameController.text.trim(),
        'description': descriptionController.text.trim(),
        'created_by': user.id,
      }).select().single();

      final communityId = response['id'];

      await supabase.from('memberships').insert({
        'user_id': user.id,
        'community_id': communityId,
      });

      if (context.mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create community: $e')),
      );
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create a Community')),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(
              Icons.agriculture,
              size: 60,
              color: Color(0xFF4CAF50),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: 'Community Name',
                hintText: 'e.g., "Organic Farmers"',
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: descriptionController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Tell us about your community...',
              ),
              maxLines: 4,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: loading ? null : createCommunity,
              child: loading
                  ? const CircularProgressIndicator(color: Colors.white)
                  : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}