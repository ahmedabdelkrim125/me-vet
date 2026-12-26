# Mivet Starter — Full Flutter Application Audit Report

**Audit Type:** Comprehensive Code Quality & Architecture Audit  
**Auditor Role:** Senior Flutter Software Architect / Code Quality Auditor  
**Project:** Mivet Starter (mivet_app)  
**Scope:** Entire `lib/` source tree, `pubspec.yaml`, `.env`, `supabase/` configuration  
**Constraint:** AUDIT ONLY — no files were modified, created, deleted, or refactored.  
**Date:** 2026-12-24

---

## 1. Executive Summary

The Mivet Starter is a Flutter sales/field-service application targeting Arabic-speaking markets (RTL, Cairo + Almarai fonts). It uses **flutter_bloc (Cubit)** for state management, **Supabase** as the backend (PostgREST + RPC functions), **get_it** for dependency injection, and **flutter_secure_storage** for auth token persistence.

### Overall Assessment

| Area | Grade | Summary |
|------|-------|---------|
| State Management | C | Cubit used well in core features (auth, vehicle_stock, customer_account, home, invoices), but significant `setState()` usage remains in UI widgets and screens, sometimes wrapping Supabase calls directly. |
| Supabase Integration | C | Repositories exist but with inconsistent DI (mix of service locator and singletons). Several swallowed exceptions, missing pagination, and direct DB calls in widgets. |
| Colors & Theme | B | Centralized color system exists (`AppColors`, `AppColorScheme`, `context.colors`), but ~60+ hardcoded `Colors.*` usages bypass it. |
| TextStyles & Typography | C | Centralized `AppTextStyles` exists but is minimal (7 styles); ~40+ hardcoded `TextStyle()` declarations bypass it. |
| Architecture | C | Clean layering in some features (inventory, invoices domain), but inconsistent DI, cross-feature dependencies in AuthCubit, and business logic in UI widgets. |
| Performance | C | Reasonable const usage, AnimationControllers disposed, but missing `const` constructors in many widgets, large unsplit widgets, no pagination on large queries. |
| Error Handling | B | `app_exception.dart` provides good error mapping; however, multiple swallowed exceptions (`catch (_) {}`) and missing error UI states. |
| Security | D | **Critical:** `.env` contains Supabase URL, publishable key, and Sentry DSN and is listed as a Flutter asset (`pubspec.yaml:65`), meaning secrets ship inside the app bundle. No RLS documentation. |

**Top 3 Critical Concerns:**
1. Hardcoded Supabase credentials bundled in the app via `.env` asset (SEC-001).
2. Supabase business logic and queries invoked directly inside widgets/initState instead of the Cubit/repository layer (SM-006, SA-003).
3. Swallowed exceptions in data layer (`catch (_) {}`) with no user-facing error state (EH-004, EH-005).

---

## 2. Project Architecture Overview

### Directory Structure

```
lib/
├── main.dart                       # App entry point (Supabase init, Sentry, Firebase, DI setup)
├── me_vet_app.dart                 # MaterialApp, BlocProvider for AuthCubit, theme
├── core/
│   ├── di/
│   │   └── service_locator.dart    # get_it registrations (incomplete)
│   ├── errors/
│   │   ├── app_exception.dart      # Error mapping (Auth/Postgrest/Function)
│   │   └── app_toast.dart          # UI toast utility
│   ├── monitoring/
│   │   └── error_reporter.dart     # Sentry integration
│   ├── network/
│   │   ├── cached_http_client.dart # 3-min response cache for Supabase read calls
│   │   └── connectivity_service.dart
│   ├── notifications/
│   │   ├── push_notification_service.dart
│   │   └── notification_navigator.dart
│   ├── routing/
│   │   ├── app_router.dart         # OnGenerateRoute (7 named routes)
│   │   └── routes.dart             # Route constants
│   ├── storage/
│   │   └── secure_local_storage.dart # FlutterSecureStorage adapter for Supabase
│   ├── theme/
│   │   ├── app_colors.dart         # Centralized color constants
│   │   ├── app_text_styles.dart    # Centralized text styles (7 styles)
│   │   ├── app_color_scheme_extension.dart # ThemeExtension + context.colors
│   │   ├── app_theme.dart          # light/dark ThemeData
│   │   └── theme_controller.dart   # ThemeMode ValueNotifier + SharedPreferences
│   ├── auth/
│   │   └── reauth_dialog.dart
│   ├── const/
│   │   └── app_images.dart
│   ├── utils/                      # extensions, pdf utils, date utils, launch utils
│   └── widgets/                    # list_skeleton, custom_alert_dialog
├── features/
│   ├── auth/                       # Login (owner/rep), AuthCubit, AuthRepository
│   ├── home/                       # Dashboard, HomeCubit, weekly summary
│   ├── customer_visits/            # Route view, customers, visit scheduling
│   ├── customer_account/           # Ledger, payments, sales returns, statements
│   ├── invoices/                   # Invoice detail, edit, PDF
│   ├── inventory/                  # Vehicle stock, products
│   ├── vehicle_stock/              # Vehicle stock UI widgets + report
│   ├── rep_session/                # Rep onboarding/session (local storage)
│   ├── owner_dashboard/            # Rep management, historical invoices
│   ├── daily_report/               # Daily/weekly/monthly reports, PDF
│   ├── notification/               # Notifications UI
│   ├── settings/                   # Theme toggle
│   └── main/                       # Shell navigation (bottom nav + side nav)
├── supabase/
│   └── config.toml                 # Local Supabase CLI config
└── supabase/migrations/
    └── set_invoice_paid_amount_split.sql
```

### State Management Architecture

Cubits registered in `service_locator.dart`:
- `HomeCubit` (factory)
- `CustomerAccountCubit` (factory)
- `VehicleStockCubit` (lazy singleton)

Cubits instantiated directly in UI (NOT in service_locator):
- `AuthCubit` — instantiated in `me_vet_app.dart:34` via `BlocProvider`
- `QuickInvoiceCubit` — instantiated in quick invoice UI
- `EditInvoiceCubit` — instantiated in edit invoice UI
- `InvoiceDetailCubit` — instantiated in invoice detail UI
- `DailyReportCubit` / `DailyInvoicesCubit` — instantiated in daily report UI
- `OwnerDashboardCubit` — instantiated in `owner_dashboard_screen.dart:28`
- `HistoricalInvoiceCubit` — instantiated in historical invoice UI

Cubits using singleton repositories instead of DI:
- `QuickInvoiceCubit` uses `CustomersRepository.instance` and `InvoicesRepository.instance`
- `EditInvoiceCubit` uses `InvoicesRepository.instance`
- `InvoiceDetailCubit` uses `InvoicesRepository.instance` and `SalesReturnsRepository.instance`

### Dependency Injection Status

| Class | DI Method | Registered in service_locator |
|-------|-----------|-------------------------------|
| HomeRepository | lazySingleton | Yes |
| HomeCubit | factory | Yes |
| ExpenseRepository | lazySingleton | Yes |
| DailyReportRepository | lazySingleton | Yes |
| CustomerAccountRemoteDataSource | lazySingleton | Yes |
| CustomerAccountRepository | lazySingleton | Yes |
| CustomerAccountCubit | factory | Yes |
| ProductsRepository | lazySingleton (singleton .instance) | Yes |
| VehicleStockRemoteDataSource | lazySingleton | Yes |
| VehicleStockRepository | lazySingleton | Yes |
| VehicleStockCubit | lazySingleton | Yes |
| All 12 inventory use cases | factory | Yes |
| CustomersRepository | **singleton (.instance)** | No |
| VisitsRepository | **singleton (.instance)** | No |
| InvoicesRepository | **singleton (.instance)** | No |
| DailyCollectionsRepository | **singleton (.instance)** | No |
| TodayRouteController | **singleton (.instance)** | No |
| RepSessionStore | **singleton (.instance)** | No |
| AuthCubit | BlocProvider in UI | Partially |
| QuickInvoiceCubit | instantiated in UI | No |
| EditInvoiceCubit | instantiated in UI | No |
| InvoiceDetailCubit | instantiated in UI | No |
| DailyReportCubit | instantiated in UI | No |
| OwnerDashboardCubit | BlocProvider in UI | No |

---

## 3. Critical Issues

| ID | Severity | Category | File | Line | Summary |
|----|----------|----------|------|------|---------|
| CRIT-001 | Critical | Security | `.env` | 1-3 | Supabase URL, publishable key, and Sentry DSN stored in plaintext |
| CRIT-002 | Critical | Security | `pubspec.yaml` | 65 | `.env` listed as a Flutter asset → secrets ship in app bundle |
| CRIT-003 | High | Supabase/UI | `lib/features/splash/presentation/splash_screen.dart` | 87 | `AuthRepositoryImpl(Supabase.instance.client)` created directly in widget, bypassing DI/AuthCubit |
| CRIT-004 | High | Error Handling | `lib/features/customer_visits/data/visits_repository.dart` | 347-351 | `generateTodayVisits()` swallows all exceptions with `catch (_) {}` |
| CRIT-005 | High | Supabase/UI | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 92-106 | Supabase query invoked directly in State widget via `DailyCollectionsRepository.instance`, not via Cubit |

---

## 4. State Management Violations

### 4.1 All setState() Usages (170 occurrences)

The following table lists every `setState()` occurrence with file path, line, and an assessment of whether it should be replaced with Cubit.

