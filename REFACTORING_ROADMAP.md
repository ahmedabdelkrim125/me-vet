# Mivet Starter — Refactoring Roadmap

**Project:** Mivet Starter (mivet_app)  
**Source:** AUDIT_REPORT.md (companion document)  
**Constraint:** PLAN ONLY — do not implement any changes.  
**Date:** 2026-12-24

---

## How to Read This Roadmap

- Tasks are grouped by **phase** and **priority** (P1 = critical, P5 = low).
- Each task has its own Task ID; the Ref column lists the matching AUDIT_REPORT.md issue IDs.
- **Complexity:** Easy / Medium / Hard.
- **Dependencies** list tasks that must be completed first.
- **No code changes are made by this document.**

---

## Phase 0 — Critical Security Fixes (P1)

These tasks address exposed secrets and must be done first.

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T0-01 | CRIT-001, CRIT-002 | Remove `.env` from Flutter assets in `pubspec.yaml` (line 65). Move Supabase URL and publishable key out of the app bundle — inject via build-time environment or secure remote config. | Easy | — |
| T0-02 | CRIT-001 | Replace hardcoded `.env` values with a secure configuration mechanism (e.g., Dart-define, environment variables at build time, or remote fetch). Redact all secret values from source control history. | Easy | T0-01 |
| T0-03 | CRIT-004 | Fix `VisitsRepository.generateTodayVisits()` (`visits_repository.dart:347-351`) — replace `catch (_) {}` with proper error propagation or logging. | Easy | — |

---

## Phase 1 — Supabase & Data Layer Separation (P1/P2)

Move Supabase calls out of UI widgets and into the repository/Cubit layer. Standardize on get_it DI (remove singleton `.instance` pattern).

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T1-01 | CRIT-003 | Refactor `SplashScreen` (`splash_screen.dart:87`) — stop creating `AuthRepositoryImpl(Supabase.instance.client)` directly. Use `AuthCubit` (via `context.read`) or `sl<AuthRepository>()` to check current user. | Medium | T1-05 |
| T1-02 | CRIT-005, SA-002 | Refactor `DailyCollectionsSection` (`daily_collections_section.dart:92-106`) — move `DailyCollectionsRepository.instance.getDailyCollections()` into a Cubit; widget consumes state via BlocBuilder. | Medium | T1-05 |
| T1-03 | SA-003 | Refactor `RepEntryScreen` (`rep_entry_screen.dart:43`) — move `RepSessionStore.instance.getSavedReps()` into a Cubit or use DI-injected store. | Medium | T1-05 |
| T1-04 | SA-004 | Refactor `TodayRouteController` — either convert to Cubit registered in DI, or inject repositories via constructor instead of calling `.instance`. | Medium | T1-05 |
| T1-05 | SA-005 to SA-011 | Register singleton repositories in `service_locator.dart` as lazySingletons: `CustomersRepository`, `VisitsRepository`, `InvoicesRepository`, `ProductsRepository`, `DailyCollectionsRepository`, `TodayRouteController`, `RepSessionStore`. Update all call sites to use `sl<>()`. | Medium | — |
| T1-06 | SA-012 to SA-017 | Add proper error handling to all swallowed exceptions: `generateTodayVisits()`, `_editDifferenceIds()`, `_loadLaterCollections()`, `_resolveAccountSummary()`, `getProductById()`. Log via `ErrorReporter` and propagate to UI. | Easy | — |
| T1-07 | SA-020 to SA-025 | Add pagination/limits to large queries: `CustomersRepository._fetchCustomers()`, `VisitsRepository.getVisitsForCustomer()`, `InvoicesRepository.getInvoicesForCustomer()`, `getInvoicesInRange()`, `getProductStatsForCustomer()`, `DailyCollectionsRepository.getDailyCollections()`. | Medium | — |
| T1-08 | PF-007 | Parallelize sequential Supabase calls in `VehicleStockCubit.loadSelectedVehicleData()` (`vehicle_stock_cubit.dart:158-177`) using `Future.wait()`. | Easy | — |
| T1-09 | PF-008 | Refactor `VisitsRepository.setTodayRoute()` (`visits_repository.dart:105-143`) to batch insert/update/delete operations instead of N+1 sequential calls. | Medium | — |
| T1-10 | PF-009 | Parallelize `_countedAmounts()` and `_editDifferenceIds()` in `DailyCollectionsRepository.getDailyCollections()` (`daily_collections_repository.dart:62-65`). | Easy | — |
| T1-11 | PF-010 | Move server-side aggregation for `HomeRepository.getWeeklyCollectionsSummary()` — use a Postgres RPC/view instead of fetching 14 days of collections and filtering in Dart. | Medium | — |

---

## Phase 2 — State Management: setState → Cubit Migration (P2/P3)

