class PlayingCard {
  int? id;
  String name;      // e.g., "Ace of Hearts"
  String suit;      // Hearts, Spades, Diamonds, Clubs
  String imageUrl;  // network image
  String? imageBytes;
  int? folderId;    // nullable → unassigned
  DateTime createdAt;

  PlayingCard({
    this.id,
    required this.name,
    required this.suit,
    required this.imageUrl,
    this.imageBytes,
    this.folderId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'suit': suit,
        'imageUrl': imageUrl,
        'imageBytes': imageBytes,
        'folderId': folderId,
        'createdAt': createdAt.toIso8601String(),
      };

  factory PlayingCard.fromMap(Map<String, dynamic> map) => PlayingCard(
        id: map['id'] as int?,
        name: map['name'] as String,
        suit: map['suit'] as String,
        imageUrl: map['imageUrl'] as String,
        imageBytes: map['imageBytes'] as String?,
        folderId: map['folderId'] as int?,
        createdAt: DateTime.parse(map['createdAt'] as String),
      );
}