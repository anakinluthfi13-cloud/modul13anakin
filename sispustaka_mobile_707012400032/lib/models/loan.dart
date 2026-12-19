class Loan {
  final int id;
  final int bookId;
  final int userId;
  final String? tanggalPinjam;
  final String? tanggalKembali;
  final String status;
  final Map<String, dynamic>? book;

  const Loan({
    required this.id,
    required this.bookId,
    required this.userId,
    this.tanggalPinjam,
    this.tanggalKembali,
    required this.status,
    this.book,
  });

  factory Loan.fromJson(Map<String, dynamic> json) {
    return Loan(
      id: int.tryParse(json['id']?.toString() ?? '') ?? 0,
      bookId: int.tryParse(json['book_id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(json['user_id']?.toString() ?? '') ?? 0,
      tanggalPinjam: json['tanggal_pinjam']?.toString(),
      tanggalKembali: json['tanggal_kembali']?.toString(),
      status: (json['status'] ?? 'Dipinjam').toString(),
      book: json['book'] is Map<String, dynamic>
          ? json['book'] as Map<String, dynamic>
          : null,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'book_id': bookId,
    'user_id': userId,
    'tanggal_pinjam': tanggalPinjam,
    'tanggal_kembali': tanggalKembali,
    'status': status,
    'synced_at': DateTime.now().toIso8601String(),
  };

  factory Loan.fromMap(Map<String, dynamic> map) {
    return Loan(
      id: int.tryParse(map['id']?.toString() ?? '') ?? 0,
      bookId: int.tryParse(map['book_id']?.toString() ?? '') ?? 0,
      userId: int.tryParse(map['user_id']?.toString() ?? '') ?? 0,
      tanggalPinjam: map['tanggal_pinjam']?.toString(),
      tanggalKembali: map['tanggal_kembali']?.toString(),
      status: (map['status'] ?? 'Dipinjam').toString(),
    );
  }
}