Migrate UI state that wraps data loading or business logic into Cubits. Keep pure UI-local state (toggle obscure text, search text, expansion) as `setState`.

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T2-01 | SM-003 to SM-005 | Create a `DailyCollectionsCubit` (or add to existing `DailyReportCubit`) to manage `_collections`, `_loading`, `_customerId` state. Replace `setState` in `DailyCollectionsSection`. | Medium | T1-02 |
| T2-02 | SM-033 to SM-035 | Move weekly plan loading state into a Cubit; replace `setState` in `WeeklyPlanScreen`. | Medium | T1-05 |
| T2-03 | SM-038, SM-045-047 | Consolidate `vehicle_stock_screen.dart` (customer_visits version) setState usage into a Cubit or use the existing `VehicleStockCubit`. | Medium | T1-05 |
| T2-04 | SM-060 to SM-063 | Move `ProductDetailSheet` verification flow state into a Cubit. | Medium | — |
| T2-05 | SM-071, SM-072 | Move `AddToVehicleDialog` submission state into `VehicleStockCubit` or a dialog-specific Cubit. | Medium | — |
| T2-06 | SM-088 | Move `RepEntryScreen` saved-reps loading state into a Cubit. | Medium | T1-03 |
| T2-07 | SM-097 to SM-100 | Move `SalesReturnSearchScreen` search/loading state into `CustomerAccountCubit` or a dedicated search Cubit. | Medium | — |
| T2-08 | SM-101 to SM-105 | Move `SalesReturnScreen` invoice/detail loading state into a Cubit. | Medium | — |
| T2-09 | SM-120 to SM-122 | Move `RepPerformanceScreen` loading state into `OwnerDashboardCubit` or a dedicated Cubit. | Medium | T1-05 |
| T2-10 | SM-123 to SM-125 | Move `AdminCustomersScreen` loading/query state into a Cubit. | Medium | T1-05 |

**Do NOT migrate these (UI-local setState is appropriate):**
SM-056, SM-057, SM-065, SM-141, SM-142 (obscure text toggles); SM-011, SM-014, SM-036, SM-037, SM-039-042, SM-048-051, SM-081-086 (search/filter); SM-119, SM-143-145 (navigation/expansion); SM-092 (live timer).

---

## Phase 3 — Dependency Injection & Cubit Registration (P2)

Register all missing cubits in `service_locator.dart` and remove cross-feature dependencies.

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T3-01 | FS-013 (missing DI) | Register `QuickInvoiceCubit`, `EditInvoiceCubit`, `InvoiceDetailCubit`, `DailyReportCubit`, `DailyInvoicesCubit`, `OwnerDashboardCubit`, `HistoricalInvoiceCubit` in `service_locator.dart`. | Easy | T1-05 |
| T3-02 | FS-006 to FS-009 | Remove cross-feature imports from `AuthCubit`: `customers_repository.dart`, `today_route_controller.dart`, `home_repository.dart`, `notification_repository.dart`. Replace with events/callbacks or a dedicated session manager. | Hard | T1-05, T3-01 |
| T3-03 | FS-010 | Refactor `_clearUserScopedCaches()` in `AuthCubit` — replace direct calls to `sl<HomeRepository>()`, `CustomersRepository.instance.reset()`, `TodayRouteController.instance.reset()`, `NotificationRepository.instance.reset()` with a pub/sub or app-wide reset event. | Hard | T3-02 |
| T3-04 | FS-011, FS-012 | Remove direct dependency on `VehicleStockCubit` and `CustomersRepository.instance` from `QuickInvoiceCubit` — inject via constructor (already partially done) and register in DI. | Medium | T3-01 |
| T3-05 | — | Update all UI widgets that instantiate cubits directly (e.g., `owner_dashboard_screen.dart:28`) to use `BlocProvider.value` with `sl<Cubit>()`. | Easy | T3-01 |

---

## Phase 4 — Colors & Typography Centralization (P3)

Replace hardcoded `Colors.*` and `TextStyle()` with centralized tokens.

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T4-01 | HC-001 to HC-101 | Replace all hardcoded `Colors.white`, `Colors.black`, `Colors.transparent`, `Colors.red`, `Colors.orange`, `Colors.redAccent`, `Colors.white70` with `context.colors` tokens or `AppColors` constants. ~100 occurrences across ~40 files. | Easy | — |
| T4-02 | HC-087, HC-100 | Replace `Colors.red` / `Colors.redAccent` used for delete/danger with `AppColors.deleteRed` (0xFFA11B1B) consistently. | Easy | — |
| T4-03 | TS-001 to TS-029 | Replace hardcoded `TextStyle()` declarations with `AppTextStyles` static getters or `context.colors`-aware `.copyWith()` calls. ~30 occurrences. | Easy | — |
| T4-04 | AppTextStyles | Fix `tajawalMedium16` mismatch: rename to match actual values (`tajawalBold18`) or correct `fontWeight`/`fontSize` to match name. | Easy | — |
| T4-05 | — | Deduplicate `AppColors.errorRed` and `AppColors.statusNotReached` (same hex `0xFFE0473F`) — keep one canonical constant. | Easy | — |

---

