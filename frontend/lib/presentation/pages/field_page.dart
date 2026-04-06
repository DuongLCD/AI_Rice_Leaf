import 'package:ai_rice_leaf/core/app_colors.dart';
import 'package:ai_rice_leaf/presentation/widgets/field_form_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_slidable/flutter_slidable.dart';

import '../providers/auth_provider.dart';
import '../providers/filed_provider.dart'; 
import '../../models/field_model.dart';

import 'field_detail_page.dart';
import '../pages/home/widgets/fields/field_card.dart';

class FieldPage extends StatefulWidget {
  const FieldPage({super.key});

  @override
  State<FieldPage> createState() => _FieldPageState();
}

class _FieldPageState extends State<FieldPage> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      final auth = context.read<AuthProvider>();
      final user = auth.currentUser;
      if (user != null) {
        context.read<FieldProvider>().loadFields(user.id);
      }
    });
  }

  // ================= THÔNG BÁO THÀNH CÔNG =================
  void _showSuccessDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        Future.delayed(const Duration(milliseconds: 1500), () {
          if (Navigator.canPop(context)) Navigator.pop(context);
        });

        return Dialog(
          backgroundColor: AppColors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.check_circle_rounded, 
                    color: AppColors.primary, size: 64),
                const SizedBox(height: 16),
                Text(message, 
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.textDark, 
                      fontSize: 16, 
                      fontWeight: FontWeight.bold
                    )),
              ],
            ),
          ),
        );
      },
    );
  }

  // ================= XÁC NHẬN XÓA =================
  void _showDeleteConfirm(int id) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text("Xác nhận xóa", style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold)),
        content: const Text("Bạn có chắc chắn muốn xóa ruộng này khỏi danh sách quản lý không?",
            style: TextStyle(color: AppColors.textLight)),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Hủy", style: TextStyle(color: AppColors.textLight))),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
            ),
            onPressed: () {
              Navigator.pop(context);
              _deleteField(id);
            },
            child: const Text("XÓA",
                style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  void _deleteField(int id) async {
    final auth = context.read<AuthProvider>();
    await context.read<FieldProvider>().deleteField(id, auth.currentUser!.id);
    _showSuccessDialog("Đã xóa ruộng thành công!");
  }

  // ================= MODAL NHẬP LIỆU (ĐÃ RÚT GỌN) =================
  void _showFieldModal({required String title, required bool isEdit, FieldModel? field}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FieldFormBottomSheet(
        title: title,
        isEdit: isEdit,
        field: field,
        onSuccess: () => _showSuccessDialog(isEdit ? "Cập nhật thành công!" : "Thêm ruộng thành công!"),
      ),
    );
  }

  // ================= UI CARD VỚI SLIDABLE =================
  Widget _buildDismissibleCard(FieldModel field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Slidable(
        key: Key(field.id.toString()),
        endActionPane: ActionPane(
          motion: const DrawerMotion(),
          extentRatio: 0.5,
          children: [
            SlidableAction(
              onPressed: (context) => _showFieldModal(title: "Sửa thông tin", isEdit: true, field: field),
              backgroundColor: Colors.amber.shade600,
              foregroundColor: Colors.white,
              icon: Icons.edit_rounded,
              label: 'Sửa',
            ),
            SlidableAction(
              onPressed: (context) => _showDeleteConfirm(field.id),
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              icon: Icons.delete_outline_rounded,
              label: 'Xóa',
              borderRadius: const BorderRadius.only(
                topRight: Radius.circular(20),
                bottomRight: Radius.circular(20),
              ),
            ),
          ],
        ),
        child: FieldCard(
          field: field,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => FieldDetailPage(field: field)),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<FieldProvider>();
    final fields = provider.fields;
    final loading = provider.isLoading;
    double totalArea = fields.fold(0, (sum, item) => sum + (item.area ?? 0));

    return Scaffold(
      backgroundColor: AppColors.background,
      floatingActionButton: FloatingActionButton.extended(
        elevation: 2,
        backgroundColor: AppColors.primary,
        icon: const Icon(Icons.add_rounded, color: AppColors.white),
        label: const Text("Thêm ruộng",
            style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold, letterSpacing: 0.5)),
        onPressed: () => _showFieldModal(title: "Đăng ký ruộng mới", isEdit: false),
      ),
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          final auth = context.read<AuthProvider>();
          await context.read<FieldProvider>().loadFields(auth.currentUser!.id);
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            _buildAppBar(),
            _buildStatsHeader(totalArea, fields.length),
            if (loading)
              const SliverFillRemaining(
                  child: Center(child: CircularProgressIndicator(color: AppColors.primary)))
            else if (fields.isEmpty)
              SliverFillRemaining(child: _buildEmptyState())
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) => _buildDismissibleCard(fields[index]),
                    childCount: fields.length,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ================= CÁC WIDGET BỔ TRỢ GIAO DIỆN =================
  Widget _buildAppBar() {
    return SliverAppBar(
      expandedHeight: 140,
      pinned: true,
      elevation: 0,
      centerTitle: true,
      backgroundColor: AppColors.background,
      title: const Text("HỆ THỐNG RUỘNG",
            style: TextStyle(
              fontWeight: FontWeight.bold, 
              fontSize: 16, 
              color: AppColors.textDark,
              letterSpacing: 1.2
            )),
      flexibleSpace: FlexibleSpaceBar(
        background: Padding(
          padding: const EdgeInsets.fromLTRB(20, 80, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: const [
              Text("Nhà nông kỹ thuật số",
                  style: TextStyle(
                    color: AppColors.textLight, 
                    fontSize: 14, 
                  )),
              Text("Quản lý canh tác",
                  style: TextStyle(
                    color: AppColors.textDark, 
                    fontSize: 22, 
                    fontWeight: FontWeight.w900
                  )),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatsHeader(double totalArea, int count) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(
          children: [
            _buildStatCard("Số ruộng", count.toString(), Icons.grid_view_rounded),
            const SizedBox(width: 12),
            _buildStatCard("Tổng diện tích", "${totalArea.toStringAsFixed(1)} ha", Icons.analytics_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 4))
            ]
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.primary, size: 24),
            const SizedBox(height: 12),
            Text(label, style: const TextStyle(color: AppColors.textLight, fontSize: 12)),
            Text(value,
                style: const TextStyle(
                    color: AppColors.textDark, 
                    fontWeight: FontWeight.bold, 
                    fontSize: 18)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.grass_outlined, size: 80, color: AppColors.primary.withOpacity(0.2)),
          const SizedBox(height: 16),
          const Text("Chưa có ruộng nào được đăng ký", 
            style: TextStyle(color: AppColors.textDark, fontWeight: FontWeight.bold, fontSize: 16)),
          const Text("Bấm nút '+' bên dưới để thêm mới", 
            style: TextStyle(color: AppColors.textLight, fontSize: 14)),
        ],
      ),
    );
  }
}