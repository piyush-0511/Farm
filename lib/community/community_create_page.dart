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

      // Insert into communities
      final response = await supabase.from('communities').insert({
        'name': nameController.text.trim(),
        'description': descriptionController.text.trim(),
        'created_by': user.id,
      }).select().single();

      final communityId = response['id'];

      // Insert membership for creator
      await supabase.from('memberships').insert({
        'user_id': user.id,
        'community_id': communityId,
      });

      if (context.mounted) {
        Navigator.pop(context, true); // return success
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
      appBar: AppBar(title: const Text('Create Community')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Community Name')),
            TextField(controller: descriptionController, decoration: const InputDecoration(labelText: 'Description')),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: loading ? null : createCommunity,
              child: loading ? const CircularProgressIndicator() : const Text('Create'),
            ),
          ],
        ),
      ),
    );
  }
}
