#!/usr/bin/env python3
"""박서준 차차차 v1 — 100% 합성 카툰 아케이드 SFX 생성기 (numpy 전용, 의존성 0).
assets/audio/sfx/*.wav (16-bit mono 44.1kHz) 를 만든다.
실행: python3 tools/gen_sfx.py
"""
import os
import wave
import numpy as np

SR = 44100
OUT = os.path.join(os.path.dirname(__file__), "..", "assets", "audio", "sfx")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(20261225)


def t_axis(dur):
    return np.arange(int(SR * dur)) / SR


def env_ad(t, attack=0.005, decay=0.2, curve=3.0):
    a = np.clip(t / max(attack, 1e-4), 0, 1)
    d = np.exp(-np.maximum(t - attack, 0) / decay * curve)
    return a * d


def sweep(f0, f1, dur, curve=1.0):
    t = t_axis(dur)
    u = (t / dur) ** curve
    f = f0 + (f1 - f0) * u
    ph = 2 * np.pi * np.cumsum(f) / SR
    return np.sin(ph), t


def noise(dur, lp=1.0):
    n = rng.standard_normal(int(SR * dur))
    if lp < 1.0:
        # 1차 로우패스 (간단 IIR)
        y = np.zeros_like(n)
        acc = 0.0
        for i in range(len(n)):
            acc = acc + lp * (n[i] - acc)
            y[i] = acc
        n = y
    return n


def save(name, x, gain=0.9):
    x = np.asarray(x, dtype=np.float64)
    peak = np.max(np.abs(x)) + 1e-9
    x = x / peak * gain
    # 페이드 인/아웃 2ms
    f = int(SR * 0.002)
    if len(x) > 2 * f:
        x[:f] *= np.linspace(0, 1, f)
        x[-f:] *= np.linspace(1, 0, f)
    pcm = np.int16(np.clip(x, -1, 1) * 32767)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    print("wrote", name, len(pcm) / SR, "s")


def mix(*parts):
    n = max(len(p) for p in parts)
    out = np.zeros(n)
    for p in parts:
        out[: len(p)] += p
    return out


# ---- 개별 사운드 ----

# 터보 "슈우우욱!"
s, t = sweep(180, 900, 0.75, 1.6)
n = noise(0.75, 0.35)
turbo = (s * env_ad(t, 0.04, 0.3, 2.5) * 0.6 + n * env_ad(t, 0.08, 0.28, 2.0) * 0.55)
save("sfx_turbo.wav", turbo)

# 코인 "딩동"
a, ta = sweep(1318, 1318, 0.09)
b, tb = sweep(1976, 1976, 0.14)
coin = mix(np.sin(2 * np.pi * 1318 * ta) * env_ad(ta, 0.002, 0.05, 2) * 0.6, np.sin(2 * np.pi * 1976 * tb) * env_ad(tb, 0.002, 0.09, 2) * 0.7)
save("sfx_coin.wav", coin, 0.7)

# 연료 "꿀꺽"
s, t = sweep(240, 620, 0.28, 1.4)
save("sfx_fuel.wav", s * env_ad(t, 0.01, 0.16, 2) + noise(0.28, 0.5) * env_ad(t, 0.01, 0.08, 2) * 0.2, 0.75)

# 점프 "보이잉"
s, t = sweep(300, 880, 0.24, 0.7)
save("sfx_jump.wav", s * env_ad(t, 0.005, 0.14, 2.2), 0.7)

# 착지 "툭"
t = t_axis(0.2)
land = np.sin(2 * np.pi * (150 - 60 * t / 0.2) * t) * env_ad(t, 0.004, 0.07, 3) + noise(0.2, 0.12) * env_ad(t, 0.004, 0.04, 3) * 0.4
save("sfx_land.wav", land, 0.8)

# 정면 충돌 "쿵!"
t = t_axis(0.5)
thump = np.sin(2 * np.pi * (110 * np.exp(-t * 6) + 38) * t) * env_ad(t, 0.004, 0.16, 2.4)
body = noise(0.5, 0.08) * env_ad(t, 0.002, 0.09, 2.6) * 0.9
clank = np.sin(2 * np.pi * 520 * t) * env_ad(t, 0.001, 0.03, 4) * 0.25 + np.sin(2 * np.pi * 790 * t) * env_ad(t, 0.001, 0.025, 4) * 0.18
save("sfx_crash.wav", mix(thump * 1.1, body, clank), 0.95)

# 스키드 "끼이이익"
t = t_axis(0.55)
f = 1750 + 220 * np.sin(2 * np.pi * 11 * t) + 120 * np.sin(2 * np.pi * 3.1 * t)
ph = 2 * np.pi * np.cumsum(f) / SR
sq = np.sign(np.sin(ph)) * 0.35 + np.sin(ph) * 0.65
skid = (sq + noise(0.55, 0.6) * 0.5) * env_ad(t, 0.02, 0.24, 1.8)
save("sfx_skid.wav", skid, 0.65)

