# ROADMAP — Finance App (offline-first Flutter)

**Ngày bắt đầu:** Thứ Hai 07/09/2026
**Ngày CV-ready:** Chủ Nhật 21/03/2027 (W28)
**Ngân sách thời gian:** 1–2h/ngày × 5 ngày trong tuần (~7,5h) + cuối tuần flex (0–4h) ≈ **8–11h/tuần**
**Tổng:** ~28 tuần ≈ 250–300h

---

## Luật chơi

Timeline này chỉ hữu ích nếu bạn tin nó. Vài luật để nó không sụp:

1. **Slot cố định.** Chọn 1 khung giờ (vd 21:00–22:30) và bảo vệ nó. Không "làm khi rảnh".
2. **Miss 1 ngày = bỏ luôn, không dồn.** Dồn task là cách nhanh nhất để bỏ cuộc. Tuần nào chỉ làm được 3/5 ngày thì đẩy phần thừa sang **cuối tuần flex**, không đẩy sang tuần sau.
3. **Miss cả tuần → dùng tuần đệm.** Ban đầu có 3 tuần đệm (hai tuần cuối năm + Tết); một tuần đã đốt cho W7 Review + refactor (20/10), còn W17 (tuần nhẹ) và W22. Đốt đệm trước khi kéo dài deadline.
4. **Mỗi ngày phải có ít nhất 1 commit.** Kể cả commit `docs:` hay `test:`. Green streak trên GitHub chính là bằng chứng discipline khi đi phỏng vấn.
5. **Chủ Nhật 15 phút review:** tick checklist tuần, cập nhật mục _Current status_ trong `CLAUDE.md`, ghi 1 dòng "tuần này học được gì".
6. **Không nhảy phase.** Đặc biệt: **không làm OCR trước sync engine**, không polish animation trước migration.
7. **Scope creep → issue, không → code.** Ý tưởng mới ghi vào GitHub Issues với label `later`, đừng làm ngay.

### Ký hiệu

- 🔴 = critical path, không được skip
- 🟡 = quan trọng nhưng có thể rút gọn nếu kẹt
- 🟢 = nice-to-have, cắt được
- 🎄🧧 = tuần lễ/Tết, tải nhẹ có chủ đích
- 🔧 = tuần chèn thêm để review/refactor, không thêm tính năng

> **Số ADR không đặt trước.** Số được cấp tuần tự lúc ADR thật sự được viết, theo `docs/adr/` — các dòng dưới chỉ ghi _tiêu đề_ dự kiến. Ngoại lệ duy nhất là **0001** (_Use Drift_), một lỗ trống cố ý đã ghi trong header ADR-0002. Đặt trước số chính là cách W1 lấy mất slot 0003/0004 vốn dành cho outbox và soft-delete.

---

## Bản đồ tổng thể

| Tuần    | Ngày        | Phase   | Chủ đề                                  |
| ------- | ----------- | ------- | --------------------------------------- |
| W1      | 07–13/09    | P0      | Foundation                              |
| W2–W6   | 14/09–18/10 | P1      | Local-only vertical slice               |
| W7      | 19–25/10    | 🔧      | Review + refactor (chèn 20/10)          |
| W8–W10  | 26/10–15/11 | P2      | Database quality, benchmark, migration  |
| W11–W12 | 16–29/11    | P3      | Backend + Auth                          |
| W13–W16 | 30/11–27/12 | P4      | **Sync V1** ← milestone quan trọng nhất |
| W17     | 28/12–03/01 | 🎄      | Diagnostics, tuần nhẹ                   |
| W18–W21 | 04/01–31/01 | P5      | Sync robustness                         |
| W22     | 01–07/02    | 🧧      | Đệm Tết                                 |
| W23     | 08–14/02    | P7      | Security                                |
| W24–W26 | 15/02–07/03 | P6      | Budget / Analytics / Search             |
| W27–W28 | 08–21/03    | P10     | Polish + release + case study           |
| W29+    | từ 22/03    | mở rộng | OCR, Recurring, NestJS backend          |

---

# PHASE 0 — Foundation

## W1 · 07–13/09/2026 🔴

**Mục tiêu:** repo chạy được, CI xanh, DI + router + theme + error abstraction xong. Chưa có feature nào.

| Ngày           | Task (1–2h)                                                                                                                                                                                                                                                                                                                                                                                                          | Trạng thái                                                                                                                                                                                                                          |
| -------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2             | `flutter create`, pin Flutter/Dart SDK vào `.fvmrc`, set package name, tạo repo GitHub, push commit đầu                                                                                                                                                                                                                                                                                                              | ✅ Done                                                                                                                                                                                                                             |
| T3             | `analysis_options.yaml` strict (very_good_analysis hoặc custom), `dart format` hook, tạo `docs/` + copy blueprint vào `docs/blueprint.md`, copy `CLAUDE.md`                                                                                                                                                                                                                                                          | ✅ Done — `very_good_analysis` 10.0.0 + override, `.githooks/pre-commit` (format + analyze)                                                                                                                                         |
| T4             | GitHub Actions: format → analyze → test. Bật branch protection cho `main`                                                                                                                                                                                                                                                                                                                                            | ✅ CI xong — `.github/workflows/ci.yml`; branch protection phải bật tay (checklist ở README §CI)                                                                                                                                    |
| T5             | `get_it` setup: `configureCoreDependencies()`, đăng ký `Clock`, `UuidGenerator`, `Logger` (3 abstraction này sẽ cứu bạn ở phần test sync)                                                                                                                                                                                                                                                                            | ✅ Done — `lib/app/di/injector.dart` + `bootstrap.dart`; v7 monotonic counter (ADR-0002), redaction bắt buộc trong `GPAppLogger.log`; prefix `GP` cho core type (CLAUDE.md §3)                                                      |
| T6             | `go_router` shell + 5 route rỗng (`/home`, `/accounts`, `/transactions`, `/budgets`, `/settings`), bottom nav                                                                                                                                                                                                                                                                                                        | ✅ Done — `StatefulShellRoute.indexedStack` (ADR-0003), `lib/app/router/`; `go_router` **17.2.3** chứ không phải 18.0.1 (18.x cần Dart ≥3.12, ta pin 3.9.2); `/home` nằm ở feature mới `dashboard/`                                 |
| Cuối tuần flex | `sealed class Failure` (Appendix B của blueprint, **trừ** `ValidationFailure(this.message)` — ADR-0004 bác: Failure mang type, message do presentation map sang `l10n.error.*`), theme + design tokens, ADR-0001 draft, **bật branch protection cho `dev`** (nợ T4 — `main` đã bật; `dev` là staging cut build AB-test nên phải require PR + check `format → analyze → test`, chặn force-push, theo `CLAUDE.md` §10) | ✅ 4/4 — `GPFailure` (ADR-0004 shape, no `message`), theme + design tokens (ADR-0005, palette Claude/Anthropic, port từ `ngh09_ui_kit@dev`), ADR-0001 draft xong, branch protection cho `dev` đã bật (14/09 — trễ 1 ngày so với W1) |
| Ngoài kế hoạch | Chốt app name **Pockit** + cài app icon (android adaptive/themed + ios), lưu SVG master & spec vào `docs/design/app-icon/`                                                                                                                                                                                                                                                                                           | ✅ Done                                                                                                                                                                                                                             |
| Ngoài kế hoạch | **Localization EN/VI** — `core/localization/` viết tay (ADR-0004), `flutter_localizations`, language picker trong Settings. Làm sớm vì `Failure` (W1 flex), seed category (W3 T5) và `Money` (W3) đều bake sẵn câu trả lời nếu không chốt trước                                                                                                                                                                      | ✅ Done                                                                                                                                                                                                                             |

### Chốt hạ tầng T2 (06/09/2026)

| Hạng mục                              | Giá trị                                                                        |
| ------------------------------------- | ------------------------------------------------------------------------------ |
| Flutter SDK                           | `3.35.6` (stable, Dart 3.9.2) — pin trong `.fvmrc`, `.fvm/` đã gitignore       |
| Dart SDK constraint                   | `^3.9.2` (`pubspec.yaml`)                                                      |
| App display name                      | **Pockit** (`android:label`, `CFBundleDisplayName`, `CFBundleName`)            |
| App icon                              | android (adaptive + monochrome, 5 density) + ios (15 size, đã flatten alpha)   |
| Nguồn icon                            | `docs/design/app-icon/` — SVG master + spec; input regenerate ở `assets/icon/` |
| Package name (pubspec)                | `ghpockit`                                                                     |
| Android `namespace` / `applicationId` | `com.nggiahuy.ghpockit`                                                        |
| iOS `PRODUCT_BUNDLE_IDENTIFIER`       | `com.nggiahuy.ghpockit`                                                        |
| GitHub repo                           | `nggiahuy09/gh-pockit` (branch làm việc: `dev`)                                |

**Lệnh hằng ngày:** dùng `fvm flutter …` / `fvm dart …` để đảm bảo đúng version đã pin.

**Tên vs id:** display name là **Pockit** (ngắn, không bị launcher cắt, khớp metaphor cái túi trong icon).
Bundle id / repo giữ `com.nggiahuy.ghpockit` / `gh-pockit` — hai thứ này không cần trùng display name,
đổi id về sau tốn công mà không được gì.

**Deliverable:** app chạy, bottom nav hoạt động, CI badge xanh trong README.
**Done khi:** `flutter analyze` = 0 issue, CI xanh, có ≥5 commit.
**Soundbite:** _"Tôi bắt đầu bằng CI và error model, không bằng login screen."_

---

# PHASE 1 — Local-only vertical slice

> Không backend. Mục tiêu cuối phase: app dùng được hoàn chỉnh offline.

## W2 · 14–20/09 🔴 Drift + Account

| Ngày | Task                                                                                                                                                            | Trạng thái                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| ---- | --------------------------------------------------------------------------------------------------------------------------------------------------------------- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Cài `drift` + `drift_flutter`, tạo `AppDatabase`, chạy được query đầu tiên. **Lưu ý:** không thêm `sqlite3_flutter_libs` theo tutorial cũ                       | ✅ Done — `GPAppDatabase` + `settings`, `schemaVersion` 1, baseline dump `drift_schema_v1.json`. `drift` phải là 2.31.0 / `drift_flutter` 0.2.8 chứ không phải 2.34.x / 0.3.x (cần Dart ≥3.10, ta pin 3.9.2) — CLAUDE.md §5 đã ghi                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| T3   | Drift table `accounts` đủ cột sync-ready (`id, owner_id, name, type, currency_code, initial_balance, is_archived, created_at, updated_at, version, deleted_at`) | ✅ Done — `features/accounts/data/tables/accounts_table.dart`, `schemaVersion` 2 + migration v1→v2 thật (không dùng ngoại lệ wipe của golden rule 7) + 4 migration test trên fixture v1, 8 test cho bảng. ADR-0001 chốt `owner_id` = sentinel `localOwnerId`, NOT NULL                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| T4   | `AccountDao`: insert / update / `watchAccounts()` / `archive()`                                                                                                 | ✅ Done — `features/accounts/data/daos/`, 12 test. Viết theo `docs/patterns/local-storage-with-drift.md` §6.2: DAO chỉ có SQL + row, **không** clock/uuid/policy — `now` là tham số bắt buộc, write nhận companion do mapper dựng. `watchAccounts(ownerId)` **bắt buộc scope theo owner** (index `(owner_id, is_archived)` mới seek được, và W11 mới không lộ row chéo tài khoản) và **ẩn archived mặc định** → có thêm `unarchive()`. `updateAccount` guard `baseVersion`, trả số row (0 = conflict, §7); `version` là của server, client không bao giờ bump                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| T5   | Domain: `Account` entity, `AccountType` enum, `AccountRepository` interface                                                                                     | ✅ Done — `features/accounts/domain/`, 47 test (suite: 213). Quyết định lớn nhất là **ADR-0006**: repository trả `GPResult<T>` (`GPOk`/`GPErr`, tự viết trong `core/error/`, không thêm `dartz`/`fpdart`) chứ không throw — vì write hỏng là **im lặng** (stream không re-emit), nên quên `try/catch` = user bấm Save mà không thấy gì. Ranh giới: outcome user tạo ra → return type; bug → throw `Error`. **`Money` kéo sớm từ W3 T2** vào `core/money/`, không prefix (§3 liệt `Money` ở cột unprefixed) — `MoneyFormatter` + `CurrencyCode` catalog vẫn ở W3 T4. `GPValidationFailure` giờ mang `GPValidationCode`, bỏ string `error.validation` chung → user đọc đúng field sai thay vì "kiểm tra lại thông tin". Entity **không** mang `ownerId`/`deletedAt` (repo + DAO lo), **có** `version` vì §7 làm conflict thành outcome user nhìn thấy. Read là `Stream`, write là `Future<GPResult>`                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                   |
| T6   | `AccountRepositoryImpl` + `AccountMapper` (row ↔ entity). Test mapper                                                                                           | ✅ Done — `data/mapper/` + `data/repositories/`, 62 test mới (suite: 275). **Mapper**: mọi lỗi parse row đều thành `GPDatabaseFailure`, kể cả khi row vi phạm domain rule — user đang **đọc danh sách** chứ không gõ, nói "Tên tài khoản không được để trống" là nói về một ô input không có trên màn hình. Thêm `Money.fromStorage` (trả `null`) để mapper **không phải catch `Error`**. **Repo**: `updateAccount` phân biệt 3 tình huống của `written == 0` bằng `findById` **bên trong transaction** → thêm `GPNotFoundFailure` (conflict mời reload, not-found thì đóng màn hình — hai câu khác nhau). `watchAccounts` gặp 1 row hỏng thì **fail cả list**, không skip — số dư thiếu một tài khoản mà không báo tệ hơn một error state; error channel luôn mang `GPFailure`. DAO thêm `watchAccount` + `softDelete`. DI: `configureAccountsDependencies`, đúng **một** `AccountDao`. **Sửa lại API T5**: `AccountEntity.update()` bỏ tham số `updatedAt` (mọi caller truyền một giá trị rồi repo vứt đi) → thêm `stampedAt()`; nhờ vậy repo hết nhánh validate chết. **Soi lại sau khi viết xong**: mapper trả `AccountMapping` (sealed) kèm `AccountMapperReason` — user vẫn chỉ thấy **một** câu, nhưng log phân biệt được 3 bug để P7 khỏi gộp thành 1 cụm; thêm `ThrowingAccountDao` vì SQL thật không lỗi theo yêu cầu được — giờ đủ cả 3 `catch` site + test **`Error` không bị nuốt**. Nợ đã ghi trong ADR-0006: row hỏng chưa có đường chữa (quarantine) |
| Flex | ADR-0001 _Use Drift as local source of truth_. Repository test với in-memory DB                                                                                 | ✅ ADR-0001 **Accepted** (T4) — `create → watchAccounts emit` pass. Repository test thật **xong ở T6**: 25 test trên in-memory Drift, không mock DAO — mock chỉ khẳng định repo gọi đúng hàm, cái đáng khẳng định là thứ user thấy (conflict bị từ chối, row xoá biến khỏi stream), và cái đó cần SQL thật                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Flex | Nợ từ W1: bảng `settings` local-only + `GPDriftLocaleStore` thay `GPInMemoryLocaleStore` (ADR-0004). Chưa làm = ngôn ngữ user chọn không sống qua restart       | ✅ Done (T4) — `core/localization/drift_locale_store.dart`, 9 test, đổi đúng 1 dòng trong `injector.dart` như ADR-0004 hứa. Code lạ đọc ra `null` (= theo máy) chứ không fallback `en`. `bootstrap()` giờ mở DB trước frame đầu → lỗi storage **không được thoát ra**: read hỏng = coi như chưa chọn, write hỏng = log `error`, cả hai không giết app (ADR-0004 amend)                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |

**Done khi:** test `create → watchAccounts emit` pass.

## W3 · 21–27/09 🔴 Money + Category

| Ngày | Task                                                                                                                                                                                                        | Trạng thái                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| ---- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | `Money` value object: `minorUnits` + `currencyCode`, `add/subtract/compare`                                                                                                                                 | ✅ Done — kéo sớm vào **W2 T5**, `core/money/money.dart`. `minorUnits` + `currencyCode`, `+` / `-` / unary `-` / `abs()`, `Comparable` + 4 toán tử so sánh, `==` theo value (0 VND ≠ 0 USD). Ngoài phạm vi T2: `Money.zero`, `Money.fromStorage` (trả `null` thay vì throw, cho row đọc từ SQLite), validate shape `^[A-Z]{3}$` (membership ISO-4217 là việc của catalog ở T4), `MoneyCurrencyMismatchError` là `Error` chứ không phải `Exception` — ADR-0006                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                 |
| T3   | Test `Money` kỹ: cộng khác currency phải throw, format VND vs USD, số âm, số lớn                                                                                                                            | ✅ Done — 24 test (19 từ W2 T5 + group `magnitude`). Phần **số lớn** chốt theo **option A: test + document, không guard**. Lý do không guard: trần 64-bit là 9.2 quintillion VND (exponent 0) — quá tổng lượng tiền mặt VND đang tồn tại; thêm một nhánh check vào mọi phép `+` để giữ một bound không ai chạm tới, mà vẫn **không** phủ được đường thật sự tràn được là `SUM()` của W4 chạy trong SQLite (INTEGER cũng 64-bit, tràn độc lập) → an toàn giả. 4 hành vi được pin lại thay vì để tự khám phá: giữ đúng ở 2^53+1 (số nguyên đầu tiên `double` không biểu diễn nổi — golden rule 2 gói trong 1 assert), `fromStorage` round-trip nguyên dải INTEGER, `+` quá trần **wrap âm im lặng** (test này là nơi phải tranh luận nếu sau muốn đổi sang throw), và `-minInt == minInt` nên `abs()` của floor vẫn âm. Dartdoc `Money` có section "The range is 64-bit, and it wraps". "Format VND vs USD" thuộc T4, không phải T3                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                             |
| T4   | `MoneyFormatter` dùng `intl` (promote từ transitive lên direct dep, pin cứng); format **và parse** theo locale đang bật — `1.234,56` vs `1,234.56`; `CurrencyCode` catalog (VND exponent 0, USD exponent 2) | ✅ Done — `core/money/currency_code.dart` + `core/money/money_formatter.dart`, 26 test (suite: 306). Đặt tên lệch ROADMAP một chỗ: **`GPMoneyFormatter`** chứ không `MoneyFormatter` — §3 nói core/ thì prefix, `Money`/`CurrencyCode` là ngoại lệ vì chúng là domain value; formatter thì cần locale + thư viện format, `domain/` không đụng tới, nên nó là infrastructure. Chính bảng §3 đã chia y vậy: `GPMoneyText` có prefix, `Money` không. **Quyết định kỹ thuật chính: không `double` nào chạm vào số tiền trên đường ra màn hình.** `NumberFormat.currency().format()` nhận `num`, dùng đúng ý nó nghĩa là tính `minorUnits / 100` — ở $12.34 không ai thấy, ở 2^53 minor units thì số in ra không còn là số trong row. Nên tách `~/` và `remainder`, chỉ đưa **phần nguyên (int chính xác)** cho `intl`, phần thập phân nối tay bằng `DECIMAL_SEP`. Ký hiệu đặt trước hay sau là việc của **locale** chứ không phải của currency (`₫1,500,000` vs `1.500.000 ₫`), và vị trí đó **hỏi `intl`** bằng cách format số 0 rồi cắt hai bên, không hardcode. Dấu trừ luôn nằm ngoài ký hiệu (`-$12.34`), và `-5` USD vẫn ra `-$0.05` dù phần nguyên là 0. Currency lạ (row từ bản mới hơn — `Money.fromStorage` chỉ check shape) **không throw**: in exponent 0 + mã gốc, vì format chạy trong `build()`. `parse` trả `Money?`, strip symbol/khoảng trắng/group sep, **strip group chứ không validate** (`1.500.00` là `1.500.000` gõ dở), từ chối khi thừa chữ số thập phân so với exponent (`1.234,56` là USD hợp lệ, VND thì vô nghĩa) hoặc tràn `int`. Mã currency sai thì **throw ngay đầu hàm** — ADR-0006, và check sớm để bug không lúc ẩn lúc hiện theo nội dung field. `intl 0.20.2` pin cứng: `flutter_localizations` của SDK 3.35.6 phụ thuộc đúng version đó, số khác là fail resolve                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| T5   | Drift table `categories` + `CategoryDao` + seed default categories (is_system = true). Tên lưu `name_key` (`category.food`) chứ không lưu text đã dịch, cột `name` do user sửa thì thắng — ADR-0004         | ✅ Done — schema **v3**, `features/categories/` (table + DAO + seeder) + `core/localization/` strings, 55 test (suite: 361). \*\*Quyết định lớn nhất — id của seeded category là `v5` tất định từ `ownerId\|nameKey`, không phải `v7`.** Hai máy của cùng một user seed offline độc lập: id random thì lần sync đầu tiên user thấy 22 category, và lúc đó mỗi bản copy có thể đã dính transaction nên không merge tự động được. Derive id thì hai máy ra cùng primary key, pull ở W14 ghi đè thay vì nhân đôi. Đây là **ngoại lệ có ghi chép của golden rule 4** ("UUID v4/v7") — tinh thần "id sinh ở client, không chờ server" không đổi, `v5`tính local từ dữ liệu client đã có; ghi rõ trong dartdoc`GPUuidGenerator.v5`. Kéo theo: seed **idempotent by construction** (`INSERT OR IGNORE`trên cùng id), chạy mỗi lần mở app, **không resurrect category user đã xóa** (row tombstone vẫn giữ id — với`v7`thì nó sẽ mọc lại), và`insertOrIgnore`chứ không`insertOrReplace`nên rename của user không bị seed ghi đè. **Hai cột tên:**`name_key` (`category.food`, cho row seed) + `name`(user gõ, **thắng** khi có) +`CHECK (name_key IS NOT NULL OR name IS NOT NULL)`— cross-column nên là`customConstraints`chứ không`.check()`. Giữ cả hai thay vì một cột: rename mà đè lên key thì mất luôn dấu vết row đó vốn là default nào. `UNIQUE(owner_id, name_key)`— không cần partial index vì SQLite coi NULL là distinct, nên user tạo bao nhiêu category riêng cũng được (có test). **Seed KHÔNG nằm trong migration**:`onUpgrade`không có owner lẫn clock, và migration ghi row thì sẽ dựng lại đúng những category user đã xóa ở version trước → chạy ở`bootstrap()`. Chuỗi ADR-0004 khép kín: thêm 1 `DefaultCategory`→ switch trong`DefaultCategoryName`thiếu case → không compile → phải thêm getter → cả`GPLocaleEn`và`GPLocaleVi`đều phải dịch. 11 category, EN + VI.`CategoryType`kéo sớm từ T6 (seeder cần gọi tên type), y như`Money`từng kéo vào W2 T5. Test migration thêm cả **v1→v3\*\* — nhánh "máy bỏ lỡ 1 release" mà`if (from < N)` viết ra để phục vụ, trước giờ chưa ai test                                                                                                                                                                                                                                                                        |
| T6   | Domain `Category` + repository + mapper + test                                                                                                                                                              | ✅ Done — `CategoryEntity` + `CategoryRepository` + `CategoryMapper` + `CategoryRepositoryImpl`, 44 test (suite: 405). Khung giống hệt slice `accounts` (đọc là Stream, ghi là `GPResult`, `ownerId` không lên tới domain, row hỏng thì **fail cả list** — quyết lại chứ không chép: cỡ vài chục row là ca accounts, không phải ca 50k của W4 T6). **Phần riêng của category là hai cột tên, và nó được ép bằng _chữ ký hàm_ chứ không bằng check.** `CategoryEntity.update` **không có** tham số `nameKey` lẫn `isSystem`, và `CategoryMapper.toPatch` **không** phát hai cột đó — nên "rename giữ nguyên key" đúng ngay cả khi ai đó tự dựng patch bằng tay; provenance không edit đi đâu được. `create` chuẩn hóa `name`: trim → rỗng thành `null` → mới check độ dài, nên `''` và "chưa có tên" là **một** state chứ không phải hai state nhìn giống nhau mà so sánh khác nhau. Cả hai tên cùng null → `categoryNameEmpty` (đúng invariant của CHECK, nhưng nói ở chỗ user đọc được). Thêm `clearName: true` vì `name: null` đã mang nghĩa "đừng đụng" — không có nó thì thao tác "trả tên về mặc định" của system category là **không diễn đạt được**; `toPatch` ghi `Value(null)` thật nên cột về NULL chứ không phải bị bỏ qua. Entity **cố tình không tự resolve được tên**: cần `GPLocaleBase` thì domain phải import thứ nó không được import (§3), và tên là field thì đổi ngôn ngữ sẽ làm **mọi** category compare khác nhau → rebuild cả list. Resolver nằm ở presentation, thêm `CategoryEntity.displayNameIn(l10n)`. 2 `GPValidationCode` mới → 2 getter EN + VI + 2 case trong `failure_message`, và thêm vào `allFailures` để test "không code nào dùng ké message của code khác" phủ luôn. `createCategory` mint `v7` chứ không `v5`: category user tự tạo không có gì để derive, mà mượn scheme của seeder thì hai category trùng tên sẽ đụng id. `CategoryRepository` bind vào DI                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| Flex | ADR _Store money as integer minor units_. UI list accounts thô (chưa cần đẹp)                                                                                                                               | ✅ Done — **ADR-0007** (`docs/adr/0007-store-money-as-integer-minor-units.md`; số tuần tự trùng luôn slot Appendix E đặt sẵn). Viết sau khi code đã chạy nên mọi câu đều đối chiếu được với `core/money/`; phần đáng giá nhất là **những gì nó ràng buộc các tuần sau**: W8 chỉ dùng `sum()` — Drift `sum()` trên cột int là `Expression<int>`, còn `total()`/`avg()` là `Expression<double>`; SQLite `SUM()` tràn thì báo `integer overflow`, `TOTAL()` thì âm thầm trả float — W11 cột tiền phải là `bigint` (`integer` 32-bit trần 2,1 tỷ ₫, chưa bằng một căn hộ), DTO P4 đọc amount là `int`, số lẻ là payload hỏng chứ không làm tròn. Grep lại: mọi `double` còn trong `lib/` là kích thước layout / typography → **"Done khi" của W3 đạt**. **UI list accounts thô**: `AccountsPage` là `StreamBuilder` trên `watchAccounts()`, subscribe **một lần trong `State`** chứ không trong `build()` (đổi ngôn ngữ không re-subscribe). **Không BLoC**: `flutter_bloc` chưa là dependency và người dùng đầu tiên là W5 — kéo sớm để bọc đúng một stream là lý do quá nhỏ. Repository vào qua **constructor**, route builder trong `app_router.dart` mới gọi `getIt` → page pump được mà không cần DI. Mỗi dòng: tên + nhãn loại (`AccountTypeLabel`, switch exhaustive y như `DefaultCategoryName`) + **số dư ban đầu** qua `GPMoneyFormatter` (W6 T6 thay bằng balance thật). Đủ loading / empty / error; error không có retry (query y hệt thì lỗi y hệt, stream còn sống nên tự hồi); lỗi không phải `GPFailure` thì **rethrow** — bug không đội lốt câu thông báo (ADR-0006). 10 test mới (suite: 415), widget test chạy trên **repository thật + in-memory Drift** với `closeStreamsSynchronously: true` (không có thì timer của drift làm fail widget test), gồm "tạo account sau khi trang đã mở → tự hiện, không refresh". `localizedHarness` thêm `GPAppTheme.light()`, router test đăng ký `FakeAccountRepository` vào global `getIt`. Chưa chạy được trên simulator (`pod install` lỗi CDN) — layout soát bằng test renderer cỡ iPhone. **Phát hiện, tách task riêng**: stream của cả hai repository chỉ map lỗi mapper sang `GPFailure`, exception từ chính query Drift đi thẳng ra ngoài — trái hợp đồng interface; font Inter bundle là subset Latin 231 codepoint, **thiếu ă/đ/ơ/ư và ₫** → ✅ **ADR-0008**: subset Latin + tiếng Việt, có test chặn tái phát |

**Done khi:** không còn `double` nào liên quan tới tiền trong codebase.

## W4 · 28/09–04/10 🔴 Transaction core

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         | Trạng thái                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                          |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Domain `TransactionEntity` + `TransactionType` (expense/income/transfer) + rule nội bộ entity (ADR-0009): amount > 0; transfer bắt buộc `destination_account_id` khác `account_id`; transfer không mang category, non-transfer không mang destination (chuẩn hoá, không từ chối); note có giới hạn độ dài. `GPValidationCode` mới + EN/VI. **Kèm nợ W1–W3** — bảng _W4 T2_ dưới                                                                                                                              | ✅ Done (27/09, sớm một ngày) — `features/transactions/domain/entities/`: `TransactionType` (storage value viết tay; `'transfer'` là literal mà CHECK của T3 dùng) + `TransactionEntity` (create / update / stampedAt theo khuôn `AccountEntity`). Rule nội bộ: amount > 0; transfer bắt buộc destination khác account; **category của transfer và destination của non-transfer bị bỏ chứ không bị từ chối** — đó là thứ form để lại khi đổi type, nên `update(type: …)` đổi type trong một lần gọi; note trim → rỗng thành null → tối đa 500 code unit. Entity **không** kiểm currency theo account hay category type — việc của repository và use case (ADR-0010), có test ghim ranh giới đó. 4 `GPValidationCode` mới + EN/VI + `failure_message` + `allFailures`; test "copy không chứa số giới hạn" giờ đọc giới hạn từ entity thay vì gõ tay `100`. `syncStatus` chưa lên entity (ADR-0009). 34 test mới, suite 463 pass; format + analyze sạch                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| T3   | Drift table `transactions` + CHECK / FK / 4 index + migration v3→v4 + dump + test (v3→v4, v2→v4, v1→v4) — spec ở _W4 T3_ dưới (ADR-0009)                                                                                                                                                                                                                                                                                                                                                                     | ✅ Done (27/09) — `features/transactions/data/tables/transactions_table.dart`, schema **v4**. `CREATE TABLE` đúng spec: CHECK trên `amount_minor` / `currency_code` + 3 CHECK liên cột, 3 FK, không default, không CHECK bộ giá trị. Ba điểm spec chưa nói, chốt trong lúc làm và ghi vào ADR-0009: **FK kiểm ngay, không `DEFERRABLE`** — deferral chỉ giúp trong một page pull, lại dời lỗi sang COMMIT nơi không biết row nào, mà đổi sau là rebuild; **index tăng dần**, SQLite quét ngược cho `DESC`; **index không partial** (`WHERE deleted_at IS NULL`) — query quên điều kiện là full scan im lặng, còn đổi index chỉ là drop + create nên để W9 đo. `@ReferenceName` cho hai FK cùng trỏ `accounts` (không có thì drift cảnh báo ở mỗi lần build). Migration `if (from < 4)` đứng sau v2/v3 vì FK; dump v4 + generate. 21 test bảng (mỗi CHECK, mỗi FK, parent đã soft-delete vẫn qua FK, không default, bộ giá trị tự do, `EXPLAIN QUERY PLAN` cho 4 index không có `TEMP B-TREE`) + 5 test migration (shape v3→v4, data v3 còn nguyên, 4 index trên đường upgrade, FK sống với row có từ trước v4, v2→v4 và v1→v4); suite 489 pass. **Chạy thật:** cài đè lên DB v3 trên emulator `Pixel_10` → `user_version` 4, 11 category và lựa chọn ngôn ngữ còn nguyên, app không lỗi. **Phát hiện cho T5:** lọc account cả hai phía transfer (`OR`) → `MULTI-INDEX OR` + `TEMP B-TREE FOR ORDER BY`, tức sort cả lịch sử account |
| T4   | `TransactionQuery`: account khớp cả hai phía transfer, category, type, khoảng `[from, to)` bằng instant, `limit` (không offset). Interface `TransactionRepository`: `watchTransactions` trả snapshot = row đọc được + số row query trả về + số row không đọc được (ADR-0011)                                                                                                                                                                                                                                 | ✅ Done (27/09) — `domain/entities/transaction_query.dart`, `transaction_list_snapshot.dart`, `domain/repositories/transaction_repository.dart`. **`TransactionQuery`**: factory chuẩn hoá (set được copy thành unmodifiable, set rỗng → `null` = không lọc, instant → UTC), throw `ArgumentError` khi `limit <= 0` hoặc `from > to` (bug của người gọi, ADR-0006), `withLimit` cho "load more"; equality so set không theo thứ tự bằng `Object.hashAllUnordered` — không thêm `package:collection`. Lọc "đủ mọi type" **không** bằng "không lọc": hôm nay trả cùng row, ngày có type thứ tư thì khác. **`TransactionListSnapshot`**: list unmodifiable + `unreadableCount` + `hasMore` (repository tính trên số row thô); `rowCount` suy ra. **`TransactionRepository`**: 5 method, doc liệt kê failure từng method, kể cả `category_id` không tồn tại → FK → `GPDatabaseFailure` (category còn sống và đúng loại là việc của use case, ADR-0010). Interface chưa có impl nên chưa test — T6 test qua impl thật. ADR-0011 ghi tên snapshot và các chốt của query. 20 test mới, suite 509 pass                                                                                                                                                                                                                                                                                                                                      |
| T5   | `TransactionDao`: insert / update (guard `baseVersion`) / soft-delete / `findById` (kể cả tombstone) / `watchTransaction(id)` / `watchTransactions(...)` nhận tham số primitive (DAO không import domain), order `occurred_at DESC, id DESC`; mọi write set `sync_status = 'pending'` — lọc account hai phía bằng `OR` phải sort cả lịch sử account (plan đo ở T3); cân nhắc `UNION ALL` hai nhánh, mỗi nhánh đọc theo index: CHECK `destination_account_id <> account_id` bảo đảm hai nhánh không trùng row | ✅ Done (27/09) — `data/daos/transaction_dao.dart` (+ `.g.dart`), `@DriftAccessor(tables: [TransactionsTable, AccountsTable])`. Đúng spec, thêm một chỗ: `liveAccountCurrency` nhận cả `ownerId` — ADR-0010 đòi account phải là của owner, FK chỉ chứng minh row tồn tại. `pendingSyncStatus` là hằng duy nhất của `'pending'`; insert / update / softDelete đều đóng dấu đè lên companion. `selectTransactions` (`@visibleForTesting`) là đúng statement mà `watchTransactions` watch, nên test plan chạy trên SQL thật (`constructQuery()`). **Đo lại plan lọc account hai phía trên SQL thật (có owner):** SQLite đi theo index owner rồi lọc — không sort như lần đo ở T3 (không có owner), nhưng account ít giao dịch phải đọc lùi xa. Lựa chọn theo chi phí có thể khác giữa các bản SQLite, nên test chấp nhận cả hai plan đã biết và cấm `SCAN`; ADR-0009 và dartdoc đã sửa theo. 26 test mới, suite 535 pass                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                               |
| T6   | `TransactionRepositoryImpl` + mapper + repository test. Account chưa xoá + currency khớp account kiểm **trong** `transaction {}` (ADR-0010); row hỏng vào snapshot, không fail cả list (ADR-0011) — quyết lại chính sách W2 T6 chứ không chép                                                                                                                                                                                                                                                                | ✅ Done (30/09) — `data/mapper/transaction_mapper.dart`, `data/repositories/transaction_repository_impl.dart`, `configureTransactionsDependencies` (gọi trong `bootstrap()`). **Mapper**: sealed `TransactionMapping` + `TransactionMapperReason` (`unknownType` / `malformedCurrencyCode` / `brokenDomainRule`); `toPatch` ghi `Value(null)` cho reference trống, nên đổi transfer ↔ expense xoá được giá trị cũ mà CHECK không chặn. **Repository**: rule của entity chạy trước, chưa đụng DB; hai rule account (còn sống + là của owner, cùng currency) chạy **trong** `transaction {}` và **trước** guard version; update ghi 0 row → `findById` phân biệt conflict / not-found; delete không kiểm account (xoá được cả khi account đã xoá). List: row hỏng vào `unreadableCount`, `hasMore` đếm row thô, log mỗi row hỏng **một lần mỗi stream** (có test: 3 emission, 1 dòng log). Hai code mới `transactionCurrencyMismatch`, `transactionTransferCurrenciesDiffer` + EN/VI. ADR-0010 / ADR-0011 ghi các chốt. 46 test mới (mapper 11, repository 33, DI 2), suite 581 pass                                                                                                                                                                                                                                                                                                                                                  |
| Flex | Use case có việc thật (ADR-0010): `CreateTransactionUseCase` / `UpdateTransactionUseCase` (category type khớp transaction type), `DeleteAccountUseCase` (chặn khi còn transaction, gợi ý archive). **Không** viết `DeleteTransactionUseCase` — BLoC gọi thẳng repository                                                                                                                                                                                                                                     | ✅ Done (30/09) — `transactions/domain/usecases/`: `CreateTransactionUseCase`, `UpdateTransactionUseCase` (dùng chung `refusalFromCategory`); `accounts/domain/usecases/`: `DeleteAccountUseCase`; mỗi cái bind DI ở module của feature sở hữu. **Rule category** (ADR-0010 rule 3): category phải còn sống và đúng loại, không thì `GPNotFoundFailure` / code mới `transactionCategoryTypeMismatch` — category không tồn tại giờ ra not-found thay vì `GPDatabaseFailure` của FK; category thừa của transfer không bị xét vì entity bỏ nó. **Update chỉ xét filing mà edit tạo ra** (đổi category, hoặc đổi type mà giữ category): transaction dưới category đã xoá — trạng thái bình thường, vì ADR-0010 cho xoá — vẫn sửa được; edit lệch version đi thẳng xuống repository để ra conflict. **Xoá account**: `TransactionRepository.hasLiveTransactions` (cả hai phía transfer) → code mới `accountHasTransactions`, message gợi ý lưu trữ. **Đo plan**: viết bằng query builder thì SQLite đi index owner và đọc hết lịch sử của owner khi account rỗng — đúng ca được phép xoá; `+owner_id` (raw SQL, câu duy nhất trong DAO) đưa về `MULTI-INDEX OR` trên hai index account, test ghim plan. 37 test mới (DAO 7, repository 3, use case 8 + 11 + 6, DI 2), suite 618 pass                                                                                                                                                     |

