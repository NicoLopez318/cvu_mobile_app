import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String apiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://youthful-salmon-dinosaur-81.hostingersite.com',
);

class AuthResult {
  const AuthResult._(this.status, {this.emailVerified = false, this.message});

  const AuthResult.signedIn({bool emailVerified = false})
    : this._(AuthStatus.signedIn, emailVerified: emailVerified);

  const AuthResult.challenge() : this._(AuthStatus.challenge);

  const AuthResult.ok() : this._(AuthStatus.ok);

  const AuthResult.failure(String message)
    : this._(AuthStatus.failure, message: message);

  final AuthStatus status;
  final bool emailVerified;
  final String? message;

  bool get signedIn => status == AuthStatus.signedIn;
  bool get challengeRequired => status == AuthStatus.challenge;
  bool get ok => status != AuthStatus.failure;
  String? get error => status == AuthStatus.failure ? message : null;
}

enum AuthStatus { signedIn, challenge, ok, failure }

class UserProfile {
  const UserProfile._(this.status, {
    this.message,
    this.name,
    this.email,
    this.studentId,
    this.username,
    this.course,
    this.yearLevel,
    this.role,
    this.accountType,
    this.organization,
    this.organizationDescription,
    this.profileComplete,
    this.emailVerified,
    this.xp,
    this.avatar,
    this.updatedAt,
    this.twoFactor,
  });

  const UserProfile.success({
    required String name,
    required String email,
    String? studentId,
    String? username,
    String? course,
    String? yearLevel,
    String? role,
    String? accountType,
    String? organization,
    String? organizationDescription,
    bool? profileComplete,
    bool? emailVerified,
    int? xp,
    String? avatar,
    String? updatedAt,
    bool? twoFactor,
  }) : this._(
    ProfileStatus.success,
    name: name,
    email: email,
    studentId: studentId,
    username: username,
    course: course,
    yearLevel: yearLevel,
    role: role,
    accountType: accountType,
    organization: organization,
    organizationDescription: organizationDescription,
    profileComplete: profileComplete,
    emailVerified: emailVerified,
    xp: xp,
    avatar: avatar,
    updatedAt: updatedAt,
    twoFactor: twoFactor,
  );

  const UserProfile.failure(String message)
    : this._(ProfileStatus.failure, message: message);

  final ProfileStatus status;
  final String? message;
  final String? name;
  final String? email;
  final String? studentId;
  final String? username;
  final String? course;
  final String? yearLevel;
  final String? role;
  final String? accountType;
  final String? organization;
  final String? organizationDescription;
  final bool? profileComplete;
  final bool? emailVerified;
  final int? xp;
  final String? avatar;
  final String? updatedAt;
  final bool? twoFactor;

  bool get ok => status == ProfileStatus.success;
  String? get error => status == ProfileStatus.failure ? message : null;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile.success(
    name: json['name'] as String? ?? '',
    email: json['email'] as String? ?? '',
    studentId: json['student_id'] as String?,
    username: json['username'] as String?,
    course: json['course'] as String?,
    yearLevel: json['year_level'] as String?,
    role: json['role'] as String?,
    accountType: json['account_type'] as String?,
    organization: json['organization'] as String?,
    organizationDescription: json['organization_description'] as String?,
    profileComplete: ApiClient._asBool(json['profile_complete']),
    emailVerified: ApiClient._asBool(json['email_verified']),
    xp: int.tryParse(json['xp']?.toString() ?? '0') ?? 0,
    avatar: json['avatar'] as String?,
    updatedAt: json['updated_at'] as String?,
    twoFactor: ApiClient._asBool(json['two_factor']),
  );
}

enum ProfileStatus { success, failure }

class MobileRecord {
  const MobileRecord({
    required this.id,
    required this.number,
    required this.offense,
    required this.severity,
    required this.department,
    required this.supervisor,
    required this.status,
    required this.approvedMinutes,
    required this.requiredMinutes,
    required this.feedback,
    required this.attendance,
    required this.modules,
  });

