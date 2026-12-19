class Book {
  final int id;
  final String judul;
  final String penulis;
  final String penerbit;
  final int tahunTerbit;
  final int stok;
  final String? coverUrl;

  const Book({
    required this.id,
    required this.judul,
    required this.penulis,
    required this.penerbit,
    required this.tahunTerbit,
    required this.stok,
    this.coverUrl,
  });

  factory Book.fromJson(Map<String, dynamic> json) {
    return Book(
      id: int.parse(json['id'].toString()),
      judul: (json['judul'] ?? '').toString(),
      penulis: (json['penulis'] ?? '').toString(),
      penerbit: (json['penerbit'] ?? '').toString(),
      tahunTerbit: int.tryParse(json['tahun_terbit']?.toString() ?? '') ?? 0,
      stok: int.tryParse(json['stok']?.toString() ?? '') ?? 0,
      coverUrl: json['cover_url']?.toString(),
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'judul': judul,
    'penulis': penulis,
    'penerbit': penerbit,
    'tahun_terbit': tahunTerbit,
    'stok': stok,
    'cover_url': coverUrl,
    'synced_at': DateTime.now().toIso8601String(),
  };

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      id: map['id'] is int ? map['id'] as int : int.parse(map['id'].toString()),
      judul: (map['judul'] ?? '').toString(),
      penulis: (map['penulis'] ?? '').toString(),
      penerbit: (map['penerbit'] ?? '').toString(),
      tahunTerbit: int.tryParse(map['tahun_terbit']?.toString() ?? '') ?? 0,
      stok: int.tryParse(map['stok']?.toString() ?? '') ?? 0,
      coverUrl: map['cover_url']?.toString(),
    );
  }
}