### W4 — quyết định chốt trước tuần (27/09)

> Mười sáu câu hỏi từ lần soát W4, chốt theo đề xuất. Nơi ghi chính thức là ADR-0009 / 0010 / 0011 và phần bổ sung ở ADR-0002, ADR-0006; bảng này để
> tra nhanh.

| Q   | Quyết định                                                                                                                                                 | Ghi ở                              |
| --- | ---------------------------------------------------------------------------------------------------------------------------------------------------------- | ---------------------------------- |
| Q1  | `amount_minor` luôn dương, `type` quyết định chiều, `CHECK (amount_minor > 0)` — transfer là 1 row chạm 2 account nên không có dấu nào đúng cho cả hai bên | ADR-0009                           |
| Q2  | Có FK (`account_id`, `destination_account_id` → `accounts`; `category_id` → `categories`), không `ON DELETE`; W15 ghi cha trước con                        | ADR-0009                           |
| Q3  | Index tạo cùng query đầu tiên đọc nó: 4 index của list ở W4 T3; `(sync_status)`, `(updated_at)` đợi P4; W8 T2 thành audit `EXPLAIN QUERY PLAN`             | ADR-0009, CLAUDE.md §6             |
| Q4  | `sync_status` TEXT không CHECK, hai giá trị `pending` / `synced`; W4 chỉ ghi `pending`; chưa đưa lên entity                                                | ADR-0009                           |
| Q5  | Thứ tự tuần theo CLAUDE.md §13: entity (T2) → table (T3) → query + interface (T4) → DAO (T5) → repository impl (T6)                                        | Bảng W4                            |
| Q6  | Row hỏng không fail cả list: stream trả snapshot = row đọc được + số row không đọc được, UI báo nhẹ                                                        | ADR-0011, ADR-0006                 |
| Q7  | Phân trang = một stream, tăng `limit`; không offset; keyset để W26                                                                                         | ADR-0011                           |
| Q8  | Account chưa xoá + currency khớp account → repository, trong `transaction {}`; category type khớp → use case                                               | ADR-0010                           |
| Q9  | `TransactionQuery` nhận instant `[from, to)`; presentation đổi ngày theo giờ máy sang instant                                                              | ADR-0009, ADR-0011                 |
| Q10 | Xoá account còn transaction → chặn, gợi ý archive                                                                                                          | ADR-0010, dartdoc `deleteAccount`  |
| Q11 | `DeleteAccountUseCase` kiểm Q10 qua `TransactionRepository`                                                                                                | ADR-0010                           |
| Q12 | Xoá category còn transaction → cho xoá; transaction giữ `category_id`, đọc thành "Chưa phân loại"                                                          | ADR-0010, dartdoc `deleteCategory` |
| Q13 | Use case chỉ tồn tại khi có rule: Create/Update transaction + DeleteAccount; không có `DeleteTransactionUseCase`                                           | ADR-0010, CLAUDE.md §3             |
| Q14 | Account hiển thị theo thứ tự tạo; sort theo tên hay thứ tự tự chọn là feature sau                                                                          | dartdoc `AccountDao.watchAccounts` |
| Q15 | CI có bước build (debug APK, chưa flavor); flavor làm ở W11 cùng env Supabase                                                                              | `ci.yml`, README, CLAUDE.md §9–§10 |
| Q16 | Id `v5` của category seed ghi vào ADR-0002 (bổ sung) + golden rule 4                                                                                       | ADR-0002, CLAUDE.md §2             |

**Phát sinh khi chốt, còn mở:** currency của account (`AccountEntity.update(initialBalance:)`) và type của category (`CategoryEntity.update(type:)`) đều
sửa được. Sửa một trong hai là làm hỏng mọi transaction đã nằm dưới nó mà không còn write nào để từ chối — chốt trước khi W6 cho sửa account/category
(ADR-0010 _Still open_).

### W4 T2 — nợ từ W1–W3

| Nợ                                                                                     | Nguồn                                                                                                                                                                                           | Trả ở                                | Trạng thái                                                                                                                                                         |
| -------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| Xoá account/category còn transaction: cascade, block hay orphan                        | `AccountRepository.deleteAccount` (W2 T5) và `CategoryRepository.deleteCategory` (W3 T6) ghi rõ "W4's decision"                                                                                 | Chốt ở T2; code ở flex               | ✅ Chốt 27/09 (Q10–Q12) — ADR-0010, hai dartdoc đã sửa; code xong ở flex 30/09 (`DeleteAccountUseCase`)                                                            |
| Sort account để hiển thị                                                               | `AccountDao.watchAccounts`: "sorting for display is W4's problem"; `AccountsPage` vẫn theo thứ tự tạo                                                                                           | Chốt ở T2                            | ✅ Chốt 27/09 (Q14) — giữ thứ tự tạo, sửa dartdoc `AccountDao` + `AccountRepository`                                                                               |
| `GPMoneyText` + role typography cho tiền (`tnum` — subset ADR-0008 đã giữ feature này) | ADR-0005 _Owed_; `typography.dart` hẹn "arrives in W3"                                                                                                                                          | W5 T4 — list tiền đầu tiên           | ✅ 11/10 (W5 Flex) — `core/widgets/money_text.dart`: dấu theo tone, màu `income`/`expense`, `tnum`; style do chỗ dùng truyền vào                                   |
| ADR cho id `v5` của category seed (ngoại lệ golden rule 4)                             | W3 T5 chỉ ghi ở dartdoc + ROADMAP; ADR-0002 chỉ có v7 (entity) + v4 (idempotency key), CLAUDE.md rule 4 vẫn ghi "v4/v7"                                                                         | T2                                   | ✅ 27/09 (Q16) — ADR-0002 bổ sung + golden rule 4                                                                                                                  |
| CI chưa có bước `build`                                                                | `ci.yml` hoãn tới khi có flavor, mà flavor chưa có lịch; lệnh `flutter run --flavor dev --dart-define-from-file=env/dev.json` ở CLAUDE.md §9 hiện không chạy (không có flavor, không có `env/`) | Chốt ở T2                            | ✅ 27/09 (Q15) — bước build + JDK 17, giữ tên job vì đó là required check; `flutter build apk --debug` chạy local 49s; lần chạy CI đầu tiên là ở PR W4             |
| Chưa có ghi nhận app chạy thật từ khi có Drift                                         | W3 flex: iOS `pod install` lỗi CDN; không ghi lần chạy Android nào                                                                                                                              | T2 — máy có sẵn emulator `Pixel_10`  | ✅ 27/09 — debug APK trên emulator `Pixel_10`: Home, Accounts (empty state đọc từ Drift), Settings; tiếng Việt đủ dấu; ngôn ngữ còn nguyên sau force-stop + mở lại |
| Comment trỏ sai tuần                                                                   | Cụm P4: "pull cursor W12 T2" → W14 T2, applier/pull "W13" → W14, "audited at W12 T3" → W15 T3; `TransactionDao (W5 T4)` → W4 T5; `money.dart` "W4's aggregates" → W6 T6/W7                      | T2, một lượt grep                    | ✅ 27/09 — 19 file (11 lib, 8 test). Để nguyên `money.dart` "revisiting at W13": câu đó nói về DTO đầu tiên đọc currency từ wire, có thể đúng là push              |
| Bảng W3 không render trên GitHub                                                       | Dấu `\                                                                                                                                                                                          | ` trong `` `ownerId\                 | nameKey` `` (row T5) tách cell thành 4 cột, lệch với header 3 cột                                                                                                  |
| W10 lỗi thời                                                                           | Dump v1 xong từ W2; v1→v2/v2→v3 và `version`/`deleted_at` đã có; migration test đã chạy trong CI                                                                                                | Viết lại trước W10 (W9 flex)         | ✅ 04/11 — viết lại, xem _W10_                                                                                                                                     |
| Nút đổi theme (`GPThemeModeStore`)                                                     | ADR-0005 _Owed_, chưa tuần nào nhận                                                                                                                                                             | Issue `later`                        | Chờ tạo issue — cần bạn đồng ý đăng lên GitHub                                                                                                                     |
| Row hỏng chưa có đường chữa (quarantine)                                               | ADR-0006                                                                                                                                                                                        | P4/P7 — W4 T6 chỉ quyết policy đọc   | Hẹn P4/P7                                                                                                                                                          |
| "1 dòng học được gì" của W1–W3                                                         | Luật chơi 5; repo chưa có dòng nào                                                                                                                                                              | Tự viết (bỏ qua nếu đã ghi chỗ khác) | Bạn tự viết                                                                                                                                                        |

**Đến hạn trong tuần:** checkpoint tháng 9 vào 30/09 ("Repository của tôi có đang chỉ pass-through không?"). Tuần này đụng codegen, nên theo §10 mở
draft PR sớm.

### W4 T3 — spec bảng `transactions` (ADR-0009)

> Phần lớn mục dưới là cột và constraint. SQLite không `ALTER` được constraint, đổi về sau là rebuild cả bảng (drift `alterTable`) — nên mọi thứ ở đây
> đã chốt trước khi viết.

- [x] Cột theo blueprint §20, **trừ `receipt_id`**: W10 T3 thêm cột này bằng một migration thật trên bảng đã có data. Tên theo §3: `TransactionsTable`,
      `@DataClassName('TransactionRow')`, `tableName => 'transactions'`.
- [x] CHECK: `amount_minor > 0`; `LENGTH(currency_code) = 3` (ADR-0007); `(type = 'transfer') = (destination_account_id IS NOT NULL)`;
      `destination_account_id <> account_id`; `type <> 'transfer' OR category_id IS NULL`. **Không** CHECK vocabulary (`type IN (...)`,
      `sync_status IN (...)`): thêm giá trị về sau là rebuild bảng; mapper từ chối giá trị lạ, giống `accounts.type`.
- [x] FK `account_id`, `destination_account_id` → `accounts(id)`, `category_id` → `categories(id)`, không `ON DELETE` (không có hard delete).
- [x] `sync_status` TEXT NOT NULL; không SQL default ở cột nào, như `accounts`. `occurred_at` là instant, epoch millis UTC.
- [x] 4 index, mỗi cái là `(<owner_id | account_id | destination_account_id | category_id>, occurred_at, id)`; `EXPLAIN QUERY PLAN` trong test chứng minh
      `ORDER BY occurred_at DESC, id DESC LIMIT n` đọc thẳng từ index, không có bước sort.
- [x] `schemaVersion` 4: bước `if (from < 4)` gồm `createTable` **và từng `createIndex`**; dump `drift_schema_v4.json` + generate test schema; test
      v3→v4, v2→v4, v1→v4 và data cũ còn nguyên.
- [x] Test bảng: mỗi CHECK từ chối đúng row sai của nó; FK từ chối `account_id` không tồn tại.

### W4 T4 — spec `TransactionQuery` + `TransactionRepository` (ADR-0011)

> Toàn bộ nằm ở `domain/`: không Drift, không Flutter. Value object đặt cạnh entity và không có hậu tố (CLAUDE.md §3). Năm chỗ đề xuất đã chốt
> 27/09 và ghi vào ADR-0011.

**`TransactionQuery`** — `domain/entities/transaction_query.dart`

- [x] Bộ lọc, tất cả AND với nhau: `accountIds` (khớp **cả hai phía** transfer), `categoryIds`, `types`, `from` / `to` (instant, `[from, to)`). `null` là
      không lọc. `types` là `Set<TransactionType>` chứ không phải một type, để "ẩn transfer" diễn đạt được.
- [x] Set rỗng chuẩn hoá thành `null`, tức không lọc — "không chọn gì = tất cả", như mọi filter chip.
- [x] `limit` bắt buộc, không default: page size là việc của W5. Không offset; "load more" là `withLimit(n)` trên cùng một query.
- [x] Order cố định, không phải tham số: `occurred_at DESC, id DESC`.
- [x] Không có owner, không có "kể cả đã xoá": repository scope owner, DAO lọc tombstone.
- [x] Người gọi dùng sai thì throw `ArgumentError` (ADR-0006: đó là bug): `limit <= 0`, `from > to`. `from == to` hợp lệ — khoảng rỗng. Mốc thời gian
      chuẩn hoá về UTC.
- [x] Value equality — set so sánh không theo thứ tự, hash bằng `Object.hashAllUnordered`, không cần thêm `package:collection` — để W5 bỏ qua query trùng.
- [x] Không có bộ lọc "chưa phân loại": nó dính ADR-0010 (category đã xoá cũng đọc thành chưa phân loại) — để W26.

**`TransactionListSnapshot`** — `domain/entities/transaction_list_snapshot.dart`

- [x] `transactions` (unmodifiable, đúng thứ tự query), `unreadableCount`, `hasMore` (= số row thô bằng `limit`; repository tính). `rowCount` suy ra từ
      `transactions.length + unreadableCount`, không lưu riêng.
- [x] Value equality theo từng phần tử, để `flutter_bloc` bỏ qua lần emit trùng.

**`TransactionRepository`** — `domain/repositories/transaction_repository.dart`

- [x] `watchTransactions(TransactionQuery)` → `Stream<TransactionListSnapshot>`. Row hỏng vào `unreadableCount`; query hỏng → `GPDatabaseFailure` trên
      error channel. Error luôn là `GPFailure`, như `AccountRepository`.
- [x] `watchTransaction(id)` → `Stream<TransactionEntity?>`, null khi đã xoá (màn edit ở W6 T4). Row hỏng → error channel: một row thì không có
      "một phần".
- [x] `createTransaction({type, accountId, destinationAccountId?, categoryId?, amount, occurredAt, note?})` → `GPResult<TransactionEntity>`. Nhận field chứ
      không nhận entity: id và clock nằm sau interface, như `createAccount`.
- [x] `updateTransaction(TransactionEntity)` → `GPResult<TransactionEntity>`, guard `version`.
- [x] `deleteTransaction(id)` → `GPResult<void>`, soft delete, không guard version.
- [x] Doc ghi rõ failure của từng method: `GPValidationFailure` (rule của entity, và currency lệch account — ADR-0010), `GPNotFoundFailure` (account /
      destination không còn), `GPConflictFailure` (chỉ update), `GPDatabaseFailure`.
- [x] `hasLiveTransactions(accountId)` cho `DeleteAccountUseCase` **không** thêm ở T4 — thêm cùng rule ở flex (§12.11).

**Test + doc**

- [x] `transaction_query_test.dart`, `transaction_list_snapshot_test.dart`. Interface chưa có impl nên chưa có gì để test — T6 test qua impl thật trên
      in-memory DB.
- [x] ADR-0011: ghi tên snapshot đã chốt.

### W4 T5 — spec `TransactionDao` (ADR-0009, ADR-0011)

> DAO chỉ nói SQL và row, không giữ policy (khuôn `AccountDao`, pattern doc §6.2): không clock, không uuid, không import domain. DI tạo đúng một instance
> ở T6, không khai báo trong `@DriftDatabase(daos:)`. Mục ghi là chỗ chờ chốt.

**Đọc**

- [x] `watchTransactions(ownerId, {required limit, accountIds, categoryIds, types, fromMillis, toMillis})` → `Stream<List<TransactionRow>>`. Tham số
      primitive: `types` là storage value (`Set<String>`), mốc thời gian là epoch millis — repository map `TransactionQuery` sang. Luôn lọc `owner_id` và
      `deleted_at IS NULL`; order `occurred_at DESC, id DESC`; `LIMIT`. `null` là không lọc.
- [x] Set rỗng theo đúng nghĩa SQL — `IN ()` không khớp row nào. Domain không bao giờ gửi set rỗng (`TransactionQuery` đã chuẩn hoá), nên DAO
      không cần đoán thay.
- [x] Lọc account **cả hai phía**: `account_id IN (…) OR destination_account_id IN (…)`. Plan đo ở T3 (không có điều kiện owner) là sort cả lịch sử
      account; đo lại trên SQL thật của DAO (có owner) thì SQLite đi theo index owner rồi lọc — không sort, nhưng account ít giao dịch phải đọc lùi xa.
      Giữ `OR`; `UNION ALL` hai nhánh để W9 làm nếu số đo cần — đó cũng là "before" thật cho soundbite của W9.
- [x] `watchTransaction(ownerId, id)` → `Stream<TransactionRow?>`, null khi đã xoá hoặc không có.
- [x] `findById(id)` → `Future<TransactionRow?>`, **kể cả tombstone**: `updateTransaction` ở T6 cần nó để phân biệt conflict với not-found, applier ở
      W15 cần nó để đối chiếu.
- [x] `liveAccountCurrency(ownerId, accountId)` → `Future<String?>`: currency của account còn sống và là của owner (archived vẫn tính), null nếu không có,
      đã xoá, hoặc của owner khác.
      Đây là chỗ duy nhất data layer của transactions đọc `accounts` (ADR-0010); T6 gọi nó trong `transaction {}` cho cả account lẫn destination.

**Ghi** — `now` là tham số bắt buộc, như `AccountDao`

- [x] `insertTransaction(companion)`; `updateTransaction(id, {baseVersion, patch, now})` → số row (0 = version cũ, tombstone hoặc không có);
      `softDelete(id, {now})` → số row. Update không đụng `version` (của server); update lẫn softDelete đều không sửa tombstone.
- [x] **DAO đóng dấu `sync_status = 'pending'` trên mọi write local**, đè lên giá trị trong companion — như `updateAccount` tự đóng `updated_at`
      . Hằng `'pending'` nằm ở DAO; mapper ở T6 truyền đúng hằng đó chỉ vì `.insert` bắt buộc có giá trị. `synced` do sync engine ghi ở W14,
      qua đường khác.

**Test** — in-memory DB, SQL thật, không mock

- [x] Scope theo owner, bỏ tombstone, order (kể cả hai row trùng `occurred_at`), `LIMIT`, từng bộ lọc (transfer vào khớp qua `destination_account_id`,
      `from` gồm, `to` không gồm), các bộ lọc AND với nhau, stream re-emit khi có insert / update / delete.
- [x] `watchTransaction` → null sau soft delete; `findById` vẫn thấy tombstone.
- [x] Mọi write đóng `pending`; update có guard version, không sửa tombstone, không đụng `version`; softDelete lần hai trả 0.
- [x] `liveAccountCurrency`: account sống hoặc archived → code; đã xoá hoặc không có → null.
- [x] Test plan chạy trên **đúng SQL của DAO** — qua `constructQuery()` của `selectTransactions` (`@visibleForTesting`) — chứ không chép tay câu SQL:
      query theo owner và theo khoảng thời gian không có `TEMP B-TREE`; query account hai phía không bao giờ `SCAN`, và chấp nhận một trong hai plan đã
      biết — lựa chọn theo chi phí, có thể khác giữa SQLite local và CI — cho tới W9.

### W4 T6 — spec `TransactionMapper` + `TransactionRepositoryImpl` (ADR-0010, ADR-0011)

> Khuôn `AccountMapper` / `AccountRepositoryImpl`: repository giữ policy (id, clock, owner, mapping, rule), DAO chỉ có SQL. Bốn chỗ đề xuất đã chốt
> 30/09 và ghi vào ADR-0010 / ADR-0011.

**`TransactionMapper`** — `data/mapper/transaction_mapper.dart`

- [x] `toEntity(row)` → sealed `TransactionMapping`: `MappedTransaction` hoặc `UnmappableTransactionRow(reason)`, với `TransactionMapperReason` là
      `unknownType` / `malformedCurrencyCode` / `brokenDomainRule`. User luôn thấy một câu (`GPDatabaseFailure`), log thấy reason — như `AccountMapper`.
- [x] `toInsert(entity, ownerId:)`: `.insert` đủ cột, `syncStatus: TransactionDao.pendingSyncStatus`. `toPatch(entity)`: chỉ những cột user sửa được —
      type, account, destination, category, amount + currency, `occurred_at`, note. Không có id, owner, `created_at`, version, `deleted_at`, `sync_status`.

**`TransactionRepositoryImpl`** — `data/repositories/transaction_repository_impl.dart`

- [x] `watchTransactions(query)`: chuyển `TransactionQuery` sang tham số DAO (`types` → storage value, `from` / `to` → millis). Mỗi emission thành một
      `TransactionListSnapshot`: row map được vào list, row bị từ chối cộng vào `unreadableCount`, `hasMore = rows.length == query.limit` (đếm row thô).
      Query lỗi: `Exception` → log + `GPDatabaseFailure`, `Error` → chuyển nguyên, theo khuôn `_reportQueryError` của accounts.
- [x] Row bị từ chối được log **một lần cho mỗi row trong một subscription**. List live chạy lại sau mọi write; log ở mỗi emission thì một row
      hỏng thành hàng trăm dòng log giống hệt nhau.
- [x] `watchTransaction(id)`: null đi thẳng qua; row hỏng → `GPDatabaseFailure` trên error channel.
- [x] `createTransaction` / `updateTransaction`: đọc clock một lần; rule của entity chạy trước, chưa đụng DB; rồi **trong `transaction {}`**: gọi
      `liveAccountCurrency` cho account (và destination nếu là transfer) — null → `GPNotFoundFailure`, lệch currency → `GPValidationFailure` — rồi mới
      ghi. Update có guard version; ghi được 0 row thì `findById` ngay trong transaction để phân biệt conflict với not-found, như `updateAccount`.
- [x] Hai code currency: `transactionCurrencyMismatch` (số tiền khác currency của account — máy khác đổi account, hoặc form giữ currency cũ)
      và `transactionTransferCurrenciesDiffer` (transfer giữa hai account khác currency — user chọn ra được trực tiếp). Hai câu khác nhau vì user phải
      làm hai việc khác nhau. Kèm EN/VI, `failure_message`, `allFailures`; ADR-0010 ghi lại là hai code thay vì một.
- [x] Update kiểm rule account **trước** guard version: không ghi dữ liệu sai rồi mới biết, và conflict vẫn được báo khi account không có vấn
      đề gì.
- [x] `deleteTransaction`: soft delete, 0 row → `GPNotFoundFailure`. Không kiểm account — xoá được cả khi account đã bị xoá.
- [x] `category_id` không tồn tại → FK chặn → `GPDatabaseFailure`. Category còn sống và đúng loại hay không là việc của use case ở flex (ADR-0010).
- [x] Log chỉ có `{entity: 'transaction', id, reason?}` — không amount, không note (golden rule 9).

**DI**

- [x] `configureTransactionsDependencies()` trong `injector.dart`, gọi ở `bootstrap()` sau accounts và categories: đúng một `TransactionDao`,
      `TransactionRepository` → impl, `ownerId: localOwnerId`. Bind ngay dù tới W5 mới có người dùng — như `CategoryRepository` ở W3 T6.

**Test** — in-memory DB, DAO thật, `FakeClock`, `FakeUuidGenerator`, `RecordingLogger`

- [x] Mapper: từng reason; `toInsert` / `toPatch` đúng cột (patch không có version, owner, `created_at`).
- [x] Create: ok (id, clock, owner, `pending`); rule của entity → không có row nào; account không có / đã xoá / của owner khác → not-found; archived →
      ok; lệch currency; transfer có destination đã xoá → not-found, khác currency → code riêng; category không tồn tại → `GPDatabaseFailure`.
- [x] Update: ok (stamp `updated_at`, không đụng version); conflict mang đúng version đang lưu; đã xoá → not-found; account bị xoá hoặc đổi currency
      sau khi form mở → báo đúng failure.
- [x] Delete: thành tombstone; lần hai → not-found.
- [x] Watch: ra đúng snapshot; filter xuống DAO đúng (types, millis, account hai phía); `hasMore` đúng khi cửa sổ đầy, kể cả khi trong đó có row hỏng;
      row hỏng (chèn raw `type = 'refund'`) được đếm và log **một lần** dù list emit nhiều lần.
- [x] DB từ chối, với `ThrowingTransactionDao` / `FailingStreamTransactionDao` theo khuôn accounts: write → `GPDatabaseFailure` + log không payload;
      `Error` không bị nuốt; query lỗi → `GPDatabaseFailure` trên error channel.
- [x] DI: repository bind theo interface; một `TransactionDao` dùng chung.

**Docs**

- [x] ADR-0010 / ADR-0011 ghi phần đã implement; ROADMAP; CLAUDE.md §14.

### W4 Flex — spec use case (ADR-0010)

> Use case chỉ tồn tại khi có rule (CLAUDE.md §3): ba cái dưới, và không có `DeleteTransactionUseCase` — BLoC gọi thẳng repository. Bốn chỗ spec chưa
> nói, chốt trong lúc làm theo đề xuất và ghi vào ADR-0010 (30/09): update chỉ xét filing mà edit tạo ra; edit lệch version để repository báo
> conflict; đọc category bằng `watchCategory(id).first`; `+owner_id` cho câu hỏi xoá account.

**`CreateTransactionUseCase` / `UpdateTransactionUseCase`** — `transactions/domain/usecases/`

- [x] Rule 3: category phải còn sống, là của owner, và cùng loại với type — không thì `GPNotFoundFailure` /
      `GPValidationCode.transactionCategoryTypeMismatch` (+ EN/VI, `failure_message`, `allFailures`). Không có category thì không có rule; category
      thừa của transfer không bị xét, vì entity bỏ nó chứ không từ chối.
- [x] Hai use case dùng chung `refusalFromCategory` — hàm top-level, không phải class. Category đọc bằng `watchCategory(id).first`, nên
      `CategoryRepository` không mọc thêm method đọc một lần; failure trên error channel (`GPDatabaseFailure`) trả về nguyên, `Error` không bị nuốt.
- [x] Create nhận đúng field của repository, mọi failure của repository đi qua nguyên vẹn. Category được xét trước, nên input vừa sai rule entity vừa
      sai category thì lỗi category ra trước — ghi ở dartdoc, có test. Category không tồn tại giờ là not-found chứ không phải `GPDatabaseFailure` của
      FK.
- [x] Update **chỉ xét filing mà edit tạo ra** — đổi category, hoặc đổi type mà vẫn giữ category. Transaction dưới category đã xoá (bình thường, vì
      ADR-0010 cho xoá category còn transaction) hay category bị đổi type vẫn sửa được. Biết edit đổi gì cần row đang lưu: đọc một lần theo id, chỉ
      khi edit có category; row đã xoá → not-found; version lệch → bỏ qua rule để guard version báo conflict — đúng câu, và mời reload.

**`DeleteAccountUseCase`** — `accounts/domain/usecases/`

- [x] `TransactionRepository.hasLiveTransactions(accountId)` → `GPResult<bool>`: cả hai phía transfer, không tính tombstone, account archived vẫn
      tính. Có transaction → `GPValidationCode.accountHasTransactions`, message gợi ý lưu trữ; không có → `AccountRepository.deleteAccount`. Không trả
      lời được → không xoá gì.
- [x] DAO `hasLiveTransactions(ownerId, accountId)`: `EXISTS` bằng raw SQL, vì một ký tự. Owner là equality thường thì SQLite (không có thống kê) chọn
      index owner và đọc hết lịch sử của owner khi account rỗng — đo 30/09, đúng ca được phép xoá. `+owner_id` loại term đó khỏi việc chọn index →
      `MULTI-INDEX OR` trên hai index account, owner vẫn được kiểm trên row tìm thấy. Test plan chạy trên `hasLiveTransactionsSql`.

**DI + test + doc**

- [x] Mỗi use case bind ở module của feature sở hữu: `DeleteAccountUseCase` ở accounts (resolve `TransactionRepository`), hai use case của transaction
      ở transactions (resolve `CategoryRepository`). Mọi registration đều lazy nên thứ tự gọi module không quan trọng; dartdoc ghi cạnh liên module.
- [x] Test trên repository thật + in-memory DB: create 8, update 11, delete account 6; DAO 7 (kể cả plan), repository 3, DI 2.
- [x] ADR-0010 ghi các chốt (và phần _Still open_ đổi gì sau flex); ADR-0006; ROADMAP; CLAUDE.md §14.

## W5 · 05–11/10 🔴 BLoC + list UI

| Ngày | Task                                                                                     | Trạng thái                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                    |
| ---- | ---------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | `TransactionBloc`: events `Started / FilterChanged / LoadMoreRequested`, immutable state | ✅ Done (04/10, sớm một ngày) — `features/transactions/presentation/bloc/`: `TransactionListBloc`, event và state là `part` của cùng library. Mới là **phần tính query**, chưa subscribe gì: handler đồng bộ, đọc state, tính `TransactionQuery` kế tiếp, emit — T3 nối `query` vào `watchTransactions`. Đặt tên lệch ROADMAP: **`TransactionListBloc`**, vì form của W6 là BLoC khác (§12.4). `flutter_bloc` 9.1.1 vào pubspec; **`bloc_test` không cài được** trên Dart 3.9.2 (`test` cần `analyzer <8`, `build_runner` 2.15.1 cần `≥8` — CLAUDE.md §5) nên test đọc `bloc.stream` bằng `flutter_test`, T6 cũng vậy. 23 test mới (suite: 641). Spec và bốn chỗ chốt trong lúc làm ở _W5 T2_ dưới (ADR-0011) |
| T3   | Nối BLoC vào Drift stream (`emit.forEach` / `StreamSubscription`), xử lý cancel đúng     | ✅ Done (06/10) — `core/bloc/restartable.dart`: `switchMap` tự viết, huỷ handler đang chạy **trước** khi chạy handler mới. `TransactionListBloc()` tự tạo `WatchTransactionsUseCase` từ repository lấy qua `getIt`, use case không đăng ký DI (**ADR-0013**); chỉ event private `_TransactionListWatchRequested` subscribe (`emit.forEach` dưới `restartable()`), emission trễ của query cũ bị bỏ (**ADR-0012**). 17 test mới, bỏ 2 (suite: 656), có một test trên repository thật + Drift in-memory: ghi row là list tự cập nhật. Spec ở _W5 T3_ dưới                                                                                                                                                        |
| T4   | Transaction list UI: group theo ngày, hiển thị `Money` đã format                         | ✅ Done (06/10), phần không phải UI — `presentation/transaction_days.dart` (`groupByLocalDay`, `dayLabel`) + `transaction_labels.dart` (nhãn loại, `titleIn`, `amountLabel` có dấu theo loại), 5 string EN/VI, `initializeDateFormatting()` trong `bootstrap()`. 13 test mới (suite: 669). Phần UI dồn vào Flex. Spec ở _W5 T4_ dưới                                                                                                                                                                                                                                                                                                                                                                          |
| T5   | Loading / empty / error state cho list                                                   | ✅ Done (11/10) trong Flex — skeleton, empty, lỗi chưa có dòng (`GPEmptyState`, không thử lại), banner lỗi khi đã có dòng, thông báo "N giao dịch không hiển thị được"                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                                        |
| T6   | Test BLoC cho `TransactionListBloc` — bằng `flutter_test`, không có `bloc_test` (W5 T2)  | ✅ Done (06/10) — phần lớn đã viết cùng T2/T3 (34 test BLoC, 5 transformer, 1 use case). T6 thêm 2 test: lỗi trễ của filter cũ không lên màn hình (mutation check: bỏ chặn ở `onError` → fail), đổi filter khi đang load more. Suite: 671                                                                                                                                                                                                                                                                                                                                                                                                                                                                     |
| Flex | Widget test list, polish nhẹ                                                             | ✅ Done (11/10) — làm theo canvas "Pockit Design" (trang Foundations + W5): `TransactionsPage` nhóm ngày với header dính, `GPMoneyText`, trạng thái T5, dock kính 4 tab + nút thêm ở mọi tab (**ADR-0014**: Settings chuyển về `/home/settings`, nút thêm mở `/transactions/new` — placeholder tới W6), nút debug "Thêm giao dịch mẫu" trong Settings. "Done khi" đạt, có widget test trên repository thật. 30 test mới (suite: 701). Chi tiết ở _W5 Flex_ dưới                                                                                                                                                                                                                                               |

**Done khi:** thêm 1 row vào DB bằng tay → UI tự update, không gọi refresh.

### W5 T2 — spec `TransactionListBloc` (ADR-0011)

> Phần tính toán, chưa có plumbing: mỗi handler đồng bộ, đọc state, tính `TransactionQuery` kế tiếp rồi emit; event không đổi query thì bị bỏ, không
> emit gì. T3 nối `state.query` vào `watchTransactions`. Bốn chỗ ROADMAP chưa nói, chốt trong lúc làm theo đề xuất và ghi vào ADR-0011 (04/10).

**Dependency**

- [x] `flutter_bloc` 9.1.1 (kéo `bloc` 9.2.1, `provider`, `nested`). Không `bloc_concurrency` — transformer tự viết, ở T3 cùng subscription.
- [x] `bloc_test` **không** thêm được: nó cần `package:test`, mọi `test` chấp nhận `test_api 0.7.6` (do `flutter_test` pin) đều cần `analyzer <8`, còn
      `build_runner` 2.15.1 cần `≥8`. Test đọc `bloc.stream` bằng `flutter_test`; seed state bằng subclass khai báo trong file test gọi `emit` — đúng
      việc `seed` của `bloc_test` làm. Ghi ở pubspec, CLAUDE.md §5 và §8.

**Cấu trúc**

- [x] `presentation/bloc/transaction_list_bloc.dart` + `part` `transaction_list_event.dart`, `transaction_list_state.dart` — layout `flutter_bloc`
      hướng dẫn. Cùng library nên event vẫn `sealed` mà T3 vẫn thêm được event private nếu cần.
- [x] Event: `TransactionListStarted` / `TransactionListFilterChanged` / `TransactionListLoadMoreRequested`. Không có refresh (list là query sống), không
      có create / edit / delete (form của W6, đi qua DB như mọi write khác).
- [x] Chưa nhận repository, chưa bind DI: T3 thêm repository cùng subscription; T4 tạo BLoC trong route builder, như `AccountsPage` nhận repository
      qua constructor.

**State** — một class immutable, không phải family `Initial / Loading / Ready / Failure`: row còn trên màn hình trong lúc load more, và lỗi có thể đến
khi đã có row, nên các trạng thái chồng lên nhau

- [x] Ba field: `query` (cửa sổ đang hoặc sắp watch), `snapshot` (row trên màn hình — của `query`, hoặc của cửa sổ nhỏ hơn trong lúc load more), `failure`
      (lỗi trên error channel, giữ **cạnh** snapshot chứ không thay; hiện thế nào là việc của T5).
- [x] Cờ đều suy ra, không lưu: `isLoading` = chưa có snapshot và không có lỗi; `hasMore` = snapshot đầy; `isLoadingMore` = snapshot đầy nhưng ít row hơn
      `query.limit`, và không có lỗi.
- [x] Value equality, vì `Bloc.emit` bỏ state bằng state đang có. `toString` chỉ có id, instant, số đếm (golden rule 9).

**Event**

- [x] `Started`: cửa sổ đầu là không lọc, một trang. `Started` lần hai bị bỏ — không reset list user đã cuộn.
- [x] `FilterChanged` mang **cả bộ lọc**, không phải phần thay đổi: field null là bỏ lọc đó. Lọc khác → về một trang, bỏ snapshot và failure — không row
      nào của filter cũ được hiện dưới filter mới. Lọc y hệt → bỏ qua, giữ cửa sổ và row; so ở limit hiện tại, nên set khác thứ tự hay set rỗng (= null)
      đều là y hệt nhờ equality của `TransactionQuery`. Trước `Started` → bỏ. `from` sau `to` → `ArgumentError` từ `TransactionQuery`, không bị nuốt
      (ADR-0006). Chưa màn nào gửi event này trước thanh lọc của W26 T4.
- [x] `LoadMoreRequested`: chỉ khi snapshot đầy; giữ snapshot (nó là prefix của cửa sổ mới), bỏ failure.

**Chốt trong lúc làm** (ADR-0011)

