import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/book_cubit.dart';
import '../cubits/book_state.dart';
import '../models/book.dart';
import '../models/upload_file.dart';

class BookFormPage extends StatefulWidget {
  final Book? book;

  const BookFormPage({super.key, this.book});

  @override
  State<BookFormPage> createState() => _BookFormPageState();
}

class _BookFormPageState extends State<BookFormPage> {
  final formKey = GlobalKey<FormState>();
  late final TextEditingController judul;
  late final TextEditingController penulis;
  late final TextEditingController penerbit;
  late final TextEditingController tahun;
  late final TextEditingController stok;
  UploadFile? cover;

  @override
  void initState() {
    super.initState();
    judul = TextEditingController(text: widget.book?.judul ?? '');
    penulis = TextEditingController(text: widget.book?.penulis ?? '');
    penerbit = TextEditingController(text: widget.book?.penerbit ?? '');
    tahun = TextEditingController(
      text: widget.book?.tahunTerbit == 0
          ? ''
          : widget.book?.tahunTerbit.toString() ?? '',
    );
    stok = TextEditingController(text: widget.book?.stok.toString() ?? '');
  }

  @override
  void dispose() {
    judul.dispose();
    penulis.dispose();
    penerbit.dispose();
    tahun.dispose();
    stok.dispose();
    super.dispose();
  }

  Future<void> pickCover() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png'],
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 2 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ukuran sampul maksimal 2 MB')),
        );
      }
      return;
    }
    setState(() {
      cover = UploadFile(name: file.name, bytes: bytes);
    });
  }

  Future<void> save() async {
    if (!formKey.currentState!.validate()) return;
    final cubit = context.read<BookCubit>();
    final success = widget.book == null
        ? await cubit.createBook(
            judul.text.trim(),
            penulis.text.trim(),
            penerbit.text.trim(),
            int.parse(tahun.text),
            int.parse(stok.text),
            cover: cover,
          )
        : await cubit.updateBook(
            widget.book!.id,
            judul.text.trim(),
            penulis.text.trim(),
            penerbit.text.trim(),
            int.parse(tahun.text),
            int.parse(stok.text),
            cover: cover,
          );
    if (success && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book == null ? 'Tambah Buku' : 'Ubah Buku'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: judul,
                decoration: const InputDecoration(labelText: 'Judul'),
                validator: (value) =>
                    value == null || value.isEmpty ? 'Judul wajib diisi' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: penulis,
                decoration: const InputDecoration(labelText: 'Penulis'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Penulis wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: penerbit,
                decoration: const InputDecoration(labelText: 'Penerbit'),
                validator: (value) => value == null || value.isEmpty
                    ? 'Penerbit wajib diisi'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: tahun,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Tahun Terbit'),
                validator: (value) {
                  if (value == null || int.tryParse(value) == null) {
                    return 'Tahun terbit tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: stok,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Stok'),
                validator: (value) {
                  if (value == null || int.tryParse(value) == null) {
                    return 'Stok tidak valid';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 16),
              if (cover != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.memory(
                    cover!.bytes,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: pickCover,
                icon: const Icon(Icons.image_outlined),
                label: Text(cover == null ? 'Pilih Sampul' : 'Ganti Sampul'),
              ),
              const SizedBox(height: 20),
              BlocBuilder<BookCubit, BookState>(
                builder: (context, state) => FilledButton(
                  onPressed: state.isSaving ? null : save,
                  child: state.isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          widget.book == null
                              ? 'Tambah Buku'
                              : 'Simpan Perubahan',
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
