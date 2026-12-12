import 'dart:convert';

import 'package:bloc/bloc.dart';
import 'package:core/src/shared/helpers/local_storage.dart';
import 'package:core/src/shared/local_storage_key.dart';
import 'package:core/src/splash/presentation/bloc/splash_event.dart';
import 'package:core/src/splash/presentation/bloc/splash_state.dart';
import 'package:core/shared/constants.dart';
import 'package:http/http.dart' as http;

class SplashBloc extends Bloc<SplashEvent, SplashState> {
  SplashBloc() : super(LoadingState()) {
    on<SplashInitEvent>(_onInit);
  }

  Future<void> _onInit(
      SplashInitEvent event, Emitter<SplashState> emit) async {
    emit(LoadingState());

    final results = await Future.wait<Object?>([
      LocalStorageService.instance
          .get(key: LocalStorageKey.serverIp, defaultValue: ''),
      LocalStorageService.instance
          .get(key: LocalStorageKey.token, defaultValue: ''),
      LocalStorageService.instance
          .get(key: LocalStorageKey.keepConnected, defaultValue: false),
      LocalStorageService.instance
          .get(key: LocalStorageKey.cnpj, defaultValue: ''),
      LocalStorageService.instance
          .get(key: LocalStorageKey.tbInstitutionId, defaultValue: ''),
      Future.delayed(const Duration(seconds: 2), () => null),
    ]);

    final ip = results[0]?.toString() ?? '';
    final token = results[1]?.toString() ?? '';
    final keepConnected = results[2] == true;
    String cnpj = results[3]?.toString() ?? '';
    final institutionId = results[4]?.toString() ?? '';

    // 1. Verifica se o IP do servidor foi configurado.
    if (ip.isEmpty) {
      emit(ServerNotConfiguredState());
      return;
    }

    // 2. Se o CNPJ não está salvo, busca nas instituições para recuperá-lo.
    if (cnpj.isEmpty && institutionId.isNotEmpty) {
      cnpj = await _fetchCnpj(ip, institutionId);
      if (cnpj.isNotEmpty) {
        LocalStorageService.instance
            .saveItem(key: LocalStorageKey.cnpj, value: cnpj);
      }
    }

    // 3. Verifica se o cliente está autorizado a usar os aplicativos.
    if (cnpj.isNotEmpty) {
      final authorized = await _checkClientAuthorized(cnpj);
      if (!authorized) {
        emit(ClientNotAuthorizedState());
        return;
      }
    }

    // 3. Se "Manter conectado" está ativo e há token salvo, entra direto.
    if (keepConnected && token.isNotEmpty) {
      emit(AuthorizedState());
      return;
    }

    emit(NotAuthorizedState());
  }

  /// Busca o CNPJ da instituição no servidor local para instalações que ainda
  /// não têm o CNPJ salvo no storage (migração automática).
  Future<String> _fetchCnpj(String ip, String institutionId) async {
    try {
      final uri = Uri.parse('http://$ip:$apiPort${apiPath}institutions');
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as List<dynamic>;
        final match = data.firstWhere(
          (e) => e['id'].toString() == institutionId,
          orElse: () => null,
        );
        return (match?['cnpj'] ?? '').toString();
      }
    } catch (_) {}
    return '';
  }

  Future<bool> _checkClientAuthorized(String cnpj) async {
    try {
      final uri = Uri.parse(
        'https://admdesktop.setesgestao.com.br/cliente/useapps/$cnpj',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return data['result'] == true;
      }
      return false;
    } catch (_) {
      // Falha na consulta: nega acesso por segurança (fail secure).
      return false;
    }
  }
}
