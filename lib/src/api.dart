import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

/// Base URL of the iServe Laravel backend that exposes the mobile CVU API.
///
/// Override at build/run time with a Dart define, for example:
///   flutter run --dart-define=API_BASE_URL=https://your-host.example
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
    this.phone,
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
    String? phone,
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
    phone: phone,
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
  final String? phone;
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
    phone: json['phone'] as String?,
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

class MobileTuition {
  const MobileTuition({required this.academicYear, required this.semester});
  final String academicYear;
  final String semester;
  factory MobileTuition.fromJson(Map<String, dynamic> json) => MobileTuition(
    academicYear: json['academic_year'] as String? ?? '',
    semester: json['semester'] as String? ?? '',
  );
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

  /// Loads the CSRF token and session cookie if they are not present yet.
  /// Always refreshes to avoid CSRF token mismatch after session regeneration.
  Future<void> _primeCsrf() async {
    final response = await _client
        .get(
          Uri.parse('$apiBaseUrl/mobile/cvu/session'),
          headers: _headers(),
        )
        .timeout(_timeout);
    // Only store cookies if not already authenticated (before login)
    if (_cookies.isEmpty) {
      _storeCookies(response);
    }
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

  Future<UserProfile> updateProfile({
    required String name,
    required String email,
    String? phone,
    String? course,
    String? yearLevel,
  }) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/profile'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'name': name,
              'email': email,
              'phone': phone,
              'course': course,
              'year_level': yearLevel,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return UserProfile.fromJson(body);
      }
      final message = body?['message'] ?? 'Unable to update profile.';