- [x] `pageSize = 50`: khoảng bốn màn hình trước lần load more đầu, map 50 entity mỗi emission không đáng kể. Là ước lượng; W9 T3 đo first frame.
- [x] Load more hỏi `snapshot.rowCount + pageSize` — đếm row thô, kể cả row hỏng — chứ không `query.limit + pageSize`. Gửi nhiều lần cho cùng một snapshot
      là hỏi cùng một cửa sổ, nên scroll listener bắn mỗi frame chỉ tốn một query; cửa sổ không bao giờ co. Không cần cờ "đang load more" riêng.
- [x] Failure thuộc về watch đã báo nó: đổi query nào cũng xoá. Cửa sổ lớn bị lỗi thì không nới thêm — watch vẫn sống và tự hồi (T3), như list accounts;
      không có retry bằng cuộn.
- [x] `FilterChanged` trước `Started` bị bỏ chứ không thành filter ban đầu. Khi W26 cần mở list với filter sẵn thì thêm filter vào `Started`.

**Để lại cho T3**

- [x] Nhận `TransactionRepository`, subscribe theo `state.query`; mỗi lần query đổi, watch cũ phải bị huỷ **trước khi** kịp giao thêm row — sau
      `FilterChanged`, một emission trễ của filter cũ là row sai trên màn hình.
- [x] `onData` → snapshot mới, xoá failure; `onError` → giữ snapshot, đặt failure; lỗi không phải `GPFailure` là bug, ném lại (ADR-0006).
- [x] `close()` huỷ watch đang chạy.

**Test** — `test/features/transactions/presentation/bloc/transaction_list_bloc_test.dart`, 23 test

- [x] State: cờ suy ra ở từng ca — trước `Started`, lỗi khi chưa có row, cửa sổ đầy / ngắn, load more đang chờ và kết thúc bằng emission đầy, ngắn hoặc
      lỗi; equality; `toString`.
- [x] `Started` hai lần. `FilterChanged`: trước `Started`, lọc mới, thay cả bộ, lọc y hệt, khoảng ngược → lỗi không bị nuốt. `LoadMoreRequested`: nới và
      giữ row, gửi năm lần hỏi một lần, đếm row hỏng, cửa sổ ngắn, chưa có row, bỏ failure, không nới qua cửa sổ đã lỗi.

### W5 T3 — spec nối BLoC vào Drift stream (ADR-0012)

> Handler public vẫn chỉ tính query; một event private duy nhất subscribe. Ba chỗ chốt trong lúc làm, ghi vào ADR-0012 (06/10).

**Transformer** — `core/bloc/restartable.dart`

- [x] `restartable<E>()` → `EventTransformer<E>`, trên `_switchMap` tự viết: huỷ handler đang chạy **trước** khi gọi mapper — với bloc, gọi mapper là
      khởi động handler mới. `switchMap` của `stream_transform` (nền của `bloc_concurrency`) gọi mapper trước rồi mới huỷ.
- [x] Không forward pause (bloc không bao giờ pause event stream). Kết thúc khi source xong và inner cuối cùng xong; cancel output huỷ cả source lẫn inner.

**BLoC**

- [x] `TransactionListBloc()` — không nhận dependency nào: tự tạo `WatchTransactionsUseCase` (chỉ chuyển tiếp `watchTransactions`) từ
      `getIt<TransactionRepository>()` (ADR-0013). Use case không đăng ký DI; route builder (T4) chỉ cần gọi `TransactionListBloc()`.
- [x] Ba handler public đồng bộ như T2, đi qua `_watch`: emit state mới ngay, rồi `add(_TransactionListWatchRequested(query))`.
- [x] Chỉ event private subscribe: `emit.forEach(watchTransactions(query))` dưới `restartable()`. `onData` → snapshot mới, xoá failure; `onError` →
      `GPFailure` giữ row và đặt failure, lỗi khác ném lại (ADR-0006).
- [x] Emission trễ: state mới emit trước event private một microtask, trong khe đó watch cũ vẫn có thể giao — so `event.query` với `state.query`, lệch thì
      bỏ.
- [x] `close()`: bloc huỷ handler đang chạy, kéo theo watch — không thêm code.

**Chốt trong lúc làm** (ADR-0012, ADR-0013)

- [x] BLoC chỉ nói chuyện với use case, kể cả use case chỉ chuyển tiếp (ADR-0013, thay phần "use case chỉ khi có rule" của ADR-0010): giữ repository thì
      BLoC gọi được write vòng qua rule — `deleteAccount` không qua `DeleteAccountUseCase`. `AccountsPage` (W3, chưa có BLoC) là ngoại lệ còn lại.
- [x] BLoC tự tạo use case từ repository lấy qua `getIt`; use case không đăng ký DI (ADR-0013). Theo lựa chọn của bạn (06/10): mỗi BLoC phục vụ một
      module, và tham số UI truyền vào input của use case đổi theo màn hình mà không phải sửa DI. Ba use case W4 đã đăng ký được gỡ khỏi DI. Đổi lại,
      BLoC chạm được `getIt` nên giới hạn "chỉ gọi use case" là quy ước review, và test BLoC đăng ký fake vào `getIt` toàn cục rồi reset.
- [x] Tự viết thay `bloc_concurrency` có thêm lý do thứ hai ngoài bớt một dependency: thứ tự huỷ-trước-chạy-sau.
- [x] Event private + chặn emission trễ, thay vì một handler sống lâu nghe `StreamController` các query — cách đó không có khe, nhưng query đi kênh riêng,
      ngoài `BlocObserver`, và phải tự đóng controller.
- [x] Watch lỗi tự hồi ở lần ghi tiếp theo vào bảng: `emit.forEach` có `onError` không huỷ subscription, Drift giữ query stream sau lần chạy lỗi (đã đọc
      source cả hai).

**Test** — 17 test mới, bỏ 2 (suite: 656)

- [x] `test/core/bloc/restartable_test.dart` (5): huỷ inner cũ trước khi listen inner mới; chuyển lỗi; kết thúc đúng lúc; cancel dây chuyền; trong một bloc
      thật, handler cũ dừng trước khi handler mới chạy.
- [x] `transaction_list_bloc_test.dart` (+9), với `FakeTransactionRepository` mới ở `test/helpers/` (log `listen #n` / `cancel #n`): `Started` mở một
      watch; đổi filter huỷ watch cũ trước; emission trễ của filter cũ không lên màn hình; load more giữ row tới khi cửa sổ lớn trả về; 5 lần load more mở
      một watch; lỗi giữ row và tự xoá ở emission sau; lỗi không phải `GPFailure` không bị nuốt; `close()` huỷ watch; trên repository thật + Drift
      in-memory, ghi row là list tự cập nhật mà không cần event.
- [x] `watch_transactions_use_case_test.dart` (1): chuyển nguyên query và stream, cả lỗi. `injector_test`: bỏ 2 test resolve use case (use case không
      còn trong DI); thêm nhóm `configureCategoriesDependencies` (2), vì sau khi bỏ, module này không còn test nào gọi tới.
- [x] Mutation check: bỏ chặn emission trễ → test emission trễ fail; đổi transformer sang gọi-mapper-trước-huỷ-sau → 4 test fail.

### W5 T4 — spec phần không phải UI của list (ADR-0009)

> Chốt 06/10: UI (page, widget, `GPMoneyText`, trạng thái T5, nút debug) dồn vào Flex; T4 làm phần logic mà UI sẽ dùng.

- [x] Chưa hiện tên category/account: tiêu đề dòng là note, không có thì nhãn loại (`titleIn`). Tên đến cùng join của W8 T5; string "Uncategorised"
      (ADR-0010) đi theo lúc đó.
- [x] `TransactionTypeLabel.labelIn` + 5 string EN/VI: `typeExpense` / `typeIncome` / `typeTransfer`, `today`, `yesterday`.
- [x] `amountLabel`: expense `-`, income `+`, transfer không dấu — dấu mang nghĩa, màu chỉ lặp lại (WCAG 1.4.1); dấu đứng trước ký hiệu (`-₫45,000`).
- [x] `groupByLocalDay`: nhóm theo ngày giờ máy (ADR-0009), giữ thứ tự mới trước; ranh giới là nửa đêm local, không phải UTC.
- [x] `dayLabel`: "Hôm nay" / "Hôm qua", còn lại `DateFormat` của intl theo ngôn ngữ đang bật, chỉ có năm khi khác năm nay; "hôm qua" tính bằng
      constructor, không trừ 24 giờ (DST). `bootstrap()` gọi `initializeDateFormatting()` — dữ liệu đi kèm intl, không cần mạng.
- [x] 13 test (suite: 669): labels 6, days 7. `occurredAt` dựng từ giờ local nên test chạy giống nhau ở mọi múi giờ.

### W5 Flex — UI (dồn từ T4, T5)

> Chốt 11/10: làm theo canvas "Pockit Design" — dock kính 4 tab, có nút thêm, header ngày dính khi cuộn, chuỗi mới cho T5.

- [x] `TransactionsPage`: route builder bọc `BlocProvider(create: (_) => TransactionListBloc()..add(const TransactionListStarted()))`, nhận `GPClock` để
      tính "Hôm nay" (app không gọi `DateTime.now()`). `CustomScrollView`: mỗi ngày một `SliverMainAxisGroup` = header `SliverPersistentHeader` dính
      (cao theo cỡ chữ hệ thống, hairline `outlineVariant` khi có dòng chạy dưới) + card các dòng. Còn cách cuối < 600px và `hasMore` →
      `LoadMoreRequested`; BLoC bỏ request trùng nên bắn mỗi frame cũng không sao.
- [x] Dòng: `titleIn` (ellipsis 1 dòng) + `GPMoneyText`; transfer có icon `swap_horiz`, không dấu. Cao tối thiểu 56 nhân theo cỡ chữ. Chưa chạm được —
      chi tiết là W6. `amountLabel` bỏ, thay bằng `moneyTone` + `GPMoneyText.label`.
- [x] `GPMoneyText` (`core/widgets/`): dấu theo `GPMoneyTone`, màu `income`/`expense`, `tnum`, không bao giờ cắt — trả nợ ADR-0005.
- [x] T5: skeleton (lần đầu / đổi filter), empty, lỗi chưa có dòng (`GPEmptyState` + "Danh sách sẽ tự hiện lại…", không thử lại), banner lỗi
      khi đã có dòng, thông báo "N giao dịch không hiển thị được" (EN chia số ít/nhiều). Footer spinner khi `hasMore`.
- [x] Shell (**ADR-0014**): dock 4 tab + nút thêm tròn, kính mờ `GPGlass` + `GPGlassTokens` (tint là role có sẵn, contrast test không đổi). Settings
      thành route con `/home/settings` (icon trên app bar Home); nút thêm ở cả 4 tab (ẩn ở trang con như Settings — đổi so với canvas sau khi thử app), mở `/transactions/new` (placeholder tới W6).
      Dock giữ chỗ qua `MediaQuery.padding.bottom` nên page không cần biết dock.
- [x] Nút debug trong Settings (`kDebugMode`): `CreateSampleTransactionUseCase` — account cũ nhất, chưa có thì tạo ví tiền mặt; tên ví và note theo
      ngôn ngữ đang bật. `SampleDataCubit` dựng use case `late` nên Settings vẫn pump được không cần DI.
- [x] Test (30 mới, suite: 701): page 14 (trạng thái, nhóm ngày, chữ 130%, header dính, load more, **"Done khi" trên repository thật**), `GPMoneyText`
      6, use case 3, Settings 3, shell 4. Test bấm nút debug dùng fake: write bắt đầu từ một tap chạy trong fake zone, timer của drift không chạy.
- [x] Bộ dữ liệu mẫu để thử UI bằng tay: `settings/presentation/debug/sample_data.dart` (5 account, 105 giao dịch, ngày tính lùi từ hôm nay). Nạp bằng nút "Nạp bộ dữ liệu mẫu" trong Settings, hoặc `--dart-define=SAMPLE_DATA=true` (chỉ nạp vào DB chưa có giao dịch; cấu hình "Pockit (sample data)" trong `.vscode/launch.json`). `SeedSampleDataUseCase` ghi qua repository thật. 5 test (suite: 706).
- Soát bằng ảnh render (font thật) và trên simulator iPhone 16 Pro — khớp canvas; simulator bắt được nhãn "Transactions" bị cắt ở dock → nhãn tự thu nhỏ.
- [x] iOS: deployment target 13 → **15** (Podfile `platform` + `post_install` ép mọi pod, `project.pbxproj`, `AppFrameworkInfo.plist`) — Xcode 27 không build
      dưới 15, bỏ hỗ trợ iOS 13–14. Còn một nợ: `flutter build ios --simulator` (build cả arm64 + x86_64) vẫn hỏng vì flutter_tools 3.35 gọi
      `lipo -verify_arch` hai kiến trúc một lần, lipo của Xcode 27 không nhận; `flutter run` vào simulator (chỉ arch đang chạy) thì chạy. Hết khi SDK pin lên.
- Không thuộc tuần này: polish `AccountsPage` theo artboard "Tài khoản — polish" + chuyển sang use case (W6, ADR-0013); tên category/account +
  "Uncategorised" (W8 T5).

## W6 · 12–18/10 🔴 CRUD UI + balances

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                       |
| ---- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Form tạo transaction: amount input theo minor unit, chọn account/category/date. **+ Form tạo/sửa account tối thiểu** (tên, loại, currency, số dư ban đầu) — không có nó thì picker account của form transaction rỗng; currency chỉ hiện khi tạo (ADR-0010 bổ sung 12/10) ✅ Done (12/10) — chi tiết ở _W6 T2_ dưới                                         |
| T3   | Validate form ở domain layer, map `ValidationFailure` → message UI ✅ Done (12/10) — chi tiết ở _W6 T3_ dưới                                                                                                                                                                                                                                               |
| T4   | Edit + soft delete + undo (snackbar) ✅ Done (13/10) — chi tiết ở _W6 T4_ dưới                                                                                                                                                                                                                                                                             |
| T5   | Transfer flow: 1 transaction, 2 account, không double-count ✅ Done (14/10) — chi tiết ở _W6 T5_ dưới                                                                                                                                                                                                                                                      |
| T6   | `watchAccountBalances()` = initial*balance + aggregate query — 4 vế theo ADR-0009 (transfer vào qua `destination_account_id`, index đã có từ W4); transfer của account đã xoá vẫn tính cho account bên kia (ADR-0010). **`AccountsPage` chuyển sang use case + BLoC** (ADR-0013) cùng lúc đổi sang balance thật ✅ Done (15/10) — chi tiết ở \_W6 T6* dưới |
| Flex | ~~Dashboard v0: tổng thu/chi tháng này~~ → dời sang W8 T4 (chốt 16/10: làm một lần cùng `watchMonthlySummary()`); balance từng account đã có ở T6 (Home + Accounts). Polish `AccountsPage` theo artboard "Tài khoản — polish" ✅ Done (16/10) — chi tiết ở _W6 Flex_ dưới                                                                                  |

### W6 — nợ chốt trước khi vào tuần (12/10)

| Nợ                                                                                               | Chốt                                                                                                                                                                                | Trạng thái                                                                                                                                                                                                                                                                                                                                                                                                                                                              |
| ------------------------------------------------------------------------------------------------ | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| Currency của account, type của category sửa được (ADR-0010 _Still open_)                         | **Khoá hẳn cả hai**, không phải "khoá khi đã có transaction": bản có điều kiện cần query riêng chạy ngoài write, sync vẫn lọt vào giữa; row còn rỗng mà chọn sai thì xoá đi tạo lại | ✅ 12/10 — ADR-0010 _Amended 2026-10-12_. Khoá ở API chứ không ở runtime: `CategoryEntity.update` bỏ `type`, `AccountEntity.update` nhận `initialBalanceMinorUnits` giữ currency cũ → không cần `GPValidationCode` hay chuỗi l10n mới. `toPatch` của cả hai mapper bỏ cột (`currency_code`, `type`) như đã bỏ `name_key`/`is_system`. Test "category bị lật type" của `UpdateTransactionUseCase` bỏ vì tình huống không còn dựng được. P4: server phải chặn y vậy (W11) |
| `AccountsPage` gọi repository thẳng (vi phạm ADR-0013) + polish artboard                         | Ghép vào T6 + Flex: T6 đằng nào cũng viết lại trang để hiện balance thật — làm một lần                                                                                              | ✅ T6 (15/10) use case + balance; Flex (16/10) polish                                                                                                                                                                                                                                                                                                                                                                                                                   |
| Form account không có trong bảng W6 (`locale_base_accounts.dart` hẹn "account form exists (W6)") | Form account tối thiểu vào T2; **category để sau** — bộ seed mặc định đủ cho P1                                                                                                     | Đã ghi vào T2                                                                                                                                                                                                                                                                                                                                                                                                                                                           |
| Nút đổi theme (`GPThemeModeStore`, ADR-0005 _Owed_)                                              | Đăng issue `later`                                                                                                                                                                  | Xem bảng nợ W4 T2                                                                                                                                                                                                                                                                                                                                                                                                                                                       |

### W6 T2 — form tạo transaction + form account (12/10)

> Chốt 12/10: ô tiền kiểu máy tính tiền (**ADR-0015**); form chạy được bằng component sẵn có, thiết kế artboard ở Flex.

- [x] **Use case** (ADR-0013, forwarding): `WatchAccountsUseCase`, `WatchAccountUseCase`, `CreateAccountUseCase`, `UpdateAccountUseCase`,
      `WatchCategoriesUseCase`. Form transaction ghi qua `CreateTransactionUseCase` có sẵn (rule 3 của ADR-0010).
- [x] **`GPMoneyField` + `GPMoneyInputFormatter`** (`core/widgets/money_field.dart`): chữ số gõ vào = minor units, render lại bằng
      `GPMoneyFormatter` mỗi phím, trần 15 chữ số, rỗng = null chứ không phải 0. Chỉ là độ lớn — dấu do caller (loại giao dịch, công tắc "đang nợ").
      Đổi account khác currency giữ nguyên chữ số, đọc lại theo exponent mới.
- [x] **`TransactionFormCubit`**: theo dõi account + category (cả hai loại, lọc theo type trong state). Mặc định account cũ nhất; account đang chọn bị
      archive/xoá ở chỗ khác → về account cũ nhất còn lại; đổi type bỏ category khác loại. `occurredAt` = ngày chọn + giờ hiện tại (nhập lùi ngày vẫn giữ
      thứ tự gõ). Không gõ số tiền → gửi 0, để entity trả `transactionAmountNotPositive` thay vì nút bị khoá không lý do. Chỉ chi/thu; transfer ở T5.
- [x] **`AccountFormCubit`**: tạo + sửa chung một form. Currency chỉ chọn khi tạo (ADR-0010 bổ sung 12/10); sửa thì đọc account một lần, đổi chỗ khác
      giữa chừng → `GPConflictFailure`, không ghi đè.
- [x] **UI**: `TransactionFormPage` thay placeholder `/transactions/new` — loại (segmented), số tiền, account, category ("Chưa phân loại" là một lựa chọn),
      ngày (`dayLabel`, date picker tới +1 năm), ghi chú. Chưa có account → empty state có nút "Thêm tài khoản". `AccountFormPage` ở `/accounts/new` và
      `/accounts/:accountId/edit`, ngoài shell như form transaction; `AccountsPage` có nút + trên app bar và chạm dòng để sửa. Lỗi lưu hiện bằng
      `GPFormFailureBanner` (`core/widgets/`, live region). Chuỗi mới ở cả `en` và `vi`; `addComingSoon` bỏ.
- [x] **Test** (+44, suite: 750): formatter + field; use case trên repository thật; hai cubit trên in-memory Drift; widget test cả app — thêm account từ
      empty state của form rồi quay lại, lưu chi tiêu → list hiện ngay, lưu bị từ chối → banner, thu nhập chỉ thấy category thu, sửa account giữ currency.
      `InMemoryRepositories` thêm `categories`; `FakeCategoryRepository` cho shell test.
- Phát hiện khi test: một `.first` trên stream drift trong `testWidgets` chỉ hoàn thành bằng thời gian thật (DB mở ngoài fake zone) — `settleRead` trong
  test page chạy `runAsync` một nhịp. Stream sống (`StreamBuilder`, `listen`) không bị.
- Chưa làm (đúng lịch): map lỗi về từng field (T3), sửa/xoá transaction (T4), transfer (T5), `AccountsPage` qua use case + balance (T6).

**Soát lại (12/10): chạy trên iOS simulator (iPhone 17) + một agent review độc lập.** Widget test xanh không đủ — 4 lỗi chỉ lộ trên máy:

- [x] **`GPButton` nuốt tap trên máy thật** (lỗi có từ trước, không phải của T2, nhưng chặn mọi nút Lưu): nhấn giữ qua một frame thì ring focus
      bọc nút vào `DecoratedBox` → cây đổi cấu trúc → `FilledButton` bị remount giữa cú chạm → tap bị huỷ + assertion "widget tree was locked".
      `tester.tap` gửi down/up trong cùng frame nên test cũ không bao giờ thấy. Giờ luôn bọc `DecoratedBox` (shadow rỗng khi không có ring);
      test mới giữ tay qua `kPressTimeout` rồi mới nhả.
- [x] **Caret của ô tiền đặt được giữa số**: chạm bên trái số đặt caret ở đầu, gõ 5 thì 45.000 thành 545.000 (agent dựng thêm ca 12.500 → lưu
      12.008). Selection đổi không qua formatter → `GPMoneyField` tắt interactive selection + listener ghim caret về cuối. ADR-0015 sửa theo;
      hệ quả mới: không paste/chọn được trong ô tiền. Test mutation: gỡ fix thì test đỏ đúng chỗ (caret = 0).
- [x] **Thứ tự category trông như ngẫu nhiên**: seed cùng `created_at`, repository tie-break theo id (v5 hash). `inDisplayOrder`
      (`categories/presentation/`): seed theo thứ tự `DefaultCategory` ("Khác" cuối), của người dùng xếp sau theo thứ tự tạo.
- [x] **Ký hiệu tiền sai phía**: ô tiền luôn để ₫/$ ở sau, list thì `₫45,000` (en). `GPMoneyFormatter.symbolAffixes` → prefix/suffix theo ngôn ngữ.
- [x] Từ review: **pop khi không còn trang dưới** (cold deep link `/transactions/new` → `GoError`, `/accounts/new` → màn trắng ở release) →
      `context.popOrGoNamed(tab)` (`app/router/pop_or_go.dart`), test mutation xác nhận; **mở form trước nửa đêm, lưu sau nửa đêm bị lùi một ngày**
      → không chọn ngày = lấy `now` lúc lưu (`pickedDay` null), chọn ngày mới ghép giờ hiện tại; **ghi chú: field đếm ký tự, entity đếm UTF-16**
      (300 emoji qua được field rồi bị từ chối) → `GPUtf16LengthLimitingFormatter` cho note (500) và tên account (100), không cắt đôi surrogate,
      không cắt khi IME đang soạn; **edit lỗi load mà submit lại tạo account mới** → chặn trong cubit; **id cũ từ dropdown đang mở** → cubit bỏ qua
      id không còn trong list, page bỏ `!`; **mapping TransactionType → CategoryType lặp ở presentation** → `TransactionType.categoryType` ở domain,
      `refusalFromCategory` dùng chung.
- [x] Empty state của Accounts bỏ câu "Bấm +" (tab này có **hai** dấu +: app bar thêm account, dock thêm giao dịch) → nút "Thêm tài khoản" riêng.
- Đã soát trên máy: luồng chính, banner từ chối, sửa account giữ currency, tiếng Việt đủ dấu, date picker Việt hoá (tuần bắt đầu T2).
  Ghi nhận, chưa sửa: autocorrect của iOS sửa tên không dấu ("tien mat" → "turn ma") — người dùng Việt dùng bàn phím tiếng Việt; xét lại ở Flex.
- Test: 777 (+27 so với lúc xong T2).

### W6 T3 — lỗi validate về đúng ô (12/10)

> Chốt 12/10: lỗi hiện **khi bấm Lưu**, sửa đúng ô đó thì tắt; **mỗi lần một lỗi**, ô trên cùng trước — giữ nguyên API domain (**ADR-0016**).

- Đã có từ trước, không phải viết lại: mọi rule chạy ở domain (entity / repository / use case, ADR-0010), mỗi `GPValidationCode` có câu ở cả `en`
  và `vi` qua switch không wildcard. Thiếu là **chỗ hiện**: một banner cuối form, xa ô số tiền, thường bị bàn phím che, trình đọc màn hình không biết ô nào.
- [x] **Map lỗi → ô** ở presentation: `TransactionFormField` + `transactionFormFieldOf`, `AccountFormField` + `accountFormFieldOf`. Switch trong không
      wildcard như switch message — thêm code mới phải chọn chỗ hiện mới compile. Code không có ô trong form này (của form khác, của transfer khi form
      chưa có ô đích, từ chối xoá) → null → banner.
- [x] **Hiện**: lỗi có ô → `errorText` của ô đó + **focus nhảy về ô** (ô text tự cuộn vào tầm nhìn, dropdown cuộn bằng `Scrollable.ensureVisible`);
      lỗi không có ô (conflict, row đã mất, lỗi đọc) → `GPFormFailureBanner`. Không bao giờ cả hai. `GPMoneyField` nhận `focusNode`.
- [x] **Xoá**: một lần sửa chỉ xoá lỗi nó sửa được — lỗi của chính ô đó, hoặc lỗi không có ô. Lỗi số tiền còn nguyên khi gõ ghi chú; banner conflict
      tắt ở lần sửa đầu (lần lưu sau sẽ báo lại nếu còn).
- Thực tế hôm nay mỗi form có đúng một ô người dùng gõ sai được (số tiền; tên tài khoản) — các code khác bị chặn trước bởi picker, formatter hay currency
  đã khoá. T5 thêm ô tài khoản đích: ba code transfer chuyển từ null sang ô đó.
- [x] **Bàn phím** (thấy trên simulator khi soát T3): bàn phím số của iOS **không có phím Done**, ô ghi chú nhiều dòng thì return là xuống dòng →
      bàn phím che nút Lưu mà không cụp được. List của hai form `keyboardDismissBehavior: onDrag`, `GPMoneyField` chạm ra ngoài thì mất focus.
- [x] Test (+13, suite: 792): map từng code; cubit — lỗi ô sống qua sửa ô khác, lỗi không ô tắt ở lần sửa đầu; widget — lỗi dưới ô số tiền, không banner,
      focus về từ ô ghi chú (mutation: bỏ lệnh focus thì đỏ); tên trống dưới ô tên; conflict khi sửa account → banner; kéo form / chạm ra ngoài thì bàn phím cụp (mutation: gỡ từng fix thì đỏ).

### W6 T4 — sửa, xoá mềm, hoàn tác (13/10)

> Chốt 13/10: **xoá ghi ngay, Hoàn tác = khôi phục** (`deleted_at = NULL`) chứ không hoãn ghi tới khi snackbar tắt (**ADR-0017**); xoá bằng **vuốt dòng + nút
> Xoá trong form sửa**; **transfer chưa mở được** tới T5 (form chưa có ô account đích), vẫn vuốt xoá được.

- [x] **Data**: `TransactionRepository.restoreTransaction(id)` — trong một transaction DB: đọc row (kể cả tombstone), chỉ nhận tombstone của owner, xét lại
      luật account (ADR-0010 rule 1–2) trên chính các cột của row; account đã bị xoá trong lúc đó → `GPNotFoundFailure`, row vẫn nằm xoá. Không xét
      category (khôi phục không tạo filing mới — cùng lý do `UpdateTransactionUseCase` bỏ qua). DAO `restore`: `deleted_at = NULL`, `updated_at` mới,
      `pending`, không đụng `version`, chỉ trên tombstone. `_refusalFromAccounts` nhận ba cột thay vì entity để dùng chung.
- [x] **Use case** (ADR-0013, forwarding): `DeleteTransactionUseCase` (đúng hẹn của ADR-0013), `RestoreTransactionUseCase`, `WatchTransactionUseCase`.
- [x] **Form sửa** = form tạo (`TransactionFormCubit(transactionId:)`), như form account: đọc giao dịch một lần, đổi chỗ khác giữa chừng → conflict.
      Không chọn ngày = giữ nguyên ngày giờ; chọn ngày khác = giữ giờ trong ngày cũ. Account đã lưu trữ/xoá và category đã xoá **được giữ** chứ không
      tự nhảy (sửa ghi chú không được âm thầm chuyển account hay đổi filing); dropdown hiện trống / "Chưa phân loại" cho tới khi người dùng chọn lại.
      Bàn phím không tự bật khi sửa. Nút xoá trên app bar. `TransactionFormState` có `==` (emit trùng bị bỏ).
- [x] **List**: chạm dòng → `/transactions/:transactionId/edit` (ngoài shell như form tạo); vuốt sang trái → xoá, ghi trong `confirmDismiss` trước khi
      dòng trôi đi, snapshot kế tiếp của list mới là thứ gỡ dòng; bị từ chối thì dòng trượt về. Trình đọc màn hình có action "Xóa" riêng của từng dòng.
      `TransactionDeletionCubit` (xoá + khôi phục) cạnh `TransactionListBloc` — list bloc vẫn chỉ đọc.
- [x] **Vuốt hỏi trước** (bổ sung 13/10 sau khi thử, ADR-0017 _Amended_): dialog "Xóa giao dịch này?" kèm tên + số tiền của dòng; Hủy hoặc chạm ra ngoài
      → dòng trượt về, không ghi gì. Action "Xóa" của trình đọc màn hình cũng hỏi (nó thay cho cú vuốt). Nút xoá trong form sửa **không** hỏi — cú bấm
      có chủ đích, trên màn của đúng giao dịch đó. Hoàn tác vẫn có sau mọi lần xoá. `root.cancel` là chuỗi dùng chung đầu tiên.
- [x] **Snackbar**: "Đã xóa giao dịch · Hoàn tác", một cái một lúc — xoá mới thay snackbar cũ, chỉ lần xoá mới nhất hoàn tác được. Xoá từ form: form pop với
      `TransactionFormOutcome.deleted`, list hiện snackbar. Hoàn tác bị từ chối → snackbar nói lý do. `AppShell` đẩy mọi snackbar trong shell lên trên
      dock (`insetPadding` của theme) — sửa luôn snackbar của Settings vốn nằm đè dock. `popOrGoNamed` mang được kết quả.
- [x] **Sync (quyết cho P4, ADR-0017)**: xoá = mutation `delete`, khôi phục = update xoá `deleted_at`; khôi phục khi delete chưa đẩy thì hai cái triệt
      tiêu (W13 coalescing), đã đẩy thì server phải cho bỏ tombstone (W11).
- Biết trước, chấp nhận: form mở lạnh từ deep link không có list bên dưới → xoá vẫn đúng nhưng không có Hoàn tác; transfer mở bằng deep link vẫn vào form
  chỉ-chi/thu (T5 sửa).
- [x] **Test** (+39, suite: 831 — dialog thêm 2: Hủy giữ dòng và không ghi, chạm ra ngoài giữ dòng; test action a11y giờ đi qua dialog; mutation: bỏ dialog
      / coi chạm ngoài là đồng ý → đỏ): DAO `restore`; repository — khôi phục, không phải tombstone / không có / của owner khác, account hoặc account đích đã xoá,
      account lưu trữ vẫn nhận, lỗi DB; use case; `TransactionDeletionCubit`; form cubit — load, lưu tại chỗ giữ ngày, chọn ngày giữ giờ, xoá category/ghi
      chú, giữ category đã xoá và account đã lưu trữ **khi list phát lại sau load**, không load được thì không tạo mới, conflict, xoá, xoá và lưu cùng lúc;
      widget cả app — chạm dòng mở form đã điền, ngày của giao dịch, transfer không mở, deep link tới giao dịch đã mất, xoá từ form + Hoàn tác, vuốt + Hoàn
      tác + snackbar trên dock, xoá lần hai thay snackbar, action của trình đọc màn hình đúng dòng, Hoàn tác bị từ chối, deep link rồi xoá. Mutation: gỡ
      từng fix (inset snackbar, giữ account/category, giữ ngày/giờ, luật account khi khôi phục, autofocus, chặn edit-không-load, transfer mở được, action
      a11y, thay snackbar) → test tương ứng đỏ. Hai giữ-account/category ban đầu **không** đỏ vì list về trước load — test sửa để list phát lại sau load.
- Soát trên iOS simulator (iPhone 17): sửa ghi chú giữ đúng ngày/vị trí; vuốt xoá; snackbar nằm trên dock; Hoàn tác từ vuốt và từ form — xác nhận thêm bằng
  `deleted_at`/`updated_at` trong file SQLite của app. Ghi nhận: snackbar 4 giây (mặc định Material) — ba lần bấm Hoàn tác của agent tới sau khi hết
  giờ; với người thì đủ, xét lại ở Flex nếu thấy ngắn.

### W6 T5 — luồng chuyển khoản (14/10)

> Chốt 14/10: ô account đích **lọc sẵn** (cùng loại tiền, khác nguồn); chưa có account nào ghép được thì ô đích **nói lý do + nút thêm tài khoản**
> thay vì khoá lựa chọn; dòng transfer trên list **giữ nguyên** ("Chuyển khoản" hoặc ghi chú) — "A → B" đợi JOIN account của W8 T5.

- Đã có từ W4, không viết lại: một transfer = một row có `destination_account_id`, CHECK trong schema (ADR-0009); entity từ chối thiếu đích / đích trùng
  nguồn, repository từ chối đích đã mất / khác loại tiền; list lọc theo account khớp cả hai phía (ADR-0011). "Không double-count" là số dư ở T6: transfer
  trừ nguồn, cộng đích, không bao giờ là thu hay chi — T5 ghi đúng hình dạng đó.
- [x] **Form**: segmented thêm "Chuyển khoản"; ô account đổi nhãn "Từ tài khoản", ô category thay bằng "Đến tài khoản". Đích không chọn sẵn — lưu khi
      chưa chọn → `transactionDestinationMissing` dưới ô đích. Đổi loại bỏ field không còn hợp lệ (category khi thành transfer, đích khi thôi là transfer);
      đổi nguồn sang chính đích hoặc loại tiền khác → bỏ đích. Đích bị lưu trữ/xoá chỗ khác → bỏ, không thay; sửa transfer thì giữ đích gốc như giữ account.
- [x] **Lỗi về ô** (ADR-0016): ba mã transfer từ null (banner) chuyển sang `TransactionFormField.destination`.
- [x] **Domain**: `TransactionEntity.update(clearDestination:)` như `clearCategory` — trước đó `null` là "giữ", nên transfer bị bỏ đích trong form sẽ lưu
      lại đích cũ thay vì báo thiếu.
- [x] **List**: dòng transfer mở được để sửa (T4 chặn tạm).
- [x] **Test** (+13, suite: 845): entity `clearDestination`; map ba mã về ô đích; cubit — đích chỉ là account khác cùng loại tiền, lưu một row có đích
      không category, thiếu đích ra lỗi ở ô đích, đổi loại bỏ category/đích, đổi nguồn bỏ đích không ghép được, đích không có trong list bị bỏ qua, đích bị
      lưu trữ thì bỏ, sửa transfer giữ đích gốc kể cả đã lưu trữ, transfer sửa thành chi tiêu lưu không đích; widget — tạo transfer từ form, lưu thiếu đích
      báo dưới ô, chỉ một account thì ô đích nói lý do + thêm tài khoản rồi quay lại, mở dòng transfer thấy đủ hai account. Mutation: 7 chỗ gỡ → đỏ.
- Soát trên iOS simulator: chỉ một account → gợi ý + "Thêm tài khoản" → thêm "Bank" quay lại thấy dropdown đích; lưu thiếu đích → lỗi dưới ô; menu đích
  chỉ có "Bank"; lưu → dòng ⇄ "Chuyển khoản" không dấu, DB một row có `destination_account_id`.
- Để sau: "A → B" trên dòng list (W8 T5); số dư hai phía (T6).

### W6 T6 — số dư thật + `AccountsPage` qua use case (15/10)

> Chốt 15/10: **một câu SQL ở phía transactions** (TransactionDao vốn đã đọc `accounts`), không ghép hai stream (**ADR-0019**); **Home dùng chung**
> use case nên Home và tab Tài khoản luôn cùng một số dư.

- [x] **DAO** `watchAccountBalances(ownerId)`: chọn account sống, chưa lưu trữ của owner (đúng hàng + thứ tự `watchAccounts`), mỗi vế ADR-0009 là một
      subquery `SUM` tương quan — vế nguồn qua index `account_id`, vế đích qua index `destination_account_id`. Không join account bên kia → transfer của
      account đã xoá vẫn tính ở đầu kia (ADR-0010). Type lạ cộng 0 (row không đọc được, list đã đếm — ADR-0011). `readsFrom` cả hai bảng → ghi bảng nào
      cũng chạy lại. Plan đo được: hai `SEARCH t USING INDEX`, không `SCAN t`; `TEMP B-TREE` chỉ để sort vài account.
- [x] **Repository** `TransactionRepository.watchAccountBalances()` → `List<AccountBalance>` (value object mới ở accounts domain: account + `Money` theo
      tiền của account). Row account hỏng → cả list `GPDatabaseFailure` như `watchAccounts`; log `{entity: account, id, reason}`.
