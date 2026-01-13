import 'package:flutter/foundation.dart';
import '../../domain/entities/pasture.dart';
import '../../domain/usecases/get_all_pastures.dart';

class PastureStore extends ChangeNotifier {
  final GetAllPastures getAll;
  bool loading = false;
  String? error;
  List<Pasture> items = const [];

  PastureStore(this.getAll);

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      items = await getAll();
    } catch (e) {
      error = e.toString();
    } finally {
      loading = false;
      notifyListeners();
    }
  }
}