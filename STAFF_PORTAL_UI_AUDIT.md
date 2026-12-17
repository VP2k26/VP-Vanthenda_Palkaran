# Vanthenda Paalkaran — Staff Portal UI Audit & Completion Plan

**Audit Date:** 2026-11-29  
**Scope:** Staff Portal UI (`lib/features/vendor_portal/`, staff auth UI, routing, and shared UI tokens)  
**Phase:** UI Development Phase Only (No backend/DB/sync logic implemented or audited as defects)

---

## A. Existing Screen Inventory

| Screen | Route | Role / Responsibility | Design System Alignment |
|---|---|---|---|
| `StaffHomeScreen` (`lib/features/vendor_portal/presentation/screens/staff_home_screen.dart`) | `/staff-home` (`AppRoutes.staffHome`) | Primary Staff Portal route screen: header, `Map View` / `List View` toggle, `All / Morning / Evening` shift filters, custom-painted route map with numbered/completed pins, 4-stat summary strip, `Next Stop` card (Call/WhatsApp/Complete Stop/Undo), and `Upcoming Stops` preview. | Uses `DairyColors`, `DairySpacing`, `DairyTypography` (Modern Heritage, `14 dp` radii). |
| `DeliveryRoutesScreen` (`lib/features/vendor_portal/presentation/screens/delivery_routes_screen.dart`) | `/delivery` (`AppRoutes.delivery`) | Manager/Solo-Vendor Shell `Route` tab: sequential road-path timeline list with `Synced` pill, `Tracker` shortcut, `All / Morning / Evening` filters, Call/WhatsApp, and Done toggle. Wrapped in `ManagerScaffold`. | Uses local `_darkBrown` / cream palette, `16–24 dp` radii. |
| `DeliveryTrackerScreen` (`lib/features/vendor_portal/presentation/screens/delivery_tracker_screen.dart`) | `/delivery-tracker` (`AppRoutes.deliveryTracker`) | Live dispatch gauge + `Past Days Delivery Audit` list + `_DayRouteAuditModalSheet` bottom sheet with stop-by-stop timeline. Wrapped in `ManagerScaffold`. | Uses local `_darkBrown` / `_cardBg` palette (`24 dp` / `18 dp` radii, `Colors.white` summary card). |
| `LoginScreen` (`lib/features/auth/presentation/screens/login_screen.dart`) | `/login` (`AppRoutes.login`) | Shared auth screen: Email & Password fields, `SIGN IN` button, loading spinner, error banner, `Forgot Password?`, `Sign Up` link. No Staff Mobile/OTP UI yet. | Uses `AppColors.brandBrown`, frosted glass card (`28 dp` radius), `Fraunces` + `Inter`. |

---

## B. UI Completion Matrix

Classification legend: `COMPLETE`, `PARTIAL`, `MISSING`, `INCONSISTENT`, `DEFECTIVE`, `UNVERIFIED`.

### Area A — Staff Authentication UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Mobile number input | Phone number field for staff login | Only Email field exists on `LoginScreen` | `MISSING` | Staff mobile number input field (`+91` / 10-digit) | `login_screen.dart` | **P0** |
| OTP entry screen | 4/6-digit OTP input screen/step | None | `MISSING` | OTP input screen/card & resend timer UI | `login_screen.dart` (or new `staff_otp_screen.dart`) | **P0** |
| Verification button | Verify OTP button | Only `SIGN IN` (email) button exists | `MISSING` | `Verify & Continue` OTP CTA | `login_screen.dart` / OTP screen | **P0** |
| Loading state | Loading spinner during auth | `CircularProgressIndicator` on `SIGN IN` | `COMPLETE` | — | `login_screen.dart:377-385` | — |
| Error message state | Inline error banner | Error banner on `authState.hasError` | `COMPLETE` | — | `login_screen.dart:324-359` | — |
| Staff assignment info | Assigned vendor/dairy & staff badge | None shown in auth or `StaffHomeScreen` | `MISSING` | Assigned dairy name & staff badge | `login_screen.dart`, `staff_home_screen.dart` | **P1** |

