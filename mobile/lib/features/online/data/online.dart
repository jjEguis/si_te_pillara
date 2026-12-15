import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

import '../../catalog/domain/catalog.dart';
import '../../game/domain/local_game.dart';

const _base = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'http://localhost:8086',
);

class OnlineError implements Exception {
  const OnlineError(this.code, this.message);
  final String code;
  final String message;
}

const _sessionRequired = OnlineError(
  'UNAUTHORIZED',
  'Inicia sesión para jugar en línea.',
);

typedef OnlineStatistics = ({
  int matches,
  int wins,
  int losses,
  int ties,
  int correct,
  int opportunities,
});

typedef OnlineProfile = ({
  String id,
  String name,
  bool hasAvatar,
  bool hasUploadedAvatar,
});
typedef PartnerProfile = ({String id, String name, bool hasAvatar});

class OnlineRepository {
  OnlineRepository()
    : _http = Dio(
        BaseOptions(
          baseUrl: _base,
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 8),
        ),
      );

  static const _sessionKey = 'pillara.online.session';
  final _storage = const FlutterSecureStorage();
  final Dio _http;
  Map<String, dynamic>? _session;
  Future<void>? _restore;
  Future<void>? _renew;
  final _avatars = <String, ({DateTime expires, Future<Uint8List?> bytes})>{};

  Future<void> _load() async {
    final saved = await _storage.read(key: _sessionKey);
    if (saved != null) _session = jsonDecode(saved) as Map<String, dynamic>;
  }

  Future<void> _save(Map<String, dynamic> value) async {
    _session = value;
    _avatars.clear();
    _restore ??= Future<void>.value();
    await _storage.write(key: _sessionKey, value: jsonEncode(value));
  }

  Future<void> _forget() async {
    _session = null;
    _avatars.clear();
    _restore ??= Future<void>.value();
    await _storage.delete(key: _sessionKey);
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String path, {
    bool auth = true,
    Map<String, Object?>? data,
    String? key,
    String? token,
  }) async {
    try {
      final result = await _http.request<Map<String, dynamic>>(
        path,
        data: data,
        options: Options(
          method: method,
          headers: {
            if (auth && token != null) 'Authorization': 'Bearer $token',
            'Idempotency-Key': ?key,
          },
        ),
      );
      return result.data ?? const {};
    } on DioException catch (e) {
      if (e.response?.data case {
        'error': {'code': final String code, 'message': final String message},
      }) {
        throw OnlineError(code, message);
      }
      throw const OnlineError(
        'CONNECTION',
        'No pudimos conectar. Revisa tu conexión e inténtalo de nuevo.',
      );
    }
  }

  Future<void> _refresh() async {
    final token = _session?['refreshToken'] as String?;
    if (token == null) throw _sessionRequired;
    try {
      final result = await _request(
        'POST',
        '/v1/auth/refresh',
        auth: false,
        data: {'refreshToken': token},
      );
      if (_session?['refreshToken'] != token) throw _sessionRequired;
      await _save(result);
    } on OnlineError catch (error) {
      if (error.code == 'UNAUTHORIZED' && _session?['refreshToken'] == token) {
        await _forget();
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, Object?>? data,
    String? key,
  }) => _authorized(
    (token) => _request(method, path, data: data, key: key, token: token),
  );

  Future<T> _authorized<T>(Future<T> Function(String token) request) async {
    await (_restore ??= _load());
    final access = _session?['accessToken'] as String?;
    if (access == null) throw _sessionRequired;
    try {
      return await request(access);
    } on OnlineError catch (error) {
      if (error.code != 'UNAUTHORIZED') rethrow;
      if (_session?['accessToken'] == access) {
        await (_renew ??= _refresh().whenComplete(() => _renew = null));
      }
      final updated = _session?['accessToken'] as String?;
      if (updated == null) throw _sessionRequired;
      return request(updated);
    }
  }

  Future<void> account(String email, String password, {String? name}) async =>
      _save(
        await _request(
          'POST',
          '/v1/auth/${name == null ? 'login' : 'register'}',
          auth: false,
          data: {'email': email, 'password': password, 'displayName': ?name},
        ),
      );

  Future<void> googleAccount(String idToken) async => _save(
    await _request(
      'POST',
      '/v1/auth/google',
      auth: false,
      data: {'idToken': idToken},
    ),
  );

  Future<void> logout() async {
    try {
      await _send('POST', '/v1/auth/logout');
    } finally {
      await _forget();
    }
  }

  Future<OnlineProfile> profile() async {
    final value = await _send('GET', '/v1/me');
    return (
      id: value['id'] as String,
      name: value['displayName'] as String,
      hasAvatar: value['hasAvatar'] == true,
      hasUploadedAvatar: value['hasUploadedAvatar'] == true,
    );
  }

  Future<bool> hasSession() async {
    await (_restore ??= _load());
    return _session != null;
  }

  Future<Map<String, dynamic>> entitlement() =>
      _send('GET', '/v1/entitlements/me');

  Future<Map<String, dynamic>> publicCatalog(CategoryId category) =>
      _request('GET', '/v1/catalog/${category.name}', auth: false);

  Future<Map<String, dynamic>> myCatalog(CategoryId category) =>
      _send('GET', '/v1/me/catalog/${category.name}');

  Future<Map<String, dynamic>> verifyPurchase({
    required String productId,
    required String purchaseToken,
  }) => _send(
    'POST',
    '/v1/billing/google/verify',
    data: {'productId': productId, 'purchaseToken': purchaseToken},
  );

  Future<PartnerProfile?> partner() async {
    try {
      final value = await _send('GET', '/v1/couples/me');
      return (
        id: value['partnerId'] as String,
        name: value['partnerName'] as String? ?? 'Tu pareja',
        hasAvatar: value['partnerHasAvatar'] == true,
      );
    } on OnlineError catch (e) {
      if (e.code == 'NO_ACTIVE_COUPLE') return null;
      rethrow;
    }
  }

  Future<bool> paired() async => await partner() != null;

  Future<Uint8List?> avatar(String userId) {
    final now = DateTime.now();
    final previous = _avatars[userId];
    if (previous != null && previous.expires.isAfter(now)) {
      return previous.bytes;
    }
    _avatars.removeWhere((_, cached) => !cached.expires.isAfter(now));
    final request = _fetchAvatar(userId);
    _avatars[userId] = (
      expires: now.add(const Duration(minutes: 1)),
      bytes: request,
    );
    unawaited(
      request.then((bytes) {
        if (bytes == null && identical(_avatars[userId]?.bytes, request)) {
          _avatars.remove(userId);
        }
      }),
    );
    return request;
  }

  Future<Uint8List?> _fetchAvatar(String userId) async {
    try {
      return await _authorized((token) async {
        try {
          final response = await _http.get<List<int>>(
            '/v1/users/${Uri.encodeComponent(userId)}/avatar',
            options: Options(
              responseType: ResponseType.bytes,
              headers: {'Authorization': 'Bearer $token'},
            ),
          );
          final bytes = response.data;
          return bytes == null ? null : Uint8List.fromList(bytes);
        } on DioException catch (error) {
          if (error.response?.statusCode == 401) throw _sessionRequired;
          rethrow;
        }
      });
    } catch (_) {
      return null;
    }
  }

  Future<void> uploadAvatar(Uint8List bytes, String name) => _authorized((
    token,
  ) async {
    try {
      await _http.post<void>(
        '/v1/me/avatar',
        data: FormData.fromMap({
          'photo': MultipartFile.fromBytes(bytes, filename: name),
        }),
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      _avatars.clear();
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) throw _sessionRequired;
      if (e.response?.data case {
        'error': {'code': final String code, 'message': final String message},
      }) {
        throw OnlineError(code, message);
      }
      throw const OnlineError(
        'CONNECTION',
        'No pudimos guardar la foto. Inténtalo de nuevo.',
      );
    }
  });

  Future<void> removeAvatar() async {
    await _send('DELETE', '/v1/me/avatar');
    _avatars.clear();
  }

  Future<String> invite() async =>
      (await _send('POST', '/v1/couples/invitations'))['code'] as String;
  Future<void> joinCouple(String code) async {
    await _send('POST', '/v1/couples/join', data: {'code': code});
  }

  Future<void> unlink() async {
    await _send('DELETE', '/v1/couples/me');
    _avatars.clear();
  }

  Future<List<({CategoryId id, String title, String serverId})>> categories(
    QuestionKind kind,
  ) async {
    final catalog = await _request('GET', '/v1/categories', auth: false);
    return [
      for (final entry
          in (catalog['categories'] as List).cast<Map<String, dynamic>>())
        if (CategoryId.values
                .where((id) => id.name == entry['slug'])
                .firstOrNull
            case final CategoryId id)
          if (switch (kind) {
            QuestionKind.open => (entry['openCount'] as int) >= roundCount,
            QuestionKind.multiple =>
              (entry['multipleCount'] as int) >= roundCount,
            QuestionKind.mixed =>
              (entry['openCount'] as int) > 0 &&
                  (entry['multipleCount'] as int) > 0 &&
                  (entry['openCount'] as int) +
                          (entry['multipleCount'] as int) >=
                      roundCount,
          })
            (
              id: id,
              title: entry['title'] as String,
              serverId: entry['id'] as String,
            ),
    ];
  }

  Future<OnlineGame> create(
    CategoryId? category,
    QuestionKind kind,
    String key,
  ) async {
    if (category == null) return _create(null, kind.name, key);
    final catalog = await _request('GET', '/v1/categories', auth: false);
    final id = (catalog['categories'] as List)
        .cast<Map<String, dynamic>>()
        .where((entry) => entry['slug'] == category.name)
        .firstOrNull?['id'];
    if (id == null) {
      throw const OnlineError(
        'CATEGORY_UNAVAILABLE',
        'Esta categoría no está disponible en línea.',
      );
    }
    return _create(id as String, kind.name, key);
  }

  Future<OnlineGame> rematch(OnlineGame game, String key) async =>
      OnlineGame(await _send('POST', '/v1/games/${game.id}/rematch', key: key));

  Future<OnlineGame> _create(String? id, String kind, String key) async =>
      OnlineGame(
        await _send(
          'POST',
          '/v1/games',
          key: key,
          data: {
            if (id == null)
              'categorySelection': 'roulette'
            else
              'categoryId': id,
            'mode': 'competitive',
            'questionType': kind,
            'questionCount': roundCount,
          },
        ),
      );

  Future<OnlineGame> get(String id) async =>
      OnlineGame(await _send('GET', '/v1/games/$id'));
  Future<OnlineGame> play(
    String id,
    String action,
    String key, {
    String? turn,
    Map<String, Object?>? data,
  }) async => OnlineGame(
    await _send(
      'POST',
      '/v1/games/$id/${turn == null ? action : 'turns/$turn/$action'}',
      key: key,
      data: data,
    ),
  );

  Future<({List<OnlineGame> games, String? next})> list({
    bool history = false,
    String? cursor,
    int? limit,
  }) async {
    final params = Uri(
      queryParameters: {
        'status': history ? 'completed' : 'live',
        'cursor': ?cursor,
        if (limit != null) 'limit': '$limit',
      },
    );
    final data = await _send('GET', '/v1/games?${params.query}');
    return (
      games: (data['games'] as List)
          .cast<Map<String, dynamic>>()
          .map(OnlineGame.new)
          .toList(),
      next: data['nextCursor'] as String?,
    );
  }

  Future<OnlineStatistics> statistics() async {
    final data = await _send('GET', '/v1/statistics/me');
    return (
      matches: data['matches'] as int,
      wins: data['ownWins'] as int,
      losses: data['partnerWins'] as int,
      ties: data['ties'] as int,
      correct: data['correct'] as int,
      opportunities: data['opportunities'] as int,
    );
  }

  Future<WebSocketChannel> subscribe() async {
    final value = await _send('POST', '/v1/realtime/tickets');
    final base = Uri.parse(_base);
    final uri = base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: '/v1/realtime',
    );
    return WebSocketChannel.connect(
      uri,
      protocols: ['pillara.v1', 'ticket.${value['ticket']}'],
    );
  }
}

