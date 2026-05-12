import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_strings.dart';
import '../categories/categories_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(title: const Text(AppStrings.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildProfileHeader(),
          const SizedBox(height: 20),
          _buildSection('Tài khoản', [
            _buildTile(context, Icons.category_outlined, AppStrings.categories,
                'Quản lý danh mục thu/chi', () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const CategoriesScreen()))),
            _buildTile(context, Icons.currency_exchange, AppStrings.currency,
                'VND - Việt Nam Đồng', null),
          ]),
          const SizedBox(height: 16),
          _buildSection('Thông báo', [
            _buildSwitchTile(Icons.notifications_outlined, AppStrings.notifications,
                'Nhận thông báo ngân sách và nhắc nhở'),
          ]),
          const SizedBox(height: 16),
          _buildSection('Nâng cao', [
            _buildTile(context, Icons.cloud_sync, AppStrings.cloudSync,
                'Đồng bộ dữ liệu lên đám mây', null,
                badge: 'Sắp ra mắt'),
            _buildTile(context, Icons.backup, AppStrings.backupRestore,
                'Sao lưu và khôi phục dữ liệu', null,
                badge: 'Sắp ra mắt'),
            _buildTile(context, Icons.security, AppStrings.security,
                'Đặt mã PIN bảo vệ ứng dụng', null,
                badge: 'Sắp ra mắt'),
          ]),
          const SizedBox(height: 16),
          _buildSection('Thông tin', [
            _buildTile(context, Icons.info_outline, AppStrings.about,
                'Ứng dụng Quản lý Chi tiêu - Nhóm 9', null),
            _buildTile(context, Icons.update, AppStrings.version,
                'v1.0.0', null),
          ]),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _buildProfileHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.elevatedShadow,
      ),
      child: Row(children: [
        CircleAvatar(
          radius: 32,
          backgroundColor: Colors.white24,
          child: const Icon(Icons.person, color: Colors.white, size: 36),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            Text('Nhóm 9 - LTDD',
                style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
            SizedBox(height: 4),
            Text('Ứng dụng Quản lý Chi tiêu',
                style: TextStyle(color: Colors.white70, fontSize: 13)),
          ]),
        ),
        IconButton(
          icon: const Icon(Icons.edit_outlined, color: Colors.white70),
          onPressed: () {},
        ),
      ]),
    );
  }

  Widget _buildSection(String title, List<Widget> items) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title,
            style: const TextStyle(
              fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
      ),
      Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.cardShadow,
        ),
        child: Column(children: [
          ...items.asMap().entries.map((e) => Column(children: [
            e.value,
            if (e.key < items.length - 1)
              const Divider(height: 1, indent: 56),
          ])),
        ]),
      ),
    ]);
  }

  Widget _buildTile(BuildContext context, IconData icon, String title, String subtitle,
      VoidCallback? onTap, {String? badge}) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        width: 38, height: 38,
        decoration: BoxDecoration(
          color: AppColors.primarySurface, borderRadius: BorderRadius.circular(10)),
        child: Icon(icon, color: AppColors.primary, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
      trailing: badge != null
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.warning.withOpacity(0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(badge,
                  style: const TextStyle(fontSize: 10, color: AppColors.warning, fontWeight: FontWeight.w600)),
            )
          : onTap != null
              ? const Icon(Icons.chevron_right, color: AppColors.textHint)
              : null,
    );
  }

  Widget _buildSwitchTile(IconData icon, String title, String subtitle) {
    return StatefulBuilder(builder: (context, setState) {
      bool value = true;
      return SwitchListTile(
        secondary: Container(
          width: 38, height: 38,
          decoration: BoxDecoration(
            color: AppColors.primarySurface, borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
        value: value,
        activeColor: AppColors.primary,
        onChanged: (v) => setState(() => value = v),
      );
    });
  }
}