### Area B — Staff Dashboard UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Today's Route header | Header with `Today's Route` title | `_RouteHeader` with `Today's Route` | `COMPLETE` | — | `staff_home_screen.dart:999-1097` | — |
| Current date | Formatted current date | `d MMM yyyy` in `_RouteHeader` subtitle | `COMPLETE` | — | `staff_home_screen.dart:87, 1030` | — |
| Staff / vendor info | Staff name & assigned dairy | Not displayed in `_RouteHeader` | `MISSING` | Staff name / assigned vendor subtitle or chip | `staff_home_screen.dart` | **P1** |
| Completed & remaining stops | `doneCount / totalCount stops` | Shown in `_RouteHeader` & 4-stat bar | `COMPLETE` | — | `staff_home_screen.dart:362-395, 1030` | — |
| Milk quantity progress | `doneLiters / totalLiters` | Shown in `_RouteHeader` | `COMPLETE` | — | `staff_home_screen.dart:1030` | — |
| Sync status indicator | Synced / Pending / Offline / Failed | Only `Synced` and `Pending` pills exist | `PARTIAL` | `Offline`, `Syncing`, `Failed` visual states | `staff_home_screen.dart:1042-1071` | **P1** |
| Map tracker shortcut | Button to Delivery Tracker | `Icons.map_outlined` -> `AppRoutes.deliveryTracker` | `COMPLETE` | — | `staff_home_screen.dart:1072-1084` | — |
| Sign-out control | Sign-out button + confirmation | `Icons.logout_rounded` + `_confirmSignOut` | `COMPLETE` | — | `staff_home_screen.dart:869-907, 1085-1094` | — |
| Morning & Evening filters | All / Morning / Evening filter chips | `_SessionFilterRow` (`All`, `Morning`, `Evening`) | `COMPLETE` | — | `staff_home_screen.dart:1185-1232` | — |
| Map/List View toggle | Segmented `Map View` / `List View` | `_ViewToggleBar` | `COMPLETE` | — | `staff_home_screen.dart:1100-1182` | — |

### Area C — Route Management UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Route map canvas | Map canvas (`CustomPainter` acceptable) | `_RouteMapPainter` street grid + park | `COMPLETE` | — | `staff_home_screen.dart:925-969` | — |
| Numbered customer markers | Numbered stop pins | Circular numbered pins (`routeSequence`) | `COMPLETE` | — | `staff_home_screen.dart:245-299` | — |
| Completed delivery markers | Checkmark markers for done stops | Green circle with `Icons.check_rounded` | `COMPLETE` | — | `staff_home_screen.dart:262-286` | — |
| Selected customer marker | Highlighted active stop pin | Larger `34 dp` dark-brown pin + gold border | `COMPLETE` | — | `staff_home_screen.dart:257-273` | — |
| Route path visualization | Connected curved route line | Green cubic-bezier path in `_RouteMapPainter` | `COMPLETE` | — | `staff_home_screen.dart:946-963` | — |
| Recenter control | Floating recenter button | Circular `Icons.near_me_rounded` button | `COMPLETE` | — | `staff_home_screen.dart:304-334` | — |
| Distance indicator | Total route distance | `_RouteStatItem` (`estKm km`) | `COMPLETE` | — | `staff_home_screen.dart:367-370` | — |
| Estimated time indicator | Estimated time remaining | `_RouteStatItem` (`estMins min`) | `COMPLETE` | — | `staff_home_screen.dart:372-375` | — |
| Completed stops indicator | Completed stop count | `_RouteStatItem` (`completedCount`) | `COMPLETE` | — | `staff_home_screen.dart:377-382` | — |
| Remaining stops indicator | Remaining stop count | `_RouteStatItem` (`remainingCount`) | `COMPLETE` | — | `staff_home_screen.dart:384-387` | — |
| Customer list view | Scrollable stop list | `_buildListContent` (`ListView.separated`) | `COMPLETE` | — | `staff_home_screen.dart:702-867` | — |
| Next Stop card | Active stop summary + actions | Next Stop card with Call/WhatsApp/Complete | `COMPLETE` | — | `staff_home_screen.dart:396-604` | — |
| Upcoming Stops section | Next 2 stops preview | `Upcoming Stops (Next N)` grouped card | `COMPLETE` | — | `staff_home_screen.dart:606-695` | — |
| View All action | Action switching to full list | `View All (N) ->` switches to `List View` | `COMPLETE` | — | `staff_home_screen.dart:626-636` | — |

