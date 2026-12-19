import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'config/app_theme.dart';
import 'cubits/auth_cubit.dart';
import 'cubits/auth_state.dart';
import 'cubits/book_cubit.dart';
import 'cubits/book_state.dart';
import 'cubits/connectivity_cubit.dart';
import 'cubits/loan_cubit.dart';
import 'cubits/loan_state.dart';
import 'cubits/theme_cubit.dart';
import 'pages/home_page.dart';
import 'services/api_service.dart';
import 'services/local_db.dart';

final messengerKey = GlobalKey<ScaffoldMessengerState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final db = LocalDb.instance;
  final savedTheme = await ThemeCubit.loadSavedTheme(db);
  runApp(
    MyApp(
      api: ApiService(db: db),
      db: db,
      initialTheme: savedTheme,
    ),
  );
}

class MyApp extends StatelessWidget {
  final ApiService api;
  final LocalDb db;
  final ThemeMode initialTheme;

  const MyApp({
    super.key,
    required this.api,
    required this.db,
    required this.initialTheme,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => ThemeCubit(db, initialTheme)),
        BlocProvider(create: (_) => ConnectivityCubit()..startMonitoring()),
        BlocProvider(create: (_) => AuthCubit(api)..checkLogin()),
        BlocProvider(create: (_) => BookCubit(api, db)..loadBooks()),
        BlocProvider(create: (_) => LoanCubit(api, db)),
      ],
      child: MultiBlocListener(
        listeners: [
          BlocListener<AuthCubit, AuthState>(
            listenWhen: (_, current) => current.message != null,
            listener: (_, state) => messengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: state.isError ? Colors.red : Colors.green,
              ),
            ),
          ),
          BlocListener<BookCubit, BookState>(
            listenWhen: (_, current) => current.message != null,
            listener: (_, state) => messengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: state.isError ? Colors.red : Colors.green,
              ),
            ),
          ),
          BlocListener<LoanCubit, LoanState>(
            listenWhen: (_, current) => current.message != null,
            listener: (_, state) => messengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text(state.message!),
                backgroundColor: state.isError ? Colors.red : Colors.green,
              ),
            ),
          ),
          BlocListener<ConnectivityCubit, bool>(
            listenWhen: (previous, current) => previous != current,
            listener: (context, isOnline) {
              if (isOnline) {
                context.read<AuthCubit>().checkLogin();
                context.read<BookCubit>().syncBooks(notify: true);
              } else {
                messengerKey.currentState?.showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Anda sedang offline, menampilkan data tersimpan',
                    ),
                  ),
                );
              }
            },
          ),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) => MaterialApp(
            title: 'SiPustaka',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: messengerKey,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeMode,
            home: const HomePage(),
          ),
        ),
      ),
    );
  }
}