  factory MobileRecord.fromJson(Map<String, dynamic> json) => MobileRecord(
    id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    number: json['number'] as String? ?? '',
    offense: json['offense'] as String? ?? '',
    severity: json['severity'] as String? ?? '',
    department: json['department'] as String? ?? '',
    supervisor: json['supervisor'] as String? ?? '',
    status: json['status'] as String? ?? '',
    approvedMinutes: int.tryParse(json['approved_minutes']?.toString() ?? '0') ?? 0,
    requiredMinutes: int.tryParse(json['required_minutes']?.toString() ?? '0') ?? 0,
    feedback: (json['feedback'] as List<dynamic>?)?.cast<String>() ?? const [],
    attendance: (json['attendance'] as List<dynamic>?)
        ?.map((a) => MobileAttendance.fromJson(a as Map<String, dynamic>))
        .toList() ?? const [],
    modules: (json['modules'] as List<dynamic>?)
        ?.map((m) => MobileModule.fromJson(m as Map<String, dynamic>))
        .toList() ?? const [],
  );

  final int id;
  final String number;
  final String offense;
  final String severity;
  final String department;
  final String supervisor;
  final String status;
  final int approvedMinutes;
  final int requiredMinutes;
  final List<String> feedback;
  final List<MobileAttendance> attendance;
  final List<MobileModule> modules;
}

class MobileAttendance {
  const MobileAttendance({
    required this.id,
    required this.timeIn,
    required this.timeOut,
    required this.minutes,
    required this.status,
    required this.reviewNote,
  });

  factory MobileAttendance.fromJson(Map<String, dynamic> json) => MobileAttendance(
    id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    timeIn: json['time_in'] != null ? DateTime.tryParse(json['time_in'] as String) : null,
    timeOut: json['time_out'] != null ? DateTime.tryParse(json['time_out'] as String) : null,
    minutes: int.tryParse(json['minutes']?.toString() ?? '0') ?? 0,
    status: json['status'] as String? ?? '',
    reviewNote: json['review_note'] as String? ?? '',
  );

  final int id;
  final DateTime? timeIn;
  final DateTime? timeOut;
  final int minutes;
  final String status;
  final String reviewNote;
}

class MobileModule {
  const MobileModule({
    required this.module,
    required this.title,
    required this.requiredMinutes,
    required this.unlocked,
    required this.status,
    required this.answer,
  });

  factory MobileModule.fromJson(Map<String, dynamic> json) => MobileModule(
    module: json['module'] as String? ?? '',
    title: json['title'] as String? ?? '',
    requiredMinutes: int.tryParse(json['required_minutes']?.toString() ?? '0') ?? 0,
    unlocked: json['unlocked'] is bool ? json['unlocked'] : false,
    status: json['status'] as String? ?? '',
    answer: json['answer'] as String? ?? '',
  );

  final String module;
  final String title;
  final int requiredMinutes;
  final bool unlocked;
  final String status;
  final String answer;
}

class RecordList {
  const RecordList._(this.status, {this.message, this.name, this.records, this.studentIdConfirmed});

  const RecordList.success({String? name, List<MobileRecord>? records, bool? studentIdConfirmed})
    : this._(RecordListStatus.success, name: name, records: records, studentIdConfirmed: studentIdConfirmed);

  const RecordList.failure(String message) : this._(RecordListStatus.failure, message: message);

  final RecordListStatus status;
  final String? message;
  final String? name;
  final List<MobileRecord>? records;
  final bool? studentIdConfirmed;

  bool get ok => status == RecordListStatus.success;
  String? get error => status == RecordListStatus.failure ? message : null;
}

enum RecordListStatus { success, failure }

class MobileEvent {
  const MobileEvent({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.startsAt,
    required this.endsAt,
    required this.points,
    required this.capacity,
    required this.type,
    required this.status,
  });

  factory MobileEvent.fromJson(Map<String, dynamic> json) => MobileEvent(
    id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    venue: json['venue'] as String? ?? '',
    startsAt: json['starts_at'] != null ? DateTime.tryParse(json['starts_at'] as String) : null,
    endsAt: json['ends_at'] != null ? DateTime.tryParse(json['ends_at'] as String) : null,
    points: int.tryParse(json['points']?.toString() ?? '0') ?? 0,
    capacity: int.tryParse(json['capacity']?.toString() ?? '0') ?? 0,
    type: json['type'] as String? ?? '',
    status: json['status'] as String? ?? '',
  );