### Area D — Customer Details UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Customer name | Customer full name | Shown in Next Stop, Upcoming, List View | `COMPLETE` | — | `staff_home_screen.dart:466-471` | — |
| Customer ID / reference | Customer ref or stop number | Stop `#routeSequence` shown; no customer code | `PARTIAL` | Optional customer ID/code tag (`customerId`) | `staff_home_screen.dart:437` | **P3** |
| Delivery address | Customer address | Shown with location icon | `COMPLETE` | — | `staff_home_screen.dart:475-494` | — |
| Street / delivery instructions | Street note / gate instructions | Uses `streetNote` fallback to address | `COMPLETE` | — | `staff_home_screen.dart:484-488` | — |
| Milk product details | Milk type name | `_resolveMilkName` (`Pure Cow Milk`, etc.) | `COMPLETE` | — | `staff_home_screen.dart:519` | — |
| Scheduled milk quantity | Scheduled liters | `effectiveQuantity` shown | `COMPLETE` | — | `staff_home_screen.dart:519` | — |
| Delivery shift | Morning / Evening badge | Uppercase shift pill on Next Stop card | `COMPLETE` | — | `staff_home_screen.dart:456-464` | — |
| Delivery amount | Billable amount (`₹`) | Shown in Next Stop & Upcoming cards | `COMPLETE` | — | `staff_home_screen.dart:523-529` | — |
| Customer contact controls | Call & WhatsApp buttons | `_IconSquareButton` row (`48x48 dp`) | `COMPLETE` | — | `staff_home_screen.dart:535-552` | — |
| Call action | Tap to dial (`tel:`) | `_makePhoneCall` | `COMPLETE` | — | `staff_home_screen.dart:64-71` | — |
| WhatsApp action | Tap to message (`wa.me`) | `_openWhatsApp` | `COMPLETE` | — | `staff_home_screen.dart:73-82` | — |

### Area E — Delivery Recording UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Selected customer info (entry modal) | Customer header inside entry sheet | None (no delivery entry modal/sheet) | `MISSING` | Delivery recording bottom sheet | `staff_home_screen.dart` | **P0** |
| Scheduled milk quantity | Read-only scheduled liters | Not shown in entry modal | `MISSING` | Scheduled vs. actual comparison | `staff_home_screen.dart` | **P0** |
| Actual delivered qty selector | Numeric display for delivered liters | None | `MISSING` | Actual quantity selector | `staff_home_screen.dart` | **P0** |
| Increment / decrement controls | `-0.5L` / `+0.5L` stepper buttons | None | `MISSING` | Stepper controls (`48 dp` targets) | `staff_home_screen.dart` | **P0** |
| Delivered status | Selectable `Delivered` state | Binary `Complete Stop` button only | `PARTIAL` | Status selector inside recording sheet | `staff_home_screen.dart` | **P0** |
| Skipped status | Selectable `Skipped` state | None | `MISSING` | `Skipped` status chip & badge | `staff_home_screen.dart` | **P0** |
| Approved vacation status | `Vacation` / `Paused` state | `Paused (Vacation)` disabled button | `PARTIAL` | Vacation badge & info in recording sheet | `staff_home_screen.dart:584` | **P1** |
| Extra milk quantity | Extra liters input/stepper | None (only model field exists) | `MISSING` | Extra milk quantity stepper | `staff_home_screen.dart` | **P1** |
| Partial delivery representation | Visual indicator when actual < scheduled | None | `MISSING` | `Partial` badge / delta indicator | `staff_home_screen.dart` | **P1** |
| Delivery notes | Free-text delivery note input | None | `MISSING` | Delivery notes `TextField` | `staff_home_screen.dart` | **P1** |
| Skipped delivery reason | Reason chips / input when skipped | None | `MISSING` | Skipped reason selector (e.g. Door Locked) | `staff_home_screen.dart` | **P0** |
| Delivery confirmation action | Confirm & save delivery button | One-tap `Complete Stop` only | `PARTIAL` | Sheet `Confirm Delivery` primary button | `staff_home_screen.dart` | **P0** |
| Cancel action | Dismiss entry sheet without saving | None | `MISSING` | `Cancel` / close button in entry sheet | `staff_home_screen.dart` | **P0** |
| Undo or correction interface | Undo / edit completed delivery | `Delivered (Tap to Undo)` + `Done` toggle | `COMPLETE` | — | `staff_home_screen.dart:586, 855` | — |

