# Steg

A small, fast step-count companion for iPhone and Apple Watch.

**Primary purpose:** show today's step count directly on the Apple Watch face, with a clear progress indicator toward a configurable daily goal.

## Product principles

- Watch-face-first: complications are a core feature, not an afterthought.
- Native Apple technologies: SwiftUI, HealthKit and WidgetKit.
- Simple and lightweight: no social feed, ads, accounts or unnecessary workout features.
- Private by design: read step data from Apple Health; keep personal data on-device.
- iPhone companion for permissions, goal settings and history.

## Core experience

1. **Apple Watch complications:** step count and progress toward the daily goal, across the supported complication families.
2. **Watch app:** a glanceable daily total, progress ring and remaining steps.
3. **iPhone app:** today's total, goal editing and a compact weekly history.
4. **Widgets:** iPhone Home Screen and Lock Screen where supported.
5. **HealthKit:** read daily step totals and refresh the display as system scheduling allows.

See [the product and technical plan](docs/PRODUCT_SPEC.md) for the initial scope and implementation sequence.