- [x] **Use case** `WatchAccountBalancesUseCase` (forwarding, accounts domain, nhận `TransactionRepository`).
- [x] **`AccountsPage` qua `AccountsCubit`** (đóng nợ ADR-0013 từ W5): hết `StreamBuilder` trên repository; hiện số dư thật, âm giữ dấu trừ và đỏ.
      **Home**: `HomeAccountsCubit` đọc cùng use case, dòng account có số dư bên phải.
- [x] **Test** (suite: 923): DAO — 4 vế, số dư ban đầu, tombstone không tính bên nào, account đã xoá rời list mà transfer vẫn
      tính ở đầu kia, chỉ account sống/chưa lưu trữ/của owner theo thứ tự tạo, type lạ cộng 0, chạy lại khi ghi, plan dùng hai index; repository — `Money`
      theo tiền của account, row hỏng fail cả list kèm log, lỗi DB; `AccountsCubit` — loading, failure giữ list cũ, lỗi không phải `GPFailure` bị rethrow;
      page — số dư sau chi/thu/transfer, theo dõi live, nợ đỏ có dấu trừ, tiếng Việt; Home — số dư và cập nhật live. Test cũ của page đổi sang cubit;
      test cấp app đăng ký thêm `TransactionRepository`; `FakeTransactionRepository` mặc định phát list rỗng. Mutation: 7 chỗ gỡ → đỏ.
- Chưa soát trên simulator (máy ảo đã tắt).
- Để sau: tổng tài sản (nhiều loại tiền không cộng được — Flex/multi-currency); covering index nếu W8 T2 / W9 đo thấy cần.

### W6 Flex — polish `AccountsPage` (16/10)

> Chốt 16/10: tổng thu/chi tháng **dời sang W8 T4** (làm cùng `watchMonthlySummary()`); Flex chỉ còn polish theo artboard Pockit Design
> "Màn Tài khoản — danh sách · loading · trống · lỗi" (`Accounts.dc.html`, mới hơn `W5Accounts.dc.html`).

- [x] **Hàng account dùng chung** (`accounts/presentation/widgets/account_balance_list.dart`): `AccountBalanceCard` + `AccountBalanceRow` tách từ
      hàng của Home — icon tròn 40, tên, loại, số dư 16/600 tnum, âm đỏ có dấu; Home và tab Tài khoản dùng đúng một bản.
- [x] **Danh sách**: dòng đầu "N tài khoản" + chú thích cột **"Số dư"** (artboard ghi "Số dư ban đầu" — vẽ trước T6, giờ là số dư thật); một card.
- [x] **Loading** = `AccountListSkeleton` đúng khung hàng (thay spinner), có nhãn cho trình đọc màn hình. **Trống**: ẩn nút + trên app bar (empty state
      có nút riêng). **Lỗi**: thêm câu phụ "Danh sách sẽ tự hiện lại…", không có thử lại.
- Chưa làm, theo artboard: card **"Đã lưu trữ"** (chưa có UI lưu trữ, list đã loại account lưu trữ — làm cùng tính năng archive); phụ đề
  "Thẻ tín dụng · Khoản nợ" (chưa rõ quy tắc — artboard để cả thẻ số dư 0).
- [x] Test (suite: 925): header đếm số ít/số nhiều, câu phụ khi lỗi, skeleton + nhãn; router — có account thì + mở form, không account thì không có +.
- Soát trên iOS simulator: tab Tài khoản và Home khớp artboard, số dư đối chiếu đúng với tính tay từ SQLite của app.

**🏁 Milestone P1:** app dùng được hoàn toàn offline, không có dòng network nào. **Tag `v0.1-local`.**

---

# 🔧 W7 — Review + refactor (chèn 20/10)

> Chèn giữa P1 và P2, chốt 20/10. Lý do: P1 vừa đóng, code đang nhỏ nhất nó từng có (`lib/` ~12k dòng / 157 file, `test/` ~13k), và các khuôn
> DAO / repository / use case / BLoC / page của P1 là thứ W8–W28 sẽ chép theo — sửa khuôn trước khi chép rẻ hơn sửa sau 20 tuần. Làm trước W9 để
> benchmark đo trên code đã refactor. Mọi tuần W8–W16 lùi một tuần; tuần đệm cuối năm bị đốt (luật 3), từ W18 trở đi giữ nguyên ngày.

## W7 · 19–25/10 🟡 Review + refactor

**Mục tiêu:** hiểu toàn bộ codebase đủ để tự viết lại bất kỳ file nào, viết style của mình ra thành luật, và đưa các khuôn mẫu về style đó.

**Luật của tuần:**

- **Không đổi hành vi.** Không feature mới, không đổi schema (vẫn v4), không thêm dependency, không đổi public contract của domain trừ khi có ADR.
  Ngoại lệ đã chốt 24/10: `equatable` 2.1.0 vào cùng style guide (ADR-0020).
- **Style viết ra trước, sửa code sau.** Refactor theo một luật chưa viết là xáo trộn, không phải refactor.
- **Test xanh sau mỗi commit**; mỗi khu vực một commit `refactor(<scope>): …` để diff đọc được. Test chỉ được sửa khi đổi tên/cấu trúc, không sửa
  assertion — một assertion phải đổi nghĩa là hành vi đã đổi.
- **Timebox.** Hết tuần thì dừng; phần chưa refactor ghi vào danh sách, sửa dần khi chạm vào file đó (không mở tuần thứ hai).

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                                            |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | (19/10) Slot đã dùng cho audit index — giờ là **W8 T2**, ✅ Done sớm                                                                                                                                                                                                                                                                                                            |
| T3   | **Bản đồ + luồng dọc.** Đếm LOC theo feature/layer. Lần một transaction đi hết vòng: form → BLoC → use case → repository → DAO → stream → `TransactionListBloc` → list, đối chiếu CLAUDE.md §2–§3 và ADR-0006/0009/0010/0011/0013 ✅ Done (26/10) — `docs/review/2026-10-codebase-review.md` §1–§2: LOC theo feature/layer, một transaction đi từ form tới list với `file:line` |
| T4   | **Đọc data layer**: tables, DAO, mapper, repository impl của `transactions` / `accounts` / `categories` cùng test của chúng. Ghi mọi chỗ muốn viết khác vào ghi chú review ✅ Done (24–26/10) — ghi chú review §3, đọc trong lúc refactor                                                                                                                                       |
| T5   | **Đọc domain + presentation**: entity / value object, use case, BLoC / Cubit, page, widget. `core/` (~6k dòng, phần lớn widget / theme / l10n) chỉ đọc lướt: `database`, `error`, `logging`, `utils` ✅ Done (24–26/10) — ghi chú review §3                                                                                                                                     |
| T6   | **Chốt style.** Cái lint bắt được → `analysis_options.yaml`; còn lại → CLAUDE.md (mục _Code style_ mới, §3/§13); đổi cách làm (vd. khuôn BLoC) → ADR. Xếp danh sách refactor theo thứ tự ưu tiên ✅ Done (24/10) — `docs/coding-style-flutter.md` + 4 override trong `analysis_options.yaml` + CLAUDE.md §3/§13 + ADR-0020                                                      |
| Flex | **Refactor khuôn mẫu**: slice `transactions` trước (DAO → repository → use case → BLoC → page), rồi `accounts`; `categories` / `settings` / `dashboard` / `core` chỉ sửa chỗ vi phạm style mới ✅ Done (24–26/10) — mọi slice theo style mới, không chỉ `transactions`/`accounts`: Cubit → Bloc, `GPUseCase` + input, Page/View; 931 test                                       |

**Ghi chú review:** một file `docs/review/2026-10-codebase-review.md` — mỗi mục: file / chỗ, thấy gì, muốn thế nào, vì sao, sửa ở đâu (W7 / khi chạm vào /
không sửa). Đây vừa là input cho style guide, vừa là phần "học được gì" của luật 5.

**Đã biết, đưa vào danh sách:**

- [x] Comment trong `lib/`, `test/`, ADR, docs, README, CLAUDE.md và `ci.yml` còn trỏ số tuần **theo đánh số cũ** (trước khi chèn W7) — ~80 chỗ / ~27 file;
      chỉ ROADMAP đã đánh lại. CLAUDE.md §13 vốn cấm week/task provenance trong code: trong `lib/` / `test/` thì **xoá** pointer (giữ `ADR-00xx` nếu cần),
      còn lại cộng 1 (W7–W16 cũ → W8–W17). ✅ 26/10 — 5 chỗ trong `lib/`/`test/` xoá, 60 dòng ở 14 file docs/ADR/README/CLAUDE.md/`ci.yml` cộng 1.
- [x] `lib/core/database/database.g.dart` lệch với nguồn: doc comment trong file generate (các pointer tuần cũ) không còn trong table hiện tại → chạy lại
      `build_runner` + `dart format`, kiểm tra diff chỉ là comment. ✅ 26/10 — diff chỉ có doc comment và dòng trống.

**Done khi:**

- [x] Ghi chú review viết xong, mỗi mục có quyết định — 23 mục
- [x] Style nằm trong lint + CLAUDE.md (và ADR nếu có), không chỉ trong đầu
- [x] Slice `transactions` và `accounts` theo style mới
- [x] `fvm dart format --set-exit-if-changed .`, `fvm dart analyze --fatal-infos`, `fvm flutter test` đều xanh; số test không giảm (925+) — 931, APK debug build được.
      Lệch luật "test xanh sau mỗi commit": API đổi xuyên tầng nên 12 commit refactor chỉ xanh ở commit cuối (ghi chú review §4)
- [x] Schema vẫn v4, không dependency mới — trừ `equatable` (ngoại lệ đã chốt, ADR-0020)

---

# PHASE 2 — Database quality

## W8 · 26/10–01/11 🔴 Index + aggregate

| Ngày | Task                                                                                                                                                                                                                                                               |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| T2   | Audit index bằng `EXPLAIN QUERY PLAN` cho aggregate mới; thêm cái còn thiếu (bump schema + migration test). Index của list có từ W4 T3 — ADR-0009 tạo index cùng query đầu tiên đọc nó ✅ Done (20/10) — không thiếu index, schema giữ v4; chi tiết ở _W7 T2_ dưới |
| T3   | Aggregate query: spend theo category / tháng — viết bằng SQL thật, không load hết rồi fold trong Dart ✅ Done (01/11) — `TransactionDao.watchSpendingByCategory`, ADR-0021; chi tiết ở _W8 T3_ dưới                                                                |
| T4   | `watchMonthlySummary()`, `watchCategoryBreakdown()` — **+ tổng thu/chi tháng này trên Home** (dời từ W6 Flex, 16/10); transfer không tính vào thu/chi (ADR-0009) ✅ Done (01/11) — chỉ VND, phương án A trên Home; chi tiết ở _W8 T4_ dưới                         |
| T5   | Rà N+1: list transaction có join category/account trong 1 query — join **không** lọc `deleted_at` của bảng cha; category đã xoá hiện "Chưa phân loại" (ADR-0010) ✅ Done (01/11) — `TransactionListItem`, ADR-0024; chi tiết ở _W8 T5_ dưới                        |
| T6   | Chuyển DB sang background isolate ✅ Done (01/11) — đã đúng từ W2 T2 (ADR-0001); thêm test cố định cấu hình, chi tiết ở _W8 T6_ dưới                                                                                                                               |
| Flex | Test aggregate query với dataset nhỏ có kết quả biết trước ✅ Done (01/11) — đã có trong test của T3/T4 (tổng tính tay, số canvas, biên tháng)                                                                                                                     |

### W8 T2 — audit index bằng `EXPLAIN QUERY PLAN` (20/10, làm sớm trong slot W7 T2)

> Kết luận: **không thiếu index** → không bump schema, không migration (vẫn v4). Audit chạy trên SQL mà DAO thật sự gửi đi, cộng dạng dự kiến của
> aggregate T3/T4; SQLite 3.54.0 (bản của test host).

- [x] **List** (`selectTransactions`): không lọc và lọc khoảng ngày → seek `transactions_owner_id_occurred_at_id`, không `TEMP B-TREE`; lọc category
      (+ khoảng ngày) → seek `transactions_category_id_occurred_at_id`; lọc account / type → owner index + lọc thêm (đã ghim; `UNION ALL` đợi W9).
- [x] **Balance** (`accountBalancesSql`): mỗi vế một `SEARCH t USING INDEX` theo account, không `SCAN t`; phải đọc lại bảng để lấy `type`/`amount_minor`/
      `deleted_at` như ADR-0019 đã ghi. `hasLiveTransactionsSql`: `MULTI-INDEX OR` trên hai account index. `watchTransaction`: primary key.
- [x] **Aggregate dự kiến T3/T4** (thu/chi tháng `GROUP BY type`, chi theo category trong tháng `GROUP BY category_id`): seek owner index theo
      `(owner_id, occurred_at>? AND occurred_at<?)` + `TEMP B-TREE FOR GROUP BY` trên vài nhóm, không scan.
- **Covering index — thử nhưng không thêm.** `(owner_id, occurred_at, type, deleted_at, category_id, amount_minor)` đưa T3/T4 sang `COVERING INDEX`;
  `(account_id, deleted_at, type, amount_minor)` làm tương tự với vế nguồn của balance. Thứ tiết kiệm được chỉ là bước đọc lại bảng cho các dòng
  trong một tháng, đổi lại mỗi lần ghi phải cập nhật thêm một index rộng, và ADR-0009 quy định index đi cùng query đầu tiên đọc nó → đợi số đo 50k của W9.
- Không có test mới: plan test của aggregate viết ở **T3/T4** cùng query (seek owner index theo khoảng ngày, không `SCAN`), như `selectTransactions`.
  Audit hôm nay chỉ là ảnh chụp tại một thời điểm, không ngăn được plan đổi về sau.

### W8 T3 — chi theo category trong một khoảng (01/11, ADR-0021)

> Một câu SQL `GROUP BY`, không fold trong Dart. T3 dừng ở DAO; repository, entity, use case và Home là của **T4**.

- [x] `TransactionDao.spendingByCategorySql` + `watchSpendingByCategory(ownerId, fromMillis:, toMillis:)`: chỉ `expense`, khoảng `[from, to)` do
      caller tính từ tháng local (ADR-0009 §6), `GROUP BY c.id, t.currency_code`, trả về cả dòng category (`c.*`) — `readsFrom` cả hai bảng.
- [x] Category đã xoá → nhóm "Chưa phân loại": điều kiện `c.deleted_at IS NULL` nằm trong `ON` của `LEFT JOIN`, nên giao dịch không bị rơi mà gộp
      vào nhóm NULL cùng giao dịch không có category (ADR-0010). Nhiều category đã xoá vẫn chỉ ra một dòng.
- [x] ~~**Một dòng cho mỗi (category, tiền tệ)**~~ — T4 đổi thành lọc một tiền tệ do nơi gọi truyền vào (amendment ADR-0021).
- [x] Plan (SQLite 3.54.0), đúng như audit T2 dự đoán: `SEARCH t USING INDEX transactions_owner_id_occurred_at_id (owner_id=? AND occurred_at>? AND
occurred_at<?)` → `SEARCH c USING INDEX sqlite_autoindex_categories_1 (id=?) LEFT-JOIN` → `TEMP B-TREE` cho `GROUP BY` và `ORDER BY` (vài nhóm).
      Không index mới, schema vẫn v4.
- [x] 10 test DAO: tổng + thứ tự, chỉ expense (income / transfer / type lạ không cộng), biên `[from, to)`, category đã xoá gộp vào nhóm NULL, map dòng
      category, tách theo tiền tệ, bỏ tombstone và owner khác, khoảng rỗng, re-emit khi ghi transaction và khi xoá category, plan test. 941 test xanh.
- **Để T4:** tổng thu/chi tháng (`GROUP BY type`), khoảng tháng local → instant, entity (`CategorySpending`?) + map `CategoryRow` qua mapper của
  categories, repository `watchCategoryBreakdown()`, use case, Home.

### W8 T4 — tháng này trên Home (01/11, ADR-0021 amendment)

> Chốt 01/11: (1) chỉ VND; (2) chi theo danh mục theo **phương án A** — thanh ngang xếp hạng, design ở trang canvas "W8 · Trang chủ";
> (3) app mở xuyên qua đầu tháng thì vẫn giữ tháng cũ cho tới khi Home dựng lại.

- [x] **DAO**: `incomeExpenseTotalsSql` (thu và chi trong một dòng `SUM(CASE …)`, khoảng rỗng ra 0, transfer không tính); câu của T3 bỏ
      `GROUP BY` theo tiền tệ, thay bằng tham số `?2`. Plan cả hai: seek owner index theo khoảng, không `SCAN`.
- [x] **Domain**: `IncomeExpenseTotals` (income, expense, `net`), `CategorySpending` (category null = "Chưa phân loại"), hai method repository
      `watchIncomeExpenseTotals` / `watchSpendingByCategory`; `WatchMonthlySummaryUseCase` (giữ hằng `currency = VND`) và
      `WatchCategoryBreakdownUseCase` (đọc hằng đó, nên các dòng luôn cộng ra đúng ô Chi tiêu). `GPCalendarMonth` (core): tháng local → hai mốc nửa đêm.
- [x] **Home**: `HomeMonthSummaryBloc` + `HomeCategoryBreakdownBloc` (mỗi khối lỗi riêng); khối tháng (tiêu đề tháng, "Thu − chi tháng này", ô Thu nhập /
      Chi tiêu, số 0 không dấu); khối danh mục theo `HomeCategoryRows` — 3 danh mục lớn nhất, "Chưa phân loại" luôn cuối, dòng "N danh mục khác".
      `CategoryIconWidget`: đĩa 40 theo `icon_key`, "Chưa phân loại" là vòng rỗng. Skeleton, trống, lỗi đều có UI; chuỗi vi + en.
- [x] 29 test mới (970 xanh): DAO (tổng, tiền tệ, biên, plan), repository (map Money / category, lỗi map, lỗi query), use case (biên tháng local,
      breakdown cộng ra đúng tổng chi khi có tài khoản USD), `HomeCategoryRows`, hai bloc, Home (tháng, transfer, số 0, top 3 + phần còn lại, lỗi riêng một khối).
- [x] **Chốt 01/11 sau review thời gian**: `GPCalendarMonth` assert tháng 1–12 (`(2026, 13)` phủ đúng ngày nhưng không bằng `(2027, 1)`).
      **Không cho giao dịch có ngày sau hôm nay** (ADR-0022): rule theo _ngày_ local, nằm ở `CreateTransactionUseCase` / `UpdateTransactionUseCase`
      (update chỉ xét khi đổi ngày, như rule category của ADR-0010), lỗi `transactionDateInFuture` hiện ở ô Ngày, date picker dừng ở hôm nay
      (trước đây +1 năm). Balance và tổng tháng không đổi query.
- **Chưa làm, theo canvas**: chạm một dòng → danh sách giao dịch lọc theo danh mục + tháng (tab Giao dịch chưa nhận filter qua route); link
  "Xem tất cả" chờ trang Phân tích W25; lời chào "Xin chào, Huy" chờ hồ sơ (W12); dòng "Tổng số dư" chưa làm. → Đã xếp (01/11): chạm dòng → W26,
  "Xem tất cả" + "Tổng số dư" → W25, lời chào → W12.
- [x] **Soát trên iOS simulator** (iPhone 17, 01/11): tháng trống, chỉ có "Chưa phân loại", top 3 + "Chưa phân loại" cuối + "1 danh mục khác", số
      khớp tính tay; light / dark, vi / en. Sửa hai lỗi chỉ thấy trên máy: "100%" xuống dòng trong ô 36 pt (giờ `minWidth` + một dòng), và số tiền
      ở cỡ chữ lớn tràn sang ô bên cạnh (giờ `FittedBox.scaleDown`, hai ô cao bằng nhau). Hai test hồi quy cho đúng hai lỗi đó; suite 979 xanh.

### W8 T5 — list giao dịch đọc tên danh mục / tài khoản trong cùng một câu (01/11, ADR-0024)

> Rà xong thì **không có N+1 nào để gỡ**: list chưa hiện tên danh mục hay tài khoản. T5 thành: hiện chúng theo dòng W7 trên canvas, và đọc bằng JOIN.

- [x] **DAO**: `selectTransactions` thành join có kiểu — `LEFT JOIN` categories, `accounts` hai lần (`source_account`, `destination_account`), không
      lọc `deleted_at` của bảng cha (ADR-0010). Plan: vẫn seek owner index (hoặc category index khi lọc category), không `TEMP B-TREE`; mỗi bảng cha
      một lần tra khoá chính; không `SCAN`. Watch chạy lại khi ghi vào cả ba bảng.
- [x] **Domain**: `TransactionListItem` (giao dịch, `CategoryEntity?`, tên tài khoản, tên tài khoản đích nếu là chuyển khoản); snapshot giữ `items`,
      `transactions` còn lại như getter dẫn xuất. Repository: không danh mục / danh mục đã xoá / dòng danh mục không map được → null = "Chưa phân loại"
      (lỗi map được log một lần, giao dịch vẫn hiện, không tính là unreadable).
- [x] **UI**: dòng 64 pt — đĩa danh mục (`CategoryIconWidget`; chuyển khoản là ⇄), tiêu đề, dòng phụ "Danh mục · Tài khoản" hoặc "Từ → Đến"; skeleton theo
      đúng khung đó. Soát trên simulator.
- [x] Test (986 xanh): DAO (tên cha, tombstone vẫn join, re-emit khi đổi tên tài khoản, plan), repository (map / xoá / lỗi map), trang Giao dịch (dòng phụ).

### W8 T6 — DB ngoài UI isolate (01/11)

> Đã đúng từ W2 T2 (ADR-0001, mục 2): `drift_flutter` 0.2.8 mở DB trong isolate riêng, và `shareAcrossIsolates: true` cho isolate thứ hai (sync nền
> P4) dùng chung instance. Không có gì để "chuyển"; việc còn thiếu là một test giữ cấu hình đó.

- [x] `openAppConnection()` (`core/database/database.dart`) — đúng kết nối app dùng; tên và thư mục chỉ để test truyền vào.
- [x] `test/core/database/app_connection_test.dart`: mở hai kết nối thật qua isolate nền cùng tên → ghi qua một cái thì watch của cái kia nhận được;
      file `<name>.sqlite` nằm đúng thư mục. Đã thử ngược: đổi `shareAcrossIsolates` sang `false` thì test fail (timeout). 988 test xanh.
- **Còn trên UI isolate:** chép dòng qua isolate + map row → entity, tỉ lệ với cửa sổ list (cửa sổ lớn dần khi cuộn, ADR-0011) → W9 đo scroll jank ở 50k.

### W8 — ngoài kế hoạch: chạy trên iPhone (01/11, ADR-0023)

- [x] Bản release đầu tiên trên iPhone 15 (iOS 27.2) **crash khi mở**: iOS 27 bắt buộc UIScene lifecycle, runner của Flutter 3.35.6 chưa có. Simulator
      iOS 26.2 chỉ cảnh báo nên W8 T4 không thấy.
- [x] Vá tay: `UIApplicationSceneManifest` trong `Info.plist` + `SceneDelegate` (trong `AppDelegate.swift`) đăng ký plugin lúc scene nối vào, vì lúc
      `didFinishLaunching` chưa có window. Đã chạy: release trên iPhone (DB v4, 11 danh mục seed), debug trên simulator (dữ liệu cũ, ra nền rồi vào lại).
- **Còn nợ:** khi nâng pin lên Flutter ≥ 3.38 thì xoá `SceneDelegate`, cho `flutter` tự migrate (đã xếp: trước W11 hoặc tuần đệm W17). W21 (`appResumed`) phải thử `AppLifecycleState`
  trên máy thật. Cài lên iPhone bằng `xcrun devicectl device install app`, **không** dùng `flutter install` (nó gỡ app trước, mất dữ liệu).

## W9 · 02–08/11 🟡 Seed + benchmark

| Ngày | Task                                                                                                                                                                                                |
| ---- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Data generator: 1k / 10k / 50k transactions, phân bố ngày thực tế ✅ Done (02/11) — 24 tháng, một batch ngoài repository, ADR-0025; chi tiết ở _W9 T2_ dưới                                         |
| T3   | Bộ đo hiệu năng (benchmark harness): đo cold start, list first frame, scroll jank, dashboard query ✅ Done (02/11, làm sớm) — hai tầng, DB riêng, ADR-0026; chi tiết ở _W9 T3_ dưới                 |
| T4   | Chạy benchmark 10k → ghi số vào `docs/benchmarks/10k.md` ✅ Done (03/11) — iPhone 15 + host; build p99 44 ms, 51 frame lỡ; chi tiết ở _W9 T4_ dưới                                                  |
| T5   | Chạy benchmark 50k → tìm query chậm nhất, `EXPLAIN QUERY PLAN` ✅ Done (04/11) — số dư 26,8 ms (đọc từng dòng bảng); emulator Android theo quyết định của bạn; chi tiết ở _W9 T5_ dưới              |
| T6   | Fix nút thắt (thường là thiếu index hoặc query trên UI isolate), đo lại ✅ Done (04/11) — covering index số dư (v5, ADR-0027) 26,8 → 5,0 ms; thẻ ngày lười (ADR-0028), frame tệ nhất 1,9 s → 0,13 s |
| Flex | Viết `docs/benchmarks/README.md`: before/after có số cụ thể ✅ Done (04/11) — bảng before/after + `50k.md`; viết lại W10 còn chờ bạn chốt                                                           |

**Soundbite:** _"Dashboard query từ 480ms xuống 12ms trên 50k rows sau khi thêm composite index."_ ← số thật, đo được, đây là thứ tạo khác biệt trong phỏng vấn.

### W9 T2 — data generator (02/11, ADR-0025)

> Chốt 02/11: dữ liệu luôn trải **24 tháng tới hôm nay** (blueprint §55), mật độ tăng theo kích thước — 50k ≈ 2.100 dòng/tháng, ~68 dòng/ngày.
> Aggregate tháng vì vậy được đo ở mức nặng nhất; tháng của người dùng thật nhẹ hơn.

- [x] `BenchmarkDatasetGenerator` (`transactions/data/seed/`): một `Random` có seed, cùng seed cùng ngày → cùng dữ liệu. 5 tài khoản (một USD),
      11 danh mục mặc định; 9 khoản cố định mỗi tháng (lương mùng 5, tiền nhà, 4 hoá đơn, nạp ví, rút tiền, trả thẻ); phần còn lại rải theo ngày
      (cuối tuần ×1,3), 17 loại có giờ / khoảng tiền / tài khoản / ghi chú riêng. ~5% chi không danh mục, ~2% tombstone, ~40% có ghi chú, không
      có ngày sau hôm nay (ADR-0022), id cấp theo thứ tự ngày như người dùng thật.
- [x] `BenchmarkDatasetSeeder`: ghi thẳng qua DAO trong **một transaction** (`TransactionDao.insertTransactions` là một batch), chỉ khi owner chưa
      có giao dịch nào. Không đi qua `createTransaction`: 1k dòng theo đường đó mất 358 ms, có một watch số dư mở thì 816 ms và watch chạy lại 1.000 lần.
- [x] Nạp trên máy: `--dart-define=DATASET=1k|10k|50k`, chặn bằng `!kReleaseMode` (benchmark chạy profile, ở đó `kDebugMode` là false). Bootstrap
      log cỡ, số dòng và `elapsed_ms` — chính là "DB seed time" của blueprint.
- [x] **Phát hiện:** `Random.secure` trong `GPUuidGeneratorImpl.v7()` tốn ~0,1 ms mỗi id → 50k id mất 5,0 s, gần hết thời gian seed. Seeder dùng
      generator riêng trên `Random` có seed (19 ms cho 50k id); seed 50k còn ~0,9 s trên test host (in-memory). App chỉ cấp một id mỗi thao tác nên
      không đáng kể — ghi lại cho T5/T6, và cho P4 nếu có chỗ cấp id hàng loạt.
- [x] Test (1015 xanh): generator (đủ số dòng mỗi cỡ, khoảng ngày, tháng nào cũng có dòng, cùng seed cùng dữ liệu, thứ tự, tiền tệ theo tài khoản,
      chuyển khoản, danh mục đúng loại, ~5% không danh mục, lương mùng 5, ~2% tombstone, cuối tuần nhiều hơn, thiếu danh mục không lỗi), seeder (ghi
      đủ, đúng danh mục, không nạp lần hai, watch chỉ chạy lại một lần), DAO (`insertTransactions`, `hasAnyTransaction`), DI.
- **Còn lại:** số dư âm sâu ở 50k (68 dòng/ngày tiêu vượt một suất lương) — đúng cho việc đo thời gian, lạ trên màn hình. Chưa nạp trên máy thật —
  việc của T3/T4. Nút "Nạp bộ dữ liệu mẫu" trong Settings vẫn là bộ mẫu viết tay; review #23 (widget test cho snackbar) chưa đụng.

### W9 T3 — bộ đo hai tầng (02/11, làm sớm trong buổi T2, ADR-0026)

> `flutter test` chỉ đo được query (JIT, không có frame thật); frame phải đo trên điện thoại ở profile mode. Nên tách hai tầng; cold start không cần code.

- [x] **Tầng 1 — query trên máy dev:** `test/benchmark/query_benchmark_test.dart`, chạy `fvm flutter test test/benchmark --dart-define=DATASET=10k`.
      Mở đúng kết nối của app (file, isolate nền) nên tính cả chi phí chép dòng qua isolate; seed bằng seeder T2. 8 case — list 50 / 500 / 2.000,
      lọc tài khoản bận nhất, lọc danh mục bận nhất, tổng tháng, chi theo danh mục, số dư — mỗi case đo hai lớp (câu SQL `get()`, emission đầu của
      repository), 5 lần làm nóng + 30 lần đo, median / p90 / max, kèm `EXPLAIN QUERY PLAN`; báo cáo ở `build/benchmarks/queries-<size>.md`. Không có
      define thì chỉ là một test skip, CI không chạy.
- [x] **Tầng 2 — frame trên điện thoại:** thêm `integration_test` + `flutter_driver` (dev, từ SDK; dry-run rồi `pub get`: thêm 6 package, không đổi
      package nào). `integration_test/app_benchmark_test.dart` (frame policy `benchmarkLive`): `home_data_ms` (bootstrap → Home có dữ liệu),
      `transactions_first_rows_ms` (chạm tab → dòng đầu), `transactions_scroll` (`watchPerformance` qua 30 lần fling có load more). Driver ghi
      `build/integration_response_data.json`. Cold start: `flutter run --profile --trace-startup` → `build/start_up_info.json`.
- [x] **DB riêng:** build không phải release có `DATASET` thì mở `pockit_bench_<size>_v<version>` thay vì `pockit` — dữ liệu thật trên iPhone không bị
      đụng; lần đầu seed, các lần sau dùng lại. `BenchmarkDatasetGenerator.version` tăng khi dữ liệu sinh ra đổi → file mới, khỏi gỡ app.
- [x] Chạy thử tầng 1 ở 1k (host): chạy hết 8 case, plan đúng như audit W8 (seek owner index / category index, không `SCAN`); số chưa ghi — việc của T4.
- [x] `docs/benchmarks/README.md`: dataset + cách chạy ba lệnh; phần before/after để Flex.
- [x] **Phát hiện khi chạy thử trên emulator:** `flutter drive` mặc định **gỡ app khi test xong**, kể cả khi fail (`DriveService.stop`, flutter_tools
      3.35.6) — trên iPhone là mất dữ liệu thật. Mọi lệnh drive (README, CLAUDE.md §9) đều kèm `--keep-app-running`. Thêm `--no-dds`: `watchPerformance`
      tự nối vào VM Service của app để đọc số GC, DDS chặn kết nối đó.
- [x] **Chạy trọn tầng 2 trên emulator `Pixel_10`, 1k, profile** (chỉ để chứng minh bộ đo chạy được, số không đại diện): `home_data_ms` 212,
      `transactions_first_rows_ms` 119; 30 lần fling → build trung bình 1,65 ms (p99 5,4), raster trung bình 10,2 ms (p90 17,0), 897/3.268 frame lỡ
      ngân sách raster. Raster nặng hơn build nhiều — ứng viên đầu tiên cần xem trên máy thật là blur của dock (ADR-0014).
- **Manh mối cho T5:** `pumpAndSettle` sau khi list hiện dòng đầu chờ đủ 10 phút mà không settle → khi đứng yên vẫn có thứ xin frame liên tục (nghi
  spinner footer hoặc skeleton). Nếu đúng trên máy thật thì đó là pin bị tiêu khi app đứng yên — kiểm bằng DevTools ở T4/T5.
- **Còn lại:** chưa chạy trên máy thật (iPhone 15 cần cắm cáp) — T4. iOS sẽ thêm pod `integration_test` ở lần build kế tiếp.

### W9 T4 — 10k trên iPhone 15 và trên host (03/11)

> Số "before": chưa tối ưu gì. Bảng đầy đủ ở `docs/benchmarks/10k.md`; trên máy là median của 3 lần đo sau một lần seed (bỏ).

- [x] **Trên máy (iPhone 15, iOS 27.2, profile, 60 Hz):** cold start 402 ms tới frame đầu (371–429); bootstrap → Home có dữ liệu 133 ms; chạm tab →
      dòng đầu 39 ms; seed 10k trên máy ~130 ms. Cuộn 30 lần fling: build trung bình 3,05 ms nhưng **p99 44 ms, tệ nhất 108 ms, 51/≈3.240 frame lỡ
      ngân sách**; raster trung bình 1,6 ms, p99 2,9 ms, không frame nào lỡ. GC: ~580 lần young, ~100 lần old.
- [x] **Trên host:** list 50 dòng 2,3 ms, cửa sổ 2.000 dòng **85 ms** mỗi emission (78 ms là SQL + chép qua isolate); tổng tháng 0,33 ms, chi theo
      danh mục 0,52 ms, số dư 2,8 ms; tài khoản 3 dòng 2,9 ms (đi hết owner index).
- [x] **Bộ đo:** case lọc tài khoản trước chỉ đo tài khoản bận nhất (best case). Thêm tài khoản thưa nhất và một tài khoản 3 dòng do bộ đo tự tạo
      (amendment ADR-0026). Ở 10k cả hai vẫn ~3 ms — chưa phải nút thắt.
- [x] **An toàn dữ liệu thật:** sao lưu `Documents/` của app trước khi đo; đo xong cài lại bản release bằng `xcrun devicectl device install app`, chép
      lại và so — `pockit.sqlite` giống bản sao lưu từng byte (2 tài khoản, 9 giao dịch). `pockit_bench_10k_v1.sqlite` (5,5 MB) nằm riêng, để lại cho T6.
- **Đọc số:** (1) raster không có vấn đề — số raster nặng ở emulator là của emulator, blur dock (ADR-0014) không tốn gì ở 10k. (2) UI thread đều nhưng
  có gai; nghi phạm là cửa sổ list lớn dần (ADR-0011): mỗi load more và mỗi lần ghi đọc lại và dựng lại cả cửa sổ — **chưa chứng minh**, T5 phải
  khớp các gai với lúc load more. (3) Covering index cho aggregate tháng (ADR-0021) không cần. (4) Số dư và lọc tài khoản thưa tăng theo lịch sử →
  T5 ở 50k quyết covering index ADR-0019 và `UNION ALL` W4 T5.
- Mỗi lần `flutter drive` / `flutter run` trên iOS 27 mất ~3–4 phút cài và mở app (devicectl); một vòng 10k (seed + 3 lần + 3 cold start) ≈ 30 phút.

### W9 T5 — 50k: query chậm nhất và gai frame (04/11)

> Theo quyết định của bạn, tầng thiết bị chạy trên emulator Android `Pixel_10` thay iPhone để kịp tuần (amendment ADR-0026). Số emulator nhiễu tới 3 lần
> giữa các lần chạy, nên kết luận dựa vào thứ nhiễu không che được: gai frame khớp với snapshot nào, và build time tăng theo cỡ cửa sổ ra sao.

- [x] **Host 50k:** query chậm nhất là **số dư, 26,8 ms** (p90 35,5); ở 10k chỉ 2,8 ms — dữ liệu ×5, thời gian ×10. Plan: seek index tài khoản rồi đọc dòng
      bảng lấy `type`/`amount_minor`/`deleted_at`; file 27 MB, cache 8 MB nên trượt cache. Probe: cache 64 MB còn 12,9 ms, covering index còn 4,5 ms →
      chi phí là đọc dòng bảng. Thứ hai: tài khoản 3 dòng 15 ms (đi hết owner index) — "before" cho `UNION ALL`, chưa gấp. Tổng tháng 0,65 ms, chi theo
      danh mục 1,7 ms: không cần covering index (ADR-0021).
- [x] **Bộ đo khớp gai:** test trên máy ghi mọi `FrameTiming` và mọi snapshot list trên đồng hồ `Timeline.now`, báo frame build chậm nào bắt đầu trong
      50 ms sau một snapshot, kèm cỡ cửa sổ; `clock_lead_ms` (103–558 ms) xác nhận hai đồng hồ khớp.