### Area F — Route Completion UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Route completion heading | Heading when route finishes | None | `MISSING` | Route Completion Summary screen/sheet | New `route_completion_screen.dart` or sheet | **P1** |
| Total stops | Total stop count | None | `MISSING` | Total stops metric | Same | **P1** |
| Delivered stops | Delivered stop count | None | `MISSING` | Delivered stops metric | Same | **P1** |
| Skipped stops | Skipped stop count | None | `MISSING` | Skipped stops metric | Same | **P1** |
| Vacation stops | Vacation/paused stop count | None | `MISSING` | Vacation stops metric | Same | **P1** |
| Total milk delivered | Total liters delivered | None | `MISSING` | Total liters metric | Same | **P1** |
| Remaining stops | Remaining stops (`0` on completion) | None | `MISSING` | Remaining stops metric | Same | **P1** |
| Pending synchronization count | Queued offline count | None | `MISSING` | Pending sync count metric | Same | **P1** |
| Completion message | Summary congratulatory banner | None | `MISSING` | Completion banner | Same | **P1** |
| Return to dashboard action | Primary button back to route home | None | `MISSING` | `Return to Route` CTA | Same | **P1** |
| View delivery history action | Button to open `DeliveryTrackerScreen` | None | `MISSING` | `View Delivery History` CTA | Same | **P1** |

### Area G — Delivery History UI (`DeliveryTrackerScreen`)
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Daily delivery records | List of past day cards | `_HistoryCard` list (`Past Days Delivery Audit`) | `COMPLETE` | — | `delivery_tracker_screen.dart:297-306` | — |
| Date selection | Date picker or date range filter | Static list only, no date selector | `MISSING` | Date picker / month filter control | `delivery_tracker_screen.dart` | **P1** |
| Morning & Evening filters | Shift filter chips | None in screen or `_DayRouteAuditModalSheet` | `MISSING` | `All / Morning / Evening` filter chips | `delivery_tracker_screen.dart` | **P1** |
| Delivery status indicators | Delivered / Pending / Skipped / Vacation | Delivered, Partial, Vacation badges exist | `PARTIAL` | `Skipped` status badge | `delivery_tracker_screen.dart` | **P1** |
| Customer information | Customer name & address per stop | `_SequentialHistoryRouteItem` | `COMPLETE` | — | `delivery_tracker_screen.dart:795` | — |
| Milk quantity | Delivered liters per stop | Shown in summary & stop rows | `COMPLETE` | — | `delivery_tracker_screen.dart:466` | — |
| Completed delivery records | Completed stops & checkmarks | Green checkmark + `100% COMPLETED` | `COMPLETE` | — | `delivery_tracker_screen.dart:440, 604` | — |
| Skipped delivery records | Skipped stop indicator & reason | None | `MISSING` | Skipped record styling & reason text | `delivery_tracker_screen.dart` | **P1** |
| Vacation delivery records | Vacation paused indicator | `Vacation Paused` metric & badge | `COMPLETE` | — | `delivery_tracker_screen.dart:205, 706` | — |
| Daily summary | Drops, Volume, Collected, Paused/Extra | 2x2 summary grid in audit sheet | `COMPLETE` | — | `delivery_tracker_screen.dart:664-716` | — |
| Empty history state | Empty state when no logs exist | `No past delivery logs available` text | `COMPLETE` | — | `delivery_tracker_screen.dart:281-295` | — |

