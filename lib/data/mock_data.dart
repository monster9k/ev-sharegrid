/// Dữ liệu mẫu (nhãn Mô phỏng) còn được màn Kết quả lịch và Giám sát solver
/// dùng. Số liệu không phải đo thật; sẽ bị gỡ khi hai màn đó nối API.
library;

import 'models.dart';

class Mock {
  Mock._();

  // ---------------------------------------------------------------- Biểu giá
  static const tariff = [
    TariffWindow(0, 4, TariffBand.offPeak, 1600),
    TariffWindow(4, 9.5, TariffBand.normal, 2400),
    TariffWindow(9.5, 11.5, TariffBand.peak, 4000),
    TariffWindow(11.5, 17, TariffBand.normal, 2400),
    TariffWindow(17, 20, TariffBand.peak, 4000),
    TariffWindow(20, 22, TariffBand.normal, 2400),
    TariffWindow(22, 24, TariffBand.offPeak, 1600),
  ];

  // ---------------------------------------------------------------- ADMIN
  static const queueDepth = [
    3.0,
    2.0,
    4.0,
    3.0,
    7.0,
    9.0,
    4.0,
    4.0,
    3.0,
    3.0,
    4.0,
  ];
}
