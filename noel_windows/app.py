"""Công cụ màn hình Windows. F6 chọn cửa sổ Roblox, F8 dừng."""
from concurrent.futures import ThreadPoolExecutor
from time import monotonic, sleep
import ctypes
import tkinter as tk
from tkinter import ttk

import cv2
import mss
import numpy as np
import win32api as api
import win32con as vk
import win32gui as gui
from rapidocr_onnxruntime import RapidOCR

from .vision import Noel, gift_hit_flash, labels


def pressed(key):
    return bool(api.GetAsyncKeyState(key) & 0x8000)


def region(hwnd):
    if (not hwnd or gui.GetForegroundWindow() != hwnd or gui.IsIconic(hwnd)
            or gui.GetWindowText(hwnd).strip().lower() != "roblox"):
        return None
    _, _, width, height = gui.GetClientRect(hwnd)
    if width < 400 or height < 300:
        return None
    x, y = gui.ClientToScreen(hwnd, (0, 0))
    return x, y, x+width, y+height


def same_target(old, new, target):
    if old.shape != new.shape:
        return False
    x, y, h = target.x, target.y, max(10, target.height)
    window = np.s_[max(0, y-h):y+h, max(0, x-h):x+h]
    return float(cv2.absdiff(old[window], new[window]).mean()) < 13


def apply_action(hwnd, rect, action):
    def active():
        return not pressed(vk.VK_F8) and region(hwnd) == rect

    if not active():
        return False
    pos = (rect[0]+action.target.x, rect[1]+action.target.y)
    if gui.GetAncestor(gui.WindowFromPoint(pos), vk.GA_ROOT) != hwnd:
        return False
    if action.kind in ("forward", "left", "right"):
        key = {"forward": ord("W"), "left": vk.VK_LEFT, "right": vk.VK_RIGHT}[action.kind]
        if pressed(key):
            return False
        until = monotonic() + (0.32 if action.kind == "forward" else 0.10)
        api.keybd_event(key, 0, 0, 0)
        try:
            while active() and monotonic() < until:
                sleep(0.015)
        finally:
            api.keybd_event(key, 0, vk.KEYEVENTF_KEYUP, 0)
        return active()
    if action.kind not in ("hit", "select", "spin") or pressed(vk.VK_LBUTTON):
        return False
    api.SetCursorPos(pos)
    sleep(0.045)
    if not active() or api.GetCursorPos() != pos:
        return False
    api.mouse_event(vk.MOUSEEVENTF_LEFTDOWN, 0, 0, 0, 0)
    try:
        sleep(0.04)
    finally:
        api.mouse_event(vk.MOUSEEVENTF_LEFTUP, 0, 0, 0, 0)
    return True


def run():
    ctypes.windll.user32.SetProcessDPIAware()
    root = tk.Tk()
    root.title("HAOTOOL  ·  Noel")
    root.resizable(False, False)
    panel = ttk.Frame(root, padding=22)
    panel.pack()
    ttk.Label(panel, text="Festive Gacha", font=("Segoe UI", 17, "bold")).pack(anchor="w")
    ttk.Label(panel, text="Mở hội thoại Zioles trong Roblox, sau đó nhấn F6.").pack(anchor="w", pady=(5, 14))
    festive, boxes = tk.BooleanVar(value=True), tk.BooleanVar(value=True)
    ttk.Checkbutton(panel, variable=festive, text="Chỉ quay Festive · 250 Kẹo mỗi lượt").pack(anchor="w")
    ttk.Checkbutton(panel, variable=boxes, text="Tiến tới và đập hộp quà có nơ trong tầm nhìn").pack(anchor="w")
    ttk.Separator(panel).pack(fill="x", pady=14)
    status = tk.StringVar(value="Chưa chạy. F6 bật · F8 dừng.")
    ttk.Label(panel, textvariable=status, wraplength=375, width=53, foreground="#10594c").pack(anchor="w")
    ttk.Label(panel, text="F8 dừng ngay  ·  Chuyển cửa sổ cũng tự dừng").pack(anchor="w", pady=(12, 0))
    worker = ThreadPoolExecutor(max_workers=1)
    engine = None
    screen = mss.mss()
    hwnd, pending, next_at, was_down = None, None, 0, False
    bot = Noel()

    def recognize(frame):
        nonlocal engine
        if engine is None:
            engine = RapidOCR(intra_op_num_threads=3, inter_op_num_threads=1,
                              det_limit_side_len=960, det_limit_type="max")
        return labels(engine, frame)

    def capture(rect):
        return np.asarray(screen.grab(rect))[:, :, :3].copy()

    def stop(message):
        nonlocal hwnd, pending
        hwnd = pending = None
        status.set(message)

    def observe_gift_hit(controller, rect, action, before):
        def sample():
            if bot is not controller or pressed(vk.VK_F8) or region(hwnd) != rect:
                return
            try:
                if gift_hit_flash(before, capture(rect), action.target):
                    controller.confirm_gift_hit(action.target)
            except Exception as exc:
                stop(f"Đã dừng · {exc}")

        for delay in (5, 55, 125, 245):
            root.after(delay, sample)

    def update():
        nonlocal hwnd, pending, next_at, was_down, bot
        down = pressed(vk.VK_F6)
        start, was_down = down and not was_down, down
        if pressed(vk.VK_F8):
            stop("Đã dừng. Nhấn F6 trong Roblox để chạy lại.")
            return
        if start and hwnd is None:
            hwnd = gui.GetForegroundWindow()
            if not region(hwnd):
                stop("Hãy chọn cửa sổ Roblox rồi nhấn F6.")
                return
            bot, next_at = Noel(), 0
            status.set("Đang nhận diện giao diện…")
        if hwnd is None:
            return
        rect = region(hwnd)
        if not rect or not (festive.get() or boxes.get()):
            stop("Đã dừng. Chọn Roblox và nhấn F6 để chạy lại.")
            return
        if pending is None and monotonic() >= next_at:
            frame = capture(rect)
            pending = (rect, frame, worker.submit(recognize, frame))
        if not pending or not pending[2].done():
            return
        previous, frame, result = pending
        pending = None
        if previous != rect:
            return
        action = bot.decide(frame, result.result(), monotonic(), festive.get(), boxes.get())
        status.set(action.message)
        next_at = monotonic() + 0.25
        if action.target is None:
            return
        current_frame = capture(rect)
        if not same_target(frame, current_frame, action.target):
            status.set("Mục tiêu đã đổi, đang kiểm tra lại…")
            return
        if apply_action(hwnd, rect, action):
            bot.applied(action, monotonic())
            if action.kind == "hit":
                observe_gift_hit(bot, rect, action, current_frame)
            next_at = monotonic() + (1.5 if action.kind == "spin" else 0.4)
        else:
            stop("Đã dừng vì cửa sổ hoặc vị trí chuột thay đổi. Nhấn F6 để chạy lại.")

    def tick():
        try:
            update()
        except Exception as exc:
            stop(f"Đã dừng · {exc}")
        root.after(70, tick)

    root.after(70, tick)
    try:
        root.mainloop()
    finally:
        screen.close()
        worker.shutdown(wait=False, cancel_futures=True)


if __name__ == "__main__":
    run()
