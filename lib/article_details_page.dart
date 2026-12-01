import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'add_article_page.dart';

class ArticleDetailsPage extends StatelessWidget {
  final Map<String, dynamic> article;

  const ArticleDetailsPage({super.key, required this.article});
  Future<void> deleteArticle(BuildContext context) async {
    bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Delete Article?'),
          content: const Text('Are you sure you want to delete this article?'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context, false);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('articles')
          .doc(article['id'])
          .delete();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Article deleted successfully')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error deleting article: $e')));
    }
  }
  @override
  Widget build(BuildContext context) {
    String imageData = article['imageBase64'] ?? '';
    String imageUrl = article['imageUrl'] ?? '';
    Widget articleImage = const SizedBox.shrink();
    if (imageData.isNotEmpty) {
      try {
        articleImage = Image.memory(
          base64Decode(imageData),
          width: double.infinity,
          height: 250,
          fit: BoxFit.cover,
        );
      } catch (e) {
        articleImage = const Icon(Icons.broken_image, size: 60);
      }
    } else if (imageUrl.isNotEmpty) {
      articleImage = Image.network(
        imageUrl,
        width: double.infinity,
        height: 250,
        fit: BoxFit.cover,
      );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Article Details')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (imageData.isNotEmpty || imageUrl.isNotEmpty) articleImage,
          const SizedBox(height: 16),
          Text(
            article['title'] ?? '',
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Text(
            article['description'] ?? '',
            style: const TextStyle(fontSize: 16),
          ),

          const SizedBox(height: 25),

          Row(
            children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: () async {
                    final result = await Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddArticlePage(article: article),
                      ),
                    );

                    if (result == true && context.mounted) {
                      Navigator.pop(context, true);
                    }
                  },
                  child: const Text('Edit'),
                ),
              ),

              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    deleteArticle(context);
                  },
                  child: const Text('Delete'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
