import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'community_create_page.dart';
import 'community_detail_page.dart';

class CommunityListPage extends StatefulWidget {
  const CommunityListPage({super.key});

  @override
  State<CommunityListPage> createState() => _CommunityListPageState();
}

class _CommunityListPageState extends State<CommunityListPage> {
  final supabase = Supabase.instance.client;
  late Future<List<Map<String, dynamic>>> communitiesFuture;

  @override
  void initState() {
    super.initState();
    communitiesFuture = fetchCommunities();
  }

  Future<List<Map<String, dynamic>>> fetchCommunities() async {
    final response = await supabase.from('communities').select();
    return (response as List).map((e) => e as Map<String, dynamic>).toList();
  }

  void refreshList() {
    setState(() {
      communitiesFuture = fetchCommunities();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Communities'),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: communitiesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text('No communities yet.'));
          }

          final communities = snapshot.data!;
          return ListView.builder(
            itemCount: communities.length,
            itemBuilder: (context, index) {
              final c = communities[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.all(16),
                  title: Text(
                    c['name'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  subtitle: Text(
                    c['description'] ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => CommunityDetailPage(community: c),
                      ),
                    );
                  },
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final created = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => const CommunityCreatePage(),
            ),
          );
          if (created == true) refreshList();
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
