import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Examples of how to use the consistent typography system.
/// This file demonstrates the proper way to use typography tokens
/// from the theme throughout the app.

class TypographyExamplesScreen extends StatelessWidget {
  const TypographyExamplesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Typography Examples'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('UniHub Typography', style: tokens.headingXL),
            const SizedBox(height: 8),
            Text('(headingXL - Jersey10, 50px, w300)',
                style: tokens.labelSmall),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Text('Section Header', style: tokens.headingLarge),
            const SizedBox(height: 8),
            Text('(headingLarge - Jersey10, 80px, w400)',
                style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('Feature Title', style: tokens.headingMedium),
            const SizedBox(height: 8),
            Text('(headingMedium - Poppins, 28px, w600)',
                style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('Card Header', style: tokens.headingSmall),
            const SizedBox(height: 8),
            Text('(headingSmall - Poppins, 24px, w500)',
                style: tokens.labelSmall),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Text('Body Text Examples', style: tokens.headingSmall),
            const SizedBox(height: 16),
            Text('This is large body text for prominent content.',
                style: tokens.bodyLarge),
            const SizedBox(height: 8),
            Text('(bodyLarge - Poppins, 16px, w400)', style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('This is medium body text for regular paragraphs.',
                style: tokens.bodyMedium),
            const SizedBox(height: 8),
            Text('(bodyMedium - Poppins, 14px, w400)',
                style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('This is small body text for secondary info.',
                style: tokens.bodySmall),
            const SizedBox(height: 8),
            Text('(bodySmall - Poppins, 12px, w400)', style: tokens.labelSmall),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Text('Label Examples', style: tokens.headingSmall),
            const SizedBox(height: 16),
            Text('LARGE LABEL', style: tokens.labelLarge),
            const SizedBox(height: 8),
            Text('(labelLarge - Poppins, 14px, w500)',
                style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('Medium Label', style: tokens.labelMedium),
            const SizedBox(height: 8),
            Text('(labelMedium - Poppins, 12px, w500)',
                style: tokens.labelSmall),
            const SizedBox(height: 16),
            Text('small label', style: tokens.labelSmall),
            const SizedBox(height: 8),
            Text('(labelSmall - Poppins, 11px, w400)',
                style: tokens.labelSmall),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            Text('Common Usage Patterns', style: tokens.headingSmall),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Card Title', style: tokens.headingSmall),
                    const SizedBox(height: 8),
                    Text('Card description with bodyMedium.',
                        style: tokens.bodyMedium),
                    const SizedBox(height: 12),
                    Text('Additional info', style: tokens.bodySmall),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: ListTile(
                title: Text('List Item', style: tokens.bodyLarge),
                subtitle: Text('Subtitle', style: tokens.bodyMedium),
                trailing: Text('TAG', style: tokens.labelMedium),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {},
              child: Text('Button', style: tokens.labelLarge),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
