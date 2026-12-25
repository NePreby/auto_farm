"""Nhận dạng giao diện Noel từ một khung hình BGR. Không điều khiển cửa sổ."""
from dataclasses import dataclass
import re
import unicodedata

import cv2
import numpy as np


@dataclass(frozen=True)
class Label:
    text: str
    x: int
    y: int
    height: int


def labels(engine, frame):
    rows, _ = engine(frame, use_cls=False)
    result = []
    for polygon, word, score in rows or []:
        if score < 0.82:
            continue
        word = unicodedata.normalize("NFD", word.lower().replace("đ", "d").replace("r$", "robux"))
        key = re.sub("[^a-z0-9]", "", word)
        x, y = np.mean(polygon, axis=0)
        result.append(Label(key, round(x), round(y), int(np.ptp(polygon, axis=0)[1])))
    return result


def gift(frame):
    """Nơ đỏ ngang phía trên, ruy băng dọc, giấy gói trắng ở hai bên."""
    height, width = frame.shape[:2]
    blue, green, red = cv2.split(frame)
    ribbon = (red > 100) & (red > 1.4 * np.maximum(blue, green))
    paper = (blue >= 155) & (green >= 140) & (red >= 135) & ~ribbon
    objects = cv2.connectedComponentsWithStats(ribbon.astype(np.uint8))[2]
    candidates = []
    for x, y, w, h, area in objects[1:]:
        if h < 17 or h > height * 0.55 or not 0.48 < w / h < 1.5:
            continue
        if not (0.10 < (x+w/2)/width < 0.90 and 0.08 < (y+h/2)/height < 0.85):
            continue
        if not 0.09 < area / (w*h) < 0.48:
            continue
        mask = ribbon[y:y+h, x:x+w]
        if mask[:h//3].mean(axis=1).max() < 0.60:
            continue
        vertical = mask[h//3:].mean(axis=0)
        if vertical[w//4:3*w//4].max() < 0.68:
            continue
        body = paper[y+h//3:y+h, x:x+w]
        if min(body[:, :w//4].mean(), body[:, -w//4:].mean()) < 0.58:
            continue
        candidates.append(Label("gift", int(x+w//2), int(y+h//2), int(h)))
    return max(candidates, key=lambda item: item.height, default=None)


def balance(rows):
    # Chỉ nhận nhãn số dư, không bao giờ đọc ngược giá "250 Kẹo" thành số dư.
    values = set()
    for row in rows:
        match = re.fullmatch(r"(?:keo|candy|candies)([0-9]{1,8})", row.text)
        if match:
            values.add(int(match[1]))
    return values.pop() if len(values) == 1 else None


@dataclass(frozen=True)
class Action:
    kind: str
    message: str
    target: Label | None = None
    amount: int | None = None


class Noel:
    def __init__(self):
        self.submitted = False
        self.before = None
        self.last_choice = -100

    def decide(self, frame, rows, now, festive=True, boxes=True):
        height, width = frame.shape[:2]
        words = {row.text for row in rows}
        if any(re.search("robux|premium|purchase|checkout|nhaptin|clickheretochat", w) for w in words):
            return Action("wait", "Tạm dừng khi có hộp thoại khác.")

        wheel = any(r.y < 0.35*height and r.text in {
            "vongquaylehoimuadong", "winterwheel", "festivewintergacha",
            "winterfestivewheel", "wintergacha"
        } for r in rows)
        if wheel:
            if not festive:
                return Action("wait", "Đang mở vòng quay.")
            prices = [r for r in rows if r.y > height * 0.55 and
                      re.fullmatch(r"(?:quay|spin)?250(?:keo|candy|candies)", r.text)]
            if len(prices) != 1:
                return Action("wait", "Chưa xác định được nút 250 Kẹo.")
            price = prices[0]
            amount = balance(rows)
            if self.submitted:
                if self.before is None or amount is None or self.before - amount != 250:
                    return Action("wait", "Đã bấm một lần. Chờ xác nhận trừ 250 Kẹo.")
                self.submitted = False
                return Action("wait", f"Đã trừ 250 Kẹo. Còn {amount} Kẹo.")
            if amount is not None and amount < 250:
                return Action("wait", f"Chưa đủ Kẹo ({amount}/250).")
            buttons = [r for r in rows if r.text in {"quay", "spin"} and
                       abs(r.x-price.x) < 0.18*width and abs(r.y-price.y) < 0.16*height]
            if len(buttons) > 1:
                return Action("wait", "Có nhiều nút quay. Chờ xác nhận.")
            button = buttons[0] if buttons else price
            # Bỏ qua nút xám. Khi không có số dư chỉ chấp nhận nút xanh đang bật.
            x, y, h = button.x, button.y, max(5, button.height)
            patch = frame[max(0,y-h//2):y+h//2, max(0,x-2*h):x+2*h]
            b, g, r = np.median(patch, axis=(0, 1))
            if max(r, g, b) - min(r, g, b) < 28 or (amount is None and g < max(r, b)+30):
                return Action("wait", "Nút 250 Kẹo chưa sẵn sàng hoặc chưa rõ số dư.")
            return Action("spin", "Bấm quay Festive (250 Kẹo).", button, amount)

        choices = [r for r in rows if r.text == "festivegacha" and r.x > width * 0.55]
        if choices or "zioles" in words or words & {"traingaunhien", "randomfruit", "boqua"}:
            if (festive and "zioles" in words and len(choices) == 1
                    and now-self.last_choice >= 5):
                return Action("select", "Chọn Festive Gacha.", choices[0])
            return Action("wait", "Chờ tùy chọn Festive Gacha ở Zioles.")
        if now-self.last_choice < 6 or words & {"dong", "close", "spin", "quay", "250keo"}:
            return Action("wait", "Đợi giao diện ổn định.")
        if boxes:
            box = gift(frame)
            if box:
                offset = box.x / width - 0.5
                if abs(offset) > 0.11:
                    return Action("left" if offset < 0 else "right", "Xoay về phía hộp quà.", box)
                if box.y < height * 0.43 and box.height < height * 0.19:
                    return Action("forward", "Tiến tới hộp quà.", box)
                return Action("hit", "Đập hộp quà.", box)
        return Action("wait", "Chờ hội thoại Zioles hoặc hộp trắng có nơ đỏ.")

    def applied(self, action, now):
        if action.kind == "select":
            self.last_choice = now
            self.submitted = False
        elif action.kind == "spin":
            self.submitted = True
            self.before = action.amount