String commandKey() {
  final random = Random.secure();
  return List.generate(
    16,
    (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ).join();
}

class OnlineGame {
  OnlineGame(Map<String, dynamic> json)
    : id = json['gameId'] as String,
      title = json['categoryTitle'] as String,
      categoryId = json['categoryId'] as String,
      mode = json['mode'] as String,
      questionType = json['questionType'] as String,
      createdBy = json['createdBy'] as String,
      status = json['status'] as String,
      competitive = json['mode'] == 'competitive',
      count = json['questionCount'] as int,
      version = json['version'] as int,
      phase = json['phase'] as String?,
      completedAt = DateTime.tryParse(json['completedAt'] as String? ?? ''),
      winnerId = json['winnerId'] as String?,
      tied = json['tied'] == true,
      ownProgress = json['ownProgress'] as int? ?? 0,
      partnerProgress = json['partnerProgress'] as int? ?? 0,
      phaseTotal = json['phaseTotal'] as int? ?? (json['questionCount'] as int),
      details = ((json['details'] ?? []) as List)
          .cast<Map<String, dynamic>>()
          .map(OnlineResultDetail.new)
          .toList(),
      turn = switch (json['turn']) {
        final Map<String, dynamic> current => OnlineTurn(current),
        _ => null,
      },
      played = json['playedRounds'] as int?,
      players = ((json['players'] ?? []) as List)
          .cast<Map<String, dynamic>>()
          .map(
            (p) => (
              id: p['userId'] as String,
              name: p['displayName'] as String,
              score: p['score'] as int,
              hasAvatar: p['hasAvatar'] == true,
            ),
          )
          .toList();

  final String id, title, createdBy, status, categoryId, mode, questionType;
  final bool competitive;
  final int count, version, ownProgress, partnerProgress, phaseTotal;
  final String? phase, winnerId;
  final DateTime? completedAt;
  final bool tied;
  final List<OnlineResultDetail> details;
  bool get phased => phase != null;
  bool get ownFinished => ownProgress >= phaseTotal;

  String nextStep(String? viewer) {
    if (status == 'COMPLETED') return 'Ya puedes ver el resultado';
    if (status == 'WAITING') {
      return createdBy == viewer
          ? 'Esperando que tu pareja acepte'
          : 'Acepta la invitación';
    }
    final remaining = phaseTotal - ownProgress;
    final missing = remaining == 1
        ? 'Te queda 1 pregunta'
        : 'Te quedan $remaining preguntas';
    return switch (phase) {
      'ANSWER' =>
        ownFinished ? 'Tu pareja sigue respondiendo' : '$missing por responder',
      'PREDICT' =>
        ownFinished
            ? 'Tu pareja sigue adivinando'
            : ownProgress == 0
            ? 'Ya puedes adivinar'
            : '$missing por adivinar',
      'REVIEW' =>
        ownFinished ? 'Tu pareja sigue revisando' : '$missing por revisar',
      _ => 'En curso',
    };
  }

  final int? played;
  final OnlineTurn? turn;
  final List<({String id, String name, int score, bool hasAvatar})> players;
}

class OnlineResultDetail {
  OnlineResultDetail(Map<String, dynamic> json)
    : ordinal = json['ordinal'] as int,
      prompt = json['prompt'] as String,
      subjectId = json['subjectId'] as String,
      predictorId = json['predictorId'] as String,
      answer = json['answer'] as String,
      prediction = json['prediction'] as String,
      accepted = json['accepted'] as bool;

  final int ordinal;
  final String prompt, subjectId, predictorId, answer, prediction;
  final bool accepted;
}

class OnlineTurn {
  OnlineTurn(Map<String, dynamic> json)
    : id = json['id'] as String,
      ordinal = json['ordinal'] as int,
      prompt = json['prompt'] as String,
      open = json['type'] == 'open',
      subject = json['role'] == 'subject',
      ownAnswered = json['ownAnswered'] as bool,
      partnerAnswered = json['partnerAnswered'] as bool,
      acknowledged = json['ownAcknowledged'] as bool? ?? false,
      reveal = switch (json['reveal']) {
        {
          'answer': final String answer,
          'prediction': final String prediction,
        } =>
          (
            answer: answer,
            prediction: prediction,
            accepted: (json['reveal'] as Map)['accepted'] as bool?,
          ),
        _ => null,
      },
      options = ((json['options'] ?? []) as List)
          .cast<Map<String, dynamic>>()
          .map((o) => (id: o['id'] as String, label: o['label'] as String))
          .toList();

  final String id, prompt;
  final int ordinal;
  final bool open, subject, ownAnswered, partnerAnswered, acknowledged;
  final ({String answer, String prediction, bool? accepted})? reveal;
  final List<({String id, String label})> options;
}
