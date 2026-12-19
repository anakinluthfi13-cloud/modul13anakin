import '../models/loan.dart';

class LoanState {
  final List<Loan> loans;
  final bool isLoading;
  final bool isSaving;
  final String? message;
  final bool isError;

  const LoanState({
    this.loans = const [],
    this.isLoading = false,
    this.isSaving = false,
    this.message,
    this.isError = false,
  });
}
