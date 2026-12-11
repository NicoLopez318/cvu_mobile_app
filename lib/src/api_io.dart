import 'package:http/http.dart' as http;

/// Native (mobile/desktop) client. Cookies are managed by ApiClient.
http.Client createHttpClient() => http.Client();
