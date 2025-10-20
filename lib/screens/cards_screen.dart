import 'package:flutter/material.dart';
import '../models/folder.dart';
import '../models/playing_card.dart';
import '../repositories/card_repository.dart';
import '../repositories/folder_repository.dart';

class CardsScreen extends StatefulWidget {
  final Folder folder;
  const CardsScreen({super.key, required this.folder});

  @override
  State<CardsScreen> createState() => _CardsScreenState();
}

class _CardsScreenState extends State<CardsScreen> {
  late CardRepository _cardRepo;
  late FolderRepository _folderRepo;
  Future<List<PlayingCard>>? _cardsFut;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _cardRepo = await CardRepository.create();
    _folderRepo = await FolderRepository.create();
    _cardsFut = _cardRepo.getCardsByFolder(widget.folder.id!);
    setState(() {});
  }

  void _reload() {
    print('Reloading cards for folder ${widget.folder.name}');
    setState(() => _cardsFut = _cardRepo.getCardsByFolder(widget.folder.id!));
  }

  Future<void> _addCard() async {
    final unassigned = await _cardRepo.getUnassignedCards();
    if (unassigned.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('No unassigned cards left.')));
      }
      return;
    }

    PlayingCard? selected;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add card to folder'),
        content: StatefulBuilder(
          builder: (ctx, setInner) => DropdownButton<PlayingCard>(
            isExpanded: true,
            value: selected,
            hint: const Text('Select a card'),
            items: unassigned.map((c) {
              return DropdownMenuItem(value: c, child: Text('${c.name}'));
            }).toList(),
            onChanged: (val) => setInner(() => selected = val),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (selected == null) return;
              final ok = await _cardRepo.addCardToFolder(
                  cardId: selected!.id!, folderId: widget.folder.id!);
              if (!ok && mounted) {
                Navigator.pop(ctx);
                _showLimitError();
                return;
              }
              await _folderRepo.updatePreviewFromFirstCard(widget.folder.id!);
              if (mounted) Navigator.pop(ctx);
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );

    //  Immediately reload cards after dialog closes
    final cards = await _cardRepo.getCardsByFolder(widget.folder.id!);
    print("Cards in ${widget.folder.name}: ${cards.length}");
    setState(() => _cardsFut = Future.value(cards));
  }

  void _showLimitError() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Folder Full'),
        content: const Text('This folder can only hold 6 cards.'),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK'))],
      ),
    );
  }

  Future<void> _removeCard(PlayingCard c) async {
    await _cardRepo.removeFromFolder(c.id!);
    await _folderRepo.updatePreviewFromFirstCard(widget.folder.id!);
    _reload();
  }

  // Optional: lightweight warning if fewer than 3 cards
  Future<void> _warnIfUnderMin() async {
    final count = await _cardRepo.countInFolder(widget.folder.id!);
    if (count < 3 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Warning: You need at least 3 cards in this folder.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.folder.name),
        actions: [
          IconButton(
            tooltip: 'Min cards warning',
            onPressed: _warnIfUnderMin,
            icon: const Icon(Icons.info_outline),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _addCard,
        child: const Icon(Icons.add),
      ),
      body: FutureBuilder<List<PlayingCard>>(
        future: _cardsFut,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snap.hasError) {
            return Center(child: Text('Error: ${snap.error}'));
          }

          if (!snap.hasData || snap.data!.isEmpty) {
            return const Center(child: Text('No cards yet. Tap + to add.'));
          }

          final cards = snap.data!;
          return GridView.builder(
            padding: const EdgeInsets.all(12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 0.7,
            ),
            itemCount: cards.length,
            itemBuilder: (context, i) {
              final c = cards[i];
              return GestureDetector(
                onLongPress: () {
                  showDialog(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Remove card?'),
                      content: Text('Remove "${c.name}" from ${widget.folder.name}?'),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
                        ElevatedButton(
                          onPressed: () async {
                            Navigator.pop(context);
                            await _removeCard(c);
                          },
                          child: const Text('Remove'),
                        ),
                      ],
                    ),
                  );
                },
                child: _CardTile(card: c),
              );
            },
          );
        },
      ),
    );
  }
}

class _CardTile extends StatelessWidget {
  final PlayingCard card;
  const _CardTile({required this.card});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: const [
          BoxShadow(blurRadius: 6, offset: Offset(0,2), color: Colors.black12),
        ],
      ),
      child: Column(
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              child: Image.network(
                card.imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: Colors.grey.shade200,
                  alignment: Alignment.center,
                  child: const Text('Image error', textAlign: TextAlign.center),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(6.0),
            child: Text(
              card.name,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}