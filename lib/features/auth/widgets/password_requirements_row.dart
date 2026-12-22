import 'package:flutter/material.dart';

import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/atoms/app_requirement_chip.dart';

class PasswordRequirementsRow extends StatelessWidget {
  const PasswordRequirementsRow({
    super.key,
    required this.hasMinLength,
    required this.hasNumber,
    required this.hasUppercase,
  });

  final bool hasMinLength;
  final bool hasNumber;
  final bool hasUppercase;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        AppRequirementChip(label: '8+ Characters', isMet: hasMinLength),
        AppRequirementChip(label: '1 number', isMet: hasNumber),
        AppRequirementChip(label: '1 Uppercase', isMet: hasUppercase),
      ],
    );
  }
}
