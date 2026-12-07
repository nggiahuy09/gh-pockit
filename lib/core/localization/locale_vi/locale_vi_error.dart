part of 'locale_vi.dart';

final class GPLocaleViError implements GPLocaleBaseError {
  const GPLocaleViError();

  @override
  String get network => 'Không có kết nối mạng.';

  @override
  String get timeout => 'Yêu cầu đã quá thời gian chờ.';

  @override
  String get server => 'Máy chủ đang gặp sự cố. Hãy thử lại sau vài phút.';

  @override
  String get authentication => 'Phiên đăng nhập đã hết hạn. Vui lòng đăng nhập lại.';

  @override
  String get authorization => 'Bạn không có quyền thực hiện thao tác này.';

  @override
  String get rateLimited => 'Bạn đã thử quá nhiều lần. Hãy đợi vài phút rồi thử lại.';

  @override
  String get backendUnavailable => 'Phiên bản Pockit này chỉ chạy ngoại tuyến nên không có tài khoản để đăng nhập.';

  @override
  String get validationAccountNameEmpty => 'Tên tài khoản không được để trống.';

  @override
  String get validationAccountNameTooLong => 'Tên tài khoản quá dài.';

  @override
  String get validationAccountHasTransactions => 'Tài khoản đã có giao dịch nên không thể xóa. Hãy lưu trữ để ẩn tài khoản mà vẫn giữ lịch sử.';

  @override
  String get validationCategoryNameEmpty => 'Tên danh mục không được để trống.';

  @override
  String get validationCategoryNameTooLong => 'Tên danh mục quá dài.';

  @override
  String get validationTransactionAmountNotPositive => 'Số tiền phải lớn hơn 0.';

  @override
  String get validationTransactionDestinationMissing => 'Hãy chọn tài khoản nhận tiền.';

  @override
  String get validationTransactionDestinationSameAsSource => 'Không thể chuyển tiền vào chính tài khoản này.';

  @override
  String get validationTransactionNoteTooLong => 'Ghi chú quá dài.';

  @override
  String get validationTransactionCurrencyMismatch => 'Loại tiền của số tiền không khớp với tài khoản.';

  @override
  String get validationTransactionTransferCurrenciesDiffer => 'Hai tài khoản trong một lần chuyển phải dùng cùng loại tiền.';

  @override
  String get validationTransactionCategoryTypeMismatch => 'Khoản chi cần danh mục chi, khoản thu cần danh mục thu.';

  @override
  String get validationTransactionDateInFuture => 'Chọn hôm nay hoặc một ngày trước đó.';

  @override
  String get validationAuthInvalidCredentials => 'Email hoặc mật khẩu không đúng.';

  @override
  String get validationAuthEmailEmpty => 'Hãy nhập email.';

  @override
  String get validationAuthEmailInvalid => 'Hãy nhập một địa chỉ email hợp lệ.';

  @override
  String get validationAuthEmailTaken => 'Email này đã có tài khoản.';

  @override
  String get validationAuthPasswordEmpty => 'Hãy nhập mật khẩu.';

  @override
  String get validationAuthPasswordTooShort => 'Mật khẩu quá ngắn.';

  @override
  String get validationAuthPasswordWeak => 'Hãy chọn mật khẩu mạnh hơn.';

  @override
  String get validationSignOutUnsyncedChanges => 'Còn thay đổi chưa được sao lưu, đăng xuất bây giờ sẽ xóa chúng.';

  @override
  String get validationAuthDeviceOwnedByAnotherAccount => 'Máy này còn giữ dữ liệu của một tài khoản khác. Hãy đăng xuất tài khoản đó trước.';

  @override
  String get conflict => 'Mục này đã được thay đổi trên một thiết bị khác.';

  @override
  String get notFound => 'Mục này không còn tồn tại.';

  @override
  String get database => 'Không đọc được dữ liệu trên máy.';

  @override
  String get unknown => 'Đã có lỗi xảy ra.';

  @override
  String get routeNotFoundTitle => 'Không tìm thấy trang';

  @override
  String get routeNotFoundBody => 'Liên kết này không dẫn tới đâu trong Pockit.';

  @override
  String get databaseTooNewTitle => 'Hãy cập nhật Pockit để mở dữ liệu';

  @override
  String get databaseTooNewBody => 'Dữ liệu của bạn được lưu bởi một phiên bản Pockit mới hơn bản này. Không có gì bị thay đổi hay xóa. Hãy cài bản mới nhất để dùng tiếp.';

  @override
  String get databaseOpenFailedTitle => 'Pockit chưa mở được dữ liệu';

  @override
  String get databaseOpenFailedBody => 'Dữ liệu vẫn còn trên máy và không có gì bị xóa. Hãy đóng hẳn ứng dụng rồi mở lại. Nếu vẫn gặp lỗi này, hãy cập nhật Pockit.';

  @override
  String get backendConfigInvalidTitle => 'Bản build này cấu hình sai';

  @override
  String get backendConfigInvalidBody => 'File env không khớp với flavor, hoặc còn thiếu. Hãy build lại với đúng --dart-define-from-file.';
}
