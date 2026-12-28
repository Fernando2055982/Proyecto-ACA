import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/auth/widgets/login_form.dart';

class LoginPage extends StatelessWidget {
  const LoginPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const _AppLogo(),
                const SizedBox(height: 40),
                const LoginForm(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AppLogo extends StatelessWidget {
  const _AppLogo();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Icon(Icons.task_alt, size: 80, color: Color(0xFF2563EB)),
        const SizedBox(height: 16),
        Text(
          AppConstants.appName,
          style: const TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
        const Text(
          'Gestión de tareas empresarial',
          style: TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
        ),
      ],
    );
  }
}
