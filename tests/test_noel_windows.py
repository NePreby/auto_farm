import unittest
from unittest.mock import patch

import numpy as np

from noel_windows.vision import Label, Noel, balance, gift, gift_hit_flash, labels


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

    def test_gift_accepts_different_wrapping_and_ribbon_colors(self):
        palettes = {
            "giấy trắng nơ đỏ": ((225, 225, 225), (20, 20, 205)),
            "giấy tím nơ trắng": ((160, 42, 125), (245, 245, 245)),
            "giấy xanh dương nơ vàng": ((196, 89, 37), (25, 215, 245)),
            "giấy đỏ nơ xanh lá": ((40, 45, 180), (77, 168, 24)),
            "giấy vàng nơ đen": ((40, 185, 217), (62, 62, 62)),
        }
        for name, (wrapping, ribbon) in palettes.items():
            with self.subTest(name=name):
                frame = np.full((720, 1280, 3), (199, 175, 153), dtype=np.uint8)
                frame[375:473, 610:690] = wrapping
                frame[375:389, 610:690] = ribbon
                frame[375:473, 645:655] = ribbon
                box = gift(frame)
                self.assertIsNotNone(box)
                self.assertAlmostEqual(box.x, 650, delta=3)
                self.assertAlmostEqual(box.y, 424, delta=3)
                self.assertEqual(self.bot.decide(frame, [], 25).kind, "hit")

    def test_ribbon_shape_without_wrapping_is_ignored(self):
        self.frame[:] = (215, 195, 175)
        self.frame[300:313, 467:533] = (50, 204, 220)
        self.frame[300:380, 496:505] = (50, 204, 220)
        self.assertIsNone(gift(self.frame))

    def test_sparkle_prioritizes_smaller_box(self):
        self.frame[:] = (166, 154, 153)
        self.frame[300:380, 467:533] = (90, 90, 220)
        self.frame[300:313, 467:533] = (30, 205, 220)
        self.frame[300:380, 496:505] = (30, 205, 220)
        self.frame[325:375, 680:720] = (170, 40, 115)
        self.frame[325:333, 680:720] = (41, 200, 30)
        self.frame[325:375, 697:703] = (41, 200, 30)
        self.assertAlmostEqual(gift(self.frame).x, 500, delta=4)
        self.frame[320:325, 713] = 250
        self.frame[322, 711:716] = 250
        self.assertAlmostEqual(gift(self.frame).x, 700, delta=4)

    def test_skip_unchanged_decoration_and_pick_another_box(self):
        decoration = Label("gift", 500, 340, 70)
        other_box = Label("gift", 645, 360, 55)

        def find_box(_frame, accept, preferred):
            return next((box for box in (decoration, other_box) if accept(box)), None)

        with patch("noel_windows.vision.gift", side_effect=find_box):
            for now in (30, 35, 40):
                action = self.bot.decide(self.frame, [], now)
                self.assertEqual(action.kind, "hit")
                self.bot.applied(action, now)
            self.assertIn("Bỏ qua", self.bot.decide(self.frame, [], 45).message)
            action = self.bot.decide(self.frame, [], 46)
            self.assertEqual(action.target, other_box)

    def test_stop_walking_when_box_does_not_get_closer(self):
        box = Label("gift", 500, 150, 45)

        def find_box(_frame, accept, preferred):
            return box if accept(box) else None

        with patch("noel_windows.vision.gift", side_effect=find_box):
            for now in range(30, 34):
                action = self.bot.decide(self.frame, [], now)
                self.assertEqual(action.kind, "forward")
                self.bot.applied(action, now)
            self.assertIn("Bỏ qua", self.bot.decide(self.frame, [], 34).message)
            self.assertEqual(self.bot.decide(self.frame, [], 35).kind, "wait")

    def test_skip_does_not_block_gift_in_new_scene_at_same_coordinates(self):
        box = Label("gift", 500, 345, 66)

        def find_box(_frame, accept, preferred):
            return box if accept(box) else None

        with patch("noel_windows.vision.gift", side_effect=find_box):
            for now in range(30, 33):
                self.bot.applied(self.bot.decide(self.frame, [], now), now)
            self.assertIn("Bỏ qua", self.bot.decide(self.frame, [], 33).message)
            similar = np.clip(self.frame.astype(np.int16) + 8, 0, 255).astype(np.uint8)
            self.assertEqual(self.bot.decide(similar, [], 34).kind, "wait")
            new_scene = np.full_like(self.frame, (150, 120, 90))
            self.assertEqual(self.bot.decide(new_scene, [], 35).kind, "hit")
            self.assertEqual(self.bot.decide(self.frame, [], 94).kind, "hit")

    def test_confirm_local_hit_and_limit_even_with_repeated_flash(self):
        box = Label("gift", 500, 340, 60)
        before = self.frame.copy()
        after = before.copy()
        after[325:354, 485:515] = (30, 35, 210)
        self.assertTrue(gift_hit_flash(before, after, box))
        self.assertFalse(gift_hit_flash(before, before, box))
        self.assertFalse(gift_hit_flash(before, np.full_like(before, (30, 35, 210)), box))
        with patch("noel_windows.vision.gift", return_value=box):
            for now in range(30, 45):
                action = self.bot.decide(self.frame, [], now)
                self.assertEqual(action.kind, "hit")
                self.bot.applied(action, now)
                self.bot.confirm_gift_hit(box)
            self.assertIn("Bỏ qua", self.bot.decide(self.frame, [], 45).message)


if __name__ == "__main__":
    unittest.main()
