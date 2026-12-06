import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class CheckrixLogo extends StatelessWidget {
  const CheckrixLogo({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Semantics(
      image: true,
      label: 'Checkrix. Think. Solve. Master.',
      excludeSemantics: true,
      child: SizedBox(
        width: 180,
        height: 56,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: [
              SvgPicture.asset(
                'assets/branding/checkrix_mark.svg',
                width: 48,
                height: 48,
              ),
              const SizedBox(width: 8),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                textDirection: TextDirection.ltr,
                children: [
                  Text(
                    'CHECKRIX',
                    style: TextStyle(
                      color: colors.onSurface,
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Think. Solve. Master.',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(
                      color: colors.onSurfaceVariant,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.35,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