- [x] **Emulator 50k (before):** 19–28 trên 26–29 snapshot kéo theo một frame chậm; build của frame đó tăng theo cửa sổ: 33 ms ở 100 dòng → 2.496 ms
      ở 1.250 dòng. Đọc code ra nguyên nhân: mỗi ngày là `SliverToBoxAdapter` bọc `Column` toàn bộ dòng → cả cửa sổ được build + layout mỗi snapshot.
      Cold start emulator ~3,4 s.

### W9 T6 — hai bản sửa, đo lại (04/11)

- [x] **Covering index số dư (ADR-0027, schema v4 → v5):** nới rộng hai index tài khoản sẵn có thành `(…, occurred_at, id, type, amount_minor,
deleted_at)` thay vì thêm hai index mới (probe: 4,9 so với 4,0 ms, nhỏ hơn 3 MB, không thêm index phải ghi). Migration drop + tạo lại; bước v4 giờ
      tạo đúng hình dạng v4 và bước v5 chỉ chạy khi `to >= 5`, để migration dừng ở v4 vẫn ra đúng schema v4. Dump `drift_schema_v5.json`; test
      v4 → v5 (giữ dữ liệu, số dư như cũ, ghim plan covering), v3/v2/v1 → v5. Host 50k: **26,8 → 5,0 ms**, p90 35,5 → 5,4; seed 985 → 991 ms.
- [x] **Thẻ ngày lười (ADR-0028):** `TransactionDayCardWidget` thành sliver — `DecoratedSliver` vẽ thẻ, `SliverList.builder` dựng dòng, key theo id + `findChildIndexCallback`, chỉ dòng đầu/cuối clip góc. Emulator 50k: build trung bình 29,4 → 5,9 ms, p99 599 → 42 ms, tệ nhất 1.921 → 132 ms,
      frame lỡ 301/1.166 → 131/1.818; frame sau snapshot phẳng 17–58 ms từ 200 tới 1.900 dòng. Soát bằng mắt trên emulator: thẻ, bóng, đường kẻ, header ghim.
- [x] Test (1020 xanh + 1 skip): migration v5, plan covering của DAO, test lười (cửa sổ 300 dòng dựng < 30 dòng); test header ghim viết lại vì dòng
      ra khỏi cache giờ bị bỏ.

### W9 Flex — before/after (04/11)

- [x] `docs/benchmarks/README.md` có bảng before/after; `docs/benchmarks/50k.md` có số host + emulator, plan của query chậm nhất, và hai soundbite thật:
      _"Số dư trên 50k giao dịch từ 27 ms xuống 5 ms nhờ nới hai index sẵn có thành covering, không thêm index nào phải ghi"_ và _"frame tệ nhất của list
      ở 50k từ ~1,9 s xuống ~0,13 s nhờ thẻ ngày thành sliver lười"_.
- [x] Viết lại W10 (04/11) — xem _W10_ bên dưới.
- **Còn lại:** chạy "after" trên iPhone 15 khi cắm máy. Cold start "after" chưa đo lại (T6 không đụng gì trước frame đầu).

## W10 · 09–15/11 🔴 Migration

| Ngày | Task                                                                                                                                                                                                                                                                                                                     |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| T2   | Migration chịu được bị ngắt giữa chừng: bọc `onUpgrade` trong một transaction; test cố ý ném lỗi giữa một bước → DB vẫn nguyên ở version cũ, lần mở sau chạy lại đủ. ADR ✅ Done (05/11, làm sớm) — mỗi bước một transaction kèm `user_version`, ADR-0029; chi tiết ở _W10 T2_ dưới                                      |
| T3   | Chuyển sang `stepByStep` của drift (`drift_dev make-migrations`): mỗi bước dùng schema của chính version đó → bỏ `_v4AccountIndex` và guard `to >= 5`; fixture có kiểu thay SQL thô ✅ Done (05/11, làm sớm) — `migrationSteps` sinh từ dump, không dùng `make-migrations`; amendment ADR-0029; chi tiết ở _W10 T3_ dưới |
| T4   | Chính sách hạ version (DB mới hơn app — TestFlight / sideload): chọn từ chối mở có màn lỗi hay chạy tiếp; test + ADR ✅ Done (05/11, làm sớm) — phương án A: từ chối, giữ nguyên file, màn lỗi riêng; ADR-0030; chi tiết ở _W10 T4_ dưới                                                                                 |
| T5   | v4 → v5 trên máy thật: cài đè lên DB thật (sao lưu trước, so sau) và DB benchmark 50k — đo thời gian dựng lại index trên 50k dòng ⏩ Chuyển sang Flex W11 (05/11, theo bạn) ✅ Done (12/11, ở Flex W11) — DB thật đã ở v5 sẵn; dựng lại v4 từ bản sao, cài đè: giữ đủ mọi dòng; 50k: 145 ms; chi tiết ở _W11 Flex_       |
| T6   | Một chuỗi đủ v1 → v5 có dữ liệu ở mỗi bước (settings v1, accounts v2, categories v3, transactions v4) → assert từng dòng còn nguyên ở v5 ✅ Done (05/11, làm sớm) — so từng cột ở v5 + app đọc được; chi tiết ở _W10 T6_ dưới                                                                                            |
| Flex | ADR _Soft delete cho entity đồng bộ_ (golden rule 5 chưa có ADR). Checklist "khi đổi schema" vào CLAUDE.md §6. PR `task/W9` + `task/W10` → `dev`, `dev` → `main`, tag — ADR + checklist ✅ Done (05/11, ADR-0031); PR + tag chờ bạn; chi tiết ở _W10 Flex_ dưới                                                          |

**🏁 Milestone P2:** DB đủ chất lượng production. **Tag `v0.2-db`** (và `v0.1-local` còn nợ từ P1 — cả hai cần PR `dev` → `main`).

### W10 — viết lại (04/11, nợ từ W4 T2)

> Bảng cũ là kế hoạch của blueprint §21 trước khi có code. Năm dòng của nó đã xong ở chỗ khác hoặc không còn áp dụng; tuần này dành cho phần một DB
> "production" còn thiếu: migration không được để DB nửa vời, có quy tắc khi version đi lùi, và được thử trên máy thật với dữ liệu thật.

- **Bảng cũ đi đâu:** dump schema — có từ W2 (v1–v5 trong `drift_schemas/`); `receipt_id` — chưa có receipt nào, thuộc OCR (W29+); `version` + `deleted_at`
  — có trong mọi bảng đồng bộ từ ngày đầu, không cần backfill; migration test với fixture — mỗi bước từ W2 tới W9 T6; test trong CI — `flutter test` chạy
  trên mọi PR từ W1.
- **Vì sao T2 đứng đầu:** drift 2.31 **không** bọc migration trong transaction (`_runMigrations` trong `engines.dart`); version chỉ được ghi sau khi
  migration xong. App bị kill giữa bước v4, sau khi đã tạo vài index → lần mở sau chạy lại cả bước: `createTable` có `IF NOT EXISTS` nên qua, nhưng
  `createIndex` thì không → "index already exists" → crash mỗi lần mở. DDL của SQLite có transaction, nên bọc lại là đủ; test phải chứng minh được.
- **Vì sao T3:** W9 T6 là lần đầu một entity đã có bị đổi định nghĩa, và lộ ra điểm yếu của `if (from < N)` viết tay: bước cũ dùng định nghĩa hiện tại.
  Bản vá (`_v4AccountIndex`, `to >= 5`) đúng nhưng mỗi lần đổi sau sẽ lặp lại; `stepByStep` sinh schema theo từng version để bước nào dùng đúng của nó.
- **Vì sao T4:** drift gọi `onUpgrade` cả khi version đi lùi (`from = 5, to = 4`); code hiện không làm gì rồi ghi `user_version = 4` — DB v5 bị gọi là v4.
- **T5 dùng lại quy trình W9 T4** — đã chuyển sang Flex W11 (05/11), cách làm ghi ở _W11_.

### W10 T2 — migration không để DB nửa vời (05/11, làm sớm, ADR-0029)

> Drift 2.31 không bọc migration trong transaction, và chỉ ghi `user_version` sau khi `onCreate`/`onUpgrade` **và** `beforeOpen` đã xong
> (`_runMigrations`, `engines.dart`). Hỏng giữa chừng → các bước đã chạy nằm lại trên đĩa, version vẫn cũ → lần mở sau chạy lại → `createIndex` không có
> `IF NOT EXISTS` → lỗi ở mọi lần mở.

- [x] **Tái hiện trước khi sửa:** 4 test mới chạy trên code cũ đều đỏ. DB v3 hỏng ở bước v4 để lại bảng `transactions` + 3 index; lần mở sau ném
      `index transactions_owner_id_occurred_at_id already exists`, và lần nào cũng thế. Lần cài đầu cũng vậy: `createAll` cũng không có transaction.
- [x] **Sửa:** mỗi bước là một transaction, ghi luôn `PRAGMA user_version` của bước đó ở bên trong (`_commitAt`); `onCreate` cũng thế. `if (from < N)`
      thành vòng lặp theo version + `switch` (`_upgradeTo`); version không có bước → `StateError`, rollback, thay vì ghi version mới lên schema thiếu bước.
      Guard `to >= 5` biến mất vì vòng lặp dừng ở `to`; `_v4AccountIndex` để T3.
- [x] **Từng bước, không phải một transaction cho cả chuỗi:** hỏng ở bước 4 của 1 → 5 thì máy dừng ở v3 (v2, v3 đã commit) thay vì v1, lần sau chỉ làm
      lại từ bước 4. `user_version = 3` sau một lần mở hỏng là bằng chứng version được ghi cùng các bước — drift chưa kịp ghi gì. Khớp `migrationSteps`
      của `stepByStep` (T3), vốn cũng chia theo version.
- [x] **Gây lỗi không cần hook trong code app:** test tạo trước bảng `fault` có một index trùng tên với index cuối cùng mà bước v4 tạo → lỗi SQLite thật,
      sau khi mọi thứ trước nó đã chạy (đúng trạng thái một lần kill để lại). Drop `fault` = lần mở sau, khi thứ làm app chết đã hết.
- [x] Test (1024 xanh + 1 skip): v3 hỏng ở bước v4 → còn v3, không sót bảng / index nào, dữ liệu v3 nguyên; lần sau chạy lại đủ → khớp dump v5; v1 hỏng
      ở bước 4 → v3 với đúng bảng + index của v2, v3, rồi lên v5; lần cài đầu hỏng → file rỗng, version 0, lần sau tạo đủ.
- **Còn lại:** một bước hỏng _mọi lần_ (bug) vẫn làm app không mở được — giờ là crash nhất quán, bản sửa sau thấy DB đúng chỗ nó chờ, nhưng bootstrap
  chưa có màn nào cho lỗi mở DB (câu đọc đầu tiên là `GPLocalization.init`, trước `runApp`). Gần với T4 — chờ bạn chốt. Bước v5 dựng lại index trong
  một transaction; Flex W11 (từ T5) đo trên 50k.

### W10 T3 — mỗi bước dùng schema của chính version đó (05/11, làm sớm, amendment ADR-0029)

> Điểm yếu W9 T6 lộ ra: bước cũ đọc định nghĩa _hiện tại_, nên bước v4 phải giữ bản sao tay `_v4AccountIndex`. Mỗi lần đổi định nghĩa sau sẽ lại phải chép.

- [x] **Sinh từ dump:** `drift_dev schema steps drift_schemas/ lib/core/database/database.steps.dart` → `Schema2`…`Schema5` + `migrationSteps(from1To2: …)`;
      bước v4 tạo index tài khoản của `Schema4` (hình v4). `_v4AccountIndex`, `_v4DestinationAccountIndex` bị xoá.
- [x] **`migrationSteps`, không phải `stepByStep()`:** `stepByStep()` chạy cả chuỗi trong `onUpgrade` không có transaction — tức là bỏ T2. Vòng lặp và
      `_commitAt` giữ nguyên, gọi `migrationSteps` từng version. Version không có bước → `ArgumentError` của drift, vẫn ném trong `_commitAt` nên rollback.
- [x] **Không dùng `make-migrations`** (theo plan bạn duyệt): nó đòi `databases:` trong `build.yaml` và layout riêng `drift_schemas/<db>/`,
      `test/drift/<db>/` → phải dời 5 dump + thư mục generated và sửa §9, trong khi hai lệnh con của nó chạy được trên layout hiện tại.
- [x] **Fixture có kiểu:** `schema generate --data-classes --companions` → `vN.DatabaseAtVN` + companion; mọi `INSERT` thô trong `migration_test.dart`
      thành `_writeAt(vN.DatabaseAtVN(...), ...)`. SQL thô chỉ còn cho lỗi cài sẵn (`fault`) và đọc `sqlite_schema` / `user_version`.
- [x] CLAUDE.md §9 thêm hai lệnh; ADR-0027 ghi chú guard `to >= 5` và bản sao v4 đã hết. `database.steps.dart` (768 dòng sinh) giữ 80 cột nhờ dấu
      `// dart format width=80`, `dart format .` không đụng.
- [x] Test: 28 test DB xanh, không đổi số — đây là đổi cách viết, hành vi giữ nguyên (`migrateAndValidate` vẫn so từng version với dump).

### W10 T4 — DB mới hơn app: từ chối, không đụng gì (05/11, làm sớm, ADR-0030)

> Bạn chọn A (05/11). Drift gọi `onUpgrade(m, 6, 5)` khi version đi lùi; vòng lặp không làm gì, rồi drift ghi `user_version = 5` lên schema v6 → bản cũ
> ghi vào schema nó không biết, và khi cài lại bản mới thì bước 5 → 6 chạy lại trên file đã có nó → lỗi mãi.

- [x] **Tái hiện:** test mới đỏ trên code cũ — file v6 (thêm bảng `budgets`) mở êm, không một lời.
- [x] **Chặn:** `if (from > to) throw GPDatabaseTooNewException(fileVersion: from, appVersion: to)` đầu `onUpgrade`, trước mọi câu lệnh; drift chỉ ghi
      version khi migration thành công nên file giữ nguyên v6. Giống mặc định `SQLiteOpenHelper.onDowngrade` của Android.
- [x] **Bootstrap mở DB trước tiên** (`GPAppDatabase.open()`, ngay sau khi gắn error handler): lỗi gì cũng log kiểu lỗi rồi `runApp(GPDatabaseErrorApp)`
      thay `GPApp`. Bắt `Object` vì bước thiếu ném `ArgumentError`. Trước đây lỗi mở DB bị store ngôn ngữ nuốt, `CategorySeeder` ném trước `runApp` →
      màn trắng — đây cũng là câu trả lời cho phần "còn lại" của T2.
- [x] **`GPDatabaseErrorApp`:** không router, không `getIt`, ngôn ngữ của máy (ngôn ngữ đã chọn nằm trong DB vừa hỏng); `GPEmptyState` + theme. Hai thông
      điệp: file mới hơn → cập nhật app, không có gì bị đổi hay xóa; lỗi khác → dữ liệu vẫn còn, đóng hẳn rồi mở lại, cập nhật nếu còn gặp. Không có nút
      thử lại: drift giữ lỗi migration suốt đời kết nối, kết nối dùng chung với isolate nền — mở lại app là cách sạch. 4 chuỗi mới ở cả en và vi.
- [x] Test (1031 xanh + 1 skip): file v6 bị từ chối hai lần liền với đúng số version, `user_version` vẫn 6, `sqlite_schema` y nguyên, dòng còn; màn lỗi
      hai thông điệp × hai ngôn ngữ, không gì đăng ký trong `getIt`. Helper `_open` của test migration giờ gọi `open()` — đúng đường bootstrap đi.
- **Còn lại:** 6 dòng glue trong bootstrap (dùng `getIt` toàn cục + `runApp`) không có test — soát tay trên máy ở Flex W11 (từ T5): đặt `user_version = 6` cho DB
  của app rồi mở. Chưa soát màn lỗi bằng mắt.

### W10 T6 — một file đi trọn v1 → v5, mỗi version ghi dữ liệu của nó (05/11, làm sớm)

- [x] Một DB duy nhất lên từng version; mỗi version ghi entity nó sinh ra qua fixture có kiểu của chính nó (T3): settings ở v1 (có chuỗi tiếng Việt,
      dấu nháy), 6 tài khoản ở v2 (VND / USD, số dư đầu âm của thẻ tín dụng, 1.000 tỷ — quá 32 bit, một tài khoản lưu trữ, một tombstone), 4 danh mục
      ở v3 (hệ thống theo `name_key`, tự tạo theo `name` + icon / màu, một tombstone), 6 giao dịch ở v4 (chi có ghi chú nhiều dòng có dấu nháy, thu USD,
      chuyển khoản, chi không danh mục, tombstone trỏ vào danh mục đã xoá).
- [x] **So từng cột:** dòng được đọc lại ngay ở version đã ghi nó (`toJson()`), rồi ở v5 qua `DatabaseAtV5` — bốn bảng phải giống hệt.
- [x] **App đọc được:** ở v5 qua chính lớp dòng của app (`AccountRow`: cờ `is_archived` → `bool`, 1.000 tỷ, `deleted_at`), số dư qua
      `TransactionDao.watchAccountBalances` khớp tính tay cho bốn tài khoản đang dùng, `PRAGMA foreign_key_check` rỗng, `integrity_check` = `ok`.
- [x] **Kiểm test có cắn không:** cho bước v5 cộng 1 vào số dư đầu của tài khoản lưu trữ → cả hai test đỏ; hoàn lại.
- [x] Test: 30 test DB xanh (+2).

### W10 Flex — soft delete có ADR, checklist đổi schema (05/11)

- [x] **ADR-0031 — soft delete cho entity đồng bộ** (golden rule 5; blueprint gọi là "0004", số đó đã thuộc về localization). Ghi lại điều code đã làm từ
      W2: xoá = `UPDATE` `deleted_at` + `updated_at` (thiếu `updated_at` thì delta pull không thấy), chặn bằng `deleted_at IS NULL`, không bao giờ ghi
      `version`; tombstone giữ nguyên mọi cột (id của danh mục seed không bị seed lại, list vẫn gọi được tên cha, undo chỉ là xoá `deleted_at`); update
      bỏ qua tombstone; FK không `ON DELETE` vì không gì đồng bộ bị xoá thật; hard delete chỉ cho thứ không đồng bộ (mutation đã ack, logout).
- [x] **Mở cho P4:** khi nào được purge tombstone (server đã có + không thiết bị nào còn đẩy sửa đổi lên id đó), và tombstone có nên bỏ ghi chú khi
      undo không còn với tới — xoá mà nội dung vẫn nằm trên máy là điều người dùng có thể không ngờ.
- [x] **CLAUDE.md §6:** thêm quy tắc soft delete, và mục _On every schema change — in this order_: version đã phát hành là đóng băng (đổi tiếp là
      vN+1), dump + commit, sinh lại steps + fixture, bước `fromNToM` chỉ dùng `schema.*`, không câu lệnh ngoài transaction, test từ vN−1 / v1 / chuỗi
      có dữ liệu, đo 50k nếu dựng lại index, không bao giờ xoá DB.
- **Còn lại:** PR `task/W10` → `dev`, `dev` → `main`, tag `v0.1-local` + `v0.2-db` — chờ bạn cho phép. `dev` đã có W9 (`5beb680`).

---

# PHASE 3 — Backend + Auth

## W11 · 16–22/11 🔴 Supabase schema + RLS

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| T2   | Tạo Supabase project (dev), enable Auth email/password + flavor dev/prod + `env/dev.json`; bước build của CI thêm `--flavor dev` (W4 Q15, CLAUDE.md §9) ✅ Done (08/11, làm sớm) — flavor dev / prod cả Android lẫn iOS, `env/` ngoài git, CI build `--flavor dev`, project dev có email/password, tắt _Confirm email_; ADR-0032; chi tiết ở _W11 T2_ dưới                                                                                                   |
| T3   | Postgres schema mirror local: accounts, categories, transactions (+ `version`, `updated_at`, `deleted_at`) ✅ Done (08/11, làm sớm) — `bigint` ms, CHECK từ vựng + FK theo owner chỉ ở server, RLS bật chưa policy, 35 assertion pgTAP, đã push lên dev; ADR-0033; chi tiết ở _W11 T3_ dưới                                                                                                                                                                  |
| T4   | RLS policy: user chỉ đọc/ghi được row có `owner_id = auth.uid()`. **Test bằng cách thử đọc row của user khác — phải fail** ✅ Done (08/11, làm sớm) — 3 policy / bảng cho `authenticated`, không delete, thu hẹp grant, PK `(owner_id, id)`, 60 assertion pgTAP (local + dev), CI chạy chúng; ADR-0034; chi tiết ở _W11 T4_ dưới                                                                                                                             |
| T5   | Index phía server: `(owner_id, updated_at)` phục vụ delta pull ✅ Done (09/11, làm sớm) — `(owner_id, updated_at, id)` trên cả ba bảng, câu pull W15 được khoá bằng test plan, 50k: 10,5 → 0,06 ms, đã lên dev; ADR-0035; chi tiết ở _W11 T5_ dưới                                                                                                                                                                                                           |
| T6   | Trigger tăng `version` + set `updated_at` phía server ✅ Done (09/11, làm sớm) — khoá theo owner + `greatest(đồng hồ, newest + 1)`: `updated_at` tăng theo thứ tự commit; `version` của server; cột cố định bị từ chối; test race hai phiên trong CI; đã lên dev; ADR-0036; chi tiết ở _W11 T6_ dưới                                                                                                                                                         |
| Flex | ADR _Use Supabase as initial backend_. Ghi lại SQL vào `supabase/migrations/`. **Từ W10 T5:** v4 → v5 trên iPhone 15 — cài đè lên DB thật (sao lưu, so) và DB benchmark 50k ở v4 (đo thời gian dựng lại index); soát tay màn lỗi DB (ADR-0030) ✅ Done (12/11) — ADR-0037; SQL trong `supabase/migrations/` (T3–T6); iPhone 15: v4 → v5 trên bản sao dữ liệu thật giữ đủ mọi dòng, bước v5 ở 50k 145 ms, màn lỗi DB soát tay đạt; chi tiết ở _W11 Flex_ dưới |

> **Từ W10 T5 (chuyển 05/11), Flex tuần này:** v4 → v5 trên iPhone 15, theo quy trình W9 T4.
>
> - **DB thật:** máy còn bản release v4 từ W9 T4 — kiểm lại trước. Sao lưu `Documents/` bằng `devicectl`, cài bản mới bằng `devicectl device install app`
>   (không `flutter install`, lệnh đó gỡ app và xoá dữ liệu), chép ra rồi so: từng dòng, `user_version = 5`, `integrity_check`, hai index đã nới.
> - **50k:** dựng file 50k ở v4 trên host (seed, đưa hai index về hình v4, `user_version = 4`), chép vào app, mở build profile `DATASET=50k`; log
>   `elapsed_ms` theo từng bước trong `_commitAt` (chỉ version + ms, golden rule 9). Đo cả trên host làm mốc. `flutter drive` luôn kèm `--keep-app-running`.
> - **Soát tay ADR-0030:** đặt `user_version = 6` cho DB của app → mở → phải thấy `GPDatabaseErrorApp`, file không đổi; trả về 5 sau đó.

> **Nợ từ W8 (01/11) — làm trước khi vào W11 nếu kịp, không thì tuần đệm W17:** nâng pin lên Flutter ≥ 3.38 (Dart 3.10). Xoá `SceneDelegate` và để
> `flutter` tự migrate runner sang UIScene, đăng ký plugin qua `FlutterImplicitEngineDelegate` (ADR-0023); nâng go_router, drift + drift_flutter,
> `very_good_analysis` mà ADR-0003 đang giữ; build simulator lại chạy được (`lipo` của Xcode 27). Đổi pin là một ADR mới; chạy đủ test + build iOS/Android.

### W11 T2 — hai flavor dev / prod, cấu hình backend ngoài git (08/11, làm sớm, ADR-0032)

> Bạn chọn (08/11): flavor cả iOS lẫn Android, `env/*.json` không commit (có `env/example.json`), project dev tắt _Confirm email_. Lý do chính
> của flavor không phải cái tên: DB local thuộc về một backend, bản dev cài đè lên prod sẽ mở DB của prod, và từ P4 đẩy nó lên dev.

- [x] **prod giữ id cũ** `com.nggiahuy.ghpockit` ("Pockit"): mọi bản đã cài và DB của nó là prod, không gì phải chuyển. Flex tuần này (cài đè
      v4 → v5 trên iPhone) build `--flavor prod`. **dev** là `com.nggiahuy.ghpockit.dev` ("Pockit Dev"): sandbox + DB riêng, cài song song.
- [x] **`default-flavor: dev`** trong `pubspec.yaml`: `flutter run` / `build` / `drive` trơn là dev, prod phải gọi tên → benchmark (ADR-0026) chạy
      trên app dev, không bao giờ gần dữ liệu thật. Chỉ dùng được khi iOS cũng có flavor: flutter tool từ chối `--flavor` khi Xcode project không
      có scheme riêng (`xcodeproj.dart`) — đây là lý do không làm "Android trước".
- [x] **Android:** dimension `env`, dev có `applicationIdSuffix = ".dev"`, mỗi flavor một `resValue` `app_name`, manifest đọc `@string/app_name`.
- [x] **iOS:** 6 configuration `{Debug,Profile,Release}-{dev,prod}` thay 3 cái cũ, scheme `dev` / `prod` thay `Runner` (giống project flavor mẫu
      của chính Flutter). Mỗi configuration của Runner có `Flutter/<Configuration>.xcconfig` riêng: include file Pods của chính nó +
      `Generated.xcconfig` + `dev.xcconfig` / `prod.xcconfig` (bundle id + `APP_DISPLAY_NAME`, `Info.plist` đọc). Một file mỗi configuration vì
      CocoaPods sinh một xcconfig mỗi configuration và chỉ nối configuration nào include nó → `pod install` không cảnh báo, tự nối lại `RunnerTests`
      đủ 6. pbxproj sửa bằng gem `xcodeproj` (đi kèm CocoaPods), không sửa tay; diff chỉ đụng configuration + file ref, 6 ref
      `Pods-*.debug/release/profile.xcconfig` mồ côi đã xoá. `pod install` cần `LANG=en_US.UTF-8`, thiếu thì Ruby 3.4 ném
      `Unicode Normalization not appropriate for ASCII-8BIT`.
- [x] **Env:** `--dart-define-from-file=env/<flavor>.json`; `.gitignore` chặn `/env/*.json` trừ `env/example.json` (hai key rỗng: `SUPABASE_URL`,
      `SUPABASE_PUBLISHABLE_KEY`). Publishable key không phải bí mật (nằm trong mọi bản build, RLS mới là chốt — T4), nhưng file này là chỗ một
      secret thật sẽ lọt vào sau này. Chưa dòng Dart nào đọc hai key: người đọc đầu tiên là W12 T2.
- [x] **CI:** `flutter build apk --debug --flavor dev --dart-define-from-file=env/example.json` — build cần key tồn tại, không cần giá trị, nên CI
      không giữ credential nào. Một flavor là đủ: Gradle configure mọi variant ở mỗi lần build, khối `prod` hỏng thì build dev cũng đỏ.
- [x] **Dart:** đúng một dòng — `app bootstrapped` log thêm `flavor` (`appFlavor`); không log URL hay key.
- [x] `.vscode/launch.json`: dev, dev + dữ liệu mẫu, prod — đều kèm `--flavor` + file env. CLAUDE.md §9–§10, §14; README (_Flavors and env_, CI).
- [x] **Kiểm:** APK debug dev / prod / không `--flavor` → `aapt dump badging`: `com.nggiahuy.ghpockit.dev` "Pockit Dev", `com.nggiahuy.ghpockit`
      "Pockit", không flavor = dev. iOS release `--no-codesign` hai flavor → `Info.plist` đã build: `com.nggiahuy.ghpockit.dev` "Pockit Dev",
      `com.nggiahuy.ghpockit` "Pockit". Format / analyze sạch; test 1031 xanh + 1 skip, không đổi số — không có hành vi Dart mới để test.
- [x] **Project Supabase dev đã tạo (08/11)**, `env/dev.json` đã điền. Lần đầu dán nhầm link dashboard (`supabase.com/dashboard/project/<ref>`)
      vào `SUPABASE_URL` — URL API là `https://<ref>.supabase.co`, đã sửa; README giờ ghi rõ. `GET /auth/v1/settings` → HTTP 200, `email: true`,
      `disable_signup: false`.
- [x] **_Confirm email_ đã tắt (08/11):** lần kiểm đầu ra `mailer_autoconfirm: false`, bạn tắt trong dashboard, lệnh kiểm ở README
      (_Flavors and env_) chạy lại ra `email: true`, `disable_signup: false`, `mailer_autoconfirm: true`.
- **Còn lại / cho W12:** chặn ghép sai flavor với file env (`--flavor prod` + `env/dev.json`) cần người đọc config — W12 T2, cùng lúc quyết URL
  rỗng nghĩa là gì (nhiều khả năng: chạy local-only). Lần đầu build iOS dev lên máy thật, automatic signing tạo App ID `.dev` + profile. Dữ liệu
  mẫu / DB benchmark cũ trên simulator nằm lại ở app id cũ; build dev bắt đầu với DB rỗng.

### W11 T3 — schema Postgres soi gương bản local, chặt hơn ở chỗ server làm được (08/11, làm sớm, ADR-0033)

> Bạn chọn (08/11): Supabase CLI + Docker (stack local, test pgTAP), timestamp `bigint` epoch ms, có CHECK từ vựng ở server. Máy chưa có
> Postgres / Docker → đã cài `supabase` 3.0.0 (Homebrew tap) và OrbStack (cask); OrbStack chạy ngay, không cần thao tác.

- [x] **`supabase init`** ở gốc repo: `supabase/config.toml` (Postgres 17; sign-up bật, `enable_confirmations = false` — khớp project dev, không
      phải sửa), `supabase/.gitignore` (`.temp/`, `.branches/`). Migration đầu: `supabase/migrations/20261108143955_create_synced_tables.sql`.
- [x] **Ba bảng, cùng tên cột và nullability, bỏ `sync_status`** (trạng thái sync của máy). `TEXT` id → `uuid`; owner → `uuid` tham chiếu
      `auth.users on delete cascade` (`'local'` không bao giờ qua được: lỗi `22P02`, đúng như `owner_id.dart` mong); mọi `INTEGER` → `bigint`
      (tiền — ADR-0007, timestamp, `version`); không default, cùng lý do với local.
- [x] **`bigint` ms, không `timestamptz`:** cursor W15 `(updated_at, id)` so đúng giá trị client lưu; `timestamptz` có micro giây → cursor làm
      tròn ms sẽ gửi lại dòng cuối trang mãi, trừ khi mọi lần ghi phía server đều cắt. T6 lấy "bây giờ, theo ms" từ một helper.
- [x] **Chặt hơn local, có chủ đích:** CHECK từ vựng trên ba cột `type` (SQLite phải dựng lại bảng mới đổi được nên local không có — ADR-0009;
      Postgres một `ALTER`), `currency_code ~ '^[A-Z]{3}$'` (đúng luật của `Money`), ràng buộc cấp bảng có tên
      (`transactions_destination_iff_transfer`…) để lỗi tự nói luật nào — test khớp theo tên, W14 map lỗi được.
- [x] **FK theo owner:** con tham chiếu `(id, owner_id)` của cha, cha có `unique (id, owner_id)`. Kiểm FK chạy bằng quyền chủ bảng, bỏ qua RLS
      → FK thường sẽ nhận giao dịch trỏ vào tài khoản / danh mục của người khác (id danh mục seed còn tính được từ uid — ADR-0002). Đúng với
      mọi role, kể cả service role mà RLS bỏ qua.
- [x] **RLS bật ngay trong migration tạo bảng, chưa policy:** Data API mở `public` cho ai có publishable key (vốn công khai) ngay khi bảng
      tồn tại → từ lúc lên dev tới T4, anon / authenticated không đọc ghi được gì. T4 thêm policy theo owner.
- [x] **Không index nào ngoài PK và unique:** query đầu tiên của server (delta pull) có index ở T5 — luật ADR-0009 áp cho cả server.
- [x] **Test** `supabase/tests/database/synced_tables.test.sql`, 35 assertion: hình dạng từng bảng (cột, kiểu, nullability, thứ tự — qua
      `information_schema`), không default, RLS bật; nhận những gì local nhận (10^15, danh mục đã xoá mềm, hai `name_key` NULL, cùng `name_key`
      cho owner khác); từ chối owner `'local'` / không phải user, từ vựng, tiền tệ thường / 2 chữ, số tiền 0 / âm, ba luật chuyển khoản, danh mục
      không tên, seed trùng, 4 kiểu tham chiếu chéo owner; authenticated không thấy cả dòng của mình, không insert được, anon không thấy gì;
      xoá user kéo theo cả ba bảng của họ, user khác còn nguyên.
- [x] **Test có cắn:** FK thường trên `account_id` + tắt RLS `accounts` → 5 assertion đỏ đúng chỗ (RLS, 2 tham chiếu chéo, đọc / ghi của
      authenticated); khôi phục → 35 xanh. Lỗi gặp khi viết: domain của `information_schema` mang collation "C" (Postgres ≥ 12) → `results_eq`
      không so được với literal; ép `collate "default"`.
- [x] CLAUDE.md §4 (`supabase/`), §5 (Supabase CLI + pgTAP), §6 (_The server copy_), §9 (lệnh `supabase`), §14; README (_Server schema_).
- [x] **Đã lên dev (08/11):** bạn `supabase login` + `supabase link`; `supabase db push --remote --dry-run` chỉ có đúng migration này, không
      seed / role; push xong, `supabase migration list --remote` local = remote. Data API bằng publishable key: `[]` cho cả ba bảng, insert bằng anon
      → `42501` (RLS) — từ giờ tới T4 không gì lộ ra. CLI 3.x nhắm stack local nếu thiếu `--remote` (đã sửa CLAUDE.md §9, README, ADR-0033).
- [x] **pgTAP trên dev: 35 xanh (08/11).** Hai lần đầu đỏ ở `plan()`. Đoán đầu (thiếu `extensions` trong `search_path`) không đủ; file chẩn
      đoán chỉ đọc cho thấy CLI đăng nhập bằng role tạm `cli_login_postgres` — thành viên của `postgres` nhưng không kế thừa quyền, nên không
      có USAGE trên `extensions`. Test giờ tự `set local role postgres` + `set local search_path = public, extensions`, và quay về `postgres` thay
      cho `reset role` (vốn trả về role tạm). Sau khi chạy: pgTAP đã gỡ, cả ba bảng 0 dòng, không còn user test.
- **Còn lại / cho sau:** CI chưa chạy `supabase test db` (cần `supabase/setup-cli` + `supabase db start` trên runner) — hợp nhất ở T4, khi test
  RLS là thứ đáng chặn PR nhất. Luật "currency của account / type của category không đổi được" (ADR-0010) là trigger → T6. Cho phép xoá
  `deleted_at` của tombstone (Hoàn tác, ADR-0017) là chuyện policy → T4.

### W11 T4 — mỗi owner chỉ đọc / ghi dòng của mình (08/11, làm sớm, ADR-0034)

> Bạn chọn (08/11): đổi PK sang `(owner_id, id)` ngay khi bảng trên dev còn rỗng; cho push + chạy test trên dev sau khi local xanh. Tự quyết
> theo luật sẵn có: client không hard delete (golden rule 5, ADR-0031); CI chạy pgTAP (đã hẹn ở T3).

- [x] **Grant mặc định của Supabase là "tất cả"** cho `anon` và `authenticated` — kể cả `DELETE` và `TRUNCATE`, mà `TRUNCATE` không qua RLS.
      Migration `20261108150301_owner_access.sql`: `revoke all` khỏi cả hai, rồi chỉ `grant select, insert, update` cho `authenticated`. `anon`
      không còn gì: chưa đăng nhập thì app đọc DB local, không bao giờ đọc server.
- [x] **3 policy / bảng, đều `to authenticated`**, trên `owner_id = (select auth.uid())` — subselect để `auth.uid()` chạy một lần mỗi câu lệnh,
      không phải mỗi dòng. Update có cả `using` lẫn `with check` → không chuyển dòng sang owner khác được. Update không ràng `deleted_at` → Hoàn
      tác (ADR-0017) chạy được trên server. Không policy / grant delete → xoá báo "permission denied", không lặng lẽ xoá 0 dòng; purge tombstone
      (P4) là job server dưới service role.
- [x] **PK `(owner_id, id)`** thay `(id)` và thay luôn `unique (id, owner_id)` của T3 làm đích cho các FK theo owner (giữ nguyên tên). RLS lọc
      dòng nhưng không lọc tính duy nhất: với PK toàn cục, A chèn trước id của B (id danh mục seed tính được từ uid — ADR-0002) là chặn được lần
      ghi của B và biết id đó tồn tại qua `23505`. Cột đầu `owner_id` còn phục vụ luôn bộ lọc của policy.
