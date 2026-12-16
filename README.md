# testing_codex

[main_testing.txt](main_testing.txt) là bản thử ngoại tuyến của Hive Leveler đã gộp HivePlanner. Phần đầu tệp so sánh công thức dự toán cũ và mới. Cuối tệp giữ nguyên [bản nguồn 75d2c1e](https://github.com/zilimallo/glbo_ac/blob/75d2c1ebadb169d39f48c3bc58bc4c6348d02687/main_testing.txt) trong một khối chú thích để đối chiếu. Chỉ phần dự toán chạy. Không có kết nối Roblox, lệnh di chuyển, mua hàng hay cho ong ăn.

## Thử với dữ liệu mẫu

Tải tệp về máy. Nếu GitHub không hiển thị toàn bộ tệp vì dung lượng lớn, dùng **Download raw file**. Có thể dùng Lua 5.4 với lệnh `lua main_testing.txt` trong thư mục chứa tệp. Không cần cài thêm thư viện.

Mỗi lần nạp, chương trình in ba dự toán độc lập và một lịch trình mô phỏng. Mỗi dự toán đều bắt đầu với cùng lượng Treat và Honey trong kho. Không cộng ba hàng lại với nhau.

| Phạm vi | Treat cần | Treat cần mua | Honey theo cách cũ | Honey theo cách mới | Honey còn thiếu sau dự phòng |
| --- | ---: | ---: | ---: | ---: | ---: |
| Một ô (1,1) | 43.846.154 | 43.746.154 | 552.846.160.000 | 437.461.540.000 | 0 |
| Hai ô (1,1) và (3,1) | 87.692.308 | 87.592.308 | 1.106.692.320.000 | 875.923.080.000 | 0 |
| Cả tổ gồm 3 ong | 122.307.693 | 122.207.693 | 1.452.846.170.000 | 1.222.076.930.000 | 122.076.930.000 |

Đây là các kết quả mẫu tính độc lập. Với cấu hình ban đầu, lịch trình hai ô xếp Vector trước Basic. Đổi `preview` thành `"hive"` để kiểm tra trường hợp thiếu Honey. Lịch trình sẽ xếp Vector và Tabby trước rồi dừng trước Basic.

## Thay dữ liệu

Sửa bảng `config` ở đầu tệp rồi nạp lại.

- `target` là cấp đích. `bondPercent` là tổng phần trăm Bond From Treats, ví dụ 130 khi có thêm 30%. Đây là số nhập tay.
- `price` là giá một Treat. `treats`, `honey` là lượng đang có. `reserve` là Honey giữ lại.
- `bees` nhận từng ô với tên, độ hiếm và một trong hai cách ghi tiến độ. Dùng `bond` cho tổng tích lũy hoặc cặp `level` và `progress` cho tiến độ trong cấp.
- `single` và `selected` chọn các ô. `preview` nhận `"single"`, `"selected"` hoặc `"hive"`. `movement` chỉ thay nhãn Walk hoặc Tween.
- `priority` xếp độ hiếm từ trước đến sau. Cùng độ hiếm thì ưu tiên ong cấp cao hơn. Lịch trình chỉ dự trù mua cho những ong đủ ngân sách để nâng trọn đến đích theo thứ tự này.

Cách mới lấy mốc Bond của cấp đích trừ Bond tích lũy hiện có, làm tròn số Treat lên cho từng ong, cộng lại rồi trừ Treat trong kho một lần. Cách cũ giữ phép cộng các mốc từ Hive Leveler để đối chiếu. Cả hai dùng cùng giá và phần trăm. Các số rất lớn có thể bị làm tròn do giới hạn độ chính xác số học.
