import 'package:http/browser_client.dart';
import 'package:http/http.dart' as http;

/// Browser client with Laravel session cookies enabled for API requests.
http.Client createHttpClient() {
  final client = BrowserClient();
  client.withCredentials = true;
  return client;
}
