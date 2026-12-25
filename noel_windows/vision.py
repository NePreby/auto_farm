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


def ribbon_masks(hsv):
    hue, saturation, value = cv2.split(hsv)
    colorful = cv2.inRange(hsv, (0, 65, 65), (179, 255, 255))
    # Các dải màu chồng lên nhau để cùng một dải ruy băng vẫn liền dưới ánh sáng khác nhau.
    for center in range(0, 180, 15):
        low, high = center - 12, center + 12
        mask = cv2.inRange(hue, max(0, low), high)
        if low < 0:
            mask |= cv2.inRange(hue, 180 + low, 179)
        yield mask & colorful
    neutral = cv2.inRange(saturation, 0, 64)
    for low, high in ((210, 255), (160, 215), (110, 165), (60, 115), (20, 65)):
        yield neutral & cv2.inRange(value, low, high)


def wrapping_matches(lab, component, x, y, w, h):
    # Giấy gói hai bên có màu riêng, tương phản với ruy băng và có mép tách khỏi nền.
    top, bottom = y + h // 3, y + h
    side = max(2, w // 5)
    lower = lab[top:bottom, x:x+w]
    ribbon_color = np.median(lower[component[h//3:]], axis=0)
    panels = (lower[:, :side], lower[:, -side:])
    colors = [np.median(panel, axis=(0, 1)) for panel in panels]
    if np.abs(colors[0] - colors[1]).sum() > 65:
        return False
    for panel, color in zip(panels, colors):
        if np.abs(color - ribbon_color).sum() < 30:
            return False
        if (np.abs(panel - color).sum(axis=2) <= 34).mean() < 0.62:
            return False
    surroundings = (
        lab[top:bottom, max(0, x-side):x],
        lab[top:bottom, x+w:x+w+side],
        lab[bottom:bottom+side, x:x+w],
    )
    expected = (*colors, (colors[0] + colors[1]) / 2)
    edges = sum(
        np.abs(np.median(outside, axis=(0, 1)) - color).sum() >= 15
        for outside, color in zip(surroundings, expected) if outside.size
    )
    return edges >= 2


def sparkle_near(frame, box):
    height, width = frame.shape[:2]
    radius = max(10, round(box.height * 0.65))
    x0, y0 = max(0, box.x - radius), max(0, box.y - radius)
    patch = frame[y0:min(height, box.y + radius), x0:min(width, box.x + radius)]
    light = cv2.cvtColor(patch, cv2.COLOR_BGR2GRAY)
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (7, 7))
    peaks = cv2.morphologyEx(light, cv2.MORPH_TOPHAT, kernel)
    bright = cv2.inRange(light, 223, 255) & cv2.inRange(peaks, 42, 255)
    _, _, spots, _ = cv2.connectedComponentsWithStats(bright)
    return any(2 <= area <= 42 and 2 <= w <= 10 and 2 <= h <= 10
               for _, _, w, h, area in spots[1:])


def gift(frame, accept=None, preferred=None):
    """Tìm nơ ngang, ruy băng dọc và giấy gói có viền rõ ở hai bên."""
    original = frame
    height, width = frame.shape[:2]
    scale = min(1, 960 / max(height, width))
    if scale < 1:
        frame = cv2.resize(frame, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    frame_height, frame_width = frame.shape[:2]
    lab = cv2.cvtColor(frame, cv2.COLOR_BGR2LAB).astype(np.int16)
    best = None
    best_rank = (False, False, 0)
    for mask in ribbon_masks(cv2.cvtColor(frame, cv2.COLOR_BGR2HSV)):
        _, components, objects, _ = cv2.connectedComponentsWithStats(mask)
        for index, (x, y, w, h, area) in enumerate(objects[1:], 1):
            if h < 14 or h > frame_height * 0.55 or not 0.42 < w / h < 1.5:
                continue
            center_x, center_y = x + w / 2, y + h / 2
            if not (0.10 < center_x/frame_width < 0.90 and 0.08 < center_y/frame_height < 0.85):
                continue
            if not 0.09 < area / (w*h) < 0.52:
                continue
            component = components[y:y+h, x:x+w] == index
            if component[:h//3].mean(axis=1).max() < 0.60:
                continue
            vertical = component[h//3:, w//4:3*w//4].mean(axis=0)
            if vertical.max() < 0.68:
                continue
            if not wrapping_matches(lab, component, x, y, w, h):
                continue
            box = Label("gift", round(center_x/scale), round(center_y/scale), round(h/scale))
            if accept and not accept(box):
                continue
            current = preferred is not None and same_box(preferred, box)
            rank = (current, sparkle_near(original, box), box.height)
            if rank > best_rank:
                best, best_rank = box, rank
    return best


def same_box(first, second):
    size = max(first.height, second.height)
    return (min(first.height, second.height) >= size * 0.56
            and abs(first.x - second.x) < size * 0.8
            and abs(first.y - second.y) < size * 0.8)


def gift_view(frame, box):
    radius = max(12, round(box.height * 1.15))
    crop = frame[max(0, box.y-radius):box.y+radius, max(0, box.x-radius):box.x+radius]
    return cv2.resize(crop, (16, 16), interpolation=cv2.INTER_AREA)


def same_gift_view(first, second):
    difference = cv2.absdiff(first, second)
    center = difference[5:11, 5:11].mean()
    surroundings = (difference.sum() - difference[5:11, 5:11].sum()) / ((16**2 - 6**2)*3)
    return center < 30 and surroundings < 19


def gift_hit_flash(before, after, box):
    """Chỉ nhận đổi màu đỏ tập trung vào hộp, bỏ qua hiệu ứng phủ cả vùng xung quanh."""
    if before.shape != after.shape:
        return False
    radius = max(4, box.height // 3)
    rows = slice(max(0, box.y - 2*radius), box.y + 2*radius)
    cols = slice(max(0, box.x - 2*radius), box.x + 2*radius)
    old, new = before[rows, cols].astype(np.int16), after[rows, cols].astype(np.int16)
    old_red = old[:, :, 2] - np.maximum(old[:, :, 0], old[:, :, 1])
    new_red = new[:, :, 2] - np.maximum(new[:, :, 0], new[:, :, 1])
    change = (new_red >= 42) & (new_red - old_red >= 32)
    ys, xs = np.ogrid[rows.start:rows.start+new.shape[0], cols.start:cols.start+new.shape[1]]
    inside = (abs(ys - box.y) <= radius) & (abs(xs - box.x) <= radius)
    return (inside.any() and not inside.all()
            and change[inside].mean() >= 0.22 and change[~inside].mean() < 0.12)


@dataclass
class GiftAttempt:
    box: Label
    last_seen: float
    hits: int = 0
    unconfirmed_hits: int = 0
    moves: int = 0
    stalled_moves: int = 0
    last_move: str = ""


@dataclass
class SkippedGift:
    box: Label
    view: np.ndarray
    expires_at: float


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
        self.gift_attempt = None
        self.skipped_gifts = []

    def gift_action(self, frame, now):
        height, width = frame.shape[:2]
        self.skipped_gifts = [skip for skip in self.skipped_gifts if now < skip.expires_at]
        attempt = self.gift_attempt

        def eligible(box):
            nearby = [skip for skip in self.skipped_gifts if same_box(box, skip.box)]
            if not nearby:
                return True
            view = gift_view(frame, box)
            return all(not same_gift_view(skip.view, view) for skip in nearby)

        box = gift(frame, eligible, attempt.box if attempt else None)
        if box is None:
            if attempt and now - attempt.last_seen > 4:
                self.gift_attempt = None
            return None
        if attempt is None or not same_box(attempt.box, box):
            self.gift_attempt = attempt = GiftAttempt(box, now)
        previous = attempt.box
        if attempt.last_move:
            if attempt.last_move == "forward":
                made_progress = box.height > previous.height + 2 or box.y > previous.y + 4
            else:
                made_progress = abs(box.x - width/2) + 4 < abs(previous.x - width/2)
            attempt.stalled_moves = 0 if made_progress else attempt.stalled_moves + 1
            attempt.last_move = ""
        attempt.box, attempt.last_seen = box, now

        if attempt.unconfirmed_hits >= 3 or attempt.hits >= 15 or attempt.stalled_moves >= 4 or attempt.moves >= 28:
            self.skipped_gifts.append(SkippedGift(box, gift_view(frame, box), now + 60))
            self.gift_attempt = None
            return Action("wait", "Bỏ qua hộp đứng yên hoặc không phản hồi.")

        offset = box.x / width - 0.5
        if abs(offset) > 0.11:
            return Action("left" if offset < 0 else "right", "Xoay về phía hộp quà.", box)
        if box.y < height * 0.43 and box.height < height * 0.19:
            return Action("forward", "Tiến tới hộp quà.", box)
        return Action("hit", "Đập hộp quà bằng đòn đánh thường.", box)

    def confirm_gift_hit(self, box):
        if self.gift_attempt and self.gift_attempt.box is box:
            self.gift_attempt.unconfirmed_hits = 0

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
            action = self.gift_action(frame, now)
            if action:
                return action
        return Action("wait", "Chờ hội thoại Zioles hoặc hộp quà có nơ.")

    def applied(self, action, now):
        if action.kind == "select":
            self.last_choice = now
            self.submitted = False
        elif action.kind == "spin":
            self.submitted = True
            self.before = action.amount
        elif self.gift_attempt and self.gift_attempt.box is action.target:
            if action.kind == "hit":
                self.gift_attempt.hits += 1
                self.gift_attempt.unconfirmed_hits += 1
            else:
                self.gift_attempt.moves += 1
                self.gift_attempt.last_move = action.kind
