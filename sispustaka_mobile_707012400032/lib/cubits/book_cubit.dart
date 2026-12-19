import 'package:flutter_bloc/flutter_bloc.dart';

import '../models/book.dart';
import '../models/upload_file.dart';
import '../services/api_service.dart';
import '../services/local_db.dart';
import 'book_state.dart';

class BookCubit extends Cubit<BookState> {
  final ApiService api;
  final LocalDb db;

  BookCubit(this.api, this.db) : super(const BookState());

  Future<void> loadBooks() async {
    if (state.books.isEmpty) {
      final cached = await db.getBooks();
      final lastSync = await db.getLastSync();
      emit(
        state.copyWith(
          books: cached,
          lastSync: lastSync,
          isLoading: cached.isEmpty,
        ),
      );
    }
    await syncBooks();
  }

  Future<void> syncBooks({bool notify = false}) async {
    if (state.isSyncing) return;
    emit(state.copyWith(isSyncing: true, isLoading: state.isLoading));
    try {
      final books = await api.getBooks();
      final now = DateTime.now();
      await db.replaceBooks(books);
      await db.saveLastSync(now);
      emit(
        state.copyWith(
          books: books,
          isOffline: false,
          lastSync: now,
          message: notify ? 'Data berhasil disinkronkan' : null,
        ),
      );
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          isOffline: e.statusCode == 0,
          errorText: state.books.isEmpty ? e.message : null,
        ),
      );
    }
  }

  Future<void> loadBookDetail(int id) async {
    try {
      final book = await api.getBook(id);
      await db.saveBook(book);
      emit(state.copyWith(books: _replaceBook(book), isOffline: false));
    } on ApiException catch (e) {
      if (e.statusCode == 0) {
        final cached = await db.getBook(id);
        if (cached != null) {
          emit(state.copyWith(books: _replaceBook(cached), isOffline: true));
        }
      } else if (e.statusCode == 404) {
        await db.deleteBook(id);
      } else {
        emit(state.copyWith(message: e.message, isError: true));
      }
    }
  }

  Future<bool> createBook(
    String judul,
    String penulis,
    String penerbit,
    int tahunTerbit,
    int stok, {
    UploadFile? cover,
  }) async {
    emit(state.copyWith(isSaving: true));
    try {
      final book = await api.createBook(
        judul,
        penulis,
        penerbit,
        tahunTerbit,
        stok,
        cover: cover,
      );
      await db.saveBook(book);
      emit(
        state.copyWith(
          books: [book, ...state.books],
          message: 'Buku berhasil ditambahkan',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          message: e.statusCode == 0
              ? 'Tidak ada koneksi. Perubahan hanya bisa dilakukan saat online.'
              : e.message,
          isError: true,
          isOffline: e.statusCode == 0,
        ),
      );
      return false;
    }
  }

  Future<bool> updateBook(
    int id,
    String judul,
    String penulis,
    String penerbit,
    int tahunTerbit,
    int stok, {
    UploadFile? cover,
  }) async {
    emit(state.copyWith(isSaving: true));
    try {
      final book = await api.updateBook(
        id,
        judul,
        penulis,
        penerbit,
        tahunTerbit,
        stok,
        cover: cover,
      );
      await db.saveBook(book);
      emit(
        state.copyWith(
          books: _replaceBook(book),
          message: 'Buku berhasil diubah',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          message: e.statusCode == 0
              ? 'Tidak ada koneksi. Perubahan hanya bisa dilakukan saat online.'
              : e.message,
          isError: true,
        ),
      );
      return false;
    }
  }

  Future<bool> deleteBook(int id) async {
    emit(state.copyWith(isSaving: true));
    try {
      await api.deleteBook(id);
      await db.deleteBook(id);
      emit(
        state.copyWith(
          books: state.books.where((book) => book.id != id).toList(),
          message: 'Buku berhasil dihapus',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(
        state.copyWith(
          message: e.statusCode == 0
              ? 'Tidak ada koneksi. Perubahan hanya bisa dilakukan saat online.'
              : e.message,
          isError: true,
        ),
      );
      return false;
    }
  }

  List<Book> _replaceBook(Book newBook) {
    final exists = state.books.any((book) => book.id == newBook.id);
    return exists
        ? state.books
              .map((book) => book.id == newBook.id ? newBook : book)
              .toList()
        : [newBook, ...state.books];
  }
}
