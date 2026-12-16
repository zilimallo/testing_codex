# Atlas · Toys → Hive Leveler

Bản thử giao diện trong **Roblox Studio**. Mở thẳng mục **Toys → Hive Leveler**, dùng cùng kiểu cửa sổ, thanh tab và khung thu gọn của [main_testing bản 75d2c1e](https://github.com/zilimallo/glbo_ac/blob/75d2c1ebadb169d39f48c3bc58bc4c6348d02687/main_testing.txt). Bản này giới hạn ở Home và Toys, chỉ dùng dữ liệu mẫu hoặc số bạn nhập. Không truy cập tài khoản game, điều khiển nhân vật, mua hoặc cho ăn.

## Mở bản thử

Trong một dự án Roblox Studio của bạn, tạo **LocalScript** trong **StarterGui**, thay nội dung bằng [main_testing.txt](main_testing.txt) rồi bấm **Play**. Dùng Play để có giao diện người chơi. Bản này chỉ chạy ở client trong Studio.

## Dùng bộ tính

- **Toys → Hive Leveler** hiển thị cả ba dự toán khi mở. Chọn **Calc 1 Bee Cost**, **Calc Selected Slots** hoặc **Calc Whole Hive** để xem chi phí, phần thiếu sau dự phòng và mức chênh với công thức trước.
- **Cost Settings** nhận cấp đích, tổng phần trăm Bond từ Treat, giá mỗi Treat, số Treat và Honey hiện có, cùng lượng Honey cần giữ lại. Nhập 130 cho bonus +30%. Nhập số nguyên không dùng dấu tách hàng nghìn.
- **Hive Editor** cho phép duyệt từng ô và chọn nhóm. Nếu ong vừa lên cấp, nhập 0 vào *Bond trong cấp*. Đổi bậc bằng cách bấm vào tên bậc. Bấm ra ngoài ô nhập để tính lại.
- **Priority Preview** chỉ hiển thị kế hoạch giả định. Ong được xếp theo Mythic, Event, Legendary, Epic, Rare, Common. Ong cùng bậc được xếp theo cấp giảm dần. Dữ liệu thay đổi chỉ tồn tại trong phiên Play.

## Giá trị mẫu để đối chiếu

| Phạm vi | Treat cần | Honey mua thêm | Thiếu sau dự phòng |
| --- | ---: | ---: | ---: |
| Ô 1,1 | 43.846.154 | 437.461.540.000 | 0 |
| Ô 1,1 và 3,1 | 87.692.308 | 875.923.080.000 | 0 |
| Cả tổ 3 ong | 122.307.693 | 1.222.076.930.000 | 122.076.930.000 |

Các số trên là dự toán theo dữ liệu mẫu. Mỗi phương án dùng chung số dư ban đầu. Chi phí dùng mốc Bond tích lũy của cấp đích, trừ Bond hiện có, làm tròn số Treat lên cho từng ong, sau đó trừ tồn kho một lần. Ở các cấp rất cao, Luau có thể làm tròn số nguyên lớn.
