import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'backend.dart';

class CategoryList extends StatelessWidget {
  const CategoryList({super.key, required this.type});
  final String type;
  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('categories')
        .where('type', isEqualTo: type)
        .snapshots(),
    builder: (context, s) {
      if (s.hasError) return const Text('No se pudieron cargar categorías.');
      if (!s.hasData) return const LinearProgressIndicator();
      final rows = [...s.data!.docs]
        ..sort((a, b) {
          if (a['label'] == 'Otros') return 1;
          if (b['label'] == 'Otros') return -1;
          return (a['label'] as String).compareTo(b['label']);
        });
      return Column(
        children: rows
            .map(
              (d) => ListTile(
                title: Text(d['label']),
                subtitle: Text(d['enabled'] ? 'Activa' : 'Deshabilitada'),
                trailing: d['protected'] == true
                    ? const Icon(Icons.lock_outline)
                    : IconButton(
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () async {
                          final edit = TextEditingController(text: d['label']);
                          bool enabled = d['enabled'];
                          await showDialog<void>(
                            context: context,
                            builder: (ctx) => StatefulBuilder(
                              builder: (ctx, set) => AlertDialog(
                                title: const Text('Editar categoría'),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    TextField(controller: edit),
                                    CheckboxListTile(
                                      title: const Text('Habilitada'),
                                      value: enabled,
                                      onChanged: (v) => set(() => enabled = v!),
                                    ),
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Cancelar'),
                                  ),
                                  FilledButton(
                                    onPressed: () async {
                                      try {
                                        await Backend.call('/categories/save', {
                                          'id': d.id,
                                          'type': type,
                                          'label': edit.text,
                                          'enabled': enabled,
                                        });
                                        if (ctx.mounted) Navigator.pop(ctx);
                                      } catch (e) {
                                        if (ctx.mounted) {
                                          ScaffoldMessenger.of(ctx)
                                              .showSnackBar(
                                                SnackBar(content: Text('$e')),
                                              );
                                        }
                                      }
                                    },
                                    child: const Text('Guardar'),
                                  ),
                                ],
                              ),
                            ),
                          );
                          edit.dispose();
                        },
                      ),
              ),
            )
            .toList(),
      );
    },
  );
}