      return UserProfile.failure(message);
    } catch (error) {
      return UserProfile.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<String?> updateAvatar(String filePath) async {
    try {
      await _primeCsrf();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$apiBaseUrl/mobile/cvu/profile/avatar'),
      );
      request.headers.addAll(_headers());
      request.files.add(await http.MultipartFile.fromPath('avatar', filePath));
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return body['avatar'] as String?;
      }
      return null;
    } catch (error) {
      return null;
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

  Future<MobileTuition?> tuition() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/tuition'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return MobileTuition.fromJson(body);
      }
      return null;
    } catch (error) {
      return null;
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

  /// Completes the two-factor challenge after a successful password step.
  Future<AuthResult> challenge(String code) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/challenge'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'code': code,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return _interpret(response);
    } catch (error) {
      return AuthResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  /// Resends the email verification link.
  Future<AuthResult> resendVerification() async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/resend-verification'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return const AuthResult.ok();
      }
      final body = _decode(response);
      return AuthResult.failure(body?['message'] ?? 'Unable to resend verification email.');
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

  Future<OrganizationList> organizations() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/organizations'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final orgs = (body['organizations'] as List<dynamic>?)
            ?.map((o) => MobileOrganization.fromJson(o as Map<String, dynamic>))
            .toList() ?? <MobileOrganization>[];
        return OrganizationList.success(orgs);
      }
      final message = body?['message'] ?? 'Unable to load organizations.';
      return OrganizationList.failure(message);
    } catch (error) {
      return OrganizationList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<LeaderboardList> leaderboard() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/leaderboard'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final leaders = (body['leaders'] as List<dynamic>?)
            ?.map((l) => MobileLeaderboardEntry.fromJson(l as Map<String, dynamic>))
            .toList() ?? <MobileLeaderboardEntry>[];
        return LeaderboardList.success(leaders);
      }
      final message = body?['message'] ?? 'Unable to load leaderboard.';
      return LeaderboardList.failure(message);
    } catch (error) {
      return LeaderboardList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<PostList> posts() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/posts'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final posts = (body['posts'] as List<dynamic>?)
            ?.map((p) => MobilePost.fromJson(p as Map<String, dynamic>))
            .toList() ?? <MobilePost>[];
        return PostList.success(posts);
      }
      final message = body?['message'] ?? 'Unable to load posts.';
      return PostList.failure(message);
    } catch (error) {
      return PostList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<MobilePost?> createPost(String bodyText) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/posts'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{'body': bodyText}),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        return MobilePost.fromJson(body);
      }
      return null;
    } catch (error) {
      return null;
    }
  }

  Future<MemberList> members() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/members'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final members = (body['members'] as List<dynamic>?)
            ?.map((m) => MobileMember.fromJson(m as Map<String, dynamic>))
            .toList() ?? <MobileMember>[];
        return MemberList.success(members);
      }
      final message = body?['message'] ?? 'Unable to load members.';
      return MemberList.failure(message);
    } catch (error) {
      return MemberList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<ProposalList> proposals() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/proposals'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final proposals = (body['proposals'] as List<dynamic>?)
            ?.map((p) => MobileProposal.fromJson(p as Map<String, dynamic>))
            .toList() ?? <MobileProposal>[];
        return ProposalList.success(proposals);
      }
      final message = body?['message'] ?? 'Unable to load proposals.';
      return ProposalList.failure(message);
    } catch (error) {
      return ProposalList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<AnnouncementList> announcements() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/announcements'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final announcements = (body['announcements'] as List<dynamic>?)
            ?.map((a) => MobileAnnouncement.fromJson(a as Map<String, dynamic>))
            .toList() ?? <MobileAnnouncement>[];
        return AnnouncementList.success(announcements);
      }
      final message = body?['message'] ?? 'Unable to load announcements.';
      return AnnouncementList.failure(message);
    } catch (error) {
      return AnnouncementList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  Future<AchievementList> achievements() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/achievements'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      if (response.statusCode >= 200 && response.statusCode < 300 && body != null) {
        final achievements = (body['achievements'] as List<dynamic>?)
            ?.map((a) => MobileAchievement.fromJson(a as Map<String, dynamic>))
            .toList() ?? <MobileAchievement>[];
        return AchievementList.success(achievements);
      }
      final message = body?['message'] ?? 'Unable to load achievements.';
      return AchievementList.failure(message);
    } catch (error) {
      return AchievementList.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  /// Submits time-in/time-out attendance evidence to POST /mobile/cvu/clock.
  Future<ClockResult> clock({
    required String action, // 'in' or 'out'
    String? photoPath,
    double? lat,
    double? lng,
    double? accuracy,
    int? assignmentId,
  }) async {
    try {
      await _primeCsrf();
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$apiBaseUrl/mobile/cvu/clock'),
      );
      request.headers.addAll(_headers());
      request.fields['action'] = action;
      if (assignmentId != null) request.fields['assignment_id'] = assignmentId.toString();
      if (lat != null) request.fields['latitude'] = lat.toString();
      if (lng != null) request.fields['longitude'] = lng.toString();
      if (accuracy != null) request.fields['location_accuracy'] = accuracy.toString();
      if (photoPath != null && photoPath.isNotEmpty) {
        request.files.add(await http.MultipartFile.fromPath('photo', photoPath));
      }
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      _storeCookies(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return const ClockResult.success();
      }
      final body = _decode(response);
      return ClockResult.failure(body?['message'] ?? 'Clock failed.');
    } catch (error) {
      return ClockResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  /// Submits a duty journal entry to POST /mobile/cvu/journal.
  Future<JournalResult> journal({
    required int assignmentId,
    required String module,
    required String answer,
  }) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/journal'),
            headers: _jsonHeaders(),
            body: jsonEncode(<String, dynamic>{
              'assignment_id': assignmentId,
              'module': module,
              'answer': answer,
            }),
          )
          .timeout(_timeout);
      _storeCookies(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return const JournalResult.success();
      }
      final body = _decode(response);
      return JournalResult.failure(body?['message'] ?? 'Journal submit failed.');
    } catch (error) {
      return JournalResult.failure(_networkMessage(error) ?? 'Network error.');
    }
  }

  /// Revises an attendance record via POST /mobile/cvu/attendance/{id}/revise.
  Future<bool> reviseAttendance(int attendanceId) async {
    try {
      await _primeCsrf();
      final response = await _client
          .post(
            Uri.parse('$apiBaseUrl/mobile/cvu/attendance/$attendanceId/revise'),
            headers: _jsonHeaders(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      return response.statusCode >= 200 && response.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> manualAvailable() async {
    try {
      await _primeCsrf();
      final response = await _client
          .get(
            Uri.parse('$apiBaseUrl/mobile/cvu/manual'),
            headers: _headers(),
          )
          .timeout(_timeout);
      _storeCookies(response);
      final body = _decode(response);
      return response.statusCode >= 200 &&
          response.statusCode < 300 &&
          (body ?? {})['available'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Downloads the official student manual when it has been published.
  /// Returns the local file path on success, or an error message on failure.
  Future<String?> manualDownload() async {
    try {
      await _primeCsrf();
      final request = http.Request(
        'GET',
        Uri.parse('$apiBaseUrl/mobile/cvu/manual/download'),
      );
      request.headers.addAll(_headers());
      final streamed = await request.send().timeout(_timeout);
      final response = await http.Response.fromStream(streamed);
      _storeCookies(response);
      if (response.statusCode >= 200 && response.statusCode < 300) {
        final directory = Directory.current;
        final file = File('${directory.path}/UCU-Student-Manual.pdf');
        await file.writeAsBytes(response.bodyBytes, flush: true);
        return file.path;
      }
      final body = _decode(response);
      return body?['message']?.toString() ?? 'Download failed (HTTP ${response.statusCode}).';
    } catch (error) {
      return error.toString();
    }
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

/// Organization returned by GET /mobile/cvu/organizations.
class MobileOrganization {
  const MobileOrganization({
    required this.id,
    required this.name,
    required this.description,
    required this.memberCount,
  });
  factory MobileOrganization.fromJson(Map<String, dynamic> json) =>
      MobileOrganization(
        id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        name: json['name'] as String? ?? '',
        description: json['description'] as String? ?? '',
        memberCount: int.tryParse(json['member_count']?.toString() ?? '0') ?? 0,
      );
  final int id;
  final String name;
  final String description;
  final int memberCount;
}

class OrganizationList {
  const OrganizationList._(this.status, {this.message, this.organizations});
  const OrganizationList.success(List<MobileOrganization>? organizations)
      : this._(OrganizationListStatus.success, organizations: organizations);
  const OrganizationList.failure(String message)
      : this._(OrganizationListStatus.failure, message: message);
  final OrganizationListStatus status;
  final String? message;
  final List<MobileOrganization>? organizations;
  bool get ok => status == OrganizationListStatus.success;
  String? get error => status == OrganizationListStatus.failure ? message : null;
}

enum OrganizationListStatus { success, failure }

/// Leaderboard entry returned by GET /mobile/cvu/leaderboard.
class MobileLeaderboardEntry {
  const MobileLeaderboardEntry({
    required this.rank,
    required this.name,
    required this.xp,
    required this.organization,
    required this.yearLevel,
  });
  factory MobileLeaderboardEntry.fromJson(Map<String, dynamic> json) =>
      MobileLeaderboardEntry(
        rank: int.tryParse(json['rank']?.toString() ?? '0') ?? 0,
        name: json['name'] as String? ?? '',
        xp: int.tryParse(json['xp']?.toString() ?? '0') ?? 0,
        organization: json['organization'] as String? ?? '',
        yearLevel: json['year_level'] as String? ?? '',
      );
  final int rank;
  final String name;
  final int xp;
  final String organization;
  final String? yearLevel;
}

class LeaderboardList {
  const LeaderboardList._(this.status, {this.message, this.leaders});
  const LeaderboardList.success(List<MobileLeaderboardEntry>? leaders)
      : this._(LeaderboardListStatus.success, leaders: leaders);
  const LeaderboardList.failure(String message)
      : this._(LeaderboardListStatus.failure, message: message);
  final LeaderboardListStatus status;
  final String? message;
  final List<MobileLeaderboardEntry>? leaders;
  bool get ok => status == LeaderboardListStatus.success;
  String? get error => status == LeaderboardListStatus.failure ? message : null;
}

enum LeaderboardListStatus { success, failure }

/// Organization post returned by GET /mobile/cvu/posts.
class MobilePost {
  const MobilePost({
    required this.id,
    required this.author,
    required this.text,
    required this.image,
    required this.kudos,
    required this.commentCount,
    required this.createdAt,
    required this.comments,
  });
  factory MobilePost.fromJson(Map<String, dynamic> json) => MobilePost(
        id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        author: json['author'] as String? ?? '',
        text: json['text'] as String? ?? '',
        image: json['image'] as String?,
        kudos: int.tryParse(json['kudos']?.toString() ?? '0') ?? 0,
        commentCount: int.tryParse(json['comment_count']?.toString() ?? '0') ?? 0,
        createdAt: json['created_at'] as String?,
        comments: (json['comments'] as List<dynamic>?)
            ?.map((c) => c as String? ?? '')
            .toList() ?? const [],
      );
  final int id;
  final String author;
  final String text;
  final String? image;
  final int kudos;
  final int commentCount;
  final String? createdAt;
  final List<String> comments;
}

class PostList {
  const PostList._(this.status, {this.message, this.posts});
  const PostList.success(List<MobilePost>? posts)
      : this._(PostListStatus.success, posts: posts);
  const PostList.failure(String message) : this._(PostListStatus.failure, message: message);
  final PostListStatus status;
  final String? message;
  final List<MobilePost>? posts;
  bool get ok => status == PostListStatus.success;
  String? get error => status == PostListStatus.failure ? message : null;
}

enum PostListStatus { success, failure }

/// Organization member returned by GET /mobile/cvu/members.
class MobileMember {
  const MobileMember({
    required this.name,
    required this.role,
    required this.moderator,
  });
  factory MobileMember.fromJson(Map<String, dynamic> json) => MobileMember(
        name: json['name'] as String? ?? '',
        role: json['role'] as String? ?? '',
        moderator: json['moderator'] == true,
      );
  final String name;
  final String role;
  final bool moderator;
}

class MemberList {
  const MemberList._(this.status, {this.message, this.members});
  const MemberList.success(List<MobileMember>? members)
      : this._(MemberListStatus.success, members: members);
  const MemberList.failure(String message)
      : this._(MemberListStatus.failure, message: message);
  final MemberListStatus status;
  final String? message;
  final List<MobileMember>? members;
  bool get ok => status == MemberListStatus.success;
  String? get error => status == MemberListStatus.failure ? message : null;
}

enum MemberListStatus { success, failure }

/// Proposal draft returned by GET /mobile/cvu/proposals.
class MobileProposal {
  const MobileProposal({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.participants,
    required this.date,
    required this.status,
    required this.submitter,
    required this.createdAt,
  });
  factory MobileProposal.fromJson(Map<String, dynamic> json) => MobileProposal(
        id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        venue: json['venue'] as String? ?? '',
        participants: json['participants'] as String? ?? '',
        date: json['date'] as String?,
        status: json['status'] as String? ?? '',
        submitter: json['submitter'] as String? ?? '',
        createdAt: json['created_at'] as String?,
      );
  final int id;
  final String title;
  final String description;
  final String venue;
  final String participants;
  final String? date;
  final String status;
  final String submitter;
  final String? createdAt;
}

class ProposalList {
  const ProposalList._(this.status, {this.message, this.proposals});
  const ProposalList.success(List<MobileProposal>? proposals)
      : this._(ProposalListStatus.success, proposals: proposals);
  const ProposalList.failure(String message)
      : this._(ProposalListStatus.failure, message: message);
  final ProposalListStatus status;
  final String? message;
  final List<MobileProposal>? proposals;
  bool get ok => status == ProposalListStatus.success;
  String? get error => status == ProposalListStatus.failure ? message : null;
}

enum ProposalListStatus { success, failure }

/// Announcement returned by GET /mobile/cvu/announcements.
class MobileAnnouncement {
  const MobileAnnouncement({
    required this.id,
    required this.title,
    required this.body,
    required this.unit,
    required this.publishedAt,
  });
  factory MobileAnnouncement.fromJson(Map<String, dynamic> json) =>
      MobileAnnouncement(
        id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        title: json['title'] as String? ?? '',
        body: json['body'] as String? ?? '',
        unit: json['unit'] as String? ?? '',
        publishedAt: json['published_at'] as String?,
      );
  final int id;
  final String title;
  final String body;
  final String? unit;
  final String? publishedAt;
}

class AnnouncementList {
  const AnnouncementList._(this.status, {this.message, this.announcements});
  const AnnouncementList.success(List<MobileAnnouncement>? announcements)
      : this._(AnnouncementListStatus.success, announcements: announcements);
  const AnnouncementList.failure(String message)
      : this._(AnnouncementListStatus.failure, message: message);
  final AnnouncementListStatus status;
  final String? message;
  final List<MobileAnnouncement>? announcements;
  bool get ok => status == AnnouncementListStatus.success;
  String? get error => status == AnnouncementListStatus.failure ? message : null;
}

enum AnnouncementListStatus { success, failure }

/// Achievement returned by GET /mobile/cvu/achievements.
class MobileAchievement {
  const MobileAchievement({
    required this.id,
    required this.title,
    required this.description,
    required this.venue,
    required this.award,
    required this.date,
    required this.status,
    required this.approvedMinutes,
    required this.requiredMinutes,
  });
  factory MobileAchievement.fromJson(Map<String, dynamic> json) =>
      MobileAchievement(
        id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
        title: json['title'] as String? ?? '',
        description: json['description'] as String? ?? '',
        venue: json['venue'] as String? ?? '',
        award: json['award'] as String? ?? '',
        date: json['date'] as String?,
        status: json['status'] as String? ?? '',
        approvedMinutes: int.tryParse(json['approved_minutes']?.toString() ?? '0') ?? 0,
        requiredMinutes: int.tryParse(json['required_minutes']?.toString() ?? '0') ?? 0,
      );
  final int id;
  final String title;
  final String description;
  final String? venue;
  final String award;
  final String? date;
  final String status;
  final int approvedMinutes;
  final int requiredMinutes;
}

class AchievementList {
  const AchievementList._(this.status, {this.message, this.achievements});
  const AchievementList.success(List<MobileAchievement>? achievements)
      : this._(AchievementListStatus.success, achievements: achievements);
  const AchievementList.failure(String message)
      : this._(AchievementListStatus.failure, message: message);
  final AchievementListStatus status;
  final String? message;
  final List<MobileAchievement>? achievements;
  bool get ok => status == AchievementListStatus.success;
  String? get error => status == AchievementListStatus.failure ? message : null;
}

enum AchievementListStatus { success, failure }

class ClockResult {
  const ClockResult._(this.status, {this.message});
  const ClockResult.success() : this._(ClockResultStatus.success);
  const ClockResult.failure(String message)
      : this._(ClockResultStatus.failure, message: message);
  final ClockResultStatus status;
  final String? message;
  bool get ok => status == ClockResultStatus.success;
}

enum ClockResultStatus { success, failure }

class JournalResult {
  const JournalResult._(this.status, {this.message});
  const JournalResult.success() : this._(JournalResultStatus.success);
  const JournalResult.failure(String message)
      : this._(JournalResultStatus.failure, message: message);
  final JournalResultStatus status;
  final String? message;
  bool get ok => status == JournalResultStatus.success;
}

enum JournalResultStatus { success, failure }

final ApiClient api = ApiClient();
