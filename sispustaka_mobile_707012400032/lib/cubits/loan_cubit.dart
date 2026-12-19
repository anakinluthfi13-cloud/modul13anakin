import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/api_service.dart';
import '../services/local_db.dart';
import 'loan_state.dart';

class LoanCubit extends Cubit<LoanState> {
  final ApiService api;
  final LocalDb db;

  LoanCubit(this.api, this.db) : super(const LoanState());

  Future<void> loadLoans() async {
    final cached = await db.getLoans();
    emit(LoanState(loans: cached, isLoading: cached.isEmpty));
    try {
      final loans = await api.getLoans();
      await db.replaceLoans(loans);
      emit(LoanState(loans: loans));
    } on ApiException catch (e) {
      emit(
        LoanState(
          loans: cached,
          message: e.statusCode == 0
              ? 'Menampilkan peminjaman tersimpan'
              : e.message,
          isError: e.statusCode != 0,
        ),
      );
    }
  }

  Future<bool> borrowBook(int bookId) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final loan = await api.borrowBook(bookId);
      await db.saveLoan(loan);
      emit(
        LoanState(
          loans: [loan, ...state.loans],
          message: 'Buku berhasil dipinjam',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> returnLoan(int id) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      final loan = await api.returnLoan(id);
      await db.saveLoan(loan);
      emit(
        LoanState(
          loans: state.loans
              .map((item) => item.id == id ? loan : item)
              .toList(),
          message: 'Peminjaman berhasil dikembalikan',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }

  Future<bool> deleteLoan(int id) async {
    emit(LoanState(loans: state.loans, isSaving: true));
    try {
      await api.deleteLoan(id);
      await db.deleteLoan(id);
      emit(
        LoanState(
          loans: state.loans.where((loan) => loan.id != id).toList(),
          message: 'Peminjaman berhasil dihapus',
        ),
      );
      return true;
    } on ApiException catch (e) {
      emit(LoanState(loans: state.loans, message: e.message, isError: true));
      return false;
    }
  }
}
