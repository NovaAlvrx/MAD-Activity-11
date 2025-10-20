import 'package:flutter/material.dart';
import '../repositories/folder_repository.dart';
import '../repositories/card_repository.dart';
import '../models/folder.dart';
import 'cards_screen.dart';

class FoldersScreen extends StatefulWidget {
  const FoldersScreen({super.key});

  @override
  State<FoldersScreen> createState() => _FoldersScreenState();
}

class _FoldersScreenState extends State<FoldersScreen> {
  late FolderRepository _folderRepo;
  late CardRepository _cardRepo;
  Future<List<Folder>>? _foldersFut;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _folderRepo = await FolderRepository.create();
    _cardRepo = await CardRepository.create();
    setState(() => _foldersFut = _folderRepo.getAllFolders());
  }

  Future<void> _refresh() async {
    setState(() => _foldersFut = _folderRepo.getAllFolders());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Folders')),
      body: FutureBuilder<List<Folder>>(
        future: _foldersFut,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final folders = snap.data!;
          if (folders.isEmpty) return const Center(child: Text('No folders'));
          return RefreshIndicator(
            onRefresh: _refresh,
            child: GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.0,
              ),
              itemCount: folders.length,
              itemBuilder: (context, i) => FutureBuilder<int>(
                future: _folderRepo.countCardsInFolder(folders[i].id!),
                builder: (context, countSnap) {
                  final count = countSnap.data ?? 0;
                  return _FolderTile(
                    folder: folders[i],
                    count: count,
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => CardsScreen(folder: folders[i])),
                      );
                      // After returning, update preview and refresh
                      await _folderRepo.updatePreviewFromFirstCard(folders[i].id!);
                      await _refresh();
                    },
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }
}

class _FolderTile extends StatelessWidget {
  final Folder folder;
  final int count;
  final VoidCallback onTap;
  const _FolderTile({required this.folder, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final preview = folder.previewImage;
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white, borderRadius: BorderRadius.circular(16), boxShadow: const [
            BoxShadow(blurRadius: 8, offset: Offset(0,2), color: Colors.black12),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: preview == null
                    ? Container(
                        color: Colors.grey.shade200,
                        child: const Center(child: Text('No preview')),
                      )
                    : Image.network(
                        preview,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          color: Colors.grey.shade200,
                          child: const Center(child: Text('Image error')),
                        ),
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(folder.name, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text('$count cards', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}