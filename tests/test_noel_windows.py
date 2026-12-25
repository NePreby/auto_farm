import unittest
from unittest.mock import patch

import numpy as np

from noel_windows.vision import Label, Noel, balance, labels


class NoelTests(unittest.TestCase):
    def setUp(self):
        self.bot = Noel()
        self.frame = np.zeros((600, 1000, 3), np.uint8)
        self.frame[450:550, 220:450] = [40, 190, 55]
        self.title = Label("vongquaylehoimuadong", 210, 80, 32)
        self.price = Label("250keo", 330, 500, 26)

    def decide(self, *rows):
        return self.bot.decide(self.frame, rows, 25)

    def test_options(self):
        def ocr(_frame, use_cls):
            return [
                ([[100, 210], [190, 230]], "Zioles", .99),
                ([[800, 200], [980, 220]], "Festive Gacha", .99),
                ([[800, 250], [980, 270]], "Trái Ngẫu Nhiên", .98),
            ], None
        rows = labels(ocr, self.frame)
        chosen = self.decide(*reversed(rows))
        self.assertEqual(chosen.kind, "select")
        self.assertEqual(chosen.target.text, "festivegacha")
        self.assertEqual(self.decide(rows[0], rows[2]).kind, "wait")
        self.assertEqual(self.decide(rows[1]).kind, "wait")

    def test_reject_wrong_wheel_price_low_balance_and_grey_button(self):
        self.assertIsNone(balance([self.price]))
        self.assertEqual(self.decide(self.price).kind, "wait")
        for label in ("1250keo", "250robux", "quay", "250"):
            self.assertEqual(self.decide(self.title, Label(label, 330, 500, 26)).kind, "wait")
        for label in ("keo249", "robux"):
            self.assertEqual(self.decide(self.title, self.price, Label(label, 400, 100, 26)).kind, "wait")
        self.frame[:] = 134
        self.assertEqual(self.decide(self.title, self.price).kind, "wait")

    def test_no_duplicate_clicks_or_false_credit(self):
        wallet = Label("keo500", 460, 80, 26)
        spin = Label("quay", 265, 500, 26)
        first = self.decide(self.title, self.price, wallet, spin)
        self.assertEqual(first.target, spin)
        self.bot.applied(first, 21)
        for amount in ("keo500", "keo499", "keo0"):
            status = self.decide(self.title, self.price, Label(amount, 460, 80, 26))
            self.assertIn("Chờ xác nhận", status.message)
        remaining = Label("keo250", 460, 80, 26)
        self.assertIn("Đã trừ", self.decide(self.title, self.price, remaining).message)
        self.assertEqual(self.decide(self.title, self.price, remaining).kind, "spin")

    def test_no_second_spin_on_unknown_balance(self):
        first = self.decide(self.title, self.price)
        self.assertEqual(first.kind, "spin")
        self.bot.applied(first, 21)
        self.assertEqual(self.decide(self.title, self.price).kind, "wait")

    def test_gift_and_menu_exclusion(self):
        self.frame[300:380, 467:533] = 225
        self.frame[300:313, 467:533] = [20, 20, 205]
        self.frame[300:380, 496:505] = [20, 20, 205]
        self.assertEqual(self.decide().kind, "hit")
        self.assertEqual(self.decide(self.title).kind, "wait")
        self.assertEqual(self.bot.decide(self.frame, [], 25, boxes=False).kind, "wait")
        with patch("noel_windows.vision.gift", return_value=Label("gift", 500, 150, 45)):
            self.assertEqual(self.decide().kind, "forward")


if __name__ == "__main__":
    unittest.main()