### Area H — Offline & Synchronization UI
| Screen / Component | Expected UI | Existing UI | Status | Missing Elements | Source File | Priority |
|---|---|---|---|---|---|---|
| Online status | Online indicator | Not explicitly shown | `MISSING` | Online state pill / banner | `staff_home_screen.dart` | **P2** |
| Offline status | Offline mode banner/pill | None | `MISSING` | Offline warning banner + badge | `staff_home_screen.dart` | **P1** |
| Synced status | `Synced` badge | Green `Synced` pill in `_RouteHeader` | `COMPLETE` | — | `staff_home_screen.dart:1042-1071` | — |
| Pending sync status | `Pending` badge | Amber `Pending` pill in `_RouteHeader` | `COMPLETE` | — | `staff_home_screen.dart:1042-1071` | — |
| Synchronizing state | Active syncing spinner/label | None | `MISSING` | Syncing progress indicator | `staff_home_screen.dart` | **P2** |
| Sync failed state | Error/failed sync indicator | None | `MISSING` | Failed sync badge / alert | `staff_home_screen.dart` | **P2** |
| Pending records count | Numeric badge (e.g. `3 pending`) | Only text `Pending` without count | `MISSING` | Count badge (`N pending`) | `staff_home_screen.dart` | **P1** |
| Retry sync control | Tap-to-retry / `Sync Now` action | Pill is non-interactive `Container` | `MISSING` | Interactive `InkWell` / Sync status sheet | `staff_home_screen.dart` | **P1** |
| Last synchronized time | Timestamp (`Last synced 2m ago`) | None | `MISSING` | Last synced timestamp in sync sheet/header | `staff_home_screen.dart` | **P2** |

---

## C. Visual Consistency Report

1. **Design Tokens vs. Local Constants:**
   - `StaffHomeScreen` (`staff_home_screen.dart`) uses centralized `DairyColors`, `DairySpacing` (`14 dp` card radius, `12 dp` control radius, `8 dp` pill radius, `48 dp` touch targets), and `DairyTypography` (`Fraunces` + tabular `Outfit`), matching the redesigned Billing and Manager Dashboard screens.
   - `DeliveryTrackerScreen` (`delivery_tracker_screen.dart`) and `DeliveryRoutesScreen` (`delivery_routes_screen.dart`) still use local `_darkBrown`/`_cardBg` constants, `Colors.white` cards, and `24 dp`/`18 dp` border radii.
   - `LoginScreen` (`login_screen.dart`) uses `AppColors.brandBrown` and `GoogleFonts.inter` instead of `DairyTypography` (`Outfit`).
2. **Header Consistency:** `DeliveryTrackerScreen` uses `ManagerScaffold` (curved `24 dp` bottom AppBar), whereas `StaffHomeScreen` uses the newer compact flat `_RouteHeader` (`1 px` bottom border, `48 dp` touch targets).
3. **Typography:** `StaffHomeScreen` uses `Fraunces` for headings and tabular `Outfit` for numbers; `DeliveryTrackerScreen` uses a mix of `Outfit` and plain `TextStyle` without `tabularFigures`.

---

## D. Responsive Layout Report

