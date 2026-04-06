import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/models/field_model.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../providers/filed_provider.dart';

class FieldFormBottomSheet extends StatefulWidget {
  final String title;
  final bool isEdit;
  final FieldModel? field;
  final VoidCallback? onSuccess; // Callback để thực hiện hành động sau khi lưu thành công

  const FieldFormBottomSheet({
    super.key,
    required this.title,
    this.isEdit = false,
    this.field,
    this.onSuccess,
  });

  @override
  State<FieldFormBottomSheet> createState() => _FieldFormBottomSheetState();
}

class _FieldFormBottomSheetState extends State<FieldFormBottomSheet> {
  late TextEditingController nameController;
  late TextEditingController areaController;
  late TextEditingController noteController;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController(text: widget.field?.name ?? "");
    areaController = TextEditingController(text: widget.field?.area?.toString() ?? "");
    noteController = TextEditingController(text: widget.field?.note ?? "");
  }

  @override
  void dispose() {
    nameController.dispose();
    areaController.dispose();
    noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom + 20, 
          left: 24, right: 24, top: 12),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(10)))),
            const SizedBox(height: 24),
            Text(widget.title, style: const TextStyle(color: AppColors.textDark, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            _buildInput(controller: nameController, label: "Tên ruộng", icon: Icons.eco_rounded, hint: "VD: Ruộng mẫu 1"),
            _buildInput(controller: areaController, label: "Diện tích (ha)", icon: Icons.square_foot_rounded, hint: "VD: 1.5", isNumber: true),
            _buildInput(controller: noteController, label: "Ghi chú", icon: Icons.notes_rounded, hint: "Ghi chú giống lúa...", maxLines: 3),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0
                ),
                onPressed: _handleSave,
                child: const Text("XÁC NHẬN", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSave() async {
    if (nameController.text.isEmpty) return;
    
    try {
      final auth = context.read<AuthProvider>();
      final fieldProvider = context.read<FieldProvider>();

      if (widget.isEdit) {
        final updated = FieldModel(
          id: widget.field!.id,
          userId: auth.currentUser!.id,
          name: nameController.text,
          area: double.tryParse(areaController.text),
          note: noteController.text,
          createdAt: widget.field!.createdAt,
        );
        await fieldProvider.updateField(updated);
      } else {
        final newField = FieldModel(
          id: 0,
          userId: auth.currentUser!.id,
          name: nameController.text,
          area: double.tryParse(areaController.text),
          note: noteController.text,
          createdAt: DateTime.now(),
        );
        await fieldProvider.addField(newField);
      }

      if (!mounted) return;
      Navigator.pop(context); // Đóng BottomSheet
      if (widget.onSuccess != null) widget.onSuccess!();
      
    } catch (e) {
      debugPrint("Error saving field: $e");
    }
  }

  Widget _buildInput({required TextEditingController controller, required String label, required IconData icon, String? hint, bool isNumber = false, int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextField(
        controller: controller,
        keyboardType: isNumber ? const TextInputType.numberWithOptions(decimal: true) : TextInputType.text,
        maxLines: maxLines,
        style: const TextStyle(color: AppColors.textDark),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textLight, fontSize: 14),
          hintText: hint,
          prefixIcon: Icon(icon, color: AppColors.primary),
          filled: true,
          fillColor: const Color(0xFFF5F7F9),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: AppColors.primary, width: 1.5)),
        ),
      ),
    );
  }
}