## Phase 5 — Performance Improvements (P4/P5)

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T5-01 | PF-001 | Add `const` constructors to `StatelessWidget` subclasses in `main_screen.dart` `_buildPage()` and other large widget trees. | Easy | — |
| T5-02 | PF-002 | Refactor `DailyCollectionsSection` `ListView.separated` with `shrinkWrap` inside `Column` — use `Expanded` + `ListView.builder` or `CustomScrollView`. | Medium | T2-01 |
| T5-03 | PF-003, PF-004 | Debounce search `setState` calls (e.g., `Timer` or `debounce` utility) to prevent rebuild on every keystroke. | Easy | — |
| T5-04 | PF-005 | Split large `quick_invoice` widget files into smaller extracted sub-widgets to reduce rebuild scope. | Medium | — |
| T5-05 | PF-006 | Optimize `EditInvoiceCubit` — use immutable list updates more selectively, or use `List.unmodifiable` where appropriate to avoid unnecessary `List.of()` copies. | Easy | — |
| T5-06 | PF-011 | Add `const` constructors to remaining `StatelessWidget`s across the codebase (audit with `flutter analyze`). | Easy | — |
| T5-07 | — | Verify all `AnimationController`, `StreamSubscription`, `Timer`, and `TextEditingController` instances are disposed in `dispose()` / `close()`. Add missing disposals. | Easy | — |

---

## Phase 6 — Error Handling & UI States (P3)

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T6-01 | EH-010 | Add error UI state to `DailyCollectionsSection` — show error message instead of silently setting `_loading = false`. | Easy | T2-01 |
| T6-02 | EH-011 | Add error message UI to `WeeklyPlanScreen`. | Easy | T2-02 |
| T6-03 | EH-012 | Add error message UI to `RepPerformanceScreen`. | Easy | T2-09 |
| T6-04 | NS-001 to NS-004 | Replace unsafe null assertions (`user!.id`, `as String` casts) with null-safe handling or explicit validation. | Easy | — |
| T6-05 | DB-001 to DB-006 | Review `debugPrint` statements; ensure no sensitive data (tokens, PII) is logged. Keep debug prints behind `kDebugMode`. | Easy | — |

---

## Phase 7 — Architecture Cleanup (P4/P5)

| Task ID | Ref | Task | Complexity | Dependencies |
|---------|-----|------|------------|--------------|
| T7-01 | FS-001 | Remove or consolidate duplicate `vehicle_stock_screen.dart` — keep one canonical location. | Easy | — |
| T7-02 | FS-002 to FS-005 | Move remaining business logic from UI widgets into Cubits/use cases (see Phase 2 tasks). | Medium | T2-01 to T2-10 |
| T7-03 | DC-001 to DC-006 | Run `flutter analyze` to confirm dead code; remove unused files/classes. | Easy | — |
| T7-04 | — | Document RLS (Row Level Security) assumptions for Supabase tables; add migration SQL for RLS policies if missing. | Medium | — |
| T7-05 | — | Add test coverage for repositories and cubits (currently only 5 test files). | Medium | — |

---

## Task Dependency Graph

```
T0-01 (remove .env asset)
  └── T0-02 (secure config mechanism)

T1-05 (register singletons in DI)
  ├── T1-01 (SplashScreen uses AuthCubit)
  ├── T1-02 (DailyCollectionsSection uses Cubit)
  ├── T1-03 (RepEntryScreen uses Cubit/store)
  ├── T1-04 (TodayRouteController DI)
  ├── T3-01 (register missing cubits)
  └── T3-05 (UI uses sl<Cubit>)

T3-01 (register missing cubits)
  ├── T3-05 (UI uses sl<Cubit>)
  └── T3-02 (remove AuthCubit cross-feature deps) [Hard]

T3-02 → T3-03 (refactor _clearUserScopedCaches)

T2-01 (DailyCollectionsCubit) → T5-02 (fix ListView shrinkWrap)
T2-02 to T2-10 (migrate setState to Cubit) → T6-01 to T6-03 (add error UI states)

T4-01 to T4-05 (colors/textstyles) — independent, can start anytime

T5-01, T5-06 (const constructors) — independent
T5-03 (debounce search) — independent
T5-04 (split widgets) — independent

T7-01 (remove duplicate file) — independent
T7-03 (dead code analysis) — independent
T7-04 (RLS documentation) — independent
```

---

## Suggested Execution Order

1. **Week 1:** T0-01, T0-02, T0-03 (security + swallowed exception)
2. **Week 2:** T1-05 (DI registration), T1-06 (error handling), T4-05 (deduplicate colors)
3. **Week 3:** T1-01, T1-02, T1-03, T1-04 (Supabase layer separation)
4. **Week 4:** T2-01 to T2-10 (setState → Cubit migration)
5. **Week 5:** T3-01 to T3-05 (DI & cubit registration), T3-02/T3-03 (AuthCubit boundaries)
6. **Week 6:** T4-01 to T4-04 (colors & typography)
7. **Week 7:** T5-01 to T5-07 (performance)
8. **Week 8:** T6-01 to T6-05 (error UI states), T7-01 to T7-05 (cleanup)

---

**End of REFACTORING_ROADMAP.md**
