import 'package:cloud_functions/cloud_functions.dart';

class FunctionsService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  Future<dynamic> callFunction(String functionName, Map<String, dynamic> data) async {
    try {
      final callable = _functions.httpsCallable(functionName);
      final result = await callable.call(data);
      return result.data;
    } catch (e) {
      print('Function call error: $e');
      return null;
    }
  }
}
