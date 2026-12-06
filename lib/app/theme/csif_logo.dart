import 'package:material_ui/material_ui.dart';

class CsifLogo extends StatelessWidget {
  const CsifLogo({super.key, this.size = 160});

  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(16),
      child: Image.asset(
        'assets/logo/logo.jpg',
        width: size,
        height: size,
        fit: BoxFit.cover,
      ),
    );
  }
}