# 칼추월 "슝!"
dur = 0.34
t = t_axis(dur)
n = noise(dur, 0.9)
# 밴드패스풍: 두 로우패스의 차
def lp(x, k):
    y = np.zeros_like(x); acc = 0.0
    for i in range(len(x)):
        acc += k * (x[i] - acc); y[i] = acc
    return y
band = lp(n, 0.55) - lp(n, 0.12)
slice_ = band * (np.sin(np.pi * t / dur) ** 1.5) * 1.0 + np.sin(2 * np.pi * (600 + 1800 * t / dur) * t) * 0.18 * env_ad(t, 0.02, 0.1, 2)
save("sfx_slice.wav", slice_, 0.75)

# 대포 "퉁—"
t = t_axis(0.45)
boom = np.sin(2 * np.pi * (90 * np.exp(-t * 9) + 30) * t) * env_ad(t, 0.003, 0.14, 2.2)
puff = noise(0.45, 0.2) * env_ad(t, 0.002, 0.07, 3) * 0.8
save("sfx_cannon.wav", mix(boom * 1.2, puff), 0.95)

# 폭발 "쾅!"
t = t_axis(0.6)
ex = np.sin(2 * np.pi * (70 * np.exp(-t * 5) + 25) * t) * env_ad(t, 0.003, 0.2, 2.0) * 1.0 + noise(0.6, 0.15) * env_ad(t, 0.002, 0.14, 2.2) * 0.9
save("sfx_explode.wav", ex, 0.95)

# 체크포인트 아르페지오
notes = [523.25, 659.25, 783.99, 1046.5]
parts = []
for i, f in enumerate(notes):
    tt = t_axis(0.22)
    parts.append(np.sin(2 * np.pi * f * tt) * env_ad(tt, 0.004, 0.1, 2.2) * 0.55 * np.ones(len(tt)) * 0.0)
    seg = np.sin(2 * np.pi * f * tt) * env_ad(tt, 0.004, 0.1, 2.2) * 0.55
    pad = np.zeros(int(SR * 0.075 * i))
    parts[i] = np.concatenate([pad, seg])
save("sfx_checkpoint.wav", mix(*parts), 0.85)

# 콤보 틱
tt = t_axis(0.1)
save("sfx_combo.wav", np.sin(2 * np.pi * 1568 * tt) * env_ad(tt, 0.002, 0.04, 2.5) + np.sin(2 * np.pi * 2349 * tt) * env_ad(tt, 0.002, 0.03, 2.5) * 0.5, 0.6)

# 콤보 브레이크 (하강 버저)
s, t = sweep(420, 110, 0.45, 0.8)
buzz = np.sign(s) * 0.5 + s * 0.5
save("sfx_break.wav", buzz * env_ad(t, 0.005, 0.22, 2.0), 0.7)

# 피버 상승 팡파레
t = t_axis(0.9)
riser = np.zeros_like(t)
for i, f in enumerate([392, 523.25, 659.25, 783.99, 1046.5]):
    start = int(SR * 0.09 * i)
    seg = np.sin(2 * np.pi * f * t[: len(t) - start]) * env_ad(t[: len(t) - start], 0.02, 0.5, 1.6) * 0.4
    riser[start:] += seg
riser += noise(0.9, 0.4) * (t / 0.9) ** 2 * 0.25
save("sfx_fever.wav", riser, 0.85)

# UI 클릭
tt = t_axis(0.06)
save("sfx_click.wav", np.sin(2 * np.pi * 880 * tt) * env_ad(tt, 0.001, 0.025, 3), 0.55)

# 카운트다운 "삐"
tt = t_axis(0.16)
save("sfx_count.wav", np.sin(2 * np.pi * 660 * tt) * env_ad(tt, 0.003, 0.08, 2), 0.6)

# 출발 "GO!"
tt = t_axis(0.55)
go = (np.sin(2 * np.pi * 1046.5 * tt) + 0.5 * np.sin(2 * np.pi * 1318.5 * tt) + 0.3 * np.sin(2 * np.pi * 1568 * tt)) * env_ad(tt, 0.004, 0.25, 2.0)
save("sfx_start.wav", go, 0.8)

# 변신 (탱크/스포츠) — 기계음 스윕
s, t = sweep(160, 780, 0.65, 0.6)
mod = 0.6 + 0.4 * np.sin(2 * np.pi * 24 * t)
save("sfx_transform.wav", (np.sign(s) * 0.35 + s * 0.65) * mod * env_ad(t, 0.02, 0.3, 2.0) + noise(0.65, 0.5) * env_ad(t, 0.02, 0.18, 2) * 0.3, 0.8)

# 공중 묘기 (회전 휘리릭)
t = t_axis(0.55)
f = 700 + 500 * np.sin(2 * np.pi * 9 * t)
ph = 2 * np.pi * np.cumsum(f) / SR
save("sfx_stunt.wav", np.sin(ph) * (0.5 + 0.5 * np.sin(2 * np.pi * 18 * t)) * env_ad(t, 0.02, 0.3, 1.8), 0.7)

print("done ->", os.path.abspath(OUT))
