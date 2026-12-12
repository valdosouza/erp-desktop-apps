import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';

class UnauthorizedPage extends StatelessWidget {
  const UnauthorizedPage({
    super.key,
    this.message =
        'Usuário sem permissão de acesso, solicite acesso ao Administrador do sistema',
    this.backRoute = '/auth/',
    this.backLabel,
  });

  final String message;
  final String backRoute;

  /// Rótulo do botão de voltar. Se nulo, usa o ícone padrão de logout.
  final String? backLabel;

  void _handleBack() => Modular.to.navigate(backRoute);

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: false,
      onPopInvokedWithResult: (_, __) => _handleBack(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Acesso Negado',
            style: TextStyle(fontFamily: 'OpenSans'),
          ),
          backgroundColor: Colors.red.shade700,
          foregroundColor: Colors.white,
          leading: IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sair',
            onPressed: _handleBack,
          ),
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.lock_outline, size: 80, color: Colors.red.shade400),
                const SizedBox(height: 24),
                Text(
                  message,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 16,
                    fontFamily: 'OpenSans',
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 32),
                OutlinedButton.icon(
                  onPressed: _handleBack,
                  icon: const Icon(Icons.settings_ethernet),
                  label: Text(
                    backLabel ?? 'Configurar Servidor',
                    style: const TextStyle(fontFamily: 'OpenSans'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
}