- [x] **Test** `supabase/tests/database/owner_access.test.sql`, 29 assertion — gồm đúng câu ROADMAP: A hỏi dòng của B theo id (tài khoản, danh
      mục, giao dịch) → không ra gì. Thêm: grant xét trên **mọi** bảng `public` (bảng sau quên revoke là đỏ), policy, PK; A đọc đủ dòng của mình kể
      cả tombstone; ghi dưới tên B / sửa dòng B / chuyển dòng cho B / delete / truncate đều bị chặn; dùng id của B → A có dòng riêng, B vẫn ghi
      được dòng mình; trùng id trong cùng owner vẫn `23505`; token không `sub` không thấy gì; anon bị từ chối hẳn. `synced_tables.test.sql` bỏ 4
      assertion "chưa ai đọc được cho tới T4" → 31.
- [x] **Test có cắn:** policy đọc `accounts` thành `using (true)` + bỏ `revoke` + `categories` giữ PK `(id)` → 13 assertion đỏ; trong đó `TRUNCATE`
      của A xoá sạch bảng thật. Khôi phục → 60 xanh.
- [x] **CI:** job mới `server schema (pgTAP)` cạnh `quality` — `supabase/setup-cli@v1` (CLI ghim 3.0.0), `supabase db start` (dựng lại mọi
      migration trên Postgres mới), `supabase test db`. Chưa chạy lần nào: workflow chỉ chạy trên PR vào `dev` / `main`. Thành required check khi
      bạn thêm nó vào ruleset (README đã ghi).
- [x] **Lên dev (08/11):** dry-run đúng một migration → push → `migration list --remote` khớp cả hai. Data API bằng publishable key: cả ba bảng →
      `42501 permission denied` (HTTP 401) thay cho `[]`. `supabase test db --remote`: 60 xanh. Sau đó: 9 policy, 0 dòng, không user test, không
      pgTAP.
- [x] CLAUDE.md §6 (_Access_), §14; README (job CI, ruleset).
- **Còn lại / cho sau:** chạy job CI lần đầu ở PR W11 (CLAUDE.md §10: tuần đụng CI thì nên mở PR draft sớm). Hàm server của W14 / W15 nên là
  `SECURITY INVOKER` để policy này còn áp dụng — `SECURITY DEFINER` bỏ qua RLS, phải tự kiểm `auth.uid()`; upsert của W14 nhắm
  `(owner_id, id)` với `owner_id` lấy từ `auth.uid()`, không từ payload.

### W11 T5 — index cho delta pull, kết thúc bằng `id` (09/11, làm sớm, ADR-0035)

> Bảng ghi `(owner_id, updated_at)`. Cursor của pull là cặp `(updated_at, id)` (system-design §6.2) nên index thêm `id` — đúng quy ước index
> local (ADR-0009) — và có trên cả ba bảng, vì bảng nào cũng được pull theo cursor.

- [x] Migration `20261109140319_delta_pull_indexes.sql`: `<bảng>_owner_id_updated_at_id` trên `transactions`, `accounts`, `categories`. Có `id` thì
      `ROW(updated_at, id) > ROW(cursor)` là một điều kiện index ngay sau `owner_id`, và index trả dòng đúng thứ tự cursor. Thiếu `id`, index chỉ
      lo `updated_at >= cursor`: mọi dòng trùng timestamp (danh mục seed, ghi theo lô) bị đọc rồi lọc, cộng `Incremental Sort`. `CREATE INDEX`
      thường vì bảng rỗng; có dữ liệu rồi thì `CONCURRENTLY`, ngoài transaction của migration.
- [x] **Câu pull W15 được khoá từ giờ:** test chạy đúng câu đó bằng `authenticated` qua RLS — W15 đổi hình câu query là test đỏ.
- [x] **Đo ở 50k** (`supabase/benchmarks/delta_pull.sql`, host M1, 10 owner × 50k chung một bảng, chạy rồi rollback; lần thứ ba, cache nóng):
      trang đầu 200 dòng 0,063 ms / 204 buffer có index, 10,5 ms / 1266 buffer chỉ có PK; tăng dần 10 thay đổi 0,012 ms / 13 buffer so với
      5,2 ms / 1266 buffer, lọc bỏ 49 990 dòng. Không index thì chi phí theo cả lịch sử của owner; có index thì theo cỡ trang. RLS gộp
      `owner_id = (InitPlan 1).col1` vào `Index Cond`. Bản hai cột: 0,095–0,103 ms / 0,016 ms — gần như nhau khi timestamp không trùng.
- [x] **Test** `supabase/tests/database/delta_pull.test.sql`, 4 assertion: định nghĩa ba index; với từng bảng, plan của câu pull (tắt seq scan,
      bitmap scan, sort) là một index scan trên đúng index đó, owner + row comparison trong `Index Cond`, không sort — đỏ thì in nguyên plan.
- [x] **Test có cắn:** `transactions` chỉ `(owner_id, updated_at)` + bỏ index `accounts` → 3 đỏ (plan in ra `updated_at >= 0` + `Filter` +
      `Incremental Sort`; `accounts_pkey` + `Sort`). Khôi phục → 64 xanh.
- [x] CLAUDE.md §6 (_Indexes_), §9 (lệnh benchmark server), §14; `docs/benchmarks/README.md` (_Server_).
- [x] **Lên dev (09/11, cùng T6):** push, `migration list --remote` khớp, `supabase test db --remote` xanh, có đủ 3 index pull.
- **Mở cho T6 (quan trọng) — đã giải ở T6, ADR-0036:** cursor theo timestamp bỏ sót dòng commit lệch thứ tự — hai máy cùng owner push cùng lúc, push 1 đóng dấu t=1 nhưng
  commit sau push 2 (t=2), pull ở giữa đã vượt t=2 → dòng của push 1 không bao giờ được pull. Trigger `updated_at` của T6 phải tăng theo thứ tự
  commit cho từng owner (vd. khoá theo owner rồi `greatest(now, mới nhất của owner + 1)` — đúng lookup mà index này phục vụ).

### W11 T6 — server đóng dấu mọi lần ghi, theo thứ tự commit của từng owner (09/11, làm sớm, ADR-0036)

> Bạn chọn (09/11): khoá theo owner + "newest + 1", thay vì bộ đếm `change_seq` hay để W15 tự xử; cho push T5 + T6 lên dev. Giải đúng câu hỏi
> T5 để mở: cursor theo timestamp bỏ sót dòng commit lệch thứ tự.

- [x] Migration `20261109143253_server_stamps.sql`, hàm ở schema `private` (Data API chỉ mở `public`; `anon` / `authenticated` không có usage):
  - **Trigger dòng `<bảng>_stamp_write`:** khoá `pg_advisory_xact_lock` theo owner (giữ tới commit), rồi `updated_at = greatest(đồng hồ ms,
newest của owner trên cả ba bảng + 1)`; `version` = 1 khi insert, cũ + 1 khi update — bỏ qua giá trị client gửi. `created_at` giữ của
    client (dòng offline được tạo lúc người dùng tạo). Đọc newest **sau** khi có khoá: READ COMMITTED cho câu lệnh đó snapshot mới, thấy lần
    ghi trước của owner đã commit. Lookup chỉ đọc index pull của T5.
  - **Trigger câu lệnh `<bảng>_lock_caller`:** khoá theo `auth.uid()` **trước** khi dòng nào bị khoá — `UPDATE` khoá dòng trước khi trigger dòng
    chạy, nên chỉ khoá ở trigger dòng thì hai transaction nhiều dòng của cùng owner có thể deadlock. Trigger dòng khoá lại theo `owner_id` (phủ
    service role; khoá đã giữ thì miễn phí).
  - **Trigger dòng `<bảng>_fixed_columns`:** đúng những cột mà `toPatch` local bỏ ra — cả ba bảng `id`, `owner_id`, `created_at`; `accounts.
currency_code`, `categories.type` (ADR-0010); `categories.name_key`, `is_system` (định danh dòng seed, ADR-0002) → `23514`,
    `<bảng>_<cột>_fixed`. `IS DISTINCT FROM` nên gửi lại cả dòng với cột cố định không đổi vẫn qua. Chạy trước trigger đóng dấu (cùng thời
    điểm thì theo tên) → chuyển dòng sang B giờ trả `23514` trước khi RLS kịp trả `42501`; assertion T4 sửa theo.
- [x] **Test** `supabase/tests/database/server_stamps.test.sql`, 24 assertion: insert → version 1 + đồng hồ server, giữ `created_at`; update →
      +1 và tiến lên; dấu tăng nghiêm ngặt qua cả ba bảng kể cả trong cùng một ms; cài sẵn một dấu năm 2100 (đồng hồ lùi) → lần ghi sau = cài sẵn + 1; owner khác không bị ảnh hưởng; xoá mềm + hoàn tác là version 3 và được đóng dấu sau dòng mới nhất; 8 cột cố định bị từ chối, cột sửa
      được vẫn sửa được, gửi lại nguyên dòng vẫn qua; ghi bằng service role giữ khoá của owner; câu lệnh của người đăng nhập dù không khớp dòng
      nào vẫn giữ khoá của họ; `private` ngoài tầm Data API.
- [x] **Test race hai phiên thật** `supabase/tests/concurrency/commit_order.sh` (pgTAP một phiên không dựng được): push 1 đóng dấu rồi giữ
      transaction 5 s, push 2 chạy sau, một lần pull xen giữa → push 2 chờ khoá `Lock:advisory`; pull giữa chừng không thấy dòng nào; pull kế từ
      cursor đó trả cả hai, push 1 trước; push 2 đóng dấu sau push 1. Ghi thật vào DB local, xoá user (cascade) khi thoát. CI chạy sau pgTAP.
- [x] **Test có cắn:** bỏ hai lệnh khoá → push 2 không chờ, commit trước; pull giữa chừng thấy 1 dòng (của push 2) và cursor nhảy qua; pull
      kế không trả gì → **dòng của push 1 mất vĩnh viễn** — đúng lỗi ADR này sinh ra để chặn; thêm 2 assertion khoá pgTAP đỏ. Khôi phục → 88 +
      4 xanh. Lần đầu script giữ 3 s là không đủ: vòng chờ (~0,2 s mỗi `docker exec`) chạy quá giờ, lần pull rơi sau cả hai commit → giữ 5 s.
- [x] **Lên dev (09/11):** dry-run đúng T5 + T6 → push → `migration list --remote` khớp cả bốn; `supabase test db --remote` 88 xanh; sau đó: 9
      trigger, không trigger nào tắt (test có tắt / bật một trigger trong transaction đã rollback), 3 index pull, 0 dòng, không user test, không
      pgTAP. Script race chỉ chạy local (cần `docker exec`).
- [x] ADR-0035 ghi đã giải; CLAUDE.md §6 (_Stamps_), §9 (lệnh script race), §14; README (CI).
- **Cho W14:** lấy `serverVersion` / `serverUpdatedAt` từ phản hồi push (system-design §6.2 đã định); hàm push nên lấy khoá owner ngay đầu lô và là
  `SECURITY INVOKER`; giữ READ COMMITTED.

### W11 Flex — ADR Supabase (09/11), iPhone 15 (12/11)

- [x] **ADR-0037 — Supabase là backend đầu tiên** (blueprint đặt slot "0005", số đó đã thuộc design tokens). Ghi lại điều T2–T6 đã dựng trên nó:
      dùng Auth + Postgres + RLS + Data API (RPC), chưa dùng Realtime / Storage / Edge Functions; luật server nằm trong SQL có version và test;
      sync đi qua hàm Postgres `SECURITY INVOKER` gọi bằng RPC, hợp đồng JSON của system-design §6.2 giữ trung lập; Supabase dừng ở tầng data
      (`AuthRepository`, `SyncRemoteDataSource`, không kiểu Supabase nào vào domain) → đường sang NestJS của blueprint §31 vẫn mở.
- [x] **Cái giá ghi rõ:** luật ở hai ngôn ngữ (Dart + SQL) phải đổi cùng PR; dính `auth.users` / `auth.uid()` / quy ước PostgREST — rời Supabase
      là chuyển user giữ id + viết lại policy; migration lên dev bằng tay nên có thể lệch repo (đã lệch 09/11: T6 lên dev trước khi commit) → trước
      PR chạy `supabase migration list --remote`; gói free tạm dừng project im lặng khoảng một tuần; region cố định khi tạo — dev ở **Seoul**
      (`ap-northeast-2`, không phải Singapore như gợi ý lúc T2), region của prod phải chọn có chủ đích.
- [x] **SQL trong `supabase/migrations/`:** xong từ T3–T6 (bốn migration).
- [x] CLAUDE.md §14.
- [x] **iPhone 15 (12/11, từ W10 T5).** Trước khi đụng vào gì: tắt app, sao lưu `Documents/` bằng `devicectl device copy from` (SHA-256
      `ef6cbcfa…`, giữ ở scratchpad của phiên). **DB thật đã ở v5 sẵn**, không còn là v4 như W10 T5 giả định: `user_version` 5, hai index đã nới,
      `integrity_check` ok, 4 tài khoản / 11 danh mục / 49 giao dịch — một lần cài nào đó giữa 03/11 và 11/11 đã nâng nó.
- [x] **v4 → v5 trên dữ liệu thật (bạn chọn: dựng lại v4 từ bản sao).** Bản sao: hai index về đúng SQL v4 của `drift_schema_v4.json`,
      `user_version = 4`, dữ liệu giữ nguyên (mã băm từng bảng khớp). Ghi vào app prod, đọc ngược lại để chắc, cài đè bản `--flavor prod` của
      branch bằng `devicectl device install app` (3 s), mở app. Kết quả: `user_version` 5, `integrity_check` ok, không vi phạm FK, **mã băm cả 4
      bảng khớp bản sao lưu**, schema giống hệt file v5 gốc (15 mục). Cài đè bằng flavor prod giữ nguyên container — điều ADR-0032 hứa, giờ đã
      thấy trên máy thật. So sánh chỉ in số đếm và mã băm, không in dòng nào.
- [x] **50k (ADR-0027):** app dev tự seed file 50k trên máy (27,7 MB, 50.000 giao dịch, 5 tài khoản) ở v5; trên host đưa hai index về v4 +
      `user_version = 4`; mỗi lần đo chép file v4 vào app dev rồi mở. Bước v4 → v5: **291 / 145 / 122 ms, trung vị 145 ms** (lần đầu sau khi
      khởi động lại máy, cache lạnh); sau mỗi lần: v5, toàn vẹn, đủ 50.000 dòng, đúng schema v5. Host (cùng câu lệnh, SQLite hệ thống của macOS
      qua Python, M1): 224 / 193 / 195 ms — khác bản SQLite app đóng gói, chỉ so cỡ. Ghi vào ADR-0027, ADR-0029, `docs/benchmarks/50k.md`.
- [x] **Code:** `_commitAt` log `migration step committed` với `version` + `elapsed_ms` của từng bước, không gì từ dòng (golden rule 9);
      `GPAppDatabase` nhận `GPAppLogger?`, DI truyền vào. Test mới: v3 → v5 log đúng hai bước 4 và 5, mỗi bước đúng hai trường. 1032 xanh + 1 skip.
- [x] **Soát tay ADR-0030:** file 50k của app dev ở `user_version = 6` → app mở ra màn lỗi với thông điệp cập nhật (bạn xác nhận trên máy), app
      không crash, file chép ra **giống từng byte**, vẫn 6; trả về 5 → app mở bình thường, file v5 toàn vẹn.
- [x] **Cách đo, rút ra:** `flutter run` trên iOS chỉ đọc stdout/stderr từ VM service, **không** đọc luồng Logging — log `developer.log` của app
      không bao giờ hiện ở đó; `--start-paused` + tự nghe VM service thì kẹt vì `flutter run` dò VM service hơn 200 s và để lại một lệnh
      `devicectl install` mồ côi làm treo mọi lần cài sau; app dev dừng sẵn không tắt được kể cả SIGKILL → phải khởi động lại máy. Cách chạy
      được: một bản build tạm in thêm ra stdout (`dart:io`), đọc qua `devicectl device process launch --console`, ~10 s mỗi lần đo; mã nguồn khôi
      phục ngay sau khi build, bản dev sạch cài lại sau đó. App prod không bị tắt hay ghi trong lúc đo.

## W12 · 23–29/11 🔴 Auth client

| Ngày | Task                                                                                                                                                                                                                                                                                                                                        |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | `AuthRepository` interface + Supabase impl (sign up / in / out) ✅ Done (15/11, làm sớm) — gói Dart thuần `supabase`, session trong bộ nhớ tới T4, file env có `ENV_FLAVOR`, file rỗng = local-only; ADR-0038; chi tiết ở _W12 T2_ dưới                                                                                                     |
| T3   | Login + Register UI + validation ✅ Done (15/11, làm sớm) — `AuthCredentials` + 3 use case, `AuthFormBloc` một form cho cả đăng nhập / đăng ký, lỗi theo trường từng cái một (ADR-0016), `GPTextField` có mật khẩu; chưa nối router (T5); chi tiết ở _Kế hoạch W12_ dưới                                                                    |
| T4   | Session restore khi mở app; `AuthBloc` state machine (unknown → authenticated / unauthenticated) ✅ Done (16/11, làm sớm) — session trong Keychain / Keystore (`flutter_secure_storage` 10.3.4), khôi phục không cần mạng trước frame đầu, bỏ sau khi cài lại, dừng refresh khi app ở nền; ADR-0039; chi tiết ở _Kế hoạch W12_ dưới         |
| T5   | `go_router` redirect guard theo auth state → **đổi 15/11 (quyết định E):** đăng nhập tùy chọn ✅ Done (18/11, làm sớm) — `/login`, `/register` ngoài shell, guard chỉ trên hai route đó, `AuthBloc` trên router, thẻ Đồng bộ trong Cài đặt; đăng ký → claim → mở lại app chạy thật trên simulator; ADR-0041; chi tiết ở _Kế hoạch W12_ dưới |
| T6   | Logout: **xoá sạch local DB + secure storage + cancel sync**. Đây là chỗ rất hay bị làm ẩu — xoá con trước cha vì FK, hoặc xoá hẳn file DB (ADR-0009) ✅ Done (24/11, làm sớm) — từ chối khi còn thay đổi chưa sync, xoá con trước cha trong một transaction, giữ `settings`, owner về `'local'` + seed lại; ADR-0042                       |
| Flex | Token lưu ở `flutter_secure_storage`, không SharedPreferences. Audit log xem có leak token không ✅ Done (24/11) — token đã ở Keychain / Keystore từ T4 (ADR-0039); audit sạch, test chặn listener `package:logging` / print, redactor che `session` / `jwt`; Trang chủ chào "Xin chào"                                                     |
| Thêm | Chế độ giao diện chọn tay: sáng / tối / theo hệ thống, lưu trong `settings`, đổi ở trang Cài đặt (thêm 15/11, sau T6 — chi tiết ở _Kế hoạch W12_ dưới) ✅ Done (24/11) — `GPAppearance` đọc trước frame đầu, key `theme.mode`, radio list trong Cài đặt; ADR-0043                                                                           |

> **Nợ từ W8 (01/11), làm trước T6:** đăng nhập lần đầu phải **claim dữ liệu `'local'`** —
> `UPDATE … SET owner_id = :uid, updated_at = :now, version = version + 1 WHERE owner_id = 'local'` trên cả ba bảng, trong một transaction, rồi
> enqueue như mutation tạo mới (ADR-0001). Test: ghi offline vài ngày rồi mới đăng ký → dữ liệu còn nguyên và thuộc user. Không có bước này thì bản có
> auth làm ẩn dữ liệu đang ghi trên máy, và T6 (logout xoá DB) xoá luôn. Cùng tuần: lời chào "Xin chào, <tên>" trên Home (canvas `W8Home`) khi đã có hồ sơ.

### Kế hoạch W12 (chốt 15/11)

> Bạn chốt (15/11) năm quyết định dưới đây, mỗi cái thành một ADR **cùng PR với code của nó** (golden rule 10). Thứ tự làm khác bảng: claim
> dữ liệu `'local'` đi trước T5 / T6, vì logout xoá DB mà chạy trước claim là xoá luôn dữ liệu đang ghi trên máy.
>
> **Thứ tự:** T2 ✅ → T3 → T4 (gồm secure storage của Flex) → Claim → T5 → T6 → chế độ giao diện → Flex. UI của login / đăng ký / chế độ
> giao diện vẽ trước trên canvas _Pockit Design_.

**Năm quyết định đã chốt**

- **A — repository biết owner qua `GPOwnerContext`** (core), đọc ở mỗi lần gọi; thay hằng `localOwnerId` đang tiêm lúc DI. Không đăng ký lại
  repository khi auth đổi: một singleton đổi giá trị dễ test hơn một scope get_it, và không bloc nào giữ repository cũ.
- **B — claim đổi id danh mục seed sang v5(uid, key)**, cập nhật `category_id` của giao dịch theo, cùng một transaction với lần đổi owner.
  Giữ v5(`'local'`, key) thì máy thứ hai seed ra v5(uid, key) → danh mục trùng, và `CategorySeeder` seed thêm một bộ cho uid.
- **C — chặn logout khi còn dòng chưa sync** (`sync_status = 'pending'`), tới khi push chạy được (W14). Trước đó mọi dòng đều pending, nên
  logout ở W12–W13 bị chặn và màn hình nói vì sao; nới ra thành hộp xác nhận kèm số dòng khi P4 có push.
- **D — logout giữ bảng `settings`** (ngôn ngữ, chế độ giao diện): cài đặt của máy, không phải dữ liệu của người dùng, và không sync.
- **E — đăng nhập là tùy chọn, chỉ để sao lưu và đồng bộ** (offline-first). App dùng đầy đủ khi chưa đăng nhập, dữ liệu thuộc `'local'`;
  màn đăng nhập mở từ thẻ "Đồng bộ nhiều thiết bị" trong Hồ sơ, có nút đóng. Không redirect người chưa đăng nhập về `/login`, không splash
  chờ auth: UI đọc DB local, trạng thái auth chỉ đổi thẻ Đồng bộ. Thay cho "chặn theo auth state" ở dòng T5 của bảng.

**T3 — Login + Register UI + validation** ✅ (15/11)

- [x] **`AuthCredentials`** (value object trong `domain/entities/`): email trim, rỗng → `authEmailEmpty`, sai dạng (`a@b.c`, không khoảng
      trắng — server quyết phần còn lại) → `authEmailInvalid`; mật khẩu không trim, rỗng → `authPasswordEmpty`; sign-up < 6 →
      `authPasswordTooShort` (khớp `minimum_password_length` trong `supabase/config.toml`). Sign-in không kiểm độ dài: tài khoản cũ có thể có
      mật khẩu ngắn hơn luật mới, để server quyết. Kiểm email trước mật khẩu → lỗi đầu tiên là trường trên cùng (ADR-0016).
- [x] Ba mã mới (`authEmailEmpty`, `authPasswordEmpty`, `authPasswordTooShort`), copy en / vi không ghi con số (quy ước: giới hạn nằm ở
      domain, hiện cạnh trường — helper "Ít nhất 6 ký tự." dưới ô mật khẩu lúc đăng ký).
- [x] `SignInUseCase`, `SignUpUseCase` (kiểm `AuthCredentials` rồi mới gọi repository), `SignOutUseCase` (chỉ kết thúc session; xoá dữ liệu là
      T6). Input `toLog()` rỗng: cả hai trường là thông tin đăng nhập.
- [x] **Một `AuthFormBloc` thay vì hai bloc**, `AuthFormMode { signIn, signUp }` đổi tại chỗ và giữ cả email lẫn mật khẩu — "Email này đã có
      tài khoản" có nút "Đăng nhập với email này". Form một state (`status`, `_copyWith`), sửa trường nào xoá lỗi của trường đó hoặc lỗi không
      thuộc trường nào (ADR-0016); gửi thêm lần nữa hay đổi mode lúc đang gửi đều bị bỏ qua. `toString` không in email / mật khẩu.
- [x] `AuthFormField.fromFailure` không wildcard: email / mật khẩu lên trường; sai thông tin, rate limit, mạng, không có backend lên banner.
- [x] **`GPTextField`** thêm `obscureText` (luôn tắt autocorrect + gợi ý), `autocorrect`, `autofillHints`, `trailing` (nút hiện / ẩn mật khẩu).
- [x] `AuthPage` / `AuthView`: nút đóng (`popOrGoNamed` về Home), `AutofillGroup` + `finishAutofillContext` lúc thành công để trình quản lý
      mật khẩu lưu; thành công → đóng + snackbar "Đã đăng nhập." / "Đã tạo tài khoản." (canvas vẽ một màn xác nhận có câu claim — để tới khi
      có Claim). Chuỗi mới ở `GPLocaleBaseAuth`, cả en / vi. Chưa nối router (T5).
- [x] Test: `AuthCredentials` (11), ba use case (8), field enum (3), bloc (13), trang qua `GoRouter` thật (11, có tiếng Việt), `GPTextField`
      (+2). Format / analyze sạch; test 1081 → 1129 xanh + 1 skip.
- [x] Canvas `W12Auth`: lỗi theo trường từng cái một (trước vẽ cả hai cùng lúc), copy "Mật khẩu quá ngắn." khớp code.

**T4 — session restore + `AuthBloc`** ✅ (16/11, ADR-0039; secure storage của Flex dời vào đây)

- [x] `flutter_secure_storage` **10.3.4** (bạn duyệt 16/11; bản mới nhất resolve được trên Dart 3.9.2, 11.x đã có) sau `GPSecureStore`
      (`core/security`) — chỉ `GPFlutterSecureStore` import gói. iOS `first_unlock_this_device`: sync nền đọc được sau lần mở khoá đầu, không
      vào bản sao lưu iCloud, không sang máy khác. Pod cài được, build simulator chạy.
- [x] **`SupabaseSessionKeeper`** (data): ghi session (JSON của chính GoTrue) vào `auth.session` khi `signedIn` / `tokenRefreshed` /
      `userUpdated`, xoá khi `signedOut`; ghi lần lượt (xoá của sign-out không bao giờ chạy trước lần ghi nó theo sau). Ghi hỏng → log, session
      vẫn chạy trong bộ nhớ.
- [x] **Khôi phục không gọi mạng** (`setInitialSession`, không `recoverSession` — cái sau refresh token hết hạn qua mạng trước, offline là
      mất session). Token hết hạn vẫn về, ticker làm mới khi có mạng; chỉ khi server từ chối refresh token mới đăng xuất.
- [x] **Cài lại thì bỏ session cũ:** Keychain iOS sống qua lần gỡ app, DB thì không → mỗi lần giữ session ghi kèm dòng
      `auth.session_kept` trong `settings` (ghi trước session); thấy session mà không có dấu → của lần cài trước → xoá. Giá trị đọc không
      được → xoá; store không đọc được → bắt đầu như chưa đăng nhập. Không cái nào chặn việc mở app.
- [x] `startAutoRefresh` / `stopAutoRefresh` theo lifecycle (`AppLifecycleListener`: dừng khi `paused`, chạy lại khi `resumed`).
- [x] Bootstrap gọi `RestoreSessionUseCase` sau khi mở DB, trước frame đầu → trạng thái đầu tiên đã là thật, thẻ Đồng bộ không nháy. Tốn một
      lần đọc Keychain + một query `settings`, chỉ ở bản có backend.
- [x] `AuthRepository.watchAuthStatus()` (`AuthSignedIn(user)` / `AuthSignedOut` / `AuthLocalOnly`) + `restoreSession()`. Bản Supabase đọc
      session hiện tại ở mỗi event và bỏ lặp: `onAuthStateChange` là `ReplaySubject`, phát lại cả lịch sử cho người nghe mới. Viết bằng
      `StreamController`, không `async*` — huỷ một `async*` đang dừng ở `await for` thì chờ một event có khi không bao giờ tới (test đã treo
      đúng chỗ này).
- [x] `AuthBloc`: `AuthUnknownState` → `AuthSignedInState(user)` / `AuthSignedOutState` / `AuthLocalOnlyState`; chỉ theo dõi, không khôi phục.
      Chưa provide — T5 đặt nó trên router. State không tên `AuthState` (trùng GoTrue).
- [x] `unknown` không chặn gì (E): shell hiện ngay từ DB local, chỉ thẻ Đồng bộ trong Hồ sơ chờ trạng thái.
- [x] Test: keeper 12 (GoTrue thật qua `MockClient`, DB + secure store trong bộ nhớ; lifecycle: không refresh lúc ở nền, refresh khi quay lại),
      repository watch / restore 3, bloc 4, `AuthStatus` 2, use case +2, local-only +2, DI. Fixture GoTrue gom vào `test/helpers/gotrue_fixtures.dart`.
      Test refresh offline bằng retry thật của GoTrue mất 12 s → thay bằng client con phát lỗi thẳng. Format / analyze sạch; 1132 → 1157 xanh + 1 skip.
- [ ] **Còn lại / chưa kiểm:** đăng nhập thật rồi mở lại app (cần T5 để vào màn đăng nhập); đo lại cold start có session (ADR-0026);
      Android auto-backup vẫn bật (DB + prefs của secure storage lên Google Drive) — quyết định riêng.

**Claim dữ liệu `'local'`** (nợ W8; quyết định A + B) ✅ (16/11, ADR-0040)

> Bạn chốt thêm (16/11): **máy có một owner**, một dòng `owner.id` trong `settings`: `'local'` tới lần claim, rồi uid, chỉ đổi lại khi đăng xuất
> có chủ đích (T6, xoá máy). Session tự hết (server từ chối refresh token) thì giữ nguyên owner — dữ liệu vẫn hiện, vẫn của người đó.

- [x] **`GPOwnerContext`** (`core/database`) thay hằng `localOwnerId` ở cả ba repository, `CategorySeeder` và `BenchmarkDatasetSeeder`:
      `current` cho lần ghi / đọc một lần, `watch()` cho truy vấn — mọi `watch…` chạy qua `switchMap` trên nó, nên một danh sách đang mở theo
      owner mới thay vì trống. `GPSettingsOwnerContext` giữ bản cache; bootstrap `load()` sau khi mở DB, trước mọi lần đọc / seed. `switchMap`
      chuyển vào `core/extensions` (transformer `restartable` của bloc dùng chung).
- [x] **Claim một transaction** (`DeviceOwnerDao`): `PRAGMA defer_foreign_keys = ON` (pragma này chạy được trong transaction, khác
      `foreign_keys`); danh mục seed đổi id sang v5(`uid|name_key`) (`CategorySeeder.seededId`, một chỗ duy nhất) và giao dịch đi theo; nếu seed
      của user đã có trên máy thì xoá hẳn bản `'local'` (chưa sync bao giờ, không cần tombstone); danh mục tự tạo giữ id v7. Rồi ba bảng
      `'local'` → uid với `updated_at = now`, `version + 1`, cùng dòng `owner.id`. `sync_status` giữ `pending` — W13 T5 backfill mutation.
- [x] **Ngay sau commit, `adopt(uid)` đồng bộ** — không đọc lại DB: test bắt được danh sách đang mở phát `[]` một nhịp khi drift chạy lại truy
      vấn cho `'local'` trước khi owner kịp đổi.
