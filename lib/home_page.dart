
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'add_article_page.dart';
import 'article_details_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  List<Map<String, dynamic>> articles = [];

  String searchText = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadArticles();
  }

  // READ - Get articles from Firestore
  Future<void> loadArticles() async {
    setState(() {
      isLoading = true;
    });

    try {
      var result = await FirebaseFirestore.instance
          .collection('articles')
          .get();

      List<Map<String, dynamic>> loadedArticles = [];

      for (var doc in result.docs) {
        loadedArticles.add({
          'id': doc.id,
          ...doc.data(),
        });
      }

      if (!mounted) return;

      setState(() {
        articles = loadedArticles;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading articles: $e'),
        ),
      );
    }
  }

  // Open Add Article page
  Future<void> openAddArticle() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const AddArticlePage(),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      loadArticles();
    }
  }

  // Open Article Details page
  Future<void> openArticle(
    Map<String, dynamic> article,
  ) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ArticleDetailsPage(
          article: article,
        ),
      ),
    );

    if (!mounted) return;

    if (result == true) {
      loadArticles();
    }
  }

  @override
  Widget build(BuildContext context) {
    List<Map<String, dynamic>> filteredArticles =
        articles.where((article) {
      String title =
          (article['title'] ?? '').toString().toLowerCase();

      return title.contains(searchText.toLowerCase());
    }).toList();

    return Scaffold(
      body: Column(
        children: [
          // Blue gradient header
          Container(
            padding: const EdgeInsets.fromLTRB(
              16, 50, 16, 16,
            ),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xFF0D47A1),
                  Color(0xFF42A5F5),
                ],
              ),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'WikiHub',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      onPressed: openAddArticle,
                      icon: const Icon(
                        Icons.add_circle,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Search bar
                TextField(
                  onChanged: (value) {
                    setState(() {
                      searchText = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Search articles',
                    prefixIcon: const Icon(Icons.search),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(30),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Article list
          Expanded(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(),
                  )
                : filteredArticles.isEmpty
                    ? const Center(
                        child: Text('No articles found.'),
                      )
                    : ListView.builder(
                        itemCount: filteredArticles.length,
                        itemBuilder: (context, index) {
                          final article =
                              filteredArticles[index];

                          String imageData =
                              article['imageBase64'] ?? '';

                          String imageUrl =
                              article['imageUrl'] ?? '';

                          Widget articleImage;

                          if (imageData.isNotEmpty) {
                            try {
                              articleImage = Image.memory(
                                base64Decode(imageData),
                                width: 60,
                                height: 60,
                                fit: BoxFit.cover,
                              );
                            } catch (e) {
                              articleImage = const Icon(
                                Icons.broken_image,
                                size: 50,
                              );
                            }
                          } else if (imageUrl.isNotEmpty) {
                            articleImage = Image.network(
                              imageUrl,
                              width: 60,
                              height: 60,
                              fit: BoxFit.cover,
                            );
                          } else {
                            articleImage = const Icon(
                              Icons.article,
                              size: 50,
                            );
                          }

                          return Card(
                            margin: const EdgeInsets.all(10),
                            child: ListTile(
                              leading: articleImage,

                              title: Text(
                                article['title'] ?? '',
                              ),

                              subtitle: Text(
                                article['description'] ?? '',
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),

                              onTap: () {
                                openArticle(article);
                              },
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