| ID | File | Line | Current Implementation | Cubit Replacement? | Rationale |
|----|------|------|----------------------|-------------------|-----------|
| SM-001 | `lib/features/splash/presentation/splash_screen.dart` | 82 | `setState(() => _networkIssue = SplashNetworkIssue.offline)` | Optional | Splash screen local UI state; acceptable but could use Cubit for consistency |
| SM-002 | `lib/features/splash/presentation/splash_screen.dart` | 115 | `setState(() { _networkIssue = ... })` | Optional | Same as above |
| SM-003 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 83 | `setState(() { _loading = true; _customerId = null; _collections = const []; })` | **Yes** | Wraps Supabase data loading — should be in a Cubit |
| SM-004 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 97 | `setState(() { _collections = collections; _loading = false; })` | **Yes** | Same as above |
| SM-005 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 103 | `setState(() => _loading = false)` | **Yes** | Same as above |
| SM-006 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 138 | `setState(() => _customerId = picked...)` | No | UI filter state, local only |
| SM-007 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 176 | `setState(() => _customerId = null)` | No | UI filter state |
| SM-008 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 399 | `setState(() => _query = v)` | No | Search field local state |
| SM-009 | `lib/features/daily_report/presentation/screens/daily_invoices_by_date_screen.dart` | 39 | `setState(() => _date = _normalize(picked))` | No | Date picker local state |
| SM-010 | `lib/features/daily_report/presentation/screens/daily_invoices_by_date_screen.dart` | 46 | `setState(() => _date = DateTime(...))` | No | Date navigation local state |
| SM-011 | `lib/features/customer_visits/presentation/screens/customers_screen.dart` | 21 | `setState(() { _movingForward = ...; _subViewIndex = index; })` | No | UI-only subview toggle |
| SM-012 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 49 | `setState(() {})` | No | Search/filter local state |
| SM-013 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 85 | `setState(() { ... })` | No | Filter index local state |
| SM-014 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 106 | `setState(() => _query = value)` | No | Search local state |
| SM-015 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 111 | `setState(() => _filterIndex = index)` | No | Filter tab local state |
| SM-016 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 51 | `setState(() => _isLocating = true)` | No | Dialog local loading state |
| SM-017 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 55 | `setState(() { ... })` | No | Dialog local state |
| SM-018 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 66 | `setState(() => _isLocating = false)` | No | Dialog local state |
| SM-019 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 72 | `setState(() { ... })` | No | Dialog local state |
| SM-020 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 180 | `setState(() => _selectedCategory = i)` | No | Dialog local state |
| SM-021 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 69 | `setState(() => _isLocating = true)` | No | Dialog local state |
| SM-022 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 73 | `setState(() { ... })` | No | Dialog local state |
| SM-023 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 84 | `setState(() => _isLocating = false)` | No | Dialog local state |
| SM-024 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 90 | `setState(() { ... })` | No | Dialog local state |
| SM-025 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 194 | `setState(() => _selectedCategory = i)` | No | Dialog local state |
| SM-026 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_notes_section.dart` | 41 | `setState(() => _editing = true)` | No | Local UI toggle |
| SM-027 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_notes_section.dart` | 45 | `setState(() => _saving = true)` | No | Local dialog state |
| SM-028 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_notes_section.dart` | 50 | `setState(() { ... })` | No | Local dialog state |
| SM-029 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_notes_section.dart` | 57 | `setState(() => _saving = false)` | No | Local dialog state |
| SM-030 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_schedule_sheet.dart` | 58 | `setState(() => _loading = true)` | No | Sheet local loading |
| SM-031 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_schedule_sheet.dart` | 63 | `setState(() { ... })` | No | Sheet local state |
| SM-032 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_schedule_sheet.dart` | 69 | `setState(() => _loading = false)` | No | Sheet local loading |
| SM-033 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 44 | `setState(() => _loading = true)` | **Yes** | Wraps data loading in screen |
| SM-034 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 53 | `setState(() { ... })` | **Yes** | Same as above |
| SM-035 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 60 | `setState(() => _loading = false)` | **Yes** | Same as above |
| SM-036 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 119 | `setState(() => _selectedDay = day)` | No | Day selection local state |
| SM-037 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 125 | `setState(() => _search = v)` | No | Search local state |
| SM-038 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 104 | `setState(() { ... })` | **Yes** | Vehicle stock screen mixes setState with data loading |
| SM-039 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 311 | `setState(() => _level = level)` | No | Filter local state |
| SM-040 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 356 | `setState(() => _categoryCode = null)` | No | Filter local state |
| SM-041 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 364 | `setState(() { ... })` | No | Filter local state |
| SM-042 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 385 | `setState(() => _query = value)` | No | Search local state |
| SM-043 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 450 | `setState(() => _sharingReport = true)` | No | UI feedback state |
| SM-044 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 500 | `setState(() => _sharingReport = false)` | No | UI feedback state |
| SM-045 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 550 | `setState(() { ... })` | **Yes** | Data mutation |
| SM-046 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 613 | `setState(() { ... })` | **Yes** | Data mutation |
| SM-047 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 680 | `setState(() { ... })` | **Yes** | Data mutation |
| SM-048 | `lib/features/customer_visits/presentation/screens/widgets/multi_product_picker_sheet.dart` | 57 | `void _onSearchChanged() => setState(() {})` | No | Search local state |
| SM-049 | `lib/features/customer_visits/presentation/screens/widgets/multi_product_picker_sheet.dart` | 71 | `setState(() { ... })` | No | Selection local state |
| SM-050 | `lib/features/customer_visits/presentation/screens/widgets/multi_product_picker_sheet.dart` | 323 | `setState(() => _query = value)` | No | Search local state |
| SM-051 | `lib/features/customer_visits/presentation/screens/widgets/route_view/unplanned_visit_button.dart` | 133 | `setState(() => _query = value)` | No | Search local state |
| SM-052 | `lib/features/auth/presentation/screens/rep_login_screen.dart` | 32 | `_phoneController.addListener(() => setState(() {}))` | No | Form field validation UI state |
| SM-053 | `lib/features/auth/presentation/screens/rep_login_screen.dart` | 33 | `_pinController.addListener(() => setState(() {}))` | No | Form field validation UI state |
| SM-054 | `lib/features/auth/presentation/screens/owner_login_screen.dart` | 32 | `_emailController.addListener(() => setState(() {}))` | No | Form field validation UI state |
| SM-055 | `lib/features/auth/presentation/screens/owner_login_screen.dart` | 33 | `_passwordController.addListener(() => setState(() {}))` | No | Form field validation UI state |
| SM-056 | `lib/features/auth/presentation/widgets/pin_input_field.dart` | 56 | `setState(() => _obscureText = !_obscureText)` | No | Toggle obscure text (UI-only) |
| SM-057 | `lib/features/auth/presentation/widgets/owner_password_input_field.dart` | 51 | `setState(() => _obscureText = !_obscureText)` | No | Toggle obscure text (UI-only) |
| SM-058 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 123 | `setState(() => _deleting = true)` | No | Dialog local state |
| SM-059 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 131 | `setState(() => _deleting = false)` | No | Dialog local state |
| SM-060 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 362 | `setState(() { ... })` | **Yes** | Verification flow with data |
| SM-061 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 375 | `setState(() => _verifying = false)` | **Yes** | Same as above |
| SM-062 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 379 | `setState(() { ... })` | **Yes** | Same as above |
| SM-063 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 385 | `setState(() => _verifying = false)` | **Yes** | Same as above |
| SM-064 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 411 | `setState(() {})` | No | Text field listener |
| SM-065 | `lib/features/vehicle_stock/presentation/widgets/product_detail_sheet.dart` | 423 | `setState(() => _obscure = !_obscure)` | No | Toggle obscure text |
| SM-066 | `lib/features/vehicle_stock/presentation/widgets/edit_vehicle_stock_quantity_sheet.dart` | 58 | `setState(() => _quantity = typed)` | No | Form input local state |
| SM-067 | `lib/features/vehicle_stock/presentation/widgets/edit_vehicle_stock_quantity_sheet.dart` | 62 | `setState(() { ... })` | No | Form input local state |
| SM-068 | `lib/features/vehicle_stock/presentation/widgets/edit_vehicle_stock_quantity_sheet.dart` | 70 | `setState(() { ... })` | No | Form input local state |
| SM-069 | `lib/features/vehicle_stock/presentation/widgets/add_to_vehicle_dialog.dart` | 62 | `setState(() => _errorMessage = '...')` | No | Dialog validation |
| SM-070 | `lib/features/vehicle_stock/presentation/widgets/add_to_vehicle_dialog.dart` | 67 | `setState(() => _errorMessage = '...')` | No | Dialog validation |
| SM-071 | `lib/features/vehicle_stock/presentation/widgets/add_to_vehicle_dialog.dart` | 71 | `setState(() { ... })` | **Yes** | Dialog submits to vehicle stock |
| SM-072 | `lib/features/vehicle_stock/presentation/widgets/add_to_vehicle_dialog.dart` | 81 | `setState(() { ... })` | **Yes** | Same as above |
| SM-073 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 82 | `setState(() { ... })` | No | Form local state |
| SM-074 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 90 | `setState(() => _loadingCatalog = false)` | No | Dialog loading |
| SM-075 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 132 | `setState(() { ... })` | No | Form local state |
| SM-076 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 163 | `setState(() => _saving = true)` | No | Dialog saving |
| SM-077 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 206 | `setState(() => _saving = false)` | No | Dialog saving |
| SM-078 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 219 | `setState(() => _expiryDate = date)` | No | Date picker local state |
| SM-079 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 250 | `setState(() => _imagePath = value)` | No | Form local state |
| SM-080 | `lib/features/vehicle_stock/presentation/widgets/add_product_sheet.dart` | 272 | `setState(() => _category = value)` | No | Form local state |
| SM-081 | `lib/features/vehicle_stock/presentation/widgets/multi_product_picker_sheet.dart` | 48 | `void _onSearchChanged() => setState(() {})` | No | Search local state |
| SM-082 | `lib/features/vehicle_stock/presentation/widgets/multi_product_picker_sheet.dart` | 62 | `setState(() { ... })` | No | Selection local state |
| SM-083 | `lib/features/vehicle_stock/presentation/widgets/multi_product_picker_sheet.dart` | 291 | `setState(() => _query = value)` | No | Search local state |
| SM-084 | `lib/features/vehicle_stock/presentation/widgets/existing_product_picker_sheet.dart` | 33 | `setState(() => _products = products)` | No | Result local state |
| SM-085 | `lib/features/vehicle_stock/presentation/widgets/existing_product_picker_sheet.dart` | 35 | `setState(() => _error = error.toString())` | No | Error local state |
| SM-086 | `lib/features/vehicle_stock/presentation/widgets/existing_product_picker_sheet.dart` | 40 | `void _onSearchChanged() => setState(() {})` | No | Search local state |
| SM-087 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 33 | `_nameController.addListener(() => setState(() {}))` | No | Form validation UI state |
| SM-088 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 45 | `setState(() { ... })` | **Yes** | Loading saved reps from storage |
| SM-089 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 130 | `setState(() => _selectedAvatarIndex = i)` | No | Avatar selection UI |
| SM-090 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 136 | `setState(() { ... })` | No | Cancel form UI |
| SM-091 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 144 | `setState(() => _showNewRepForm = true)` | No | Form toggle UI |
| SM-092 | `lib/features/rep_session/presentation/widgets/live_date_time_card.dart` | 25 | `setState(() => now = DateTime.now())` | No | Timer UI update (acceptable) |
| SM-093 | `lib/features/customer_account/presentation/widgets/collection_receipt_preview.dart` | 57 | `setState(() => _isSaving = true)` | No | Dialog saving state |
| SM-094 | `lib/features/customer_account/presentation/widgets/collection_receipt_preview.dart` | 86 | `setState(() => _isSaving = false)` | No | Dialog saving state |
| SM-095 | `lib/features/customer_account/presentation/widgets/collection_receipt_preview.dart` | 91 | `setState(() => _isSharing = true)` | No | Dialog sharing state |
| SM-096 | `lib/features/customer_account/presentation/widgets/collection_receipt_preview.dart` | 112 | `setState(() => _isSharing = false)` | No | Dialog sharing state |
| SM-097 | `lib/features/customer_account/presentation/screens/sales_return_search_screen.dart` | 47 | `setState(() { ... })` | **Yes** | Search with data loading |
| SM-098 | `lib/features/customer_account/presentation/screens/sales_return_search_screen.dart` | 53 | `setState(() => _loading = true)` | **Yes** | Same as above |
| SM-099 | `lib/features/customer_account/presentation/screens/sales_return_search_screen.dart` | 62 | `setState(() { ... })` | **Yes** | Same as above |
| SM-100 | `lib/features/customer_account/presentation/screens/sales_return_search_screen.dart` | 69 | `setState(() => _loading = false)` | **Yes** | Same as above |
| SM-101 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 68 | `setState(() { ... })` | **Yes** | Data loading in screen |
| SM-102 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 74 | `setState(() => _loadingInvoices = false)` | **Yes** | Same as above |
| SM-103 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 80 | `setState(() => _loadingDetail = true)` | **Yes** | Same as above |
| SM-104 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 91 | `setState(() { ... })` | **Yes** | Same as above |
| SM-105 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 98 | `setState(() => _loadingDetail = false)` | **Yes** | Same as above |
| SM-106 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 226 | `setState(() => _selectedInvoice = null)` | No | Selection local state |
| SM-107 | `lib/features/customer_account/presentation/screens/sales_return_screen.dart` | 238 | `setState(() => _selectedQuantities[item.id] = qty)` | No | Selection local state |
| SM-108 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 59 | `setState(() { ... })` | No | Dialog form state |
| SM-109 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 66 | `setState(() { ... })` | No | Dialog form state |
| SM-110 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 76 | `setState(() => _validationMessage = '...')` | No | Validation message |
| SM-111 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 80 | `setState(() => _validationMessage = '...')` | No | Validation message |
| SM-112 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 85 | `setState(() => _validationMessage = null)` | No | Validation message |
| SM-113 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 170 | `setState(() { ... })` | No | Payment method selection |
| SM-114 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 180 | `setState(() {})` | No | Text field listener |
| SM-115 | `lib/features/customer_account/presentation/widgets/refund_credit_dialog.dart` | 75 | `setState(() => _submitting = true)` | No | Dialog submitting state |
| SM-116 | `lib/features/customer_account/presentation/widgets/refund_credit_dialog.dart` | 89 | `setState(() => _submitting = false)` | No | Dialog submitting state |
| SM-117 | `lib/features/customer_account/presentation/widgets/refund_credit_dialog.dart` | 124 | `setState(() {})` | No | Text field listener |
| SM-118 | `lib/features/customer_account/presentation/widgets/refund_credit_dialog.dart` | 138 | `setState(() => _method = m)` | No | Method selection |
| SM-119 | `lib/features/customer_account/presentation/widgets/customer_invoices/payment_statement_row.dart` | 38 | `setState(() => _expanded = !_expanded)` | No | Row expansion UI |
| SM-120 | `lib/features/owner_dashboard/presentation/rep_performance_screen.dart` | 33 | `setState(() => _loading = true)` | **Yes** | Data loading in screen |
| SM-121 | `lib/features/owner_dashboard/presentation/rep_performance_screen.dart` | 38 | `setState(() { ... })` | **Yes** | Same as above |
| SM-122 | `lib/features/owner_dashboard/presentation/rep_performance_screen.dart` | 44 | `setState(() => _loading = false)` | **Yes** | Same as above |
| SM-123 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 39 | `setState(() => _loading = true)` | **Yes** | Data loading in screen |
| SM-124 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 43 | `setState(() { ... })` | **Yes** | Same as above |
| SM-125 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 49 | `setState(() => _loading = false)` | **Yes** | Same as above |
| SM-126 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 92 | `setState(() => _query = v)` | No | Search local state |
| SM-127 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 36 | `setState(() { ... })` | No | Dialog local state |
| SM-128 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 50 | `setState(() => _passwordError = '...')` | No | Dialog validation |
| SM-129 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 59 | `setState(() => _isDeleting = false)` | No | Dialog deleting state |
| SM-130 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 97 | `setState(() => _passwordError = null)` | No | Dialog validation |
| SM-131 | `lib/features/owner_dashboard/presentation/widgets/add_rep_dialog.dart` | 48 | `setState(() { ... })` | No | Dialog form state |
| SM-132 | `lib/features/owner_dashboard/presentation/widgets/add_rep_dialog.dart` | 70 | `setState(() { ... })` | No | Dialog form state |
| SM-133 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 40 | `setState(() => _effectiveAt = picked)` | No | Date picker local state |
| SM-134 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 46 | `setState(() => _error = '...')` | No | Dialog validation |
| SM-135 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 50 | `setState(() { ... })` | No | Dialog form state |
| SM-136 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 65 | `setState(() { ... })` | No | Dialog form state |
| SM-137 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 38 | `setState(() { ... })` | No | Form validation |
| SM-138 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 43 | `setState(() => _error = '...')` | No | Form validation |
| SM-139 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 47 | `setState(() { ... })` | No | Form submission |
| SM-140 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 60 | `setState(() { ... })` | No | Form submission |
| SM-141 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 94 | `setState(() => _obscureNew = !_obscureNew)` | No | Toggle obscure text |
| SM-142 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 111 | `setState(() => _obscureConfirm = !_obscureConfirm)` | No | Toggle obscure text |
| SM-143 | `lib/features/main/presentation/main_screen.dart` | 34 | `setState(() => _selectedIndex = index)` | No | Nav tab selection (UI-only) |
| SM-144 | `lib/features/main/presentation/main_screen.dart` | 102 | `setState(() => _sideNavExpanded = false)` | No | Side nav collapse (UI-only) |
| SM-145 | `lib/features/main/presentation/main_screen.dart` | 116 | `setState(() => _sideNavExpanded = true)` | No | Side nav expand (UI-only) |
| SM-146 | `lib/features/home/presentation/widgets/add_expense_dialog.dart` | 160 | `setState(() => _selectedPaymentMethod = value)` | No | Dialog form state |
| SM-147 | `lib/core/auth/reauth_dialog.dart` | 45 | `setState(() { ... })` | No | Dialog form state |
| SM-148 | `lib/core/auth/reauth_dialog.dart` | 51 | `setState(() { ... })` | No | Dialog form state |
| SM-149 | `lib/core/auth/reauth_dialog.dart` | 58 | `setState(() { ... })` | No | Dialog form state |
| SM-150 | `lib/core/auth/reauth_dialog.dart` | 71 | `setState(() { ... })` | No | Dialog form state |
| SM-151 | `lib/features/invoices/presentation/widgets/invoice_detail/edit_paid_amount_dialog.dart` | 126 | `setState(() {})` | No | Form field listener |
| SM-152 | `lib/features/invoices/presentation/widgets/invoice_detail/edit_paid_amount_dialog.dart` | 127 | `setState(() => _rows.add(PaymentSplitRow()))` | No | Dialog form state |
| SM-153 | `lib/features/invoices/presentation/widgets/invoice_detail/edit_paid_amount_dialog.dart` | 128 | `setState(() { ... })` | No | Dialog form state |
| SM-154 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 43 | `setState(() { ... })` | No | Dialog form state |
| SM-155 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 55 | `setState(() => _passwordError = '...')` | No | Dialog validation |
| SM-156 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 62 | `setState(() => _deleting = false)` | No | Dialog deleting state |
| SM-157 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 100 | `setState(() => _passwordError = null)` | No | Dialog validation |
| SM-158 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 111 | `setState(() => _obscure = !_obscure)` | No | Toggle obscure text |

### 4.2 State Management Assessment

**Acceptable `setState()` (UI-local only, no Cubit needed):**
- SM-056, SM-057, SM-065, SM-141, SM-142 — toggle obscure text on password fields
- SM-011, SM-014, SM-036, SM-037, SM-039-042, SM-048-051, SM-081-086 — search/filter/local UI state
- SM-119, SM-143-145 — navigation/expansion UI state
- SM-092 — live timer UI

**Should be migrated to Cubit (data loading / business logic in UI):**
- SM-003 to SM-005 — `daily_collections_section.dart` loads collections directly via Supabase in `setState`
- SM-033 to SM-035 — `weekly_plan_screen.dart` loads data in `setState`
- SM-038, SM-045-047 — `vehicle_stock_screen.dart` (customer_visits) mixes setState with data operations
- SM-060-063 — `product_detail_sheet.dart` verification flow
- SM-071, SM-072 — `add_to_vehicle_dialog.dart` submits stock data
- SM-088 — `rep_entry_screen.dart` loads saved reps
- SM-097-100 — `sales_return_search_screen.dart` search with data
- SM-101-105 — `sales_return_screen.dart` loads invoices/detail
- SM-120-122 — `rep_performance_screen.dart` loads performance data
- SM-123-125 — `admin_customers_screen.dart` loads customers

### 4.3 BlocBuilder / BlocListener / BlocConsumer Usage

| File | Usage | Assessment |
|------|-------|------------|
| `me_vet_app.dart:33` | `BlocProvider` for AuthCubit | Correct — provides AuthCubit app-wide |
| `home_screen.dart:43` | `BlocProvider.value` for HomeCubit | Correct — cubit created in widget, disposed in dispose() |
| `owner_dashboard_screen.dart:158` | `BlocConsumer<OwnerDashboardCubit, ...>` | Correct — uses `listenWhen` for error, `builder` for UI |
| `home_screen.dart:84` | `ValueListenableBuilder` for route stops | Acceptable — ValueNotifier, not Bloc |

**Missing `buildWhen`**: No `BlocBuilder` uses `buildWhen` to prevent unnecessary rebuilds. Where `BlocBuilder` is used with large states, this could cause over-rebuilds.

---

## 5. Supabase & API Issues

### 5.1 Direct Supabase Calls in UI Layer (Not Separated)

| ID | File | Line | Current Implementation | Problem |
|----|------|------|----------------------|---------|
| SA-001 | `lib/features/splash/presentation/splash_screen.dart` | 87 | `AuthRepositoryImpl(Supabase.instance.client).getCurrentUser()` | Repository instantiated directly in widget, bypassing DI and AuthCubit |
| SA-002 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 94 | `DailyCollectionsRepository.instance.getDailyCollections(...)` | Singleton repo called directly in State widget; no Cubit mediation |
| SA-003 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 43 | `RepSessionStore.instance.getSavedReps()` | Singleton storage called directly in widget initState |
| SA-004 | `lib/features/customer_visits/presentation/controllers/today_route_controller.dart` | 55-56 | `CustomersRepository.instance.initialize(); VisitsRepository.instance.generateTodayVisits()` | Singleton repositories called from a singleton controller (not Cubit, not DI) |

### 5.2 Singleton Pattern Instead of DI (Inconsistency)

| ID | File | Line | Class | Problem |
|----|------|------|-------|---------|
| SA-005 | `lib/features/customer_visits/data/customers_repository.dart` | 11 | `CustomersRepository.instance` | Singleton bypasses get_it; cannot be mocked for tests |
| SA-006 | `lib/features/customer_visits/data/visits_repository.dart` | 63 | `VisitsRepository.instance` | Same as above |
| SA-007 | `lib/features/invoices/data/invoices_repository.dart` | 101 | `InvoicesRepository.instance` | Same as above; used by QuickInvoiceCubit, EditInvoiceCubit, InvoiceDetailCubit |
| SA-008 | `lib/features/inventory/data/products_repository.dart` | 29 | `ProductsRepository.instance` | Same as above |
| SA-009 | `lib/features/daily_report/domain/daily_collections_repository.dart` | 41 | `DailyCollectionsRepository.instance` | Same as above |
| SA-010 | `lib/features/customer_visits/presentation/controllers/today_route_controller.dart` | 16 | `TodayRouteController.instance` | Singleton controller; mixes business logic with UI notification |
| SA-011 | `lib/features/rep_session/data/rep_session_store.dart` | — | `RepSessionStore.instance` | Singleton local storage |

### 5.3 Swallowed Exceptions / Missing Error Handling

| ID | File | Line | Current Implementation | Problem |
|----|------|------|----------------------|---------|
| SA-012 | `lib/features/customer_visits/data/visits_repository.dart` | 347-351 | `generateTodayVisits(): try { rpc(...) } catch (_) {}` | Exception completely swallowed; no logging, no user feedback |
| SA-013 | `lib/features/daily_report/domain/daily_collections_repository.dart` | 100-114 | `_editDifferenceIds(): catch (_) { return <String>{}; }` | Silent failure returns empty set; caller unaware of error |
| SA-014 | `lib/features/invoices/presentation/cubit/invoice_detail_cubit.dart` | 71-78 | `_loadLaterCollections(): catch (_) {}` | Exception swallowed silently |
| SA-015 | `lib/features/invoices/presentation/cubit/invoice_detail_cubit.dart` | 136-144 | `_resolveAccountSummary(): catch (_) { return null; }` | Exception swallowed silently |
| SA-016 | `lib/features/inventory/data/products_repository.dart` | 161-174 | `getProductById(): catch (e) { return null; }` | Exception swallowed; caller cannot distinguish "not found" from error |
| SA-017 | `lib/features/invoices/data/invoices_repository.dart` | 449-460 | `getInvoiceDetailByCode(): try { edit history } catch (_) { lastEditReason = null; }` | Edit history failure silently ignored (acceptable, but should log in debug) |
| SA-018 | `lib/features/home/presentation/cubit/home_cubit.dart` | 21-24 | `catch (e) { emit(HomeError(...)) }` | Good — error state emitted |
| SA-019 | `lib/features/splash/presentation/splash_screen.dart` | 103-123 | `catch (error) { ... }` | Good — network issues handled with UI state |

### 5.4 Missing Pagination / Inefficient Data Fetching

| ID | File | Line | Query | Problem |
|----|------|------|-------|---------|
| SA-020 | `lib/features/customer_visits/data/customers_repository.dart` | 32-35 | `.from('customers').select().order(...)` | Fetches ALL customers with no limit/pagination |
| SA-021 | `lib/features/customer_visits/data/visits_repository.dart` | 83-91 | `getVisitsForCustomer(): .from('customer_visits').select().eq('customer_id', ...)` | No limit; could return large history |
| SA-022 | `lib/features/invoices/data/invoices_repository.dart` | 361-384 | `getInvoicesForCustomer(): .from('invoices').select().eq('customer_id', ...)` | No limit |
| SA-023 | `lib/features/invoices/data/invoices_repository.dart` | 386-407 | `getInvoicesInRange(): .from('invoices').select().gte(...).lt(...)` | No limit |
| SA-024 | `lib/features/invoices/data/invoices_repository.dart` | 494-563 | `getProductStatsForCustomer(): .from('invoice_items').select(...).eq('invoices.customer_id', ...)` | No limit; fetches all invoice items for a customer |
| SA-025 | `lib/features/daily_report/domain/daily_collections_repository.dart` | 50-59 | `getDailyCollections(): .from('collections').select(...).gte(...).lt(...)` | No limit on collections within a day |

### 5.5 Real-Time Subscription Management

| ID | File | Line | Assessment |
|----|------|------|------------|
| SA-026 | `lib/main.dart` | 57-77 | `Supabase.instance.client.auth.onAuthStateChange.listen(...)` — subscription not cancelled on app termination (acceptable for app lifetime) |
| SA-027 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 18-40, 87-90 | `_authSubscription` created in constructor, cancelled in `close()` — **correct disposal** |
| SA-028 | `lib/features/splash/presentation/splash_screen.dart` | 51-56, 128-134 | `_connectivitySubscription` cancelled in `dispose()` — **correct disposal** |

**No Supabase real-time channel subscriptions** (`.stream()` or `.on('postgres_changes')`) found in the codebase. All data is fetched via polling/refresh.

### 5.6 Supabase Calls Triggered in Build Methods

No direct Supabase queries found inside `build()` methods. However, direct Supabase/repository calls occur in `initState()` and widget methods (see SA-001 to SA-004), which still couples UI to data layer.

---

## 6. Hardcoded Colors

Centralized color system exists at `lib/core/theme/app_colors.dart` and `lib/core/theme/app_color_scheme_extension.dart` with `context.colors` extension. The following hardcoded `Colors.*` usages bypass it.

| ID | File | Line | Current | Suggested Token | Notes |
|----|------|------|---------|-----------------|-------|
| HC-001 | `lib/main.dart` | 41 | `Colors.transparent` | `context.colors.background` | Status bar color |
| HC-002 | `lib/features/vehicle_stock/presentation/widgets/vehicle_stock_tile.dart` | 119 | `Colors.white` | `colors.surface` | Icon color |
| HC-003 | `lib/features/vehicle_stock/presentation/widgets/category_filter_tab.dart` | 26 | `Colors.white` | `colors.surface` or `colors.text` | Tab foreground |
| HC-004 | `lib/features/vehicle_stock/presentation/widgets/category_filter_tab.dart` | 41 | `Colors.transparent` | `colors.border` | Tab background |
| HC-005 | `lib/features/vehicle_stock/presentation/widgets/stock_movement_log_sheet.dart` | 13 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-006 | `lib/features/vehicle_stock/presentation/widgets/vehicle_setup_form.dart` | 88 | `Colors.white` | `colors.surface` | Form stroke |
| HC-007 | `lib/features/vehicle_stock/presentation/widgets/multi_product_picker_sheet.dart` | 220 | `Colors.white` | `colors.surface` | Button text |
| HC-008 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 138 | `Colors.white` | `colors.text` | Icon |
| HC-009 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 140 | `Colors.white` | `colors.text` | Text style |
| HC-010 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 266 | `Colors.white` | `colors.text` | Conditional color |
| HC-011 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 386 | `Colors.white.withOpacity(0.15)` | `colors.border.withOpacity(...)` | Container decoration |
| HC-012 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 390 | `Colors.white, size: 20.w` | `colors.text` | Icon |
| HC-013 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 397 | `Colors.white` | `colors.text` | Icon color |
| HC-014 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 421 | `Colors.white.withOpacity(0.15)` | `colors.border.withOpacity(...)` | Divider |
| HC-015 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 446 | `Colors.white70` | `colors.textMuted` | Text |
| HC-016 | `lib/features/daily_report/presentation/screens/daily_report_screen.dart` | 457 | `valueColor ?? Colors.white` | `colors.text` | Animation value |
| HC-017 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 131 | `Colors.transparent` | — | Bottom sheet background (acceptable) |
| HC-018 | `lib/core/errors/app_toast.dart` | 143 | `Colors.transparent` | — | Toast background (acceptable) |
| HC-019 | `lib/core/errors/app_toast.dart` | 158 | `Colors.black.withOpacity(0.18)` | `colors.text.withOpacity(...)` | Toast shadow |
| HC-020 | `lib/features/settings/presentation/widgets/theme_toggle_switch.dart` | 39 | `Colors.black : Colors.orange` | `colors.text` / `colors.primary` | Toggle track |
| HC-021 | `lib/features/settings/presentation/widgets/theme_toggle_switch.dart` | 72 | `Colors.white` | `colors.surface` | Toggle thumb |
| HC-022 | `lib/features/settings/presentation/widgets/theme_toggle_switch.dart` | 75 | `Colors.black.withOpacity(0.15)` | `colors.text.withOpacity(...)` | Toggle track |
| HC-023 | `lib/features/settings/presentation/settings_screen.dart` | 99 | `Colors.red` | `AppColors.deleteRed` or `AppColors.errorRed` | Danger action |
| HC-024 | `lib/features/settings/presentation/settings_screen.dart` | 106 | `Colors.red` | `AppColors.deleteRed` or `AppColors.errorRed` | Danger action |
| HC-025 | `lib/features/owner_dashboard/presentation/widgets/historical_invoice_view.dart` | 40 | `Colors.white` | `colors.text` | Text style |
| HC-026 | `lib/features/owner_dashboard/presentation/widgets/historical_invoice_view.dart` | 65 | `Colors.white` | `colors.text` | Icon |
| HC-027 | `lib/features/owner_dashboard/presentation/widgets/historical_invoice_view.dart` | 71 | `Colors.white` | `colors.text` | Text style |
| HC-028 | `lib/features/inventory/presentation/widgets/product_detail_sheet.dart` | 25 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-029 | `lib/features/inventory/presentation/widgets/product_detail_sheet.dart` | 442 | `Colors.white` | `colors.surface` | Icon |
| HC-030 | `lib/features/inventory/presentation/widgets/inventory_stat_row.dart` | 59 | `Colors.transparent` | — | Container background |
| HC-031 | `lib/core/auth/reauth_dialog.dart` | 138 | `Colors.white` | `colors.surface` | Form stroke |
| HC-032 | `lib/core/auth/reauth_dialog.dart` | 140 | `Colors.white` | `colors.text` | Button text |
| HC-033 | `lib/features/inventory/presentation/widgets/edit_vehicle_stock_quantity_sheet.dart` | 170 | `Colors.white` | `colors.text` | Text style |
| HC-034 | `lib/features/invoices/presentation/widgets/invoice_detail/invoice_detail_footer_actions.dart` | 50 | `Colors.white` | `colors.text` | Icon |
| HC-035 | `lib/features/invoices/presentation/widgets/invoice_detail/invoice_detail_footer_actions.dart` | 55 | `Colors.white` | `colors.text` | Text style |
| HC-036 | `lib/features/inventory/presentation/widgets/add_to_vehicle_dialog.dart` | 225 | `Colors.white` | `colors.text` | Icon |
| HC-037 | `lib/features/inventory/presentation/widgets/add_to_vehicle_dialog.dart` | 231 | `Colors.white` | `colors.text` | Icon |
| HC-038 | `lib/features/customer_account/presentation/widgets/payment_dialog.dart` | 16 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-039 | `lib/features/inventory/presentation/widgets/add_product_sheet.dart` | 22 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-040 | `lib/features/inventory/presentation/widgets/add_product_sheet.dart` | 292 | `Colors.white` | `colors.surface` | Form stroke |
| HC-041 | `lib/features/invoices/presentation/widgets/invoice_detail/delete_invoice_dialog.dart` | 137 | `Colors.white` | `colors.text` | Button foreground |
| HC-042 | `lib/features/customer_account/presentation/widgets/collection_receipt_preview.dart` | 21 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-043 | `lib/features/home/presentation/widgets/route_tracking_card.dart` | 321 | `Colors.white` | `colors.text` | Icon |
| HC-044 | `lib/features/home/presentation/widgets/route_tracking_card.dart` | 323 | `Colors.white` | `colors.text` | Icon |
| HC-045 | `lib/features/home/presentation/widgets/route_tracking_card.dart` | 328 | `Colors.white` | `colors.text` | Container color |
| HC-046 | `lib/features/owner_dashboard/presentation/widgets/historical_invoice_actions.dart` | 25 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-047 | `lib/features/home/presentation/widgets/route_progress_card.dart` | 49, 51, 55, 69, 79, 95, 146, 148, 153, 171, 179, 181, 190, 197 | `Colors.white.withOpacity(...)` / `Colors.white` | `colors.text` / `colors.surface` | Multiple card decorations |
| HC-048 | `lib/features/customer_visits/presentation/screens/widgets/stock_movement_log_sheet.dart` | 13 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-049 | `lib/features/home/presentation/widgets/add_expense_dialog.dart` | 68, 77, 192, 196 | `Colors.white` | `colors.text` | Text styles and icon |
| HC-050 | `lib/features/customer_visits/presentation/screens/widgets/shared/customers_sub_view_switcher.dart` | 80 | `Colors.transparent` | — | Tab background |
| HC-051 | `lib/features/customer_visits/presentation/screens/widgets/shared/customers_sub_view_switcher.dart` | 88 | `Colors.white` | `colors.surface` | Selected tab text |
| HC-052 | `lib/features/invoices/presentation/widgets/edit_invoice/edit_invoice_actions.dart` | 19 | `Colors.transparent` | — | Dialog background (acceptable) |
| HC-053 | `lib/features/home/presentation/widgets/home_header.dart` | 193 | `Colors.white` | `colors.text` | Icon |
| HC-054 | `lib/features/customer_visits/presentation/screens/widgets/route_view/unplanned_visit_button.dart` | 24 | `Colors.transparent` | — | Button background |
| HC-055 | `lib/features/customer_visits/presentation/screens/widgets/route_view/unplanned_visit_button.dart` | 65 | `Colors.white` | `colors.text` | Icon |
| HC-056 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_visit_status_sheet.dart` | 21 | `Colors.transparent` | — | Sheet background |
| HC-057 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_summary_card.dart` | 36, 42 | `Colors.white` | `colors.text` | Text styles |
| HC-058 | `lib/features/rep_session/presentation/widgets/rep_primary_button.dart` | 40, 43 | `Colors.white` | `colors.text` | Button text and icon |
| HC-059 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_report_sheet.dart` | 16 | `Colors.transparent` | — | Sheet background |
| HC-060 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_incomplete_customers_sheet.dart` | 17 | `Colors.transparent` | — | Sheet background |
| HC-061 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_incomplete_customers_sheet.dart` | 180 | `Colors.white` | `colors.text` | Text style |
| HC-062 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_actions_bar.dart` | 66 | `Colors.white` | `colors.surface` | Button text |
| HC-063 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_actions_bar.dart` | 79 | `Colors.transparent` | `colors.border` | Button background |
| HC-064 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 119 | `Colors.white` | `colors.text` | Text style |
| HC-065 | `lib/features/customer_visits/presentation/screens/widgets/route_view/route_report_sheet.dart` | 16 | `Colors.transparent` | — | Sheet background |
| HC-066 | `lib/features/owner_dashboard/presentation/widgets/admin_customer_actions_sheet.dart` | 116 | `Colors.transparent` | — | Sheet background |
| HC-067 | `lib/features/home/presentation/widgets/quick_invoice/quick_invoice_actions.dart` | 35, 48 | `Colors.transparent` | — | Dialog backgrounds |
| HC-068 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 135, 137 | `Colors.white` | `colors.text` | Button text/icon |
| HC-069 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 66 | `Colors.transparent` | — | Dialog background |
| HC-070 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 83 | `Colors.white` | `colors.text` | Text style |
| HC-071 | `lib/features/owner_dashboard/presentation/widgets/add_rep_dialog.dart` | 150, 155 | `Colors.white` | `colors.text` | Icon and text |
| HC-072 | `lib/features/customer_visits/presentation/screens/widgets/multi_product_picker_sheet.dart` | 252 | `Colors.white` | `colors.surface` | Button text |
| HC-073 | `lib/features/owner_dashboard/presentation/rep_performance_screen.dart` | 60 | `Colors.white` | `colors.text` | Text style |
| HC-074 | `lib/features/owner_dashboard/presentation/owner_dashboard_screen.dart` | 73, 99 | `Colors.white` | `colors.text` | Button text |
| HC-075 | `lib/features/owner_dashboard/presentation/owner_dashboard_screen.dart` | 128 | `Colors.white` | `colors.text` | AppBar title style |
| HC-076 | `lib/features/owner_dashboard/presentation/owner_dashboard_screen.dart` | 136, 144, 148 | `Colors.white` | `colors.text` | Icons |
| HC-077 | `lib/features/owner_dashboard/presentation/owner_dashboard_screen.dart` | 155, 156 | `Colors.white` | `colors.text` | FAB icon and label |
| HC-078 | `lib/features/home/presentation/widgets/quick_invoice/invoice_account_summary_section.dart` | 114 | `Colors.transparent` | — | Container background |
| HC-079 | `lib/features/home/presentation/widgets/quick_invoice/invoice_header.dart` | 27, 33, 44, 50, 55, 67 | `Colors.white`, `Colors.white70` | `colors.text`, `colors.textMuted` | Multiple text/icon styles |
| HC-080 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 76, 138, 142 | `Colors.white` | `colors.text` | Text and button |
| HC-081 | `lib/features/auth/presentation/widgets/login_button.dart` | 36, 43 | `Colors.white` | `colors.text` | Button text/icons |
| HC-082 | `lib/features/main/presentation/widgets/detached_settings_button.dart` | 26 | `Colors.white` | `colors.text` | Icon |
| HC-083 | `lib/features/main/presentation/widgets/detached_settings_button.dart` | 34 | `Colors.transparent` | — | Button background |
| HC-084 | `lib/features/main/presentation/widgets/app_bottom_nav_bar.dart` | 97, 101 | `Colors.transparent` | — | Background |
| HC-085 | `lib/features/main/presentation/widgets/app_side_nav_bar.dart` | 166, 184, 203 | `Colors.transparent` | — | Background |
| HC-086 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 444, 774, 821, 922 | `Colors.transparent` | — | Dialog backgrounds (commented out) |
| HC-087 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_detail_header.dart` | 45, 117 | `Colors.red` | `AppColors.deleteRed` | Delete action text |
| HC-088 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 17 | `Colors.transparent` | — | Sheet background |
| HC-089 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/edit_customer_bottom_sheet.dart` | 218 | `Colors.white` | `colors.text` | Text style |
| HC-090 | `lib/features/customer_visits/presentation/screens/widgets/customer_detail/customer_schedule_sheet.dart` | 26 | `Colors.transparent` | — | Sheet background |
| HC-091 | `lib/features/home/presentation/widgets/quick_invoice/deferred_invoice_confirmation.dart` | 73 | `Colors.white` | `colors.text` | Text style |
| HC-092 | `lib/features/home/presentation/widgets/quick_invoice/product_picker_row.dart` | 44 | `Colors.transparent` | — | Row background |
| HC-093 | `lib/features/home/presentation/widgets/quick_invoice/product_picker_row.dart` | 138 | `Colors.white` | `colors.text` | Text style |
| HC-094 | `lib/features/home/presentation/widgets/quick_invoice/invoice_footer_actions.dart` | 51, 54, 58 | `Colors.white` | `colors.text` | Button icon/text |
| HC-095 | `lib/features/home/presentation/widgets/quick_invoice/invoice_static_field.dart` | 26 | `Colors.transparent` | — | Border color |
| HC-096 | `lib/features/home/presentation/widgets/quick_invoice/product_picker_footer.dart` | 41 | `Colors.white` | `colors.text` | Text style |
| HC-097 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 15 | `Colors.transparent` | — | Sheet background |
| HC-098 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_bottom_sheet.dart` | 204 | `Colors.white` | `colors.text` | Text style |
| HC-099 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/add_customer_button.dart` | 27, 32 | `Colors.white` | `colors.text` | Icon and text |
| HC-100 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customer_form_widgets.dart` | 72 | `Colors.redAccent` | `AppColors.deleteRed` | Form error border |
| HC-101 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 49, 85, 106, 111 | `setState` local state (see State Management) | N/A | Not a color issue |

### 6.1 Inconsistent Colors for Same UI Purpose

| Purpose | Colors Used | Files |
|---------|-------------|-------|
| Delete / Danger | `AppColors.deleteRed` (0xFFA11B1B), `AppColors.errorRed` (0xFFE0473F), `Colors.red`, `Colors.redAccent`, `AppColors.statusNotReached` (same as errorRed) | `app_colors.dart`, `settings_screen.dart:99,106`, `customer_detail_header.dart:45,117`, `customer_form_widgets.dart:72` |
| Error | `AppColors.errorRed` (0xFFE0473F), `AppColors.statusNotReached` (0xFFE0473F — duplicate value) | `app_colors.dart:22,16` |
| Dialog background (transparent) | `Colors.transparent` | ~30 files |
| White text on colored background | `Colors.white` | ~60 files |

**Note:** `AppColors.errorRed` and `AppColors.statusNotReached` have the same hex value (`0xFFE0473F`) — duplicate definition.

---

## 7. TextStyles Violations

Centralized `AppTextStyles` at `lib/core/theme/app_text_styles.dart` defines only 7 styles:
- `typokar24White`, `wessamBold24black`, `cairoRegular14`, `cairoMedium16`, `cairoBold18`, `almaraiRegular14`, `tajawalMedium16`

**Inconsistency in AppTextStyles:** `tajawalMedium16` (line 44-48) declares `fontFamily: 'Tajawal'`, `fontWeight: FontWeight.w700` (bold, not medium), `fontSize: 18.sp` (not 16) — name does not match implementation.

Hardcoded `TextStyle()` declarations bypassing the centralized file:

| ID | File | Line | Current | Assessment |
|----|------|------|---------|------------|
| TS-001 | `lib/core/theme/app_theme.dart` | 30-35 | `titleTextStyle: TextStyle(fontFamily: 'Cairo', fontWeight: w700, fontSize: 18, color: Colors.white)` | Theme-level — acceptable but duplicates `cairoBold18` pattern |
| TS-002 | `lib/core/theme/app_theme.dart` | 43-47 | `textStyle: const TextStyle(fontFamily: 'Cairo', fontWeight: w500, fontSize: 16)` | Theme-level — duplicates `cairoMedium16` |
| TS-003 | `lib/core/theme/app_theme.dart` | 70-75 | `headlineMedium: TextStyle(fontFamily: 'Cairo', fontWeight: w700, fontSize: 18, color: ...)` | Theme-level — duplicates `cairoBold18` |
| TS-004 | `lib/core/theme/app_theme.dart` | 76-81 | `titleMedium: TextStyle(fontFamily: 'Cairo', fontWeight: w500, fontSize: 16, color: ...)` | Theme-level — duplicates `cairoMedium16` |
| TS-005 | `lib/core/theme/app_theme.dart` | 82-88 | `bodyMedium: TextStyle(fontFamily: 'Almarai', fontWeight: w400, fontSize: 14, color: ...)` | Theme-level — duplicates `almaraiRegular14` |
| TS-006 | `lib/features/auth/presentation/screens/rep_login_screen.dart` | 124 | `TextStyle(...)` | Hardcoded inline style |
| TS-007 | `lib/features/auth/presentation/screens/owner_login_screen.dart` | 124 | `TextStyle(...)` | Hardcoded inline style |
| TS-008 | `lib/features/invoices/presentation/widgets/invoice_detail/apply_credit_dialog.dart` | 72 | `TextStyle(...)` | Hardcoded inline style |
| TS-009 | `lib/features/invoices/presentation/widgets/invoice_detail/adjust_overpayment_dialog.dart` | 78 | `TextStyle(...)` | Hardcoded inline style |
| TS-010 | `lib/features/invoices/presentation/widgets/invoice_detail/invoice_detail_footer_actions.dart` | 55 | `TextStyle(color: Colors.white)` | Should use centralized style |
| TS-011 | `lib/features/customer_account/presentation/widgets/customer_invoices/edit_collection_dialog.dart` | 41 | `TextStyle(fontSize: 12, color: context.colors.textMuted)` | Good — uses context.colors but hardcoded fontSize |
| TS-012 | `lib/features/customer_account/presentation/widgets/customer_invoices/delete_invoice_dialog.dart` | 69 | `TextStyle(fontSize: 12, color: colors.textMuted)` | Good — uses context.colors |
| TS-013 | `lib/features/customer_account/presentation/widgets/customer_invoices/edit_paid_amount_dialog.dart` | 74 | `TextStyle(...)` | Hardcoded inline style |
| TS-014 | `lib/features/customer_visits/presentation/screens/widgets/shared/customers_sub_view_switcher.dart` | 85 | `AnimatedDefaultTextStyle` | Uses theme text style — acceptable |
| TS-015 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | 858 | `TextStyle(...)` | Hardcoded inline style (in commented code) |
| TS-016 | `lib/features/owner_dashboard/presentation/admin_customers_screen.dart` | 155 | `TextStyle(...)` | Hardcoded inline style |
| TS-017 | `lib/features/home/presentation/widgets/quick_invoice/customer_picker_sheet.dart` | 40, 43 | `TextStyle(color: colors.text)`, `TextStyle(color: colors.textMuted)` | Good — uses context.colors but hardcoded style |
| TS-018 | `lib/features/home/presentation/widgets/add_expense_dialog.dart` | 68, 77 | `TextStyle(color: Colors.white)` | Should use centralized |
| TS-019 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 119 | `const TextStyle(color: Colors.white)` | Should use centralized |
| TS-020 | `lib/features/owner_dashboard/presentation/widgets/historical_product_picker_sheet.dart` | 93 | `TextStyle(color: colors.text)` | Good — uses context.colors |
| TS-021 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 115 | `TextStyle(color: AppColors.statusNotReached, fontSize: 13.sp)` | Good — uses AppColors |
| TS-022 | `lib/features/owner_dashboard/presentation/widgets/admin_add_old_debt_dialog.dart` | 137 | `const TextStyle(color: Colors.white)` | Should use centralized |
| TS-023 | `lib/features/owner_dashboard/presentation/widgets/admin_delete_customer_dialog.dart` | 119 | `const TextStyle(color: Colors.white)` | Should use centralized |
| TS-024 | `lib/features/owner_dashboard/presentation/widgets/historical_line_dialog.dart` | 84 | `const TextStyle(color: Colors.white)` | Should use centralized |
| TS-025 | `lib/features/owner_dashboard/presentation/widgets/add_rep_dialog.dart` | 125, 155 | `TextStyle(...)`, `const TextStyle(color: Colors.white)` | Mixed |
| TS-026 | `lib/features/owner_dashboard/presentation/owner_dashboard_screen.dart` | 73, 99, 156 | `TextStyle(color: Colors.white)` | Should use centralized |
| TS-027 | `lib/features/owner_dashboard/presentation/owner_change_password_screen.dart` | 120 | `TextStyle(...)` | Hardcoded inline style |
| TS-028 | `lib/features/home/presentation/widgets/quick_invoice/invoice_notes_field.dart` | 23 | `TextStyle(color: colors.text)` | Good — uses context.colors |
| TS-029 | `lib/features/home/presentation/widgets/quick_invoice/product_picker_content.dart` | 83, 86 | `TextStyle(color: colors.text)`, `TextStyle(color: colors.textMuted)` | Good — uses context.colors |

### Duplicate TextStyles

| Pattern | Occurrences |
|---------|-------------|
| `TextStyle(color: Colors.white, fontSize: 17.sp)` | `owner_dashboard_screen.dart:128`, `rep_performance_screen.dart:60`, `owner_change_password_screen.dart:76` |
| `const TextStyle(color: Colors.white)` | `owner_dashboard_screen.dart:73,99,156`, `admin_delete_customer_dialog.dart:119`, `historical_line_dialog.dart:84`, `add_rep_dialog.dart:155`, `admin_add_old_debt_dialog.dart:137` |
| `TextStyle(color: colors.text)` | `customer_picker_sheet.dart:40`, `invoice_notes_field.dart:23`, `product_picker_content.dart:83`, `historical_product_picker_sheet.dart:93` |

---

## 8. Feature Structure Violations

### 8.1 Duplicate Files

| ID | File 1 | File 2 | Issue |
|----|--------|--------|-------|
| FS-001 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | `lib/features/customer_visits/presentation/screens/vehicle_stock_screen.dart` | Two files with identical name and similar purpose in different folders under the same feature. One is nested under `customers/`, the other directly under `presentation/screens/`. This is confusing and likely indicates a refactoring leftover. |

### 8.2 Business Logic in UI Widgets

| ID | File | Line | Description |
|----|------|------|-------------|
| FS-002 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 92-106 | `_load()` calls `DailyCollectionsRepository.instance.getDailyCollections()` directly in State widget |
| FS-003 | `lib/features/rep_session/presentation/rep_entry_screen.dart` | 42-50 | `_loadSavedReps()` calls `RepSessionStore.instance.getSavedReps()` directly in State widget |
| FS-004 | `lib/features/splash/presentation/splash_screen.dart` | 87-102 | `AuthRepositoryImpl(Supabase.instance.client).getCurrentUser()` directly in State widget |
| FS-005 | `lib/features/customer_visits/presentation/controllers/today_route_controller.dart` | 53-60 | `initialize()` orchestrates repository calls and business logic in a non-Cubit controller |

### 8.3 Cross-Feature Dependencies

| ID | File | Line | Dependency | Problem |
|----|------|------|------------|---------|
| FS-006 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 7 | `customer_visits/data/customers_repository.dart` | AuthCubit depends on customer_visits feature |
| FS-007 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 8 | `customer_visits/presentation/controllers/today_route_controller.dart` | AuthCubit depends on a controller from another feature |
| FS-008 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 9 | `home/data/home_repository.dart` | AuthCubit depends on home feature |
| FS-009 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 10 | `notification/domain/notification_repository.dart` | AuthCubit depends on notification feature |
| FS-010 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 43-48 | `_clearUserScopedCaches()` calls `sl<HomeRepository>()`, `CustomersRepository.instance.reset()`, `TodayRouteController.instance.reset()`, `NotificationRepository.instance.reset()` | AuthCubit reaches into multiple unrelated features to clear caches — violates feature boundaries |
| FS-011 | `lib/features/home/presentation/cubit/quick_invoice_cubit.dart` | 12-13 | `inventory/presentation/cubit/vehicle_stock_cubit.dart` | QuickInvoiceCubit depends on inventory cubit |
| FS-012 | `lib/features/home/presentation/cubit/quick_invoice_cubit.dart` | 16 | `customer_visits/data/customers_repository.dart` | QuickInvoiceCubit depends on customer_visits singleton repo |

### 8.4 Missing DI Registrations

The following cubits are NOT registered in `service_locator.dart` and are instantiated directly in UI:
- `QuickInvoiceCubit`
- `EditInvoiceCubit`
- `InvoiceDetailCubit`
- `DailyReportCubit` / `DailyInvoicesCubit`
- `OwnerDashboardCubit`
- `HistoricalInvoiceCubit`

### 8.5 Naming Conventions

- `vehicle_stock_screen.dart` exists in two locations (FS-001)
- `tajawalMedium16` style has `fontSize: 18.sp` and `fontWeight: w700` — name misrepresents values (app_text_styles.dart:44-48)
- `stock_movement_log_sheet.dart` exists in both `inventory/` and `customer_visits/` features — potential duplication

---

## 9. Performance Issues

| ID | File | Line | Issue | Impact |
|----|------|------|-------|--------|
| PF-001 | `lib/features/main/presentation/main_screen.dart` | 37-52 | `_buildPage()` returns new widget instances on every rebuild (no const constructors) | Unnecessary subtree rebuilds on tab change |
| PF-002 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 282-288 | `ListView.separated` with `shrinkWrap: true` and `NeverScrollableScrollPhysics()` inside a `Column` | Inefficient nested scrolling; `shrinkWrap` causes layout to measure all children |
| PF-003 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 399 | `setState(() => _query = v)` on every text change re-renders entire section including list | Search input causes full widget rebuild |
| PF-004 | `lib/features/customer_visits/presentation/screens/widgets/customers_list_view/customers_list_view.dart` | 49 | `setState(() {})` on search change rebuilds entire list view | Search causes full rebuild |
| PF-005 | `lib/features/home/presentation/widgets/quick_invoice/*` | Multiple | Large quick_invoice widget tree (~20 files) not split into smaller extracted widgets | Large rebuild scope |
| PF-006 | `lib/features/invoices/presentation/cubit/edit_invoice_cubit.dart` | 97, 105, 121, 134 | `emit(state.copyWith(items: List.of(_draft.items)))` creates new list on every quantity/price change | Full list rebuild on every edit |
| PF-007 | `lib/features/inventory/presentation/cubit/vehicle_stock_cubit.dart` | 158-177 | `loadSelectedVehicleData()` makes two sequential await calls (`_getVehicleStock` then `_getStockMovements`) instead of `Future.wait` | Sequential API calls add latency |
| PF-008 | `lib/features/customer_visits/data/visits_repository.dart` | 105-143 | `setTodayRoute()` performs individual insert/update/delete in a loop (N+1 problem) | Multiple sequential Supabase calls |
| PF-009 | `lib/features/daily_report/domain/daily_collections_repository.dart` | 62-65 | `getDailyCollections()` calls `_countedAmounts()` and `_editDifferenceIds()` sequentially after fetching rows | Sequential queries that could be parallelized |
| PF-010 | `lib/features/home/data/home_repository.dart` | 20-69 | `getWeeklyCollectionsSummary()` fetches all collections for 14 days and filters in Dart | No server-side aggregation; fetches more data than needed |
| PF-011 | Multiple | — | Missing `const` constructors on StatelessWidgets throughout the codebase | Unnecessary widget rebuilds |

### Memory / Disposal Assessment

| File | Controllers/Subscriptions | Disposed? |
|------|--------------------------|-----------|
| `splash_screen.dart` | `entranceController`, `loopController`, `_initialDelayTimer`, `_connectivitySubscription` | Yes (line 128-134) |
| `home_screen.dart` | `_homeCubit` | Yes (line 33) |
| `quick_invoice_cubit.dart` | `discountController`, `notesController`, `paidNowController`, `paymentSplitRows` | Yes (line 398-406) |
| `edit_invoice_cubit.dart` | `discountController`, `notesController` | Yes (line 210-213) |
| `rep_entry_screen.dart` | `_nameController` | Yes (line 38) |
| `live_date_time_card.dart` | Timer (implied by setState) | Not Verified |
| `main_screen.dart` | No controllers | N/A |
| `today_route_controller.dart` | `_midnightTimer`, `stopsNotifier`, `visitHistoryNotifier` | `reset()` cancels timer (line 86-87) but notifiers never disposed |

---

## 10. Error Handling & Code Quality

| ID | File | Line | Issue | Severity |
|----|------|------|-------|----------|
| EH-001 | `lib/features/customer_visits/data/visits_repository.dart` | 347-351 | `generateTodayVisits(): catch (_) {}` — completely swallowed | High |
| EH-002 | `lib/features/daily_report/domain/daily_collections_repository.dart` | 100-114 | `_editDifferenceIds(): catch (_) { return <String>{}; }` — silent failure | Medium |
| EH-003 | `lib/features/invoices/presentation/cubit/invoice_detail_cubit.dart` | 71-78 | `_loadLaterCollections(): catch (_) {}` — swallowed | Medium |
| EH-004 | `lib/features/invoices/presentation/cubit/invoice_detail_cubit.dart` | 136-144 | `_resolveAccountSummary(): catch (_) { return null; }` — swallowed | Medium |
| EH-005 | `lib/features/inventory/data/products_repository.dart` | 161-174 | `getProductById(): catch (e) { return null; }` — swallowed | Medium |
| EH-006 | `lib/features/home/presentation/cubit/home_cubit.dart` | 21-24 | `catch (e) { emit(HomeError(...)) }` — correct pattern | N/A (good) |
| EH-007 | `lib/features/invoices/data/invoices_repository.dart` | 449-460 | `catch (_) { lastEditReason = null; }` — silent (low impact) | Low |
| EH-008 | `lib/features/quick_invoice/*` | 262-273 | `issueInvoice()` has `catch (_) {}` for credit application (lines 263-273) — silent | Low |
| EH-009 | `lib/features/quick_invoice/*` | 277-279 | `catch (_) {}` for vehicle stock refresh — silent | Low |

### Missing Error UI States

| ID | File | Line | Issue |
|----|------|------|-------|
| EH-010 | `lib/features/daily_report/presentation/screens/daily_collections_section.dart` | 101-105 | Catches error and shows toast (`showAppError`) but does not set an error state in UI; `_loading` just becomes false |
| EH-011 | `lib/features/customer_visits/presentation/screens/weekly_plan_screen.dart` | 44-60 | `setState(() => _loading = false)` on error but no error message shown to user |
| EH-012 | `lib/features/owner_dashboard/presentation/rep_performance_screen.dart` | 33-44 | `setState(() => _loading = false)` on error but no error message shown |

### Null Safety / Unsafe Assertions

| ID | File | Line | Issue |
|----|------|------|-------|
| NS-001 | `lib/features/auth/domain/repositories/auth_repository_impl.dart` | 22 | `response.user!.id` — unsafe null assertion (guarded by null check at line 47-49, but pattern is risky) |
| NS-002 | `lib/features/auth/domain/repositories/auth_repository_impl.dart` | 31 | `response.user!.id` — same pattern |
| NS-003 | `lib/features/invoices/data/invoices_repository.dart` | 413 | `invoice['id'] as String` — unsafe cast; if null, throws at runtime |
| NS-004 | `lib/features/invoices/data/invoices_repository.dart` | 415 | `invoice['id'] as String` — same |

### Debug Statements

| ID | File | Line | Statement |
|----|------|------|-----------|
| DB-001 | `lib/main.dart` | 59-62 | `debugPrint('[Auth] event=...')` |
| DB-002 | `lib/main.dart` | 71-75 | `debugPrint('[Auth] error code=...')` |
| DB-003 | `lib/main.dart` | 83 | `debugPrint('[Push] Firebase.initializeApp() نجح')` |
| DB-004 | `lib/features/auth/presentation/cubit/auth_cubit.dart` | 20 | `debugPrint('[Push] authStateChanges emitted: ...')` |
| DB-005 | `lib/features/customer_visits/data/visits_repository.dart` | — | No debug prints found (good) |
| DB-006 | `lib/core/storage/secure_local_storage.dart` | 19-21, 25, 35-36, 49, 56 | Multiple `debugPrint` for storage operations |

### Sensitive Data in Logs

No evidence of passwords, tokens, or PII being logged in debugPrint statements. `ErrorReporter` uses `sendDefaultPii = false` (main.dart:33). However, `mapErrorToAppException` (app_exception.dart:150-151) prints the cause via `debugPrint` in debug mode — this could include exception messages that contain database error details.

---

## 11. Security Concerns

| ID | Severity | File | Line | Issue | Redacted Value |
|----|----------|------|------|-------|----------------|
| SEC-001 | Critical | `.env` | 1 | `SUPABASE_URL` hardcoded | [REDACTED] |
| SEC-002 | Critical | `.env` | 2 | `SUPABASE_PUBLISHABLE_KEY` hardcoded | [REDACTED] |
| SEC-003 | Critical | `.env` | 3 | `SENTRY_DSN` hardcoded | [REDACTED] |
| SEC-004 | Critical | `pubspec.yaml` | 65 | `.env` included as Flutter asset → ships in app bundle | N/A |
| SEC-005 | High | `lib/features/customer_visits/data/visits_repository.dart` | 106 | `setTodayRoute()` checks `userId == null` but proceeds silently if null | N/A |
| SEC-006 | High | `lib/features/customer_visits/data/visits_repository.dart` | 231 | `scheduleVisit()` checks `userId == null` but proceeds silently if null | N/A |
| SEC-007 | Medium | `lib/features/customer_visits/data/customers_repository.dart` | 54 | `addCustomer()` uses `auth.currentUser?.id` — nullable, no enforcement | N/A |
| SEC-008 | Medium | `lib/features/auth/domain/repositories/auth_repository_impl.dart` | 34 | `signInAsOwner()` signs out if role != owner — good enforcement | N/A |
| SEC-009 | Medium | `supabase/migrations/set_invoice_paid_amount_split.sql` | 10 | SQL function checks `auth.uid() is null` — good server-side enforcement | N/A |
| SEC-010 | Medium | `supabase/migrations/set_invoice_paid_amount_split.sql` | 27-28 | Function revoked from `public, anon`, granted to `authenticated, service_role` — good | N/A |

**RLS (Row Level Security):** No RLS policies found in the codebase or migrations. The single migration file (`set_invoice_paid_amount_split.sql`) uses `security definer` functions with `auth.uid()` checks, but there is no documentation of RLS policies on tables. The assumption that RLS is configured on the Supabase dashboard cannot be verified from the code.

**Authentication:** Supabase Auth with `autoRefreshToken: true` (main.dart:52) and `SecureLocalStorage` (flutter_secure_storage). Auth state changes are listened to app-wide. This is a solid pattern.

---

## 12. Dead Code & Unused Files

| ID | File | Reason |
|----|------|--------|
| DC-001 | `lib/features/customer_visits/customers/presentation/screens/vehicle_stock_screen.dart` | Duplicate of `lib/features/customer_visits/presentation/screens/vehicle_stock_screen.dart`; one is likely unused (Not Verified — need to check imports) |
| DC-002 | `lib/features/inventory/presentation/widgets/stock_movement_log_sheet.dart` and `lib/features/customer_visits/presentation/screens/widgets/stock_movement_log_sheet.dart` | Same filename in two features; potential duplication (Not Verified) |
| DC-003 | `test/` folder | Contains 5 test files. Test coverage is minimal relative to codebase size (Not Verified if all pass) |
| DC-004 | `lib/features/vehicle_stock/presentation/widgets/vehicle_stock_share_service.dart` | Share service — usage not verified |
| DC-005 | `lib/features/invoices/presentation/invoice_share_service.dart` | Share service — usage not verified |
| DC-006 | `lib/features/daily_report/presentation/daily_collections_share_service.dart` | Share service — usage not verified |

**Not Verified:** Whether any classes/files are truly unused. A static analysis (`flutter analyze`) would be needed to confirm dead code.

---

## 13. Prioritized Action Plan

| Priority | Issue IDs | Category | Effort |
|----------|-----------|----------|--------|
| P1 (Critical) | CRIT-001, CRIT-002, CRIT-004 | Security / Error Handling | Easy |
| P1 (Critical) | CRIT-003, CRIT-005 | Supabase/UI Separation | Medium |
| P2 (High) | SA-005 to SA-011 | DI Consistency | Medium |
| P2 (High) | SA-012 to SA-017 | Swallowed Exceptions | Easy |
| P2 (High) | SA-020 to SA-025 | Missing Pagination | Medium |
| P3 (Medium) | SM-003 to SM-005, SM-033 to SM-035, SM-038, SM-045-047 | setState → Cubit migration | Medium |
| P3 (Medium) | HC-001 to HC-101 | Hardcoded Colors | Easy |
| P3 (Medium) | TS-001 to TS-029 | Hardcoded TextStyles | Easy |
| P4 (Low) | FS-001 | Duplicate file | Easy |
| P4 (Low) | FS-006 to FS-012 | Cross-feature dependencies | Hard |
| P5 (Low) | PF-001 to PF-011 | Performance | Easy-Medium |
| P5 (Low) | EH-010 to EH-012 | Missing error UI states | Easy |

---

**End of AUDIT_REPORT.md**
