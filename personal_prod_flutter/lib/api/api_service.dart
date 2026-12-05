import 'api_client.dart';
import 'api_exception.dart';
import 'token_store.dart';
import '../models/models.dart';

/// Talks to the `/api/v1` endpoints.
class ApiService {
  ApiService({required this.client, required this.tokens});

  final ApiClient client;
  final TokenStore tokens;

  static const String _userBase = '/api/v1/user';
  static const String _goalBase = '/api/v1/goal';
  static const String _taskBase = '/api/v1/task';
  static const String _questionBase = '/api/v1/question';
  static const String _aiBase = '/api/v1/ai';
  static const String _focusBase = '/api/v1/focus';
  static const String _insightsBase = '/api/v1/insights';

  // ---- auth -------------------------------------------------------------

  Future<Map<String, dynamic>> login({
    required String email,
    required String password,
  }) async {
    final (body, headers) = await client.postWithHeaders(
      '$_userBase/login',
      body: {'email': email, 'password': password},
    );
    await _persistSession(body, headers);
    return body;
  }

  Future<Map<String, dynamic>> register({
    required String name,
    required String email,
    required String password,
  }) async {
    final (body, headers) = await client.postWithHeaders(
      '$_userBase/register',
      body: {'name': name, 'email': email, 'password': password},
    );
    await _persistSession(body, headers);
    return body;
  }

  Future<Map<String, dynamic>> loginWithGoogle({required String idToken}) async {
    final (body, headers) = await client.postWithHeaders(
      '$_userBase/oauth/google',
      body: {'id_token': idToken},
    );
    await _persistSession(body, headers);
    return body;
  }

  Future<UserProfile> me() async {
    final json = await client.getJson('$_userBase/me');
    await tokens.saveUser(json);
    return UserProfile.fromJson(json);
  }

  Future<String> updateCoach(String coachType) async {
    final json = await client.patch(
      '$_userBase/coach',
      body: {'coach_type': coachType},
    );
    return json['coach_type'] as String? ?? coachType;
  }

  // ---- BYOK / OpenRouter -----------------------------------------------

  /// Returns only whether a key is configured; the provider key is never read
  /// back to the device.
  Future<bool> openRouterKeyConfigured() async {
    final response = await client.getJson('$_userBase/openrouter-key');
    return response['configured'] as bool? ?? false;
  }

  Future<void> saveOpenRouterKey(String apiKey) async {
    await client.post('$_userBase/openrouter-key', body: {'api_key': apiKey});
  }

  Future<void> deleteOpenRouterKey() async {
    await client.delete('$_userBase/openrouter-key');
  }

  /// Proxies a chat request through the backend. The user's key stays on the
  /// backend and is never returned in this response.
  Future<String> openRouterChat({
    required String model,
    required List<Map<String, String>> messages,
    int maxTokens = 1024,
  }) async {
    final response = await client.post(
      '$_aiBase/chat',
      body: {'model': model, 'messages': messages, 'max_tokens': maxTokens},
      timeout: const Duration(seconds: 55),
    );
    return response['content'] as String? ?? '';
  }

  Future<void> logout() async {
    try {
      await client.post('$_userBase/logout');
    } on ApiException {
      // Clearing the local session matters more than the server call; a failed
      // logout request must not leave the user stuck signed in.
    }
    await tokens.clear();
  }

  Future<bool> refresh() async {
    final refreshToken = await tokens.refreshToken;
    if (refreshToken == null || refreshToken.isEmpty) return false;
    try {
      final response = await client.postUnauthenticated(
        '$_userBase/refresh',
        body: {'refresh_token': refreshToken},
      );
      final newAccess = response['access_token'] as String?;
      if (newAccess == null) return false;
      final newRefresh = response['refresh_token'] as String? ?? refreshToken;
      await tokens.saveSession(
        accessToken: newAccess,
        refreshToken: newRefresh,
      );
      return true;
    } on ApiException {
      return false;
    }
  }

  /// Captures the access token from the body and the refresh token from the
  /// http-only cookie header, since a native client cannot read cookies itself.
  Future<void> _persistSession(
    Map<String, dynamic> body,
    Map<String, String> headers,
  ) async {
    final accessToken = body['access_token'] as String?;
    if (accessToken == null) {
      throw ApiException(message: 'The server did not return a session token.');
    }
    final refreshToken = TokenStore.refreshTokenFromHeaders(headers);
    if (refreshToken == null) {
      throw ApiException(message: 'The server did not return a refresh token.');
    }
    await tokens.saveSession(
      accessToken: accessToken,
      refreshToken: refreshToken,
    );
    await tokens.saveUser(body);
  }

  // ---- goals ------------------------------------------------------------

  Future<List<Goal>> goals() async {
    final list = await client.getList('$_goalBase/getGoal');
    return list
        .whereType<Map<String, dynamic>>()
        .map(Goal.fromJson)
        .toList(growable: false);
  }

  Future<Goal> createGoal({
    required String name,
    required String description,
    required DateTime targetDate,
    String preferredTaskTime = '18:00',
  }) async {
    final json = await client.post(
      '$_goalBase/create',
      body: {
        'name': name,
        'description': description,
        // Sent as UTC ISO-8601; Go parses RFC3339.
        'target_date': targetDate.toUtc().toIso8601String(),
        'preferred_task_time': preferredTaskTime,
      },
    );
    return Goal.fromJson(json);
  }

