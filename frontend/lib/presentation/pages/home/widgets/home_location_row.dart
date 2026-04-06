import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:ai_rice_leaf/presentation/providers/auth_provider.dart';

class HomeLocationRow extends StatelessWidget {
  final bool loading;
  final String locationName;

  const HomeLocationRow({
    super.key,
    required this.loading,
    required this.locationName,
  });

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.currentUser;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            const Icon(Icons.location_on, color: Color.fromARGB(255, 118, 231, 98)),
            const SizedBox(width: 4),
            Text(
              loading ? 'Đang xác định vị trí...' : locationName,
              style: const TextStyle(color: Color.fromARGB(255, 118, 231, 98), fontSize: 16),
            ),
          ],
        ),
        if (user != null)
          CircleAvatar(
            radius: 16,
            backgroundColor: Colors.greenAccent,
            child: Text(
              user.name?.isNotEmpty == true ? user.name![0].toUpperCase() : 'U',
              style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
            ),
          )
        else
          const Icon(Icons.notifications, color: Colors.white),
      ],
    );
  }
}