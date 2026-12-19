import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../config/api_config.dart';
import '../cubits/auth_cubit.dart';
import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../cubits/connectivity_cubit.dart';
import '../cubits/loan_cubit.dart';
import '../cubits/theme_cubit.dart';
import '../models/book.dart';
import 'auth_pages.dart';
import 'book_form_page.dart';
import 'loan_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    final connectivity = context.watch<ConnectivityCubit>().state;
    final bookState = context.watch<BookCubit>().state;
    final isDark = context.watch<ThemeCubit>().isDark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SiPustaka'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Mode terang' : 'Mode gelap',
            icon: Icon(isDark ? Icons.light_mode : Icons.dark_mode),
            onPressed: () => context.read<ThemeCubit>().toggleTheme(),
          ),
          IconButton(
            tooltip: 'Peminjaman',
            icon: const Icon(Icons.assignment_outlined),
            onPressed: auth.isLoggedIn
                ? () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoanPage()),
                  )
                : () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
          ),
          auth.isLoggedIn
              ? PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'logout') {
                      context.read<AuthCubit>().logout();
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(enabled: false, child: Text(auth.user!.name)),
                    const PopupMenuItem(value: 'logout', child: Text('Logout')),
                  ],
                )
              : TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const LoginPage()),
                  ),
                  child: const Text('Login'),
                ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<BookCubit>().loadBooks(),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              color: (!connectivity || bookState.isOffline)
                  ? Colors.red.withValues(alpha: 0.12)
                  : Colors.green.withValues(alpha: 0.12),
              child: Text(
                bookState.isSyncing
                    ? 'Menyinkronkan data...'
                    : (!connectivity || bookState.isOffline)
                    ? 'Offline • sinkron terakhir: ${bookState.lastSync == null ? "-" : bookState.lastSync.toString()}'
                    : 'Online • sinkron terakhir: ${bookState.lastSync == null ? "-" : bookState.lastSync.toString()}',
              ),
            ),
            Expanded(child: _bookList(context, bookState)),
          ],
        ),
      ),
      floatingActionButton: auth.isLoggedIn
          ? FloatingActionButton.extended(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const BookFormPage()),
              ),
              icon: const Icon(Icons.add),
              label: const Text('Tambah Buku'),
            )
          : null,
    );
  }

  Widget _bookList(BuildContext context, BookState state) {
    if (state.isLoading && state.books.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.errorText != null && state.books.isEmpty) {
      return ListView(
        children: [
          const SizedBox(height: 100),
          Center(child: Text(state.errorText!)),
          TextButton(
            onPressed: () => context.read<BookCubit>().loadBooks(),
            child: const Text('Coba Lagi'),
          ),
        ],
      );
    }
    if (state.books.isEmpty) {
      return ListView(
        children: const [
          SizedBox(height: 100),
          Center(child: Text('Belum ada buku')),
        ],
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: state.books.length,
      itemBuilder: (context, index) {
        final book = state.books[index];
        return Card(
          child: ListTile(
            contentPadding: const EdgeInsets.all(12),
            leading: book.coverUrl == null
                ? const SizedBox(width: 56, child: Icon(Icons.book, size: 40))
                : ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(
                      '${ApiConfig.baseUrl}/books/${book.id}/cover',
                      width: 56,
                      height: 80,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const Icon(Icons.broken_image),
                    ),
                  ),
            title: Text(book.judul),
            subtitle: Text(
              '${book.penulis} • ${book.penerbit}\n'
              'Tahun ${book.tahunTerbit} • Stok ${book.stok}',
            ),
            isThreeLine: true,
            onTap: () => showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              builder: (_) => _BookDetail(book: book),
            ),
          ),
        );
      },
    );
  }
}

class _BookDetail extends StatelessWidget {
  final Book book;

  const _BookDetail({required this.book});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthCubit>().state;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (book.coverUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  '${ApiConfig.baseUrl}/books/${book.id}/cover',
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) =>
                      const SizedBox(height: 120, child: Icon(Icons.book)),
                ),
              ),
            const SizedBox(height: 16),
            Text(book.judul, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Penulis: ${book.penulis}'),
            Text('Penerbit: ${book.penerbit}'),
            Text('Tahun: ${book.tahunTerbit}'),
            Text('Stok: ${book.stok}'),
            const SizedBox(height: 20),
            if (auth.isLoggedIn) ...[
              FilledButton.icon(
                onPressed: () async {
                  final loanCubit = context.read<LoanCubit>();
                  await loanCubit.borrowBook(book.id);
                },
                icon: const Icon(Icons.add_shopping_cart),
                label: const Text('Pinjam Buku'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => BookFormPage(book: book),
                        ),
                      ),
                      child: const Text('Ubah'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.red,
                      ),
                      onPressed: () async {
                        final success = await context
                            .read<BookCubit>()
                            .deleteBook(book.id);
                        if (success && context.mounted) Navigator.pop(context);
                      },
                      child: const Text('Hapus'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
