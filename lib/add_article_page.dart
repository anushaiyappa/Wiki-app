import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddArticlePage extends StatefulWidget {
  final Map<String, dynamic>? article;

  const AddArticlePage({super.key, this.article});

  @override
  State<AddArticlePage> createState() => _AddArticlePageState();
}

class _AddArticlePageState extends State<AddArticlePage> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();

  XFile? selectedImage;
  String imageBase64 = '';
  bool isSaving = false;

  bool get isEditing => widget.article != null;

  @override
  void initState() {
    super.initState();

    titleController.text = widget.article?['title'] ?? '';
    descriptionController.text = widget.article?['description'] ?? '';

    imageBase64 = widget.article?['imageBase64'] ?? '';
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    super.dispose();
  }

  // Select and resize image
  Future<void> selectImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 60,
      );

      if (image != null && mounted) {
        setState(() {
          selectedImage = image;
        });
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Image selection error: $e')));
    }
  }

  // Save or update article
  Future<void> saveArticle() async {
    String title = titleController.text.trim();
    String description = descriptionController.text.trim();

    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter article title')),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      String savedImage = imageBase64;

      // Convert selected image into Base64
      if (selectedImage != null) {
        final imageBytes = await selectedImage!.readAsBytes();

        savedImage = base64Encode(imageBytes);

        // Keep document safely below Firestore's 1 MiB limit
        if (savedImage.length > 700 * 1024) {
          throw Exception('Image is too large. Please select a smaller image.');
        }
      }

      Map<String, dynamic> articleData = {
        'title': title,
        'description': description,
        'imageBase64': savedImage,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      if (isEditing) {
        // Update existing article
        await FirebaseFirestore.instance
            .collection('articles')
            .doc(widget.article!['id'])
            .update(articleData);
      } else {
        // Create new article
        articleData['createdAt'] = FieldValue.serverTimestamp();

        await FirebaseFirestore.instance
            .collection('articles')
            .add(articleData);
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isEditing
                ? 'Article updated successfully'
                : 'Article added successfully',
          ),
        ),
      );

      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit Article' : 'Add Article')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            controller: titleController,
            decoration: const InputDecoration(
              labelText: 'Article Title',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          TextField(
            controller: descriptionController,
            maxLines: 6,
            decoration: const InputDecoration(
              labelText: 'Description',
              border: OutlineInputBorder(),
            ),
          ),

          const SizedBox(height: 16),

          // New image preview
          if (selectedImage != null)
            FutureBuilder(
              future: selectedImage!.readAsBytes(),
              builder: (context, snapshot) {
                if (snapshot.hasData) {
                  return Image.memory(
                    snapshot.data!,
                    height: 200,
                    fit: BoxFit.cover,
                  );
                }

                return const SizedBox(
                  height: 200,
                  child: Center(child: CircularProgressIndicator()),
                );
              },
            )
          // Existing Base64 image preview
          else if (imageBase64.isNotEmpty)
            Image.memory(
              base64Decode(imageBase64),
              height: 200,
              fit: BoxFit.cover,
            )
          // Older article image URL support
          else if ((widget.article?['imageUrl'] ?? '').isNotEmpty)
            Image.network(
              widget.article!['imageUrl'],
              height: 200,
              fit: BoxFit.cover,
            ),

          const SizedBox(height: 12),

          ElevatedButton.icon(
            onPressed: isSaving ? null : selectImage,
            icon: const Icon(Icons.image),
            label: const Text('Select Image'),
          ),

          const SizedBox(height: 16),

          ElevatedButton(
            onPressed: isSaving ? null : saveArticle,
            child: isSaving
                ? const SizedBox(
                    height: 22,
                    width: 22,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(isEditing ? 'Update Article' : 'Save Article'),
          ),
        ],
      ),
    );
  }
}
