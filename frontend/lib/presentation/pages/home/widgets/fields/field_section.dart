import 'package:flutter/material.dart';
import 'package:ai_rice_leaf/models/field_model.dart';
import 'field_card.dart';

class FieldsSection extends StatelessWidget {
  final bool loading;
  final List<FieldModel> fields;
  final void Function(FieldModel) onFieldTap;

  const FieldsSection({
    super.key,
    required this.loading,
    required this.fields,
    required this.onFieldTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Ruộng của tôi",
          style: TextStyle(color: Color.fromARGB(255, 118, 231, 98), fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        if (loading)
          const Center(child: CircularProgressIndicator(color: Colors.white))
        else if (fields.isEmpty)
          const Text("Chưa có ruộng nào", style: TextStyle(color: Colors.white54))
        else
          SizedBox(
            height: 200,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: fields.length,
              itemBuilder: (context, index) {
                final field = fields[index];
                return Padding(
                  padding: EdgeInsets.only(right: index == fields.length - 1 ? 0 : 12),
                  child: SizedBox(
                    width: 160,
                    child: FieldCard(field: field, onTap: () => onFieldTap(field)),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}