- [x] **Khi nào claim** (`ClaimLocalDataUseCase`): sau đăng nhập / đăng ký; và lúc mở app cho session khôi phục (`RestoreSessionUseCase`) — lần
      claim trước bị crash / lỗi DB thì claim ở đây. Owner `'local'` → claim; owner là chính user → không làm gì; owner là tài khoản khác →
      đăng xuất lại + `authDeviceOwnedByAnotherAccount` lên banner ("Máy này còn giữ dữ liệu của một tài khoản khác. Hãy đăng xuất tài khoản đó
      trước."). Claim lỗi DB không huỷ đăng nhập: dòng vẫn `'local'`, log, lần mở sau claim lại.
- [x] Test: claim trên DB thật trong bộ nhớ (8 — ghi offline vài ngày rồi đăng ký còn nguyên và thuộc uid; id seed tính lại, giao dịch đi theo,
      `foreign_key_check` rỗng; seed sau claim không thêm gì; claim lần hai không đổi gì; danh sách đang mở không bao giờ trống; seed của user đã
      có; trigger chặn bảng cuối → rollback toàn bộ; owner còn sau khi mở lại), use case (8), `GPSettingsOwnerContext` (4), `switchMap` (3), DI.
      `FixedOwnerContext` thay `ownerId:` ở ~35 chỗ dựng repository trong test. Format / analyze sạch; 1157 → 1181 xanh + 1 skip. Simulator:
      dev + dữ liệu mẫu mở Home bình thường qua owner context.
- [ ] **Chưa kiểm:** claim thật trên máy sau khi đăng nhập (cần T5); thời gian claim ở 50k (ADR-0026). Đăng nhập tài khoản khác khi máy còn giữ
      dữ liệu tài khoản cũ hiện chỉ bị từ chối — nút đăng xuất để gỡ là T6.

**T5 — route đăng nhập + guard** (quyết định E: đăng nhập tùy chọn) ✅ (18/11, ADR-0041)

- [x] `/login`, `/register` ngoài shell (che dock), cùng `AuthPage` (mode theo route, vẫn đổi tại chỗ). Đóng / thành công → `popOrGoNamed`
      về Cài đặt. Chưa có màn Hồ sơ: Cài đặt (mở từ Trang chủ) đóng vai đó, đúng chỗ canvas đặt thẻ "Đồng bộ nhiều thiết bị".
- [x] **Guard chỉ trên hai route này** (`authRouteRedirect`, hàm thuần): chưa đăng nhập / unknown → mở; đã đăng nhập / local-only → về Cài
      đặt. Không route nào trong shell cần đăng nhập, không splash. **Không `refreshListenable`:** refresh cũng chạy khi chính form đăng nhập
      xong và đang tự đóng — hai bên giành nhau một route.
- [x] `AuthBloc` trên router trong `GPApp`, `lazy: false` — trạng thái đã có trước lần điều hướng đầu tiên.
- [x] **Thẻ Đồng bộ** (`SyncAccountCardWidget`) đầu trang Cài đặt: unknown / local-only → ẩn; chưa đăng nhập → lời giải thích + nút Đăng nhập;
      đã đăng nhập → email. Đăng xuất và số thay đổi chưa sao lưu là T6 / P4.
- [x] Test: bảng redirect (4); app thật với auth giả (9 — thẻ mở đăng nhập che dock rồi đóng về Cài đặt; `/register` mở đăng ký; đăng nhập
      xong về Cài đặt có email; đã đăng nhập / local-only bị đẩy khỏi hai route; local-only không thẻ; unknown vẫn mở Trang chủ). `GPApp` cần
      `AuthRepository` trong test → `registerShellFakes` đăng ký bản local-only; Cài đặt chạy riêng cần `AuthBloc`. 1181 → 1194 xanh + 1 skip.
- [x] **Chạy thật lần đầu (simulator, dev, `supabase start` trên localhost — không tạo tài khoản trên project dev):** Cài đặt → Đăng nhập →
      Tạo tài khoản → về Cài đặt, thẻ hiện email, snackbar "Đã tạo tài khoản."; iOS gợi ý "Use Strong Password" (autofill `newPassword` tới
      được hệ điều hành). DB trong container app: 5 tài khoản / 11 danh mục / 105 giao dịch thuộc uid, `version` 2, giao dịch vẫn `pending`,
      có `owner.id` và `auth.session_kept`. Mở lại app → vẫn đăng nhập (T4), Trang chủ số liệu y nguyên (Claim).
- [ ] Deep link OS vào `/login` lúc khởi động lạnh sẽ gặp `unknown` và mở form dù đã đăng nhập — chưa đăng ký deep link nào.

**T6 — logout** (quyết định C + D) ✅ (24/11, ADR-0042)

- [x] **Chặn khi còn thay đổi chưa sync** (`countUnsyncedChanges`): mọi tài khoản, danh mục tự tạo, danh mục seed không còn y như lúc seed (đổi tên / icon / màu / đã xoá — so với `DefaultCategory`), giao dịch `pending`
      (kể cả đã xoá mềm — lệnh xoá cũng phải sync); danh mục seed chưa đụng không tính. Trước outbox chỉ `transactions` có `sync_status`, nên
      tài khoản luôn tính → trước P4 máy có dữ liệu là không đăng xuất được (cố ý: thà kẹt còn hơn mất). W13 làm số này chính xác, W14 đổi thành
      hộp xác nhận kèm số.
- [x] `SignOutUseCase`: đếm (tự kiểm lại, không caller nào bỏ qua được) → xoá máy → kết thúc session. Xoá hỏng → vẫn đăng nhập, không mất gì.
- [x] **Xoá một transaction** (`DeviceOwnerDao.wipeOwnerRows`): `transactions` → `categories` → `accounts` (con trước cha), xoá dòng
      `owner.id`. Xoá cứng bản trên máy, server vẫn giữ — không enqueue gì. **Giữ `settings`** (ngôn ngữ). Máy chưa claim (`'local'`) không bao
      giờ bị xoá.
- [x] Sau đó app dùng được ngay (E): owner `adopt('local')`, seed lại danh mục mặc định. Huỷ sync: chưa có engine — W14.
- [x] UI: nút Đăng xuất trên thẻ Đồng bộ (đã đăng nhập), `SignOutBloc` (idle / checking / blocked(n) / confirming / in progress / done /
      error); hộp "Chưa thể đăng xuất" (một nút Đã hiểu) hoặc "Đăng xuất khỏi Pockit?" (Hủy / Đăng xuất), snackbar "Đã đăng xuất.". Use case của
      bloc `late` — listener của Cài đặt dựng bloc mỗi lần vào trang, bản local-only không bao giờ bấm.
- [x] **Sau review (24/11):** sửa đếm bỏ sót đổi icon / màu trên danh mục seed (đăng xuất sẽ xoá mất); bloc không nhận lần đăng xuất thứ hai trong
      cùng lần vào Cài đặt (đăng xuất → đăng nhập lại → đăng xuất). Mỗi lỗi một test.
- [x] Test: DB thật (đếm 5, release 3), use case 4, bloc 6, app thật 3 (bị chặn, xác nhận → xoá + đăng xuất, huỷ). 1194 → 1214 xanh + 1 skip.
      Simulator (session T5, 5 tài khoản + 105 giao dịch): hộp chặn ghi đúng "Còn 110 thay đổi", không xoá gì. Đường xác nhận chỉ chạy được
      trên máy khi đã có push.
- [ ] Session tự hết → thẻ hiện Đăng nhập, không có Đăng xuất: dữ liệu vẫn của người cũ; đăng nhập tài khoản khác vẫn bị từ chối tới khi có cách
      gỡ (P4).

**Thêm — chế độ giao diện: sáng / tối / theo hệ thống** ✅ (24/11, ADR-0043)

- [x] `GPThemePreference { system, light, dark }` (lưu theo `storageValue`, không theo tên Dart; giá trị lạ → coi như chưa chọn, không đoán),
      `GPThemePreferenceStore` + `GPDriftThemePreferenceStore` (key `theme.mode`, đọc / ghi hỏng không bao giờ ném lỗi), theo đúng mẫu ngôn ngữ.
- [x] `GPAppearance` (singleton, `ChangeNotifier`): bootstrap `init()` ngay sau ngôn ngữ, trước `runApp` → chọn Tối không bao giờ loé một frame
      sáng. `GPApp` nghe cả ngôn ngữ lẫn giao diện, đưa `themeMode` cho `MaterialApp`, và `GPAppearanceScope` cho Cài đặt (`context.appearance`).
- [x] Cài đặt: radio list "Giao diện" dưới "Ngôn ngữ" — Theo hệ thống (kèm mô tả) / Sáng / Tối, chọn là đổi ngay. Nằm thẳng trong Cài đặt
      như ngôn ngữ, chưa tách màn riêng như canvas — chờ có màn Hồ sơ. Không sync, giữ khi đăng xuất.
- [x] Test: preference / controller / store trên DB thật (9), `GPApp` theo lựa chọn + chọn Tối trong Cài đặt đổi cả app (2), DI. 1214 → 1226
      xanh + 1 skip. Simulator (bản local-only, máy để Sáng): Cài đặt → Tối → cả app tối ngay, `settings` có `theme.mode = dark`, mở lại vẫn tối.

**Flex** ✅ (24/11)

- [x] **Audit log:** không có listener `package:logging` (`Logger.root`, `onRecord`), không `print` / `debugPrint` trong `lib/`; mọi dòng log
      của auth chỉ mang kiểu lỗi, mã GoTrue, HTTP status, uid, số đếm — không email, mật khẩu, token, message hay object exception. Khoá lại bằng
      `logging_listener_guard_test.dart` (hỏng khi ai đó thêm listener / print — GoTrue log cả session ở FINEST) và thêm `session`, `jwt` vào
      khoá nhạy cảm của redactor. ADR-0039 có mục _Amended_.
- [x] **Lời chào trên Trang chủ:** thanh trên cùng đổi từ "Trang chủ" (trùng nhãn tab ngay dưới) thành "Xin chào" / "Hello". Đăng ký chưa hỏi
      tên nên chưa có "Xin chào, <tên>" — chờ màn Hồ sơ.
- [x] Test +3 (redactor, guard, lời chào). 1226 → 1229 xanh + 1 skip.
- [ ] PR W12 → tag `v0.3-auth` (sau PR `dev` → `main` và tag của W10).

### W12 T2 — auth sau một repository, trên client Supabase Dart thuần, file env tự khai flavor (15/11, làm sớm, ADR-0038)

> Bạn chọn (15/11): gói Dart thuần `supabase` 2.16.1 thay `supabase_flutter` (11 gói thay vì 33, không plugin native, không singleton, không
> lưu session vào SharedPreferences mặc định); session chỉ trong bộ nhớ tới T4; `SUPABASE_URL` rỗng = local-only. Hỏi lại lần hai: prod chưa có
> project và `env/prod.json` rỗng, nên "từ chối ở prod" sẽ khoá bản prod đang giữ dữ liệu thật → prod cũng local-only tới khi có project prod.

- [x] **Domain:** `UserEntity(id, email)` — `id` là uid của server, sau này là `owner_id`; `toString` chỉ in id. `AuthRepository`: `signUp`,
      `signIn`, `signOut` trả `GPResult`. Chưa có use case: T3 thêm cùng bloc (ADR-0013), kèm validate email / mật khẩu phía client.
- [x] **`SupabaseAuthRepository`:** nhận `GoTrueClient`, map mã GoTrue → failure. Đã đọc response thật từ GoTrue local (`supabase start`,
      chỉ db + auth + kong): sai mật khẩu và email chưa đăng ký **cùng** `400 invalid_credentials` → một failure, copy không được nói cái nào;
      `user_already_exists` / `email_exists` → `authEmailTaken`; `weak_password` → `authPasswordWeak`; `email_address_invalid` →
      `authEmailInvalid`; 429 / `over_*_rate_limit` → `GPRateLimitedFailure` (mới); không tới được server → `GPNetworkFailure`; 5xx, mã lạ,
      200 không parse được → `GPUnknownFailure`. **`validation_failed` để unknown có chủ đích:** GoTrue trả nó cho cả email sai dạng lẫn mật
      khẩu rỗng, không chỉ ra trường nào → T3 phải chặn cả hai trước khi gọi. Không dùng `GPAuthenticationFailure` (đó là 401 có refresh, W19).
- [x] **Sign-out luôn đăng xuất máy:** GoTrue bỏ session local trước khi gọi `/logout`; offline thì log `warn` và vẫn `GPOk`. 401/403/404 lúc
      revoke = session đã mất, GoTrue tự bỏ qua (đã thấy `403 session_not_found` ở lần logout thứ hai).
- [x] **Implicit flow, không PKCE:** PKCE cần chỗ lưu verifier — GoTrue `assert` có store ở mỗi `signUp`, thiếu là crash — và chỉ phục vụ
      đăng nhập qua redirect, email/password không dùng.
- [x] **Log:** chỉ kiểu exception, mã GoTrue, HTTP status; không email, mật khẩu, token, message của server, không object exception. Test chạy
      mọi nhánh rồi tìm từng thứ trong log. Lưu ý cho Flex: GoTrue tự log cả session (kèm token) ở mức FINEST qua `package:logging`; app chưa
      có listener nào nên bị bỏ — Sentry (`LoggingIntegration`) hay bất cứ ai gắn `Logger.root.onRecord` sau này phải lọc nó.
- [x] **Không dùng bản cũ:** sign-up qua `supabase_flutter` mặc định ghi refresh token vào SharedPreferences — đúng thứ blueprint §34 cấm.
      Bỏ nó thì T4 tự viết phần dừng / chạy lại auto refresh theo lifecycle (~15 dòng), và chưa có deep link (reset mật khẩu qua email cần
      `app_links` + PKCE sau này).
- [x] **`ENV_FLAVOR` trong `env/<flavor>.json`, kiểm trước khi mở DB** (`GPBackendConfig.resolve`): hai key rỗng → local-only, bất kể
      `ENV_FLAVOR` (nới 15/11: `fvm flutter run` trơn không có file env từng ra màn `flavorMismatch` — không có backend thì không có gì để
      nhầm); có backend mà lệch flavor hoặc thiếu key → `flavorMismatch`; local-only (`LocalOnlyAuthRepository`: sign up / in trả `GPBackendUnavailableFailure` mới, sign out
      `GPOk`); một rỗng một có → `backendIncomplete`; URL không phải origin trần (path / query / fragment — bắt được link dashboard dán nhầm
      hồi W11) → `urlMalformed`; `http://` chỉ được ở dev (stack local), prod thì `urlMalformed`. Bị từ chối → `GPBackendConfigErrorApp`
      ghi tên lỗi lên màn hình (iOS không hiện log của app), dùng chung khung `GPStartupErrorApp` với màn lỗi DB.
- [x] **DI:** `configureAuthDependencies(config)` — remote dựng một `SupabaseClient` (implicit flow) rồi đưa `auth` cho repository; local-only
      không dựng client. `app/di/injector.dart` là file duy nhất ngoài `data/` import `supabase` (ADR-0037 sửa lại câu "chỉ `data/`").
- [x] **Kiểm:** 21 test repository chạy `GoTrueClient` thật qua `MockClient` (`http` 1.6.0, dev dependency, vốn đã trong lock qua
      `supabase`), response chép từ GoTrue local; 16 test config; DI, màn lỗi config, entity, mapper. Format / analyze sạch; test 1031 → 1081
      xanh + 1 skip. Tay: repository dựng từ DI chạy với GoTrue local — sign up, email trùng, sai mật khẩu, mật khẩu yếu, sign in, sign out
      (session mất); file probe đã xoá. Simulator iPhone 17 Pro: `--flavor prod` + `env/dev.json` → màn "This build is misconfigured" ghi
      `flavorMismatch`; `--flavor dev` + `env/dev.json` → Home như cũ.
- [x] `env/example.json`, `env/dev.json`, `env/prod.json` đã thêm `ENV_FLAVOR` (hai file sau gitignored, chỉ thêm key, giữ nguyên giá trị).
      ADR-0038; ADR-0037 và ADR-0032 có mục _Amended_; CLAUDE.md §2 / §5 / §14; README (_Flavors and env_).
- **Còn lại:** chưa soát trên máy thật. Khi tạo project prod: file prod rỗng
  phải thành bị từ chối, cùng PR. Mỗi clone cũ có file env đã điền backend phải thêm `ENV_FLAVOR`, không thì app không mở.

**🏁 Milestone P3:** **Tag `v0.3-auth`.**

---

# PHASE 4 — Sync V1 (phần quan trọng nhất)

> Nếu chỉ có thời gian làm 1 phase cho tử tế, là phase này.

## W13 · 30/11–06/12 🔴 Outbox

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                                                                                                                                            |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Drift table `sync_mutations` + index `(status, next_attempt_at)`; table `sync_metadata` ✅ Done (25/11, làm sớm) — schema v6; `next_attempt_at` NOT NULL, `idempotency_key` UNIQUE, không `owner_id`; `sync_metadata` tách khỏi `settings`; ADR-0044; chi tiết ở _W13 T2_ dưới                                                                                                                                                                                                  |
| T3   | `SyncMutation` model: entityType, entityId, operation, payload*json, idempotencyKey, attemptCount, status ✅ Done (25/11, làm sớm) — `GPSyncMutation` + ba enum trong `core/sync/`, mapper từ chối giá trị lạ, luật gộp `followedBy`, `baseVersion` = `version` trong payload; amendment ADR-0044; chi tiết ở \_W13 T3* dưới                                                                                                                                                    |
| T4   | `SyncQueueRepository`: enqueue / getReadyMutations / complete / scheduleRetry / markConflict ✅ Done (25/11, làm sớm) — `GPSyncQueueRepository` + bản Drift, thêm `markSending` / `markFailed` / `resetOrphans` / `countUnsyncedEntities`; v6 có thêm index unique một phần "mỗi entity tối đa một mutation chưa gửi"; amendment ADR-0044; chi tiết ở _W13 T4_ dưới                                                                                                             |
| T5   | **Nối outbox vào repository write path**: insert entity + insert mutation trong CÙNG `database.transaction()` — kể cả `sync_status = 'pending'`; backfill mutation cho mọi row `pending` tạo trước W13 (ADR-0009) ✅ Done (27/11, làm sớm) — 12 đường ghi + seeder + claim enqueue trong cùng transaction, `'local'` không enqueue, backfill một lần lúc mở app, đếm đăng xuất theo outbox, wipe xoá outbox; amendment ADR-0044 / ADR-0042 / ADR-0040; chi tiết ở _W13 T5_ dưới |
| T6   | Test invariant: entity tồn tại & cần sync ⇒ mutation tồn tại. Test crash giữa chừng (throw trong transaction → rollback cả hai) ✅ Done (27/11, làm sớm) — random walk 3 × 300 bước kiểm bất biến sau mỗi bước, crash giữa mutation và commit trên cả 14 đường ghi; hàng đợi giữ thứ tự mutation trong từng entity (bạn chốt), v6 thêm index `(entity_type, entity_id)`; chi tiết ở _W13 T6_ dưới                                                                               |
| Flex | ADR _Use outbox for local mutations_. `sync_status` badge trên transaction item — lúc này mới đưa `syncStatus` lên entity, và index `(sync_status)` nếu badge cần query (ADR-0009) ✅ ADR + badge xong (27/11) — ADR-0045 ngắn gom A–E + badge; `TransactionSyncStatus` (`localOnly` / `pending` / `synced`) trên entity, icon trong dòng phụ chỉ khi `pending`, không index; còn: đóng băng v6 + PR; chi tiết ở _W13 Flex_ dưới                                                |

### Kế hoạch W13 (chốt 25/11)

> **Mục đích:** mọi lần ghi trên máy chắc chắn có ngày lên được server, trước khi có code mạng nào. Bất biến: entity tồn tại ở local và cần sync ⇒
> mutation tương ứng tồn tại và durable. W14 (push) chỉ đúng được nếu hàng đợi này đúng. Bạn chốt (25/11) năm quyết định dưới đây theo đề xuất;
> chúng vào ADR của Flex (_Use outbox for local mutations_), cùng PR với code (golden rule 10).
>
> **Thứ tự:** T2 ✅ → T3 → T4 → T5 → T6 → Flex. v6 còn sửa được tới PR W13.

**Năm quyết định đã chốt**

- **A — owner `'local'` không ghi outbox.** Chỉ máy đã có tài khoản mới enqueue. Claim gọi `enqueueUnsynced(owner)` trong cùng transaction với lần
  đổi owner; backfill dữ liệu trước v6 dùng đúng hàm đó. Lý do: claim đổi `owner_id` và id seed sang v5(uid) — mutation ghi lúc `'local'` sẽ phải viết
  lại payload và `entity_id`; máy `'local'` không bao giờ push.
- **B — "chưa sync" của `accounts` / `categories` là "có mutation"**, không thêm cột. `transactions` giữ `sync_status` (badge ở Flex). Số đếm đăng
  xuất (ADR-0042) đổi thành đếm outbox.
- **C — seed chưa đụng cũng được đẩy** (`create` lúc seed / claim): server có FK `(category_id, owner_id)`. Server function W14 coi `create` của seed
  là chèn-nếu-chưa-có, nên hai máy cùng id v5 không conflict. Đếm đăng xuất vẫn bỏ qua seed chưa đụng.
- **D — coalescing chỉ vào mutation chưa thử lần nào** (`pending`, `attempt_count = 0`): payload = bản chụp mới nhất, giữ `id` / key / `created_at`;
  operation: mở đầu bằng `create` thì vẫn `create`, còn lại lấy cái sau (xoá rồi khôi phục → `update`). Đã thử push → thêm mutation mới: nó có thể đã
  tới server dưới key đó. Cần index `(entity_type, entity_id)` — T4, cùng query.
- **E — payload chụp lúc enqueue** (`toSyncPayload` ở tầng data, đủ cột, tên cột của server). Dựng lúc push thì retry có thể gửi nội dung mới dưới key
  cũ. DAO không bao giờ ghi `version`, nên `version` trong payload chính là `baseVersion` — không cần cột (đóng câu hỏi mở của ADR-0044).
- **Tên:** trong `core/sync/`, tiền tố `GP` (§3): `GPSyncMutation`, `GPSyncEntityType`, `GPSyncOperation`, `GPSyncMutationStatus`,
  `GPSyncQueueRepository`.

**Từng bước**

- **T3** — `GPSyncMutation` + ba enum (giá trị lưu viết tay, giá trị lạ bị từ chối khi đọc), mapper hai chiều với `SyncMutationRow`, `toLog()` chỉ id +
  loại + mã lỗi. Luật gộp operation là hàm thuần ở đây.
- **T4** — `GPSyncQueueRepository` + bản Drift: `enqueue` (gộp theo D), `getReadyMutations(now, limit)` theo `created_at, id`, `complete` (xoá cứng),
  đánh dấu gửi (`sending()`: `processing` + `attempt_count + 1` **trước** khi request đi), `scheduleRetry` (không đếm lần nữa), `markConflict`,
  `resetOrphans` (`processing` → `pending` lúc mở app, giữ số lần thử), `countUnsynced`. Test có `EXPLAIN QUERY PLAN`.
- **T5** — nối vào mọi đường ghi trong cùng `database.transaction()`: accounts (create / update / archive / unarchive / delete), categories (create /
  update / delete), transactions (create / update / delete / restore), `CategorySeeder` (A, C), claim, wipe (xoá cả `sync_mutations`), backfill một lần
  lúc khởi động (key trong `sync_metadata`), `countUnsyncedChanges` → đếm outbox (ADR-0042 _Amended_). Benchmark seeder ghi thẳng, không enqueue
  (ADR-0025).
- **T6** — bất biến trên mọi đường ghi (đúng một mutation chưa thử cho mỗi entity cần sync); trigger `RAISE` khi insert `sync_mutations` → rollback cả
  entity (cách gây lỗi của W10 T2).
- **Flex** — ADR outbox (A–E); `syncStatus` lên `TransactionEntity` + badge, không index `(sync_status)` (query danh sách đã đọc cột); đóng băng v6, PR
  `task/W13` → `dev`.
- **Không làm tuần này:** push, `requestSync(mutationCreated)`, huỷ sync khi đăng xuất (W14); key nào trong `sync_metadata` bị xoá khi đăng xuất (W14 /
  W15).

### W13 T2 — outbox và trạng thái sync, mỗi thứ một bảng (25/11, làm sớm, ADR-0044)

> Ba điểm của bảng outbox phải chốt ngay vì SQLite không `ALTER` được constraint (như ADR-0009). **v6 còn mở tới PR W13:** chưa phát hành, T3–T5
> vẫn được sửa bảng trong v6 (dump lại `drift_schema_v6.json`, sinh lại steps + fixture). Merge rồi là đóng băng.

- [x] **`sync_mutations`** (`core/sync/tables/`) đủ cột blueprint §20, khác ba chỗ: `next_attempt_at` **NOT NULL** (enqueue đặt bằng
      `created_at` → "sẵn sàng" là một range `status = 'pending' AND next_attempt_at <= :now`, không nhánh `IS NULL`); `idempotency_key`
      **UNIQUE** (key trùng → server dedupe nuốt mất mutation thứ hai); `CHECK (attempt_count >= 0)`. Không CHECK từ vựng, không FK trên
      `entity_id`, không cột sync, không `owner_id` (máy một owner, ADR-0040).
- [x] **Index `sync_mutations_status_next_attempt_at`** tạo ngay ở T2 theo bảng, trước query đầu tiên (T4): test `EXPLAIN QUERY PLAN` ghim hình
      dạng — range "sẵn sàng" là đúng một `SEARCH` trên nó. T4 phải giữ plan đó; cần `ORDER BY created_at, id` thì nới index trong v6.
- [x] **`sync_metadata (key, value)`** tách khỏi `settings`: `settings` sống qua đăng xuất (ADR-0042 D), cursor thì không được — server lọc
      theo owner, cursor của tài khoản A làm tài khoản B bỏ sót mọi dòng cũ hơn nó. Chưa ghi key nào.
- [x] **Bước v5 → v6** tạo hai bảng + index, không backfill (dòng `pending` có từ trước nhận mutation ở T5). Không ghi lại dòng nào nên không
      có chi phí 50k để đo.
- [x] Test: bảng (6 — đủ cột, key trùng / attempt âm / `next_attempt_at` NULL bị từ chối, plan một `SEARCH`, metadata một giá trị mỗi key);
      migration (+4 — v5 → v6 khớp bản cài mới, dòng v5 giữ từng cột + hai bảng mới rỗng, index trên đường nâng cấp, v4/v3/v2/v1 → v6); chuỗi
      v1 → v6 ghi mutation + metadata ở v6 qua fixture có kiểu, `SyncMutationRow` của app đọc được payload có dấu + nháy; file v7 bị từ chối
      (ADR-0030 lên một version). Bỏ `createIndex` trong `from5To6` → 6 test đỏ. Format / analyze sạch; 1239 xanh + 1 skip.
- **Còn mở (ghi trong ADR-0044):** ~~`baseVersion` là cột hay nằm trong payload~~ — đóng ở T3: nằm trong payload. Đăng xuất xoá gì
  trong `sync_metadata` — chốt cùng key đầu tiên (W14 / W15); tới lúc đó `wipeOwnerRows` không đụng bảng này. Claim đổi owner của dòng `'local'`
  và xoá seed trùng mà không qua outbox — T5 xử lý.

### W13 T3 — `GPSyncMutation`: model, từ vựng, luật gộp (25/11, làm sớm, amendment ADR-0044)

- [x] **Ba enum** trong `core/sync/` (tiền tố `GP`), giá trị lưu viết tay: `GPSyncEntityType` (`account` / `category` / `transaction`),
      `GPSyncOperation` (`create` / `update` / `delete` — không `upsert`: server phân biệt insert với patch, ADR-0036; xoá mềm là `delete`, khôi
      phục là `update`, ADR-0017), `GPSyncMutationStatus` (`pending` / `processing` / `conflict` / `failed` — không `completed`, xong là xoá).
- [x] **`GPSyncMutation`** (`Equatable`, payload là `Map` không sửa được, giờ UTC): `enqueued(...)` → `pending`, 0 lần thử, `next_attempt_at =
created_at`; `isUnattempted`; `coalescedWith(operation, payload)` giữ id / key / `created_at`, ném `StateError` nếu đã thử (quyết định D);
      `toLog()` chỉ id, loại, operation, trạng thái, số lần thử, mã lỗi — không payload, không key.
- [x] **Luật gộp là hàm thuần** `GPSyncOperation.followedBy`: mở đầu `create` thì vẫn `create`, còn lại lấy cái sau.
- [x] **Mapper** (`sync_mutation_mapper.dart`): `toInsert()` / `toDomain()`; entity type, operation, trạng thái lạ hoặc payload không phải object JSON
      → `GPUnmappableSyncMutationRow` kèm lý do (không kèm giá trị). T4 quyết làm gì với dòng đó.
- [x] **`baseVersion` đóng lại:** DAO không bao giờ ghi `version`, nên `version` trong bản chụp payload là base server kiểm — không cần cột.
- [x] Test (+28): từ vựng (giá trị lưu ghim cứng, đọc lại, giá trị lạ, 7 cặp gộp), model (trạng thái lúc enqueue, UTC, payload không đổi theo map
      nguồn, gộp + từ chối khi đã thử, log, bằng nhau theo nội dung), mapper qua bảng thật (đi về nguyên vẹn, JSON quá 32 bit / null / bool /
      tiếng Việt / nháy / xuống dòng, 6 dòng không đọc được). Đổi luật thành "luôn lấy cái sau" hoặc bỏ guard → 4 test đỏ. Format / analyze sạch;
      1267 xanh + 1 skip.
- [x] **Sau code review (25/11), 6 finding, sửa cả 6:**
  - `sending()` đếm lần thử trước khi request đi. Nếu không, mutation mồ côi giữa lúc push được reset về `pending` / 0 sẽ trông như chưa gửi, và
    bị gộp payload mới dưới key server có thể đã trả lời.
  - `followedBy` từ chối `create` sau `update` / `delete`.
  - Payload phải là một dòng phẳng toàn giá trị JSON đơn (string, int, bool, null). Constructor ném lỗi nêu tên cột, không nêu giá trị; dòng
    lưu có số lẻ hay giá trị lồng thì đọc thành `malformedPayload`.
  - Giờ cắt về mili-giây, nên mutation đi qua bảng vẫn bằng chính nó.
  - Bỏ các chú thích ghi tuần / task trong code.
  - +14 test; bỏ `+ 1` hoặc bỏ kiểm payload → 8 test đỏ. 1281 xanh + 1 skip. ADR-0044 _Amended — T3_ thêm mục 4, 6, 7, 8.

### W13 T4 — `GPSyncQueueRepository`: hàng đợi trên Drift (25/11, làm sớm, amendment ADR-0044)

- [x] **v6 thêm `sync_mutations_unattempted_entity`** — `UNIQUE (entity_type, entity_id) WHERE status = 'pending' AND attempt_count = 0`: "mỗi entity
      tối đa một mutation chưa gửi" thành luật của schema (thêm cái thứ hai = bug, insert hỏng kéo theo lần ghi entity), và phục vụ luôn câu tìm để
      gộp. Câu đó viết WHERE bằng literal: SQLite chỉ dùng index một phần khi chứng minh được điều kiện, tham số bind thì không. v6 chưa phát hành →
      dump lại, sinh lại steps + fixture.
- [x] **Interface + bản Drift** trong `core/sync/`, đăng ký DI singleton. Mọi hàm **ném lỗi, không trả `GPResult`**: `enqueue` chạy trong transaction
      của lần ghi entity (savepoint), nuốt lỗi ở đó là commit entity thiếu mutation (golden rule 3).
- [x] **`enqueue`** gộp vào mutation chưa gửi của entity (theo D) hoặc tạo mới (id v7, key v4, giờ từ `GPClock`); `create` sau `update` → ném → rollback
      cả lần ghi của caller.
- [x] **`markSending(id)`** đọc lại + ghi `sending()` trong một transaction và trả bản đó — một lần ghi gộp vào sau `getReadyMutations` phải được gửi,
      không phải bản cũ (gửi bản cũ rồi `complete` là mất lần sửa mới).
- [x] **`scheduleRetry` / `markConflict` / `markFailed`** chỉ đụng mutation đang `processing`; `scheduleRetry` không đếm lần thử lần nữa. **`resetOrphans`**
      giữ số lần thử, chỉ log số lượng. **Dòng không đọc được** → `failed` + `unreadable_row`, log id + lý do, ra khỏi index một phần.
- [x] **Thứ tự sẵn sàng `created_at, id`** (cha ghi trước được đẩy trước): range trên index trạng thái, SQLite sắp xếp các dòng đến hạn sau đó
      (`USE TEMP B-TREE`) — vài dòng, không nới index. **`countUnsyncedEntities`** đếm entity khác nhau, mọi trạng thái.
- [x] Test (+27): repository 25 (DB thật trong bộ nhớ, `FakeClock`, `FakeUuidGenerator`), bảng +1 (index một phần), DI +1; migration: cả hai index
      trên đường nâng cấp. Bỏ guard `processing` hoặc cho `scheduleRetry` đếm thêm → 2 test đỏ. Format / analyze sạch; 1308 xanh + 1 skip.
- **Còn mở cho W14:** con có thể đến hạn khi cha đang chờ backoff → push con trước cha, FK server từ chối. Engine phải chọn: dừng ở lỗi đầu tiên, hay
  giữ con lại.

### W13 T5 — nối outbox vào mọi đường ghi (27/11, làm sớm, amendment ADR-0044, ADR-0042, ADR-0040)

- [x] **12 đường ghi enqueue trong cùng transaction** (golden rule 3):
  - accounts: create / update / archive / unarchive / delete;
  - categories: create / update / delete;
  - transactions: create / update / delete / restore (`update`, ADR-0017).

  Ghi xong thì đọc lại dòng (`findById`) và enqueue `toSyncPayload()` của chính dòng đó. Bảy đường trước đây chưa có transaction thì giờ có;
  enqueue hỏng → rollback lần ghi entity.

- [x] **`toSyncPayload()` trên từng Row** (mapper của từng feature): tên cột của server, bool giữ là bool; `transactions` bỏ `sync_status`.
- [x] **`'local'` không enqueue** (A), xét theo `owner_id` của dòng. **Claim** enqueue `create` cho mọi dòng của user trong cùng transaction:
      cha trước (accounts → categories → transactions, theo thứ tự tạo), kể cả tombstone, rồi ghi `sync_metadata` `outbox.filled`. Enqueue hỏng →
      rollback cả claim.
- [x] **Backfill một lần lúc mở app** (`DeviceOwnerRepository.backfillOutbox()`, sau restore session): cho máy đã claim trước khi có outbox.
      Bỏ qua khi máy chưa claim hoặc đã có `outbox.filled`; giao dịch `synced` không vào. Không làm trong migration (cần owner + mapper).
- [x] **Seed được đẩy** (C): `insertMissing` trả về id đã ghi, `CategorySeeder` enqueue `create` cho chúng khi owner là tài khoản.
- [x] **Đếm đăng xuất theo outbox** (B): số entity khác nhau còn mutation, mọi trạng thái, trừ seed còn y như lúc seed. **Wipe** xoá
      `sync_mutations` cùng transaction. Benchmark seeder vẫn ghi thẳng, không enqueue (ADR-0025).
- [x] Test (+26):
  - ba repository (+16): payload đúng từng cột, gộp, `'local'` không enqueue, ghi bị từ chối không enqueue, trigger chặn mutation → rollback;
  - device owner (+10): đếm (đã ack / failed / seed), claim cha trước, claim hỏng rollback, backfill (một lần / không lặp / máy chưa claim /
    bỏ `synced`), seeder, wipe xoá outbox.

  Helper `syncQueueOn(db)`: một queue mỗi DB, giống app. Bỏ transaction quanh xoá danh mục → test rollback đỏ; bỏ guard `'local'` → test
  `'local'` đỏ. Format / analyze sạch; 1334 xanh + 1 skip.

- **Còn mở:**
  - Claim / backfill enqueue từng dòng (một lần đọc + một lần ghi), chưa đo ở 50k (ADR-0026).
  - `resetOrphans` chưa gọi lúc mở app — chưa gì `processing` trước engine W14.
  - Chưa chạy thật trên simulator.

### W13 T6 — bất biến outbox và crash giữa chừng (27/11, làm sớm, amendment ADR-0044)

- [x] **Random walk** (`outbox_invariant_test.dart`): 3 seed × 300 bước, trộn mọi đường ghi với những gì push làm với hàng đợi (gửi, ack, thử lại,
      failed, mở lại app → reset orphan). Sau **mỗi** bước:
  - entity đã ghi từ lần ack gần nhất có mutation, và mutation mới nhất giải ra đúng `toSyncPayload()` của dòng hiện tại;
  - entity không còn gì thì không còn mutation;
  - không entity nào có hai mutation chưa gửi;
  - không mutation nào trỏ vào dòng không tồn tại.

  Walk tự kiểm đã đi qua đủ 15 loại bước.

- [x] **Crash giữa mutation và commit** (`outbox_crash_test.dart`): queue giả ghi thật rồi ném lỗi — bước cuối trong transaction của mỗi lần
      ghi. Cả 12 đường ghi + seeder + claim: sáu bảng y nguyên từng dòng. `Error` (bug) cũng rollback; lần ghi đối chứng không crash thì commit cả
      hai. Bỏ transaction quanh archive / unarchive / delete account → đúng 3 test đó đỏ.
- [x] Test +19. Format / analyze sạch; 1353 xanh + 1 skip.
- [x] **Lộ ra, bạn chốt cùng ngày — hàng đợi giữ thứ tự trong từng entity:**
  - Vấn đề: nếu gửi mọi mutation sẵn sàng, mutation mới có thể được ack và xoá trong khi mutation cũ cùng entity còn chờ backoff. Khi đó mutation
    cũ ở lại một mình — hoặc đè lên thay đổi mới, hoặc làm mutation mới thành conflict. Push của walk bỏ luật này → đỏ ở bước 266.
  - `getReadyMutations` chỉ trả mutation cũ nhất còn lại của mỗi entity; một mutation conflict / failed (kể cả `unreadable_row`) giữ các
    mutation sau của entity đó tới khi được xử lý.
  - `markSending` từ chối mutation còn mutation cũ hơn cùng entity.
  - Thứ tự theo **rowid** (thứ tự vào hàng đợi): không phải `created_at` (đồng hồ lùi), không phải id v7 (counter khởi lại theo process).
    `VACUUM` có thể đánh số lại rowid — app không chạy, migration không chạy được; nếu có thì bảng cần cột sequence trước.
  - **v6 thêm `sync_mutations_entity (entity_type, entity_id)`**: SQLite thêm rowid vào cuối mọi index, nên tìm "mutation cũ hơn" là một
    range covering. Push của walk giờ lấy thẳng từ hàng đợi, không tự lọc. Bỏ `NOT EXISTS` + guard → walk đỏ lại ở bước 266, kèm 5 test thứ tự.
  - +5 test; 1358 xanh + 1 skip.
- [x] **Sau code review (27/11), đo ở 50k** (host, trong bộ nhớ):
  - **Thứ tự sẵn sàng** đổi thành `next_attempt_at, rowid` — index trạng thái đã có sẵn thứ tự đó, không cần sắp, LIMIT dừng sớm: 31 → 0,2 ms
    mỗi lần gọi khi 50k cùng đến hạn sau claim.
  - **Dòng `unreadable_row`** không còn giữ entity của nó.
  - **`enqueueAll`** cho claim / backfill: một batch cho entity chưa có mutation chưa gửi, entity có rồi thì gộp từng cái.
  - **`v7`** lấy 4 byte ngẫu nhiên mỗi lần gọi `Random.secure`.
  - **Claim 50k: 16,7 → 4,9 s.** Phần còn lại là 2,6 s key v4 + 1,2 s id v7 — muốn nhanh hơn phải chọn cách sinh key: PRNG nhanh có seed, hoặc
    key suy ra từ id. **Chưa chốt.**
  - Sửa kèm:
    - `insertMissing` đọc lại id thật sự đã ghi, seeder bỏ qua dòng không tìm thấy;
    - wipe khi đăng xuất đếm lại outbox trong transaction của nó (ADR-0042);
    - `syncQueueOn` từ chối đồng hồ thứ hai.
  - 1362 xanh + 1 skip.
- **Còn mở cho W14:** con đến hạn khi cha còn chờ (T4) — trong từng entity đã có thứ tự, giữa các entity giờ là `next_attempt_at, rowid`.

### W13 Flex — ADR outbox, badge đồng bộ (27/11, ADR-0045)

- [x] **ADR-0045** (ngắn): outbox để làm gì, năm quyết định A–E và badge; chi tiết cài đặt / test vẫn ở ADR-0044. ADR-0009 có ghi chú
      _Amended_.
- [x] **`TransactionSyncStatus`** trên `TransactionEntity` (`localOnly` / `pending` / `synced`), đọc từ dòng, chỉ để hiển thị. Mapper:
  - dòng `'local'` → `localOnly`, bất kể cột ghi gì;
  - giá trị lạ → `unknownSyncStatus`.

  Repository trả entity với đúng trạng thái dòng sẽ đọc ra, nên entity trả về bằng entity list đọc lại. `TransactionDao.syncedSyncStatus`
  cho W14.

- [x] **Badge:** icon tải lên nhỏ ở đầu dòng phụ, chỉ khi `pending`, nằm trong cùng `Text.rich` nên bị cắt cùng chữ — bản `Row` đầu tiên tràn
      5,6 px ở chữ 130% với số tiền dài (test cũ bắt được). Trình đọc màn hình: "Chưa đồng bộ" / "Not synced yet". Không index `(sync_status)`.
- [x] Test (+10): mapper 3, entity 1, repository 1 (trả về = đọc lại cho cả tài khoản lẫn `'local'`), widget 5 (badge khi `pending`, không khi
      `synced` / `localOnly`, nhãn theo ngôn ngữ, dòng hẹp chữ 130% không tràn).
- [x] **Chạy thật trên simulator** (27/11, iPhone 17 Pro iOS 26.2, flavor dev, file env local-only nên không có mạng). App dev còn từ W12:
      DB v5, đã claim cho một uid, 5 tài khoản / 11 danh mục / 105 giao dịch `pending`, chưa có outbox. Sao lưu DB trước.
  - Mở app: migration v5 → v6 (hai bảng, ba index). Backfill xếp 121 `create` — 5 tài khoản, rồi 11 danh mục, rồi 105 giao dịch (cha trước theo
    rowid) — và ghi `outbox.filled`. Payload đúng tên cột server, owner là uid ở cả 121, 121 key khác nhau. Trang chủ y nguyên.
  - Danh sách giao dịch: badge trên mọi dòng, dòng phụ cắt "…" cùng badge.
  - Vuốt xoá "Cà phê sáng" → vẫn 121 mutation, `create` của nó mang tombstone; Hoàn tác → vẫn `create`, payload là dòng sống (`updated_at`
    khớp).
  - Lần đầu bấm Hoàn tác trượt (snackbar đã đi, bấm vào dòng "Đổ xăng" mở form sửa, thoát không lưu) → khôi phục bản sao v5 rồi mở lại: migration +
    backfill chạy lại cho đúng 121, rồi làm lại xoá → hoàn tác thành công. Dữ liệu simulator như trước, trừ `updated_at` của "Cà phê sáng".
- [ ] **Còn lại:**
  - đóng băng v6;
  - PR `task/W13` → `dev` (nên mở draft sớm vì tuần này đụng codegen);
  - đăng nhập / claim mới trên máy thật — cần Supabase local, chưa chạy.

## W14 · 07–13/12 🔴 Push

| Ngày | Task                                                                                                                                                                                                                                                                                                                                                                                                                                                                                         |
| ---- | -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | `SyncRemoteDataSource.push(mutation)` qua Supabase RPC hoặc Edge Function ✅ Done (28/11, làm sớm) — `GPSyncRemoteDataSource.push(List)`: một RPC `push_mutations` mỗi lô, mỗi mutation đúng một câu trả lời `applied` / `conflict` / `rejected`, câu trả lời lạ bị từ chối cả lô, không retry, timeout 30 s; ADR-0046; chi tiết ở _W14 T2_ dưới                                                                                                                                             |
| T3   | Server-side upsert function nhận `baseVersion`, trả `applied` / `conflict` ✅ Done (28/11, làm sớm, đã lên dev) — `public.push_mutations(jsonb)`: `create` chèn-nếu-chưa-có rồi rơi về update theo `payload.version`, update chỉ ghi cột `toPatch`, savepoint mỗi mutation, lỗi lớp 22 / 23 → `rejected` theo tên, tối đa 64; 34 pgTAP + chạy thật qua client; amendment ADR-0046; chi tiết ở _W14 T3_ dưới                                                                                  |
| T4   | `SyncEngine.synchronize()` v0: chỉ push, xử lý result, xoá mutation khi thành công — xoá mutation + set `sync_status = 'synced'` trong cùng transaction (ADR-0009) ✅ Done (28/11, làm sớm) — `GPSyncEngine`: lô ≤ 64 tới khi hết thứ gửi được; `applied` → `acknowledge` (xoá mutation + version / stamp / `synced` cùng transaction), ghi trong lúc bay thì rebase; không trả lời → hẹn 30 s và dừng; con chờ `create` của cha; `resetOrphans` lần đầu; ADR-0047; chi tiết ở _W14 T4_ dưới |
| T5   | Phân loại lỗi: retryable vs non-retryable, map sang `Failure` ✅ Done (06/12) — `classifyPushError`: `retryable` (mạng, timeout, 5xx, 429, deadlock → 30 s), `unauthenticated` (401, JWT, `42501` → đến hạn ngay), `refused` (4xx khác, câu trả lời hỏng → 30 phút); **không bao giờ fail cả lô**; `GPSyncReport.failure`, thêm `GPServerFailure`; ADR-0048; chi tiết ở _W14 T5_ dưới |
| T6   | Test push với fake remote: success / network error / 4xx ✅ Done (06/12) — `sync_push_http_test.dart`: engine + data source + postgrest thật, chỉ server HTTP là giả; thành công, socket, HTML 502, 503 PGRST001, 401 PGRST303, 404 PGRST202, 403, một dòng bị từ chối giữa lô; chi tiết ở _W14 T6_ dưới |
| Flex | Manual test: tắt mạng → tạo 3 transaction → bật mạng → bấm sync → check bảng Supabase                                                                                                                                                                                                                                                                                                                                                                                                        |

> **Mang sang từ W13 T6 (27/11, bạn chốt để W14):**
>
> - Claim / backfill 50k còn 4,9 s (host), chủ yếu do sinh uuid: 2,6 s key v4 + 1,2 s id v7. Cần chốt cách sinh idempotency key rẻ hơn
>   (PRNG nhanh có seed từ nguồn an toàn, hay key suy ra từ id) rồi đo lại trên máy thật.
> - Con đến hạn khi cha còn chờ backoff: trong từng entity đã có thứ tự, giữa các entity chưa.
> - Gọi `resetOrphans` lúc mở app, trước lần push đầu.

### W14 T2 — push qua một RPC mỗi lô (28/11, làm sớm, ADR-0046)

- [x] **RPC, không Edge Function** — ADR-0037 §3 đã chốt; T2 chốt hình dạng phía client, T3 viết hàm Postgres trả lời đúng hình đó.
- [x] **Một lô mỗi request, không một mutation mỗi request** (dòng ROADMAP ghi `push(mutation)`): một khoá owner cho cả lô (ADR-0036), cha và con
      cùng lô vào server trong một transaction, đúng thứ tự hàng đợi. Lô rỗng không gửi gì.
- [x] **Request = dòng đã xếp hàng, không suy ra gì:** `mutation_id`, `entity_type`, `entity_id`, `operation`, `idempotency_key`, `payload`.
  - không `base_version` (đã nằm trong `payload.version`, ADR-0044 T3);
  - không owner riêng — server lấy từ token;
  - chỉ mã hoá mutation `processing` (thứ `markSending` trả về), id trùng trong lô → `ArgumentError`.
- [x] **Mỗi mutation đúng một câu trả lời:** `applied` (`server_version`, `server_updated_at` epoch ms), `conflict` (`remote` — dòng server,
      phẳng), `rejected` (`code` — tên constraint hoặc `not_found`). Trả về theo thứ tự đã gửi.
- [x] **Câu trả lời không hiểu → `GPMalformedPushResponse` cho cả lô:** status lạ, thiếu / thừa trường, giờ ISO, trả lời cho mutation không gửi,
      trùng, thiếu. Chỉ ghi tên phép kiểm, không ghi body.
- [x] **Data source không retry, không phân loại lỗi:** lỗi transport ném nguyên cho T5. Tắt retry của postgrest cho RPC (hiện nó chỉ retry
      `GET`, nhưng không dựa vào mặc định đó). Timeout 30 s mỗi lần thử — postgrest mặc định không có, socket treo sẽ giữ khoá sync; hết giờ
      thì abort request và ném `TimeoutException`.
- [x] Nằm ở `core/sync/` (`GPSyncRemoteDataSource`, `GPSupabaseSyncRemoteDataSource`, `sync_push_wire.dart`, `sync_push_result.dart`), nhận
      `SupabaseClient.rest`. DI chỉ đăng ký khi config remote.
- [x] Test (+26): codec 19 (mã hoá, thứ tự, ba status, body kiểu `dynamic` của `jsonDecode`, 12 kiểu body hỏng, log không có dòng remote),
      data source 6 (`MockClient`: URL + body RPC, lô rỗng, 503 một lần, lỗi DB nguyên vẹn, 200 thiếu câu trả lời, treo → abort + timeout),
      DI 1 (+ local-only không đăng ký). Format / analyze sạch; 1398 xanh + 1 skip.
- **Cho T3:** hàm trả mảng JSON, mỗi phần tử input một object; bắt lỗi constraint theo từng mutation (savepoint), không thì một dòng hỏng biến cả
  lô thành lỗi transport. `deviceId` của §6.2 chưa gửi — chưa gì trên server đọc nó.

### W14 T3 — hàm push trên server (28/11, làm sớm, amendment ADR-0046)

- [x] **`public.push_mutations(mutations jsonb) returns jsonb`**, migration `20261128035216_push_mutations.sql`. `SECURITY INVOKER`, EXECUTE chỉ cho
      `authenticated`; không token → `42501`. Một thân hàm: caller không có quyền vào schema `private`.
- [x] **Hỏng cả lô** (không ghi gì): không phải mảng, phần tử thiếu `mutation_id`, quá 64 phần tử, và mọi lỗi ngoài lớp 22 / 23 (deadlock, bị huỷ —
      đáng retry, không đáng từ chối). Client cũng chặn > 64 (`maxPushBatchSize`, +1 test).
- [x] **Khoá owner lấy trước mutation đầu tiên** (ADR-0036).
- [x] **Envelope kiểm trước khi ghi:** `unknown_entity_type`, `unknown_operation`, `invalid_payload` (không phải object, `payload.id` ≠ `entity_id`,
      `version` không phải số, `delete` không có `deleted_at`), `owner_mismatch` — từ chối chứ không ghi đè owner.
- [x] **`create` chèn-nếu-chưa-có** (`on conflict (owner_id, id) do nothing`); có rồi (seed máy khác đẩy trước, hoặc lần thử trước mất câu trả lời)
      thì đi tiếp như update với base `payload.version`: dòng chưa đổi → `applied`, dòng đã đổi → `conflict`. **Update / delete:** `where version =
    base`, chỉ ghi cột `toPatch` → cột cố định giữ giá trị server (seed giữ `created_at` của máy đầu). Không dòng nào → `conflict` + `remote`
      nếu caller có dòng đó, không thì `not_found` (kể cả id của owner khác).
- [x] **Savepoint mỗi mutation:** lớp 23 → tên constraint, hoặc `<bảng>_<cột>_not_null`; lớp 22 → `invalid_payload`. Chỉ mutation đó rollback.
- [x] Cùng một phép kiểm version cho mọi entity — LWW / server-wins của §7 là cách client xử lý `conflict` (W16).
- [x] Test: `push_mutations.test.sql` 34 assertion (tổng server 122). **Có cắn:** bỏ kiểm version → 4 đỏ; bỏ savepoint → dừng ở 22/34; bỏ kiểm owner →
      dừng ở 29; bỏ kiểm tombstone → 2 đỏ; update ghi `created_at` → test seed đỏ.
- [x] **Chạy thật một lần** trên stack local (`supabase start`) qua `GPSupabaseSyncRemoteDataSource` với user local mới đăng ký: 2 create
      `applied`, transfer thiếu đích → `transactions_destination_iff_transfer`; update → v2, update tiếp ở v1 → `conflict` có `name = Pocket`;
      đăng xuất → `42501`. Không giữ thành test (CI không có stack cho `flutter test`).
- [x] **Lên dev (28/11, bạn chạy):** `supabase db push --remote` thành công — từ giờ migration này đóng băng. Lần đầu CLI 3.0 hỏng ở role đăng nhập
      tạm (`cli_login_postgres`, pooler báo `EAUTHQUERY invalid secret format`); vòng qua bằng `SUPABASE_DB_PASSWORD`.
- **Cho T4:** trước W18 (`processed_mutations`), `update` gửi lại sau khi lần đầu đã tới server sẽ `conflict` với chính nó (base đã tăng);
  `create` gửi lại thì `applied` lần nữa. Engine nên coi `conflict` mà `remote` khớp payload là đã áp dụng — hoặc để W18.

### W14 T4 — engine v0, chỉ push (28/11, làm sớm, ADR-0047, amendment ADR-0044)

- [x] **`GPSyncEngine.synchronize(reason)`** (`core/sync/`, chỉ đăng ký khi config remote): lô tối đa 64 tới khi hàng đợi hết thứ gửi được, trả
      `GPSyncReport` (chỉ số đếm). Gọi lần hai khi đang chạy → nhận future đang chạy. Lần đầu trong process: `resetOrphans` trước lần push đầu
      (mang từ W13).
- [x] **Mỗi câu trả lời settle mutation của nó:**
  - `applied` → `acknowledge` — **một transaction**: xoá mutation, dòng nhận `serverVersion`; nếu entity không còn gì trong hàng đợi thì
    thêm `serverUpdatedAt` và `synced`;
  - `conflict` → `markConflict` (`version_conflict`), dòng giữ version cũ (W16 quyết cách giải);
  - `rejected` → `markFailed` với code của server.
- [x] **Ghi trong lúc entity đang bay → rebase:** payload của nó còn base cũ, gửi nguyên sẽ conflict với chính máy mình. `acknowledge` đổi
      `version` của nó thành `serverVersion` — an toàn vì nó chưa từng gửi. Dòng giữ `updated_at` của mình, vẫn `pending`.
- [x] **Không có câu trả lời** (`Exception`): cả lô hẹn lại 30 s, `push_failed`, giữ key, dừng chu kỳ. `Error` là bug → ném ra, lô nằm
      `processing` tới lần mở app sau. Phân loại lỗi là T5, backoff là W19.
- [x] **Con chờ cha (câu hỏi mở W13 — tôi chọn "giữ con lại", không chọn "dừng ở lỗi đầu tiên"):** giao dịch có account / category còn
      `create` trong hàng đợi chỉ vào lô **sau** `create` đó, không thì bị giữ (vẫn `pending`, đếm trong report). Con đến hạn trước cha thì
      để lượt hai, gửi sau cha nếu cha vào lô. `update` của cha không giữ con. Lần đọc sau vượt qua số con bị giữ; quá 512 thì dừng.
      _Bạn muốn đổi thì nói — đảo lại chỉ đụng `_takeBatch`._
- [x] Queue thêm `acknowledge`, `entityIdsAwaitingCreate`; `GPSyncMutation.rebasedOn`. `synced` là hằng copy, test ghim với `TransactionDao`.
- [x] Test (+15): engine 15 (DB thật trong bộ nhớ, repository thật, `FakeSyncRemote` — server thu nhỏ có version, insert-if-absent, FK), DI +1
      assertion ×2. **Có cắn:** cho mọi con đi → test giữ con đỏ; bỏ rebase → 2 đỏ; bỏ `synced` → 1 đỏ. Test đầu tiên của bản "ghi trong lúc
      bay" dùng `create` (server trả v1 = base cũ) nên không bắt được thiếu rebase — đổi sang `update`. Format / analyze sạch; 1414 xanh + 1 skip.
- **Hệ quả cần biết:** form sửa để mở qua một lần sync → lưu sẽ báo conflict (banner cũ), vì version local giờ đổi theo server.
- **Chưa:** chưa có trigger nào gọi engine — nối nút sync / `appStarted` / `mutationCreated` là Flex. Dòng server của conflict chưa lưu
  (W16). `update` gửi lại sau khi mất câu trả lời vẫn conflict với chính nó tới W18.

### W14 T5 — phân loại lỗi push (06/12, ADR-0048, amendment ADR-0047)

- [x] **`classifyPushError(Exception)` → `GPSyncPushError(kind, failure, code)`** ở `core/sync/sync_push_error.dart`. postgrest chỉ giữ HTTP
      status khi body không có code riêng → đọc code PostgREST / SQLSTATE trước, status sau. SQLSTATE chỉ khớp theo lớp khi đủ 5 ký tự,
      không thì 400–404 thành lớp 40.
  - `retryable`: `TimeoutException`, `IOException`, 5xx, 429, `PGRST000`–`003`, lớp 08 / 40 / 53, `55P03`, `57P0x`, `57014`, lỗi lạ;
  - `unauthenticated`: 401, `PGRST301`–`303`, `42501` (anon không có EXECUTE);
  - `refused`: 403, 4xx / PGRST khác, `22023` / `54000` của hàm, `GPMalformedPushResponse`, `FormatException`.
- [x] **Lỗi cấp lô không settle mutation nào** (bạn chốt 06/12, ngược bảng §6.5 "400 / 403 → dead letter"): bảng đó viết cho một request mỗi
      mutation; ở đây dữ liệu hỏng đã về dạng `rejected` từng mutation. Cả lô về `pending`, giữ key, dừng chu kỳ; chỉ khác hạn: 30 s /
      ngay / 30 phút. Deploy hỏng thì giữ hàng đợi chứ không dead-letter cả hàng đợi.
- [x] `GPSyncReport.failure` (null khi chạy hết việc), cho nút sync ở Flex. `GPServerFailure` mới — 5xx không phải "không có mạng"; chuỗi
      EN + VI. Log: code lưu + code server hoặc tên kiểu, không bao giờ message (message constraint có thể chứa dòng).
- [x] Test (+37): classifier 32 case + 2 log code, engine 4 (mỗi kind một test, log không lộ message), `failure_test` +1. **Có cắn:** bỏ
      kiểm 5 ký tự → 4 đỏ; một delay cho cả ba kind → 2 đỏ. Format / analyze sạch; 1451 xanh + 1 skip.
- **Còn / cho sau:** `http.ClientException` trần (mất kết nối giữa câu trả lời) vẫn retry nhưng thành `GPUnknownFailure` — `http` là dev
  dependency nên `lib/` không gọi tên được; lỗi socket vẫn là `GPNetworkFailure`. Refresh rồi gửi lại một lần khi 401 và `Retry-After`
  của 429: W19.

### W14 T6 — test push qua HTTP giả (06/12)

- [x] **Fake ở tầng HTTP, không ở `GPSyncRemoteDataSource`:** `FakeSyncRemote` (T4) đứng trên HTTP nên không thấy postgrest biến câu trả lời
      thành exception thế nào. `sync_push_http_test.dart` chạy engine + `GPSupabaseSyncRemoteDataSource` + `PostgrestClient` + codec thật,
      DB thật trong bộ nhớ, repository thật; chỉ `MockClient` là server, trả lời đúng kiểu Supabase.
- [x] 8 test:
  - **success:** 3 ghi offline đi trong một request, đúng thứ tự, outbox rỗng, giao dịch `synced`;
  - **network error:** socket không kết nối → `network`, 30 s sau gửi lại **cùng key** rồi `applied`; HTML 502 của gateway (postgrest
    không parse được body, code = status) → `server_error`; 503 `PGRST001` → retry;
  - **4xx:** 401 `PGRST303` → đến hạn ngay, lần sau lên được; 404 `PGRST202` (thiếu hàm) → giữ 30 phút, không fail; 403 → `forbidden`;
    một dòng `rejected` giữa lô → chỉ dòng đó `failed` theo tên constraint, dòng còn lại `applied`.
- [x] **Có cắn:** bỏ nhánh 5xx của classifier → test 502 đỏ; bỏ nhánh `IOException` → test socket đỏ. Format / analyze sạch; 1459 xanh + 1 skip.
- **Chưa:** chạy thật trên stack local / dev (Flex: tắt mạng → 3 giao dịch → bật mạng → sync → xem bảng Supabase) — cần nối nút sync trước.

### W14 review — hai bug trước Flex (06/12, amendment ADR-0046 / ADR-0047)

- [x] **Hàng đợi bị chặn bởi một cha không đi được** (engine). Cha `create` bị `rejected` + ≥ 64 con → 64 dòng đọc đầu toàn con bị giữ →
      lô rỗng → chu kỳ dừng, mọi ghi sau đó của máy không bao giờ gửi (tái hiện bằng test). Sửa:
  - `getReadyMutations` bỏ qua giao dịch có account / đích / category còn `create` trong hàng đợi mà không `pending` + đến hạn (failed,
    conflict, đang bay, chưa đến hạn) — một lần tra index entity mỗi cột cha, plan đã ghim;
  - con có cha đến hạn nhưng nằm sâu hơn: lô rỗng toàn con bị giữ → engine nhân đôi cửa sổ đọc tới khi gặp cha hoặc hết hàng đợi; bỏ `maxHeld`;
  - đo: 50k con của một cha hỏng nằm đầu hàng đợi → một lần đọc ~75 ms (host).
- [x] **Seed chưa đụng của máy B ghi đè seed đã sửa của máy A** (server, đã chứng minh trên Postgres thật: 4 test đỏ với hàm cũ). Seed bị
      đổi tên / xoá trước lần push đầu nằm trên server ở v1; `create` của B cùng base 1 rơi về update → mất tên, danh mục đã xoá sống lại,
      B nhận `applied`. Sửa bằng migration mới `20261206090825_push_create_never_overwrites.sql`: `create` gặp dòng đã có thì **không ghi
      gì** — `applied` (version / stamp của server) nếu cột `toPatch` trùng payload ở đúng base, không thì `conflict` (W16 giải). Gửi lại sau
      khi mất câu trả lời và seed y hệt vẫn `applied`, giờ không đổi version vô cớ nữa.
- [x] `FakeSyncRemote` theo đúng luật mới. Test: queue +5, engine +4, pgTAP +4 (sửa 2). **Có cắn:** bỏ lọc → 7 đỏ; lại dừng khi lô rỗng → 1
      đỏ; fake ghi đè → 1 đỏ; hàm cũ → 6 pgTAP đỏ. Format / analyze sạch; 1468 xanh + 1 skip; server 126 xanh.
- [x] **Lên dev (06/12, bạn chạy):** `supabase db push --remote`; `migration list --linked` khớp cả 6 — từ giờ migration này đóng băng.

### W14 Flex — nối engine vào app, đăng xuất chờ sync (06/12, ADR-0049)

- [x] **`GPSyncScheduler`** (`core/sync/`, chỉ khi config remote): `request(reason)` / `whenIdle()`. Yêu cầu đến khi một chu kỳ đang chạy →
      **một** chu kỳ nữa ngay sau, mọi yêu cầu trong lúc đó dùng chung — chu kỳ đang chạy có thể đã đọc lần cuối trước lần ghi vừa xin.
      Không debounce (không timer phải giả trong test).
- [x] **Bốn trigger:**
  - `appStarted` ở `bootstrap`, sau restore / claim / backfill;
  - `appResumed` qua `AppLifecycleListener`;
  - `mutationCreated` qua `GPSyncQueueRepository.watchEnqueued()` — thông báo **insert** của Drift trên `sync_mutations`. Fold và mọi ghi
    của push là update / delete nên chu kỳ không tự kích mình. Thông báo có thể bắn trước khi transaction commit; an toàn vì một kết nối —
    lần đọc nó khởi động chờ transaction, không thấy dòng bị rollback (có test);
  - `manualRefresh`: nút **Đồng bộ ngay** trên thẻ sync ở Settings → `SyncNowBloc` → `SyncNowUseCase` (số thay đổi conflict + bị từ chối;
    chu kỳ dừng sớm → `GPFailure` của nó). Snackbar thay kết quả trước chứ không xếp hàng.
- [x] **Đăng xuất chờ, không huỷ** (việc dời từ W13): `SignOutUseCase` chờ `whenIdle()` rồi mới đếm và xoá. Huỷ request không hoàn tác được
      gì — nó có thể đã tới server.
- [x] Test (+18): scheduler 6, queue +2, use case +4, bloc 4, Settings 2; `auth_routes_test` / `sign_out_bloc_test` đăng ký scheduler giả.
      **Có cắn:** bỏ chu kỳ chung → 2 đỏ; bỏ chờ → 1 đỏ; bỏ lọc insert → 1 đỏ. Format / analyze sạch; 1486 xanh + 1 skip.
- **Chưa / cho sau:** chưa có gì đánh thức scheduler đúng lúc hết hạn retry (30 s / 30 phút) — lần resume / ghi / bấm sau mới gửi; timer
  đi cùng backoff ở W19. Chưa chạy trên máy thật — đó là manual test (dòng Flex). Hộp xác nhận đăng xuất kèm số vẫn để sau.

## W15 · 14–20/12 🔴 Pull

| Ngày | Task                                                                                                                            |
| ---- | ------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Server function delta pull theo cursor (`updated_at, id` composite cursor, không dùng wall-clock đơn thuần)                     |
| T3   | `SyncRemoteDataSource.pull(cursor)` + phân trang (`hasMore`, `nextCursor`)                                                      |
| T4   | `RemoteChangeApplier`: apply từng change vào local DB — cha trước con: accounts/categories trước transactions, vì FK (ADR-0009) |
| T5   | Apply toàn bộ page + set cursor trong **cùng 1 DB transaction** (crash giữa chừng không được mất cursor lẫn data)               |
| T6   | Test: pull 3 page, kill giữa page 2 → chạy lại phải resume đúng, không mất/không trùng                                          |
| Flex | Full cycle push→pull chạy được                                                                                                  |

## W16 · 21–27/12 🔴 Soft delete + reconcile

| Ngày | Task                                                                                                                         |
| ---- | ---------------------------------------------------------------------------------------------------------------------------- |
| T2   | Delete → set `deleted_at` + enqueue mutation `operation: delete`                                                             |
| T3   | Mọi query local phải filter `deleted_at IS NULL` — rà toàn bộ DAO                                                            |
| T4   | Pull nhận tombstone → apply soft delete local                                                                                |
| T5   | Xử lý remote change đụng entity đang có pending mutation (local pending thắng hay remote thắng — **quyết định và document**) |
| T6   | Chạy **Final Target scenario** của blueprint end-to-end, ghi lại chỗ nào vỡ                                                  |
| Flex | Fix những chỗ vỡ. Quay video demo thô                                                                                        |

**🏁 Milestone P4:** offline → online sync hoạt động, không duplicate. **Tag `v0.4-sync`.** Đây là điểm project bắt đầu đáng đưa vào CV.

---

# 🎄 W17 — Tuần nhẹ

## W17 · 28/12–03/01 🟢

Tải nhẹ, 45–60 phút/ngày là đủ.

| Ngày | Task                                                                                  |
| ---- | ------------------------------------------------------------------------------------- |
| T2   | Sync Diagnostics screen (dev-only): device id, last sync, cursor, pending count       |
| T3   | Diagnostics: nút Run Sync + list pending mutations (**không hiện payload tài chính**) |
| T4   | Backfill ADR còn thiếu                                                                |
| T5   | Dọn TODO, xoá code chết                                                               |
| T6   | Cập nhật `CLAUDE.md` mục Current status + README skeleton                             |
| Flex | Nghỉ                                                                                  |

> Tuần đệm 28/12–03/01 cũ đã đốt cho **W7 Review + refactor** (chốt 20/10); tuần nhẹ này dời vào chỗ đó. Còn một tuần đệm thật là W22. Nếu P4 trễ thì bù ở
> đây trước, Diagnostics lùi sau. `docs/system-design.md` phiên bản của riêng bạn (việc của tuần đệm cũ) chuyển sang W28 nếu không kịp.

---

# PHASE 5 — Sync robustness

## W18 · 04–10/01/2027 🔴 Idempotency + lock

| Ngày | Task                                                                                                             |
| ---- | ---------------------------------------------------------------------------------------------------------------- |
| T2   | Idempotency key sinh 1 lần lúc enqueue, **không đổi khi retry**                                                  |
| T3   | Server lưu bảng `processed_mutations(idempotency_key)`, replay trả về kết quả cũ thay vì apply lại               |
| T4   | Test kịch bản: request tới server thành công nhưng client timeout → retry → server **không** tạo bản ghi thứ hai |
| T5   | Single-flight lock cho `synchronize()`                                                                           |
| T6   | Test: 3 trigger đồng thời (resume + connectivity + manual) chỉ chạy 1 sync                                       |
| Flex | ADR _Version-based conflict detection_                                                                           |

## W19 · 11–17/01 🔴 Retry + recovery

| Ngày | Task                                                                             |
| ---- | -------------------------------------------------------------------------------- |
| T2   | `RetryPolicy`: exponential backoff + jitter, max attempt, dead-letter state      |
| T3   | Inject `Clock` để test backoff không cần `Future.delayed` thật                   |
| T4   | Test bảng phân loại retryable / non-retryable (timeout, 500, 429, 400, 401, 409) |
| T5   | Recovery khi app khởi động: mutation `processing` mồ côi → reset về `pending`    |
| T6   | Test app-kill giữa sync ở 3 điểm khác nhau                                       |
| Flex | UI: pending sync indicator + banner "n thay đổi chưa đồng bộ"                    |

## W20 · 18–24/01 🟡 Conflict

| Ngày | Task                                                                                                                                                                                      |
| ---- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | Server phát hiện conflict: `UPDATE ... WHERE version = ?`, affected = 0 → trả conflict + remote entity                                                                                    |
| T3   | Local: bảng `sync_conflicts` lưu localValue / remoteValue / baseVersion                                                                                                                   |
| T4   | Conflict policy theo entity (transaction: explicit; category name: server-wins; settings: LWW; locale **không** sync, là thuộc tính thiết bị — ADR-0004) — document trong ADR             |
| T5   | Conflict UX: màn hình chọn giữ bản nào. **Không cần đọc lại remote entity**: màn chi tiết đã subscribe `watchAccount(id)` nên bản mới tới trước khi `GPConflictFailure` trả về (ADR-0006) |
| T6   | Test conflict: 2 fake device cùng edit 1 transaction                                                                                                                                      |
| Flex | Test: A edit + B delete cùng lúc                                                                                                                                                          |

## W21 · 25–31/01 🔴 Triggers + integration test

| Ngày | Task                                                                                        |
| ---- | ------------------------------------------------------------------------------------------- |
| T2   | Sync trigger: app start, app resume, connectivity change, manual pull-to-refresh            |
| T3   | `workmanager` background sync + constraint network, tránh chạy quá thường xuyên             |
| T4   | Sync telemetry: duration, pushed, pulled, failed → log có cấu trúc (không log payload)      |
| T5   | Integration test 1: offline CRUD → kill app → restart → online → sync → assert server state |
| T6   | Integration test 2: 2 device (2 local DB instance) push/pull chéo, assert hội tụ            |
| Flex | Đưa integration test vào CI (có thể chỉ chạy nightly)                                       |

**🏁 Milestone P5:** sync engine đủ chắc. **Tag `v0.5-sync-hardened`.**

---

# 🧧 W22 · 01–07/02 — Đệm Tết

Nghỉ hoặc làm nhẹ. Nếu muốn động tay: quay demo video 3 phút cho Final Target scenario, hoặc viết README phần "Key Engineering Challenges".

---

# PHASE 7 — Security

## W23 · 08–14/02 🟡

| Ngày | Task                                                                            |
| ---- | ------------------------------------------------------------------------------- |
| T2   | Audit toàn bộ log: không amount, không note, không email, không token           |
| T3   | Biometric lock (`local_auth`) + app lifecycle: lock khi background > N giây     |
| T4   | Secure session: refresh token flow, xử lý 401 → refresh → retry 1 lần           |
| T5   | Rà lại RLS bằng test thật: user A cố đọc data user B qua REST → phải 403/empty  |
| T6   | 🟢 DB encryption (SQLite3MultipleCiphers) — optional, chỉ làm nếu còn thời gian |
| Flex | Sentry setup + scrub PII trong `beforeSend`                                     |

---

# PHASE 6 — Product features

## W24 · 15–21/02 🟡 Budget

| Ngày | Task                                                                                  |
| ---- | ------------------------------------------------------------------------------------- |
| T2   | Drift table `budgets` + migration + DAO                                               |
| T3   | Domain `Budget` + `BudgetPeriod` + repository                                         |
| T4   | Budget engine: tính spent theo period bằng aggregate query, không loop trong Dart     |
| T5   | `watchBudgetSummary()` reactive + UI progress bar                                     |
| T6   | Budget vào outbox + sync (đừng quên — feature mới nào cũng phải trả lời câu hỏi sync) |
| Flex | Cảnh báo khi vượt `warning_percent`                                                   |

## W25 · 22–28/02 🟡 Analytics

| Ngày | Task                                                                 |
| ---- | -------------------------------------------------------------------- |
| T2   | Query: spend theo tháng (12 tháng), theo category, income vs expense |
| T3   | `fl_chart` bar chart: chi tiêu theo tháng                            |
| T4   | Pie/donut: breakdown theo category                                   |
| T5   | Period selector (tháng / quý / năm) bằng Cubit                       |
| T6   | Kiểm tra performance analytics trên dataset 50k                      |
| Flex | Empty state cho chart, accessibility label                           |

> **Nợ từ W8 (01/11):** T4 theo **phương án A** đã chốt (thanh ngang xếp hạng, canvas `Charts.dc.html` / `W8Home`), không phải donut; dùng lại
> `WatchCategoryBreakdownUseCase` + `HomeCategoryRows`. Cùng tuần: link "Xem tất cả" của khối "Chi theo danh mục" trên Home trỏ về trang này, và dòng
> "Tổng số dư" ở khối Tài khoản (canvas) — cần chốt cách cộng khi có tài khoản ngoài VND (ADR-0021 amendment).

## W26 · 01–07/03 🟡 Search / filter / pagination

| Ngày | Task                                                                                                                           |
| ---- | ------------------------------------------------------------------------------------------------------------------------------ |
| T2   | Keyset pagination thay growing limit của W4 **nếu** benchmark W9 cho thấy cần (ADR-0011) — BLoC giữ nguyên `LoadMoreRequested` |
| T3   | Infinite scroll + `LoadMoreRequested` trong BLoC                                                                               |
| T4   | Filter: date range, account, category, type, amount range                                                                      |
| T5   | Search theo note (cân nhắc FTS5 nếu chậm), debounce input                                                                      |
| T6   | Benchmark lại list + search trên 50k, cập nhật `docs/benchmarks/`                                                              |
| Flex | Lưu filter state qua navigation                                                                                                |

> **Nợ từ W8 (01/11):** chạm một dòng trong "Chi theo danh mục" trên Home → tab Giao dịch đã lọc theo danh mục + tháng đó. Cần tab Giao dịch nhận
> filter qua route (T4 làm filter, Flex giữ state); `TransactionQuery` đã đủ `categoryIds` + `from`/`to`.

---

# PHASE 10 — Polish & release

## W27 · 08–14/03 🔴 Test + performance

| Ngày | Task                                                                                      |
| ---- | ----------------------------------------------------------------------------------------- |
| T2   | Đo coverage, xác định vùng chưa test; ưu tiên sync + money + migration                    |
| T3   | Bù unit test cho vùng thiếu                                                               |
| T4   | Widget test cho các màn hình chính (loading/error/empty)                                  |
| T5   | `patrol` E2E golden path: login → tạo account → tạo transaction → offline → online → sync |
| T6   | DevTools profiling: jank, rebuild thừa, memory                                            |
| Flex | Fix perf issue tìm được                                                                   |

## W28 · 15–21/03 🔴 Case study + release

| Ngày | Task                                                                                                                                                    |
| ---- | ------------------------------------------------------------------------------------------------------------------------------------------------------- |
| T2   | README theo cấu trúc blueprint §52 (Why I built this → Key Engineering Challenges → Sync Strategy → Conflict Resolution → Trade-offs → Lessons Learned) |
| T3   | Architecture diagram (mermaid) + schema diagram + sync sequence diagram                                                                                 |
| T4   | Quay demo video 3–5 phút chạy đúng Final Target scenario 15 bước                                                                                        |
| T5   | Release build Android + APK trên GitHub Releases, screenshots                                                                                           |
| T6   | Viết 5 CV bullet + chuẩn bị 10 câu interview talking point (blueprint §53–54)                                                                           |
| Flex | Đọc lại toàn bộ ADR, tự hỏi lại các câu ở blueprint §3 — trả lời trôi chảy không?                                                                       |

**🏁 CV-READY.** Đối chiếu checklist blueprint §51. Nếu còn ô chưa tick ở nhóm **Offline** hoặc **DB** → chưa xong.

---

# W29+ — Mở rộng (tùy chọn)

Chỉ làm sau khi §51 đã tick đủ.

| Tuần    | Nội dung                                                                                                                                                                                               |
| ------- | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| W29–W30 | Receipt: image picker, upload Supabase Storage, upload queue riêng                                                                                                                                     |
| W31     | OCR `google_mlkit_text_recognition` + parser merchant/total/date + màn confirm                                                                                                                         |
| W32     | Recurring rules + occurrence generation + idempotency (không sinh trùng khi chạy 2 lần)                                                                                                                |
| W33–W36 | 🔥 Thay Supabase bằng **NestJS + Postgres** backend tự viết. Đây là bước biến project từ "Flutter portfolio" thành "full-stack portfolio", và repository abstraction ở P1 sẽ chứng minh giá trị của nó |
| W37+    | Multi-currency, shared wallet, device management, audit history, import/export                                                                                                                         |
| W29+    | Tổng kết tháng (Monthly Review): báo cáo tháng, PDF, review bằng AI qua Edge Function — thiết kế ở `docs/proposals/monthly-review.md`; slice MR1 (báo cáo tháng) có thể gộp vào W25                    |

---

# Checkpoint hàng tháng

Cuối mỗi tháng, tự trả lời (viết ra, không nghĩ trong đầu):

| Tháng   | Câu hỏi kiểm tra                                                              |
| ------- | ----------------------------------------------------------------------------- |
| T9/2026 | Repository của tôi có đang chỉ pass-through không?                            |
| T10     | Tôi có số benchmark thật không, hay chỉ "cảm giác nhanh"?                     |
| T11     | Nếu app crash sau khi insert entity, mutation có tồn tại không? Tại sao?      |
| T12     | Nếu request thành công nhưng client timeout, tôi có tạo bản ghi trùng không?  |
| T1/2027 | Tôi giải thích được vì sao chọn push→pull thay vì pull→push→pull chưa?        |
| T2      | Có log nào đang chứa số tiền hoặc token không?                                |
| T3      | Người lạ đọc README có hiểu điểm khó kỹ thuật của project trong 2 phút không? |

---

# Tracker

```
W1  [x]   W8  [ ]   W15 [ ]   W22 [ ]
W2  [x]   W9  [ ]   W16 [ ]   W23 [ ]
W3  [x]   W10 [ ]   W17 [ ]   W24 [ ]
W4  [x]   W11 [ ]   W18 [ ]   W25 [ ]
W5  [x]   W12 [ ]   W19 [ ]   W26 [ ]
W6  [x]   W13 [ ]   W20 [ ]   W27 [ ]
W7  [x]   W14 [ ]   W21 [ ]   W28 [ ]
```
