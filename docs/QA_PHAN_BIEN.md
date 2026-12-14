# Hỏi đáp phản biện về điều phối sạc

## Mức giảm chi phí thay đổi thế nào khi lịch phải liền mạch?

Bộ số chính thức (14/12/2026) dùng 22 kịch bản **mô phỏng**, mỗi kịch bản 47–583 yêu cầu, với giá TOU EVN; MASTER_LP lấy trung bình 5 lần đo. Đường mặc định MASTER_LP thiếu **19.835 ± 92 kWh**, còn ASAP (Sạc ngay) thiếu **39.111 kWh**, tức ít hơn **49,3%**. MASTER_LP cấp **116.384 kWh**, ASAP cấp **97.108 kWh**. Giá bình quân của MASTER_LP là **2.821 đ/kWh**, của ASAP là **3.411 đ/kWh** (thấp hơn **17,3%**). Vi phạm trần giảm từ **419** slot xuống **0**. Mọi thuật toán có 0 lần bật lại giữa phiên. [Số liệu benchmark](../ai_engine/benchmark_real.json) · [Bảng tổng hợp](../README.md#benchmark-thực-đo)

**Điểm cần chốt khi phản biện.** Tổng chi phí không so thẳng được, vì các thuật toán cấp lượng điện khác nhau: MASTER_LP **328,34** triệu đ so với **331,19** triệu đ của ASAP. Giá bình quân của MASTER_LP cao hơn LLF xét giá (**2.821** so với **2.750 đ/kWh**), vì mục tiêu giảm điện thiếu đứng trước chi phí nên bộ giải cấp thêm cả ở giờ đắt. Phần tiết kiệm do dời giờ theo giá là của LLF xét giá so với LLF cũ: **2.750** so với **3.159 đ/kWh** (**−12,9%**), với cùng lượng điện thiếu. Số của MILP/LP thay đổi giữa các lần đo vì phụ thuộc thời gian giải, nên chỉ dùng trung bình 5 lần. Khi trình bày, đặt chi phí cạnh lượng điện cấp, điện thiếu và vi phạm trần.

Trần công suất trạm và cụm là ràng buộc cứng cho lịch điều phối. Bộ giải giảm điện thiếu có trọng số rồi tối đa hóa mức đáp ứng thấp nhất theo từng nhóm ưu tiên. Chi phí được tối ưu trên phần nghiệm còn lại.

## Vì sao sạc liền mạch?

Mỗi yêu cầu nhận một khối sạc liền mạch trên tối đa một cổng. MILP có thể dịch thời điểm bắt đầu để tận dụng giờ giá thấp nếu xe còn đủ thời gian đỗ. Trong khối sạc, cổng `CONTINUOUS` cho phép điều chỉnh công suất trong dải của cổng, còn cổng `ON_OFF_SWITCH` cấp đúng công suất định mức khi bật. LLF ưu tiên giữ mức công suất sàn cho các xe đang sạc. Nếu không đủ công suất hoặc thời gian để hoàn thành khối, lịch ghi phần điện thiếu.

Mục tiêu vận hành là tránh các lần ngừng rồi bật lại giữa phiên và giảm thao tác đóng cắt contactor. Phần demo kiểm tra tính liền mạch của lịch mô phỏng. Tuổi thọ pin, độ bền contactor và lệnh điều khiển OCPP trên thiết bị cần được kiểm chứng riêng.

## Hai điểm cần nói rõ khi đối chiếu PDF

1. Ví dụ ở trang 20 xếp xe A vào 17:15 và 17:45. Bản chạy demo xếp lại các slot để mỗi xe nhận một khối liền mạch. Ca kiểm chuẩn giữ chi phí **5.500 đ**, 0 kWh thiếu và không vượt trần 3 kW.
2. Trang 19 mô tả Master LP và worker theo trạm, còn trang 23 nêu kế hoạch kiểm thử ở mốc 10.000. Benchmark chất lượng điều phối hiện tại chạy trên 22 kịch bản 47–583 yêu cầu. Ở mốc 10.000 yêu cầu, bản demo chỉ đo thông lượng LLF: **1.279 ms** tổng hai cụm, 0 vượt trần. Đây không phải số đo cho 10.000 người dùng đồng thời. [Báo cáo thiết kế ban đầu (lưu trữ)](luu_tru/EV_ShareGrid_Bao_cao_tong_the_10k.pdf)

## Có thể cải thiện gì sau cuộc thi?

- Ràng buộc liền mạch đã loại lượt bật lại giữa phiên. Hạng đóng/ngắt ở tầng ổn định vẫn được giữ để tính các lần chuyển trạng thái của cổng. Có thể đo lại tác động của hạng này và chuẩn hóa đơn vị trước khi chọn trọng số.
- Dùng nhóm tiến trình worker khởi tạo sẵn thay cho việc gọi `subprocess.Popen` cho từng yêu cầu để giảm chi phí nạp Python và OR-Tools. Giữ cách ly bộ nhớ và thay worker khi vượt thời hạn.
