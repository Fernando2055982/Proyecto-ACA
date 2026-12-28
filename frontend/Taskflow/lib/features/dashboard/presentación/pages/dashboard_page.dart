import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/cons/app_constants.dart';
import 'package:taskflow_front/features/auth/presentación/providers/auth_provider.dart';
import 'package:taskflow_front/features/dashboard/presentación/providers/dashboard_provider.dart';
import 'package:taskflow_front/features/dashboard/widgets/tablero_card.dart';
import 'package:taskflow_front/features/tablero/presentación/pages/tablero_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppConstants.appName),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () {
              context.read<AuthProvider>().logout();
            },
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Mis tableros',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
            const SizedBox(height: 16),
            Expanded(
              child: Consumer<DashboardProvider>(
                builder: (_, provider, __) {
                  if (provider.cargando) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (provider.error != null) {
                    return Center(child: Text(provider.error!));
                  }
                  if (provider.tableros.isEmpty) {
                    return const Center(child: Text('No hay tableros'));
                  }
                  return GridView.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      childAspectRatio: 2.5,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                    ),
                    itemCount: provider.tableros.length,
                    itemBuilder: (_, i) => TableroCard(
                      tablero: provider.tableros[i],
                      onTap: () {
                        Navigator.pushNamed(context, '/dashboard/${provider.tableros[i].id}');
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