Executed commands:
- `flutter analyze lib/features/vendor_portal test/staff_home_screen_test.dart` → **No issues found! (ran in 3.6s)**
- `flutter test test/staff_home_screen_test.dart` → **9/9 tests passed!**
  - Verified zero `RenderFlex` overflow at `320`, `360`, `390`, `412`, `480`, `600`, and `800` dp.
  - Verified `320 dp` at `1.3x` text scaling with zero overflow.
  - Verified `Map View` / `List View` toggle, `Morning` / `Evening` shift filtering, and stop completion (`Deliver` → `Done`).
- **Remaining Responsive Gaps:**
  - `DeliveryTrackerScreen` has **no widget tests** at `320–800 dp` or `1.3x` text scale; its `2x2` `_buildMetricBox` rows (`delivery_tracker_screen.dart:183-216`) rely on `FittedBox` inside `Expanded` and should be tested at `320 dp` + `1.3x` scale.
  - `StaffHomeScreen` tests do not yet cover `Empty`, `Loading`, `Error`, `Skipped`, or `Sync` UI states.

---

## E. Missing UI Inventory

1. **Staff Mobile + OTP Authentication UI** (mobile input, OTP screen, verify button, staff assignment badge).
2. **Delivery Recording Bottom Sheet** (scheduled qty, actual delivered qty stepper, extra milk stepper, `Delivered` / `Skipped` / `Paused` status chips, skipped reason chips, delivery notes input, Confirm & Cancel actions).
3. **Route Completion Summary Screen / Sheet** (completion heading, total/delivered/skipped/vacation/remaining stop counts, total milk delivered, pending sync count, Return to Route & View History buttons).
4. **Delivery History Filters & Skipped State** (`DeliveryTrackerScreen`: date selector, `All / Morning / Evening` shift filters, `Skipped` status badge & reason display).
5. **Offline & Sync Status Drawer/Sheet + Header States** (`Online`, `Offline`, `Syncing`, `Failed` states, pending count badge, `Retry Sync` button, last synced timestamp).
6. **Reusable Staff Components** (no `staff_widgets.dart` exists yet; `_RouteHeader`, `_ViewToggleBar`, `_SessionFilterRow`, `_RouteStatItem` are private inside `staff_home_screen.dart`).

---

## F. UI Implementation Roadmap (Dependency Order)

