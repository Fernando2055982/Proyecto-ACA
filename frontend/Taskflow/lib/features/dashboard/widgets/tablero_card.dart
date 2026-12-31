import 'package:flutter/material.dart';
import 'package:taskflow_front/core/models/entidades.dart';
import 'package:taskflow_front/core/config/theme_config.dart';

class TableroCard extends StatefulWidget {
  final TableroEntity tablero;
  final VoidCallback onTap;

  const TableroCard({super.key, required this.tablero, required this.onTap});

  @override
  State<TableroCard> createState() => _TableroCardState();
}

class _TableroCardState extends State<TableroCard> {
  bool _hovering = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hovering = true),
      onExit: (_) => setState(() => _hovering = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
          transform: Matrix4.identity()..scale(_hovering ? 1.02 : 1.0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                ThemeConfig.bgCard,
                ThemeConfig.bgElevated,
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: _hovering ? ThemeConfig.primary.withValues(alpha: 0.5) : ThemeConfig.borderSubtle,
            ),
            boxShadow: [
              BoxShadow(
                color: _hovering
                    ? ThemeConfig.primary.withValues(alpha: 0.15)
                    : Colors.black.withValues(alpha: 0.2),
                blurRadius: _hovering ? 24 : 12,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: ThemeConfig.primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.dashboard_rounded,
                        color: ThemeConfig.primaryLight,
                        size: 20,
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: _hovering ? ThemeConfig.primaryLight : ThemeConfig.textTertiary,
                      size: 20,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  widget.tablero.nombre,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  widget.tablero.descripcion.isEmpty
                      ? 'Sin descripción'
                      : widget.tablero.descripcion,
                  style: Theme.of(context).textTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
