import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:taskflow_front/core/api/taskflow_api.dart';

class ApiListPage extends StatefulWidget {
  const ApiListPage({
    super.key,
    required this.title,
    required this.endpoint,
    required this.label,
    required this.description,
  });

  final String title;
  final String endpoint;
  final String Function(Json) label;
  final String Function(Json) description;

  @override
  State<ApiListPage> createState() => _ApiListPageState();
}

class _ApiListPageState extends State<ApiListPage> {
  late final Future<List<Json>> rows = context.read<TaskFlowApi>().list(
    widget.endpoint,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: FutureBuilder(
      future: rows,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Center(child: Text(snapshot.error.toString()));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        if (snapshot.data!.isEmpty)
          return const Center(child: Text('Sin registros'));
        return ListView(
          children: [
            for (final row in snapshot.data!)
              ListTile(
                title: Text(widget.label(row)),
                subtitle: Text(widget.description(row)),
              ),
          ],
        );
      },
    ),
  );
}