  final int id;
  final String title;
  final String description;
  final String venue;
  final DateTime? startsAt;
  final DateTime? endsAt;
  final int points;
  final int capacity;
  final String type;
  final String status;
}

class EventList {
  const EventList._(this.status, {this.message, this.events});

  const EventList.success(List<MobileEvent>? events) : this._(EventListStatus.success, events: events);

  const EventList.failure(String message) : this._(EventListStatus.failure, message: message);

  final EventListStatus status;
  final String? message;
  final List<MobileEvent>? events;

  bool get ok => status == EventListStatus.success;
  String? get error => status == EventListStatus.failure ? message : null;
}

enum EventListStatus { success, failure }

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  http.Client _client;
  static const Duration _timeout = Duration(seconds: 15);
  final Map<String, String> _cookies = <String, String>{};
  String? _csrf;

  bool get hasSession => _cookies.isNotEmpty;

  void setClient(http.Client client) {
    _client = client;
  }

  Future<void> _primeCsrf() async {
    if (_csrf != null && _cookies.isNotEmpty) return;
    final response = await _client
        .get(
          Uri.parse('$apiBaseUrl/mobile/cvu/session'),
          headers: {'Accept': 'application/json'},
        )
        .timeout(_timeout);
    _storeCookies(response);
    final body = _decode(response);
    final csrf = body?['csrf'];
    if (csrf is String && csrf.isNotEmpty) _csrf = csrf;
  }

  Map<String, String> _jsonHeaders() => _headers()..['Content-Type'] = 'application/json';

  Map<String, String> _headers() {
    final headers = <String, String>{'Accept': 'application/json'};
    if (_cookies.isNotEmpty) {
      headers['Cookie'] = _cookies.entries
          .map((entry) => '${entry.key}=${entry.value}')
          .join('; ');
    }
    final csrf = _csrf;
    if (csrf != null) headers['X-CSRF-TOKEN'] = csrf;
    return headers;
  }

  Map<String, dynamic>? _decode(http.Response response) {
    try {
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (_) {
      return null;
    }
    return null;
  }

  String? _networkMessage(dynamic error) {
    final detail = error.toString();
    return 'Could not reach the server at $apiBaseUrl.\n\nDetails: $detail';
  }

  String? _header(http.Response response, String name) {
    final target = name.toLowerCase();
    for (final entry in response.headers.entries) {
      if (entry.key.toLowerCase() == target) return entry.value;
    }
    return null;
  }

  void _storeCookies(http.Response response) {
    final raw = _header(response, 'set-cookie');
    if (raw == null) return;
    for (final cookie in raw.split(RegExp(r',(?=\s*[^;,=\s]+=)'))) {
      final pair = cookie.split(';').first.trim();
      final separator = pair.indexOf('=');
      if (separator <= 0) continue;
      final name = pair.substring(0, separator).trim();
      final value = pair.substring(separator + 1).trim();
      if (name.isEmpty) continue;
      if (value.isEmpty || value == '""' || value.toLowerCase() == 'deleted') {
        _cookies.remove(name);
      } else {
        _cookies[name] = value;
      }
    }
    _saveSession();
  }

  static bool? _asBool(dynamic value) {
    if (value is bool) return value;
    if (value is int) return value == 1;
    if (value is String) {
      final v = value.trim().toLowerCase();
      if (v == 'true' || v == '1') return true;
      if (v == 'false' || v == '0') return false;
    }
    return null;
  }

  Future<void> _saveSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(
        'api_cookies',
        _cookies.entries.map((e) => '${e.key}=${e.value}').toList(),
      );
      if (_csrf != null) await prefs.setString('api_csrf', _csrf!);
    } catch (_) {
      // Ignore persistence failures.
    }
  }

  Future<bool> restoreSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cookieStrings = prefs.getStringList('api_cookies') ?? <String>[];
      _cookies.clear();
      for (final entry in cookieStrings) {
        final idx = entry.indexOf('=');
        if (idx > 0) {
          _cookies[entry.substring(0, idx)] = entry.substring(idx + 1);
        }
      }
      _csrf = prefs.getString('api_csrf');
      return _cookies.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('api_cookies');
      await prefs.remove('api_csrf');
    } catch (_) {
      // Ignore.
    }
    _cookies.clear();
    _csrf = null;
  }

  Future<AuthResult> login({
    required String login,
    required String password,
    bool remember = false,
  }) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/login'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'login': login,
              'password': password,
              'remember': remember,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return _interpret(response);
    } catch (error) {
      return AuthResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<AuthResult> register({
    required String email,
    required String username,
    required String password,
  }) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/register'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'email': email,
              'username': username,
              'password': password,
              'password_confirmation': password,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return _interpret(response);
    } catch (error) {
      return AuthResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<AuthResult> forgotPassword({required String email}) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/forgot-password'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'email': email,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return _interpret(response);
    } catch (error) {
      return AuthResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<UserProfile> profile() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/profile'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return UserProfile.fromJson(body);
      }
      final message = body?['message'] ?? 'Unable to load profile.';
      return UserProfile.failure(message);
    } catch (error) {
      return UserProfile.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<RecordList> records() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/records'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final records = (body['records'] as List<dynamic>?)
            ?.map((r) => MobileRecord.fromJson(r as Map<String, dynamic>))
            .toList() ?? <MobileRecord>[];
        return RecordList.success(
          name: body['name'] as String?,
          records: records,
          studentIdConfirmed: body['student_id_confirmed'] is bool ? body['student_id_confirmed'] : null,
        );
      }
      final message = body?['message'] ?? 'Unable to load records.';
      return RecordList.failure(message);
    } catch (error) {
      return RecordList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<EventList> events() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/events'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final events = (body['events'] as List<dynamic>?)
            ?.map((e) => MobileEvent.fromJson(e as Map<String, dynamic>))
            .toList() ?? <MobileEvent>[];
        return EventList.success(events);
      }
      final message = body?['message'] ?? 'Unable to load events.';
      return EventList.failure(message);
    } catch (error) {
      return EventList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<AuthResult> confirmStudent({required String studentId}) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/confirm'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'student_id': studentId,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return _interpret(response);
    } catch (error) {
      return AuthResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<void> logout() async {
    try {
      await _client.post(
        Uri.parse('$apiBaseUrl/mobile/cvu/logout'),
        headers: _headers(),
      );
    } catch (_) {
      // Ignore network failures: the local session is cleared regardless.
    }
    await clearSession();
  }

  AuthResult _interpret(http.Response response) {
    final body = _decode(response);
    if (body != null) {
      final csrf = body['csrf'];
      if (csrf is String && csrf.isNotEmpty) _csrf = csrf;
    }

    if (response.statusCode >= 200 && response.statusCode < 300) {
      if (body?['challenge'] == true) return const AuthResult.challenge();
      if (body?['signed_in'] == true) {
        return AuthResult.signedIn(
          emailVerified: body?['email_verified'] == true,
        );
      }
      if (body?['success'] == true) return const AuthResult.ok();
      return const AuthResult.failure('Unexpected response from the server.');
    }

    if (response.statusCode == 429) {
      return const AuthResult.failure(
        'Too many attempts. Please wait a moment and try again.',
      );
    }

    if (response.statusCode == 403 || response.statusCode == 422) {
      return AuthResult.failure(
        _message(body) ?? 'The account or password is incorrect.',
      );
    }

    return AuthResult.failure(
      body?['message'] ?? 'Server error (${response.statusCode}). Please try again.',
    );
  }

  String? _message(Map<String, dynamic>? body) {
    if (body == null) return null;
    for (final key in ['message', 'error', 'msg']) {
      final value = body[key];
      if (value is String && value.isNotEmpty) return value;
    }
    return null;
  }
}

final ApiClient api = ApiClient();
