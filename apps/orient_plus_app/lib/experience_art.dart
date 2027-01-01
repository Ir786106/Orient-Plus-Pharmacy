import 'package:flutter/material.dart';
import 'package:orient_design_system/orient_design_system.dart';

/// Original, scalable medical illustrations. No external images or patient data.
enum CareScene { pharmacy, delivery, prescription, account }

class CareArt extends StatelessWidget {
  const CareArt({super.key, required this.scene});
  final CareScene scene;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: AspectRatio(
      aspectRatio: 1.16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: CustomPaint(painter: _CarePainter(scene)),
      ),
    ),
  );
}

class _CarePainter extends CustomPainter {
  const _CarePainter(this.scene);
  final CareScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 360, size.height / 310);
    final background = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFDDF5E8), Color(0xFFA8E3D0)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(const Rect.fromLTWH(0, 0, 360, 310));
    canvas.drawRect(const Rect.fromLTWH(0, 0, 360, 310), background);
    void rounded(
      double x,
      double y,
      double w,
      double h,
      double radius,
      Color color,
    ) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x, y, w, h),
          Radius.circular(radius),
        ),
        Paint()..color = color,
      );
    }

    void circle(double x, double y, double r, Color color) =>
        canvas.drawCircle(Offset(x, y), r, Paint()..color = color);
    void plus(double x, double y, Color color) {
      rounded(x - 4, y - 15, 8, 30, 4, color);
      rounded(x - 15, y - 4, 30, 8, 4, color);
    }

    circle(280, 37, 89, const Color(0x55FFFFFF));
    circle(42, 255, 112, const Color(0x44FFFFFF));
    circle(288, 225, 26, const Color(0x55FFFFFF));
    canvas.drawOval(
      const Rect.fromLTWH(62, 250, 242, 31),
      Paint()..color = const Color(0x22075E54),
    );
    plus(51, 69, Colors.white);
    plus(306, 108, const Color(0xBBFFFFFF));
    switch (scene) {
      case CareScene.pharmacy:
        rounded(77, 86, 107, 166, 18, const Color(0xFF0B7057));
        rounded(88, 99, 85, 140, 13, const Color(0xFFF8FFFC));
        rounded(100, 73, 61, 29, 9, OrientColors.navy);
        rounded(94, 139, 73, 66, 10, const Color(0xFFDDF5E8));
        plus(130, 172, OrientColors.primary);
        rounded(203, 105, 87, 142, 15, const Color(0xFFF9FDFB));
        rounded(203, 105, 87, 35, 12, OrientColors.medical);
        for (var i = 0; i < 4; i++) {
          rounded(216, 157 + i * 19, 60, 8, 4, const Color(0xFFDCECE6));
        }
        canvas.save();
        canvas.translate(194, 238);
        canvas.rotate(-0.38);
        rounded(-18, -12, 66, 24, 12, Colors.white);
        rounded(-18, -12, 35, 24, 12, OrientColors.freshGreen);
        canvas.restore();
      case CareScene.delivery:
        rounded(85, 110, 191, 139, 18, const Color(0xFFE8B98D));
        rounded(85, 110, 191, 34, 14, const Color(0xFFC68A5B));
        rounded(168, 110, 25, 139, 3, const Color(0xFFFBE0BD));
        rounded(111, 157, 73, 56, 10, Colors.white);
        plus(147, 185, OrientColors.primary);
        rounded(213, 193, 40, 9, 4, OrientColors.navy);
        rounded(213, 208, 40, 6, 3, const Color(0x80754D34));
        circle(262, 92, 34, OrientColors.primary);
        plus(262, 92, Colors.white);
      case CareScene.prescription:
        rounded(69, 58, 125, 196, 15, Colors.white);
        rounded(85, 74, 92, 28, 8, const Color(0xFFDDF5E8));
        plus(103, 88, OrientColors.primary);
        for (var i = 0; i < 6; i++) {
          rounded(86, 121 + i * 18, 84 - i * 5, 7, 3, const Color(0xFFD9E8E2));
        }
        rounded(178, 87, 100, 171, 17, OrientColors.navy);
        rounded(185, 98, 86, 143, 12, const Color(0xFFF5FDF9));
        rounded(196, 122, 64, 87, 6, const Color(0xFFDCF2E5));
        for (var i = 0; i < 4; i++) {
          rounded(207, 139 + i * 13, 42, 5, 2, const Color(0xFF82B7AA));
        }
        rounded(194, 169, 68, 3, 1, OrientColors.medical);
        circle(228, 248, 4, Colors.white);
      case CareScene.account:
        rounded(71, 74, 218, 179, 24, Colors.white);
        rounded(71, 74, 218, 47, 18, OrientColors.primary);
        circle(103, 98, 12, Colors.white);
        rounded(125, 92, 112, 9, 4, const Color(0xAAFFFFFF));
        for (var i = 0; i < 3; i++) {
          rounded(88, 137 + i * 33, 174, 25, 7, const Color(0xFFE9F8F1));
          circle(104, 149 + i * 33, 6, OrientColors.primary);
          rounded(
            120,
            145 + i * 33,
            100 - i * 15,
            8,
            4,
            const Color(0xFF83B9A5),
          );
        }
        circle(265, 228, 30, OrientColors.medical);
        plus(265, 228, Colors.white);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_CarePainter oldDelegate) => oldDelegate.scene != scene;
}
