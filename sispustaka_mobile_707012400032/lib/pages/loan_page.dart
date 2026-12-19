import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/loan_cubit.dart';
import '../cubits/loan_state.dart';

class LoanPage extends StatefulWidget {
  const LoanPage({super.key});

  @override
  State<LoanPage> createState() => _LoanPageState();
}

class _LoanPageState extends State<LoanPage> {
  @override
  void initState() {
    super.initState();
    context.read<LoanCubit>().loadLoans();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Peminjaman Saya')),
      body: BlocBuilder<LoanCubit, LoanState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state.loans.isEmpty) {
            return const Center(child: Text('Belum ada peminjaman'));
          }
          return ListView.builder(
            itemCount: state.loans.length,
            itemBuilder: (context, index) {
              final loan = state.loans[index];
              final title = loan.book == null
                  ? 'Buku #${loan.bookId}'
                  : (loan.book!['judul'] ?? 'Buku #${loan.bookId}').toString();
              final isReturned = loan.status.toLowerCase() == 'dikembalikan';
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  title: Text(title),
                  subtitle: Text(
                    'Status: ${loan.status}\n'
                    'Pinjam: ${loan.tanggalPinjam ?? "-"}',
                  ),
                  isThreeLine: true,
                  trailing: PopupMenuButton<String>(
                    onSelected: (value) async {
                      if (value == 'return') {
                        await context.read<LoanCubit>().returnLoan(loan.id);
                      } else if (value == 'delete') {
                        await context.read<LoanCubit>().deleteLoan(loan.id);
                      }
                    },
                    itemBuilder: (_) => [
                      if (!isReturned)
                        const PopupMenuItem(
                          value: 'return',
                          child: Text('Dikembalikan'),
                        ),
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Hapus'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