| Task ID | Screen / Component | Required UI Elements | Files to Modify | New Files (if needed) | Mock Data Requirements | Visual & Responsive Requirements | Acceptance Criteria |
|---|---|---|---|---|---|---|---|
| **UI-1** | **Delivery Recording Bottom Sheet** | Customer header, scheduled qty, actual qty `+/-` stepper, extra qty `+/-` stepper, `Delivered` / `Skipped` / `Paused` status selector, skipped reason chips, notes `TextField`, `Confirm` & `Cancel` buttons. | `staff_home_screen.dart`, `delivery_repository.dart` (UI status/notes fields on `DeliveryModel` if needed) | `lib/features/vendor_portal/presentation/widgets/delivery_entry_sheet.dart` | Existing `DeliveryModel` + local state | `DairyColors.sheetBackground`, `DairySpacing`, `DairyTypography`, `48 dp` steppers, `SingleChildScrollView` + `viewInsets.bottom` | Sheet opens from Next Stop / List card, fits `320 dp` @ `1.3x` scale without overflow, updates local UI state. |
| **UI-2** | **Offline & Sync Status UI** | Interactive sync pill (`Online`/`Offline`/`Synced`/`Pending (N)`/`Syncing`/`Failed`), Sync Status bottom sheet with pending count, last synced time, and `Retry Sync` button. | `staff_home_screen.dart` | `lib/features/vendor_portal/presentation/widgets/sync_status_sheet.dart` | Simulated sync state enum in local UI state | `DairyColors` semantic pills (`paidBg`/`pendingBg`/`errorBg`), `48 dp` touch targets | All 9 sync states previewable cleanly; header pill opens sync details sheet without overflow at `320 dp`. |
| **UI-3** | **Route Completion Summary UI** | Completion heading, total/delivered/skipped/vacation/remaining counts, total milk delivered, pending sync count, `Return to Route` & `View Delivery History` buttons. | `staff_home_screen.dart` | `lib/features/vendor_portal/presentation/widgets/route_completion_card.dart` | Derived from `deliveries` mock list | `DairyColors.primaryRadialGradient` / `DairyColors.surface`, `14 dp` radius, `Wrap`/`Grid` adaptive layout | Shown automatically or via button when all stops are handled; navigates to `DeliveryTrackerScreen`. |
| **UI-4** | **Delivery History UI Enhancements (`DeliveryTrackerScreen`)** | Date picker/selector, `All / Morning / Evening` filter chips, `Skipped` stop badge & reason, align card radii (`14 dp`) & tokens to `DairyColors`. | `delivery_tracker_screen.dart`, `delivery_repository.dart` (optional skipped mock item) | — | Existing `DailyHistoryRecord` + 1 mock skipped stop | Modern Heritage `DairyColors` & `DairyTypography`, `48 dp` filter chips | Date & shift filters filter history/stops cleanly; passes `320–800 dp` widget tests. |
| **UI-5** | **Staff Mobile & OTP Authentication UI** | Staff Mobile login tab/screen, 6-digit OTP entry UI, `Verify OTP` button, assigned vendor/staff info banner. | `login_screen.dart` (add Staff OTP toggle or route) | `lib/features/auth/presentation/screens/staff_otp_screen.dart` (if separate route) | Mock phone + simulated OTP loading/error | Matches `LoginScreen` frosted card + `DairyColors.primary` | Staff mobile + OTP UI renders cleanly at `320–800 dp` with loading & error states. |
| **UI-6** | **Staff Portal Widget Test Expansion** | Tests for `DeliveryEntrySheet`, `SyncStatusSheet`, `RouteCompletionCard`, `DeliveryTrackerScreen` (`320–800 dp`, `1.3x` scale, loading/empty/error states). | `test/staff_home_screen_test.dart` | `test/delivery_tracker_screen_test.dart` | Fake/mock repositories | Zero `RenderFlex` overflow at all widths | All new & existing Staff Portal widget tests pass. |

---

## G. UI Progress Calculation

**Methodology:** Counted every individual requirement listed in Section 3 (Areas A–H): **86 total UI requirements**.  
Weighted score: `COMPLETE = 1.0`, `PARTIAL = 0.5`, `MISSING / DEFECTIVE / INCONSISTENT / UNVERIFIED = 0.0`.

| Status | Count |
|---|---|
| **COMPLETE** | **42** |
| **PARTIAL** | **6** |
| **MISSING** | **38** |
| **INCONSISTENT** | **0** *(minor radius/token drift in `DeliveryTrackerScreen` noted in Section C)* |
| **DEFECTIVE** | **0** *(verified `9/9` passing tests on `StaffHomeScreen`)* |
| **UNVERIFIED** | **0** |
| **Total Requirements** | **86** |

- **Strict Completion (`COMPLETE` only):** `42 / 86 = 48.8%`
- **Weighted Completion (`COMPLETE + 0.5 * PARTIAL`):** `(42 + 3.0) / 86 = 52.3%`

---

## H. Immediate Next UI Task

**Next Task:** **UI-1 — Delivery Recording Bottom Sheet (`DeliveryEntrySheet`)**  
- **Why first:** `StaffHomeScreen` already handles route map, list view, shift filtering, and customer contact (`9/9` tests passing), but staff currently can only tap a binary `Complete Stop` / `Deliver` button. A dedicated **Delivery Recording Bottom Sheet** unlocks all core daily field inputs (actual delivered quantity, extra milk, `Delivered` / `Skipped` / `Paused` status, skipped reason, and delivery notes) using existing `DeliveryModel` fields and local state—without altering `StaffHomeScreen`'s completed layout or requiring any backend changes.
