# Steg — product and technical plan

## Product direction

Steg is a deliberately small step counter. The primary job is to make today's step count visible on the Apple Watch face without opening an app.

### Design

- Dark, premium interface with restrained warm orange highlights and luminous progress rings.
- Large, readable step count; avoid dense dashboards.
- Watch-first information hierarchy.
- iPhone companion remains focused on goal configuration, permission state and short history.

### Initial feature scope

**Apple Watch**
- Complications for the modern WidgetKit complication families supported by the deployment target.
- Primary complication: today's step count plus goal progress.
- Compact variants: step count only or a compact progress indicator.
- Watch app screen with today's total, progress ring and remaining steps.

**iPhone**
- Today's steps and goal progress.
- Editable daily step goal (default: 10,000).
- Seven-day history.
- Clear HealthKit permission explanation and recovery path if access is denied.

**Widgets**
- iPhone Home Screen and Lock Screen widgets after the core Watch experience is stable.

## Technical approach

- SwiftUI for native iPhone and watchOS interfaces.
- HealthKit stepCount as the source of truth; do not implement a competing pedometer.
- WidgetKit for watch-face complications and iPhone widgets.
- Read-only HealthKit access. No step writing, account system, analytics SDK or remote health-data storage.
- Use local calendar day boundaries for daily totals, including timezone and daylight-saving transitions.
- Treat complication/widget refresh as system-scheduled. Never promise second-by-second updates; provide a visible last-updated time where useful.

## Implementation sequence

1. Inspect and establish the Xcode project, bundle identifiers, entitlements and CI build.
2. Implement and validate HealthKit authorization and daily step aggregation.
3. Build the watch app and watch-face complication families.
4. Build the iPhone companion and configurable goal.
5. Add weekly history and iPhone widgets.
6. Run device-focused QA for permissions, data freshness, day rollover, timezones and complication rendering.
7. Produce a test build only after the project builds and the core flows pass QA.

## Acceptance criteria

- The daily total agrees with the Health app for the same calendar day and data-source scope.
- The user can grant Health access and can understand what to do if access is denied.
- The complication displays a useful value even when progress is zero or the goal is complete.
- Daily totals reset at the user's local calendar-day boundary.
- No personal Health data leaves the device.
- The app remains small, responsive and free of unrelated features.
