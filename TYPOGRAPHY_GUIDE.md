# Typography Guide

This guide explains the consistent typography system implemented in UniHub.

## Overview

The app uses a centralized typography system with design tokens accessible via `context.tokens`. This ensures consistency across all screens and makes it easy to maintain the design system.

## Font Families

- **Jersey10**: Used ONLY for the main app title "UniHub"
- **Poppins**: Used for all other text throughout the app

## Typography Scale

### Heading Styles

| Token | Font | Size | Weight | Usage |
|-------|------|------|--------|-------|
| `headingLarge` | Jersey10 | 80px | Regular | Main app title ONLY ("UniHub") |
| `headingMedium` | Poppins | 24px | Semi-Bold (600) | Section headers, page titles |
| `headingSmall` | Poppins | 18px | Semi-Bold (600) | Card titles, subsection headers |

### Body Text Styles

| Token | Font | Size | Weight | Usage |
|-------|------|------|--------|-------|
| `bodyLarge` | Poppins | 16px | Regular (400) | Primary body text, important content |
| `bodyMedium` | Poppins | 14px | Regular (400) | Secondary body text, descriptions |
| `bodySmall` | Poppins | 12px | Regular (400) | Captions, meta information, timestamps |

### Label Styles

| Token | Font | Size | Weight | Usage |
|-------|------|------|--------|-------|
| `labelLarge` | Poppins | 16px | Medium (500) | Primary buttons, important labels |
| `labelMedium` | Poppins | 14px | Medium (500) | Secondary buttons, form labels |
| `labelSmall` | Poppins | 12px | Medium (500) | Small buttons, tags, badges |

## How to Use

### 1. Access Typography Tokens

```dart
import 'package:flutter/material.dart';
import 'theme/app_theme.dart';

class MyScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens; // Access all theme tokens
    
    return Text(
      'Hello World',
      style: tokens.bodyLarge, // Use typography token
    );
  }
}
```

### 2. Main App Title (Jersey10)

Use `headingLarge` ONLY for the "UniHub" title:

```dart
Text(
  'UniHub',
  style: tokens.headingLarge, // Jersey10, 80px
)
```

### 3. Section Headers

```dart
Text(
  'Events',
  style: tokens.headingMedium, // Poppins Semi-Bold, 24px
)
```

### 4. Card Titles

```dart
Text(
  'Tech Workshop 2025',
  style: tokens.headingSmall, // Poppins Semi-Bold, 18px
)
```

### 5. Body Text

```dart
// Primary content
Text(
  'This is the main content of the page.',
  style: tokens.bodyLarge, // 16px
)

// Secondary content
Text(
  'Additional information goes here.',
  style: tokens.bodyMedium, // 14px
)

// Captions and metadata
Text(
  'Posted 2 hours ago',
  style: tokens.bodySmall, // 12px
)
```

### 6. Buttons and Labels

```dart
// Primary button
ElevatedButton(
  onPressed: () {},
  child: Text(
    'Sign In',
    style: tokens.labelLarge, // 16px medium
  ),
)

// Form label
Text(
  'Email Address',
  style: tokens.labelMedium, // 14px medium
)

// Tag or badge
Container(
  child: Text(
    'NEW',
    style: tokens.labelSmall, // 12px medium
  ),
)
```

### 7. Overriding Colors

Use `copyWith()` to override colors while maintaining size and weight:

```dart
Text(
  'Error message',
  style: tokens.bodyMedium.copyWith(
    color: Colors.red,
  ),
)

Text(
  'Success!',
  style: tokens.labelLarge.copyWith(
    color: Colors.green,
  ),
)
```

## Complete Example: Event Card

```dart
class EventCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    
    return Container(
      padding: EdgeInsets.all(tokens.spacing(2)), // 16px
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(tokens.radiusMd), // 12px
        boxShadow: tokens.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card title
          Text(
            'Tech Workshop 2025',
            style: tokens.headingSmall, // 18px semi-bold
          ),
          SizedBox(height: tokens.spacing(1)), // 8px
          
          // Description
          Text(
            'Join us for an exciting workshop on Flutter development',
            style: tokens.bodyMedium, // 14px regular
          ),
          SizedBox(height: tokens.spacing(1.5)), // 12px
          
          // Meta information
          Row(
            children: [
              Icon(Icons.location_on, 
                size: 14, 
                color: tokens.bodySmall.color,
              ),
              SizedBox(width: tokens.spacing(0.5)), // 4px
              Text(
                'Room 101',
                style: tokens.bodySmall, // 12px regular
              ),
              SizedBox(width: tokens.spacing(2)), // 16px
              Icon(Icons.access_time, 
                size: 14, 
                color: tokens.bodySmall.color,
              ),
              SizedBox(width: tokens.spacing(0.5)),
              Text(
                '2:00 PM',
                style: tokens.bodySmall,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
```

## Best Practices

### DO ✅

- Use `tokens.headingLarge` ONLY for the main "UniHub" title
- Use consistent typography tokens throughout the app
- Use `copyWith()` to override properties when needed
- Access tokens via `context.tokens` for easy usage
- Use appropriate text styles for their intended purpose

### DON'T ❌

- Don't hardcode font sizes directly (e.g., `fontSize: 16`)
- Don't hardcode font families (e.g., `fontFamily: 'Poppins'`)
- Don't use Jersey10 font for anything except the main title
- Don't create custom `TextStyle` objects when a token exists
- Don't use inconsistent font sizes across similar components

## Migration Checklist

When updating existing screens to use the typography system:

1. [ ] Import `app_theme.dart`
2. [ ] Add `final tokens = context.tokens;` at the top of `build()`
3. [ ] Replace all hardcoded `TextStyle` with tokens:
   - Large titles → `tokens.headingMedium`
   - Card titles → `tokens.headingSmall`
   - Primary text → `tokens.bodyLarge`
   - Secondary text → `tokens.bodyMedium`
   - Captions → `tokens.bodySmall`
   - Buttons → `tokens.labelLarge`
   - Labels → `tokens.labelMedium`
4. [ ] Update "UniHub" titles to use `tokens.headingLarge`
5. [ ] Test in both light and dark modes
6. [ ] Remove any unused `GoogleFonts.poppins()` calls

## Theme-Aware Typography

The typography system automatically adapts to light and dark themes:

- **Light Theme**: Black text on white background
- **Dark Theme**: White text on black background

The colors are handled automatically by the theme tokens, so you don't need to manually check the theme mode.

## Examples File

See `lib/theme/typography_usage_examples.dart` for comprehensive working examples of all typography tokens in action.

## Questions?

If you're unsure which typography token to use:

1. Check the usage column in the tables above
2. Look at `typography_usage_examples.dart` for similar use cases
3. Follow the principle: Jersey10 for main title only, Poppins for everything else
4. When in doubt, use the medium variant (e.g., `bodyMedium`, `labelMedium`)