  Future<Goal> updateGoal({
    required String goalId,
    required String name,
    required String description,
    required DateTime targetDate,
    String preferredTaskTime = '18:00',
  }) async {
    final json = await client.patch(
      '$_goalBase/$goalId',
      body: {
        'name': name,
        'description': description,
        'target_date': targetDate.toUtc().toIso8601String(),
        'preferred_task_time': preferredTaskTime,
      },
    );
    return Goal.fromJson(json);
  }

  Future<void> deleteGoal(String goalId) => client.delete('$_goalBase/$goalId');

  // ---- tasks ------------------------------------------------------------

  Future<List<Task>> tasks() async {
    final list = await client.getList('$_taskBase/getTask');
    return list
        .whereType<Map<String, dynamic>>()
        .map(Task.fromJson)
        .toList(growable: false);
  }

  Future<Task> createTask({
    required String goalId,
    required String title,
    required DateTime scheduleTime,
  }) async {
    final json = await client.post(
      '$_taskBase/create/$goalId',
      body: {
        'title': title,
        'schedule_time': scheduleTime.toUtc().toIso8601String(),
      },
    );
    return Task.fromJson(json);
  }

  Future<List<Task>> generateTasksForGoal({
    required String goalId,
    DateTime? startDate,
    String? filePath,
    List<int>? fileBytes,
    String? fileName,
  }) async {
    const aiTimeout = Duration(seconds: 65);
    final hasFile =
        (fileBytes != null && fileName != null) ||
        (filePath != null && filePath.isNotEmpty);

    final List<dynamic> list;
    if (hasFile) {
      list = await client.postMultipartList(
        '$_taskBase/generate/$goalId',
        fields: {
          if (startDate != null)
            'start_date': startDate.toUtc().toIso8601String(),
        },
        filePath: filePath,
        fileBytes: fileBytes,
        fileName: fileName,
        timeout: aiTimeout,
      );
    } else {
      list = await client.postList(
        '$_taskBase/generate/$goalId',
        body: {
          if (startDate != null)
            'start_date': startDate.toUtc().toIso8601String(),
        },
        timeout: aiTimeout,
      );
    }

    return list
        .whereType<Map<String, dynamic>>()
        .map(Task.fromJson)
        .toList(growable: false);
  }

  Future<Task> setTaskCompleted(String taskId, bool completed) async {
    final action = completed ? 'complete' : 'uncomplete';
    final json = await client.patch('$_taskBase/$taskId/$action');
    return Task.fromJson(json);
  }

  Future<void> deleteTask(String taskId) => client.delete('$_taskBase/$taskId');

  // ---- questions --------------------------------------------------------

  Future<List<Question>> questionsForTask(String taskId) async {
    final list = await client.getList('$_questionBase/getQuestion/$taskId');
    return list
        .whereType<Map<String, dynamic>>()
        .map(Question.fromJson)
        .toList(growable: false);
  }

  /// Records a selected multiple-choice option and returns full quiz scoring
  /// details (whether the user passed >= 50% or needs more work).
  Future<QuizSubmitResult> answerQuestion({
    required String taskId,
    required String questionId,
    required String optionId,
  }) async {
    final response = await client.post(
      '$_questionBase/answer/$taskId/$questionId',
      body: {'option_id': optionId},
    );
    final taskCompleted = response['task_completed'] as bool? ?? false;
    final passed = response['passed'] as bool? ?? taskCompleted;
    final needsMore = response['needs_more_work'] as bool? ?? false;
    return QuizSubmitResult(
      saved: true,
      passed: passed,
      needsMoreWork: needsMore,
      scorePct: (response['score_pct'] as num?)?.round() ?? (passed ? 100 : 0),
      correctCount: (response['correct_count'] as num?)?.round() ?? 0,
      totalCount: (response['total_count'] as num?)?.round() ?? 0,
    );
  }

  // ---- focus sessions ---------------------------------------------------

  Future<FocusSession> startFocusSession({
    required String title,
    int plannedMinutes = 25,
    String? goalId,
    String? taskId,
  }) async {
    final json = await client.post(
      '$_focusBase/start',
      body: {
        'title': title,
        'planned_minutes': plannedMinutes,
        if (goalId != null && goalId.isNotEmpty) 'goal_id': goalId,
        if (taskId != null && taskId.isNotEmpty) 'task_id': taskId,
      },
    );
    return FocusSession.fromJson(json);
  }

  Future<FocusSession?> activeFocusSession() async {
    final json = await client.getJson('$_focusBase/active');
    final active = json['active'];
    if (active is Map<String, dynamic>) {
      return FocusSession.fromJson(active);
    }
    return null;
  }

  Future<FocusSession> pauseFocusSession(String sessionId) async {
    final json = await client.patch('$_focusBase/$sessionId/pause');
    return FocusSession.fromJson(json);
  }

  Future<FocusSession> resumeFocusSession(String sessionId) async {
    final json = await client.patch('$_focusBase/$sessionId/resume');
    return FocusSession.fromJson(json);
  }

  Future<FocusSession> finishFocusSession(
    String sessionId, {
    int switchCount = 0,
  }) async {
    final json = await client.patch(
      '$_focusBase/$sessionId/finish',
      body: {'switch_count': switchCount},
    );
    return FocusSession.fromJson(json);
  }

  Future<FocusSession> abandonFocusSession(String sessionId) async {
    final json = await client.patch('$_focusBase/$sessionId/abandon');
    return FocusSession.fromJson(json);
  }

  // ---- insights ---------------------------------------------------------

  Future<WeeklyInsights> weeklyInsights({String? weekStart}) async {
    final query = weekStart != null && weekStart.isNotEmpty
        ? '?week_start=$weekStart'
        : '';
    final json = await client.getJson('$_insightsBase/weekly$query');
    return WeeklyInsights.fromJson(json);
  }
}
