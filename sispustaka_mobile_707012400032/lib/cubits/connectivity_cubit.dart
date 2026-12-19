import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ConnectivityCubit extends Cubit<bool> {
  final Connectivity connectivity;
  StreamSubscription<List<ConnectivityResult>>? subscription;

  ConnectivityCubit({Connectivity? connectivity})
    : connectivity = connectivity ?? Connectivity(),
      super(true);

  Future<void> startMonitoring() async {
    update(await connectivity.checkConnectivity());
    subscription = connectivity.onConnectivityChanged.listen(update);
  }

  void update(List<ConnectivityResult> results) {
    emit(results.any((result) => result != ConnectivityResult.none));
  }

  @override
  Future<void> close() {
    subscription?.cancel();
    return super.close();
  }
}
