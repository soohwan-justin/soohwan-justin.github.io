---
title: "Chapter 9. SARSA와 Q-Learning"
date: 2026-12-21 09:04:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 로봇이 직진해서 같은 보상을 받았는데도 SARSA와 Q-Learning에서 Q값이 서로 다른 방향으로 바뀌는 이유를 살펴봅니다. 저장해 둔 경험을 다시 꺼내 TD Target도 계산해 봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 9-1. V함수에서 Q함수로

Chapter 8의 마지막 질문으로 돌아가 보겠습니다.

현재 로봇이 상태 A에 있습니다. 지금까지 TD를 이용해서 각 상태의 가치를 다음과 같이 학습했습니다.

| State | V값 |
|---|---:|
| A | 20 |
| B | 30 |
| C | 10 |

현재 상태 A의 가치가 20이라는 사실을 알았습니다.

그런데 여기서 좌회전을 해야 할까요? 직진을 해야 할까요? 아니면 우회전을 해야 할까요?

B의 가치가 30으로 가장 높으니 B로 이동하면 좋을 것 같습니다. 그렇다면 A에서 어떤 행동을 해야 B에 도착할 수 있을까요? 그 행동을 했을 때 받는 보상은 얼마일까요?

각 행동에 따른 보상과 상태 전이 정보를 모른다면 위의 V값만으로는 어떤 행동을 선택해야 할지 판단하기 어렵습니다.

이번에는 각 상태에서 행동별로 Q값을 학습했다고 가정하겠습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | <strong>30</strong> | 20 |
| B | 15 | 40 | 25 |
| C | 5 | 10 | 15 |

이제 A에 해당하는 행을 살펴보면 됩니다. 좌회전은 10, 직진은 30, 우회전은 20입니다. 현재 추정값을 기준으로는 직진이 가장 유리합니다.

이렇게 행에는 State를, 열에는 Action을 두고 각 칸에 행동의 가치를 기록한 표를 <strong>Q-Table</strong>이라고 합니다.

Chapter 5에서 공부한 Q함수의 정의를 다시 살펴보겠습니다.

$$
Q_\pi(s,a)=\mathbb E_\pi[G_t\mid s_t=s,a_t=a]
$$

예를 들어 $$Q_\pi(A,\text{직진})$$은 A에서 먼저 직진하고 그다음부터 Policy $$\pi$$를 따랐을 때 기대할 수 있는 Return입니다.

그렇다면 로봇이 실제로 A에서 직진해서 B에 도착했을 때, 표에 있는 30을 어떻게 업데이트할 수 있을까요?

## 9-2. SARSA의 기본 개념

먼저 Chapter 8에서 사용했던 TD(0) 업데이트 수식을 가져오겠습니다.

$$
V(s_t)\leftarrow V(s_t)+\alpha\left[r_t+\gamma V(s_{t+1})-V(s_t)\right]
$$

A에서 B로 이동하면 방금 받은 보상과 B의 추정 가치 $$V(B)$$를 이용해서 $$V(A)$$를 업데이트했습니다.

이번에는 $$Q(A,\text{직진})$$을 업데이트하려고 합니다. 그런데 Q-Table에서 B에 해당하는 행을 찾아보니 값이 세 개나 있습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| B | 15 | 40 | 25 |

기존 수식의 $$V(B)$$ 자리에 15, 40, 25 중 어떤 값을 넣어야 할까요?

한 가지 방법은 <strong>로봇이 B에서 실제로 어떤 행동을 선택하는지 보고, 그 행동의 Q값을 사용하는 것</strong>입니다.

이 방법을 SARSA라고 합니다.

$$
\boxed{Q(s_t,a_t)\leftarrow Q(s_t,a_t)+\alpha\left[r_t+\gamma Q(s_{t+1},a_{t+1})-Q(s_t,a_t)\right]}
$$

기존 TD 업데이트 수식과 비교해 보겠습니다.

| 항목 | TD(0)를 이용한 상태 가치 학습 | SARSA |
|---|---|---|
| 현재 추정값 | $$V(s_t)$$ | $$Q(s_t,a_t)$$ |
| 즉시 보상 | $$r_t$$ | $$r_t$$ |
| 다음 추정값 | $$V(s_{t+1})$$ | $$Q(s_{t+1},a_{t+1})$$ |
| 학습률 | $$\alpha$$ | $$\alpha$$ |

SARSA라는 이름은 학습에 사용하는 다음 다섯 가지 데이터의 앞 글자에서 유래했습니다.

$$
\underbrace{S_t}_{\text{State}},\quad\underbrace{A_t}_{\text{Action}},\quad\underbrace{R_t}_{\text{Reward}},\quad\underbrace{S_{t+1}}_{\text{State}},\quad\underbrace{A_{t+1}}_{\text{Action}}
$$

### 이해도 확인 51

현재 Agent가 다음과 같은 Q-Table을 가지고 있습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | 30 | 20 |
| B | 15 | 40 | 25 |
| C | 5 | 10 | 15 |

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → 직진 / Reward = 5 → 상태 B. 상태 B → 탐험을 위해 선택 → 좌회전." width="621" height="88" viewBox="0 0 621 88" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>SARSA에서 선택한 다음 행동</title>
<desc>상태 A → 직진 / Reward = 5 → 상태 B. 상태 B → 탐험을 위해 선택 → 좌회전.</desc>
<rect width="621" height="88" fill="#fff" rx="10"/>
<path d="M104 47 H264" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M260 43.8 L264 47 L260 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M358 47 H497" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M493 43.8 L497 47 L493 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="119.5" y="33.5" width="129" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="184" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">직진 / Reward = 5</text>
<rect x="370" y="33.5" width="115" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="427.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">탐험을 위해 선택</text>
<rect x="16" y="20" width="88" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="60" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="270" y="20" width="88" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="314" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="503" y="20" width="102" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="554" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">좌회전</text>
</svg>
</div>

로봇이 상태 A에서 직진하여 상태 B에 도착했고, 즉시 보상으로 +5를 받았습니다. 상태 B에서는 탐험을 위해 좌회전을 선택했습니다.

학습률은 $$\alpha=0.1$$, 할인율은 $$\gamma=0.9$$입니다.

이번에는 우선 계산하지 말고 수식에 들어갈 값만 찾아보세요.

1. $$s_t$$는 무엇인가요?
2. $$a_t$$는 무엇인가요?
3. $$r_t$$는 얼마인가요?
4. $$s_{t+1}$$은 무엇인가요?
5. $$a_{t+1}$$은 무엇인가요?
6. $$Q(s_t,a_t)$$는 얼마인가요?
7. $$Q(s_{t+1},a_{t+1})$$은 얼마인가요?

특히 7번에서 15와 40 중 어떤 값을 선택해야 하는지 생각해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 현재 상태는 A입니다.<br>2. A에서 실행한 행동은 직진입니다.<br>3. 직진한 직후 받은 보상은 +5입니다.<br>4. 도착한 상태는 B입니다.<br>5. B에서 선택한 행동은 좌회전입니다.<br>6. \(Q(A,\text{직진})\) = 30입니다.<br>7. \(Q(B,\text{좌회전})\) = 15입니다. SARSA에서는 B에서 실제로 선택한 좌회전의 Q값을 사용합니다.</div>

### A에서 직진해서 5를 받았는데, 왜 Q값은 30일까요?

6번에서 5를 떠올리셨다면 방금 주행한 구간을 다시 살펴보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A에서 직진 / Q = 30 → 실제로 받은 Reward = 5 → B에서 좌회전 선택 / Q = 15." width="544" height="93" viewBox="0 0 544 93" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>직진의 추정 가치와 즉시 보상</title>
<desc>A에서 직진 / Q = 30 → 실제로 받은 Reward = 5 → B에서 좌회전 선택 / Q = 15.</desc>
<rect width="544" height="93" fill="#fff" rx="10"/>
<path d="M163 47 H345" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M341 43.8 L345 47 L341 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="174.5" y="33.5" width="159" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="254" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">실제로 받은 Reward = 5</text>
<rect x="16" y="15" width="147" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="89.5" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">A에서 직진</text>
<text x="89.5" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 30</text>
<rect x="351" y="15" width="177" height="64" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="439.5" y="43.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">B에서 좌회전 선택</text>
<text x="439.5" y="60.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 15</text>
</svg>
</div>

| 값 | 어디에서 가져왔나요? | 무엇을 의미하나요? |
|---:|---|---|
| 30 | Q-Table의 A행, 직진 열 | A에서 직진했을 때 얻을 것으로 추정한 누적 보상 |
| 5 | 이번에 Environment가 준 보상 | A에서 직진한 직후 실제로 받은 즉시 보상 |
| 15 | Q-Table의 B행, 좌회전 열 | B에서 좌회전했을 때 얻을 것으로 추정한 누적 보상 |

로봇이 출발하기 전에도 Q-Table에는 30이 기록되어 있었습니다. 이번에 직진해서 B에 도착한 뒤에야 +5를 받았다는 사실을 알게 되었습니다.

그렇다면 30이라는 기존 예상이 적절했는지 확인하려면 어떻게 해야 할까요?

직진 직후에 받은 5에 <strong>B에서부터 앞으로 받을 것으로 예상하는 누적 보상</strong>까지 할인해서 더해 보겠습니다.

## 9-3. SARSA 업데이트

Chapter 8에서 공부했던 것처럼 세 단계로 나누어 보겠습니다.

### STEP 1. TD Target

상태 B에서 선택한 행동은 좌회전입니다. 따라서 $$Q(B,\text{좌회전})=15$$를 사용합니다.

$$
\text{TD Target}=r_t+\gamma Q(s_{t+1},a_{t+1})=5+0.9\times15
$$

여기서 좌회전을 선택한 뒤, 실제로 좌회전해서 보상을 받을 때까지 기다려야 할까요?

지금 필요한 값은 Q-Table에 이미 기록되어 있는 15입니다. B에서 다음 행동을 선택했다면 A에서 직진한 경험에 대한 TD Target을 계산할 수 있습니다.

### STEP 2. TD Error

이번에 계산한 목표값에서 기존 추정값 30을 뺍니다.

$$
\delta_t=\text{TD Target}-Q(A,\text{직진})=\text{TD Target}-30
$$

### STEP 3. Q값 업데이트

학습률이 0.1이므로 오차의 10%를 반영합니다.

$$
Q_{\text{new}}(A,\text{직진})=30+0.1\times\delta_t
$$

### 이해도 확인 52

1. TD Target은 얼마인가요?
2. TD Error는 얼마인가요?
3. 업데이트된 $$Q(A,\text{직진})$$은 얼마인가요?
4. 이번 업데이트에서 $$Q(B,\text{좌회전})$$의 값도 변경될까요?
5. 실제로 양수의 Reward(+5)를 받았는데도 현재 Q값이 감소할 수 있을까요? 그렇다면 그 이유는 무엇일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. TD Target = 5 + 0.9 × 15 = 18.5입니다.<br>2. TD Error = 18.5 − 30 = −11.5입니다.<br>3. \(Q(A,\text{직진})\) = 30 + 0.1 × (−11.5) = 28.85입니다.<br>4. 변경되지 않습니다. 이번에 업데이트하는 칸은 A행의 직진 열입니다. B행의 좌회전 열은 목표값을 계산할 때 읽기만 했습니다.<br>5. 감소할 수 있습니다. 즉시 보상은 +5였지만 앞으로 받을 보상까지 고려한 목표값 18.5가 기존 추정값 30보다 작아서 TD Error가 음수입니다.</div>

계산 결과를 정리해 보겠습니다.

$$
\begin{aligned}
\text{TD Target}&=5+0.9\times15=18.5\\
\text{TD Error}&=18.5-30=-11.5\\
Q_{\text{new}}(A,\text{직진})&=30+0.1\times(-11.5)=\boxed{28.85}
\end{aligned}
$$

업데이트된 Q-Table은 다음과 같습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | <strong>30 → 28.85</strong> | 20 |
| B | 15 | 40 | 25 |
| C | 5 | 10 | 15 |

### 양수의 보상을 받았는데도 Q값이 감소하는 이유

원래는 A에서 직진했을 때 누적 보상이 30 정도일 것으로 예상했습니다. 그런데 이번 경험을 통해 계산한 목표값은 18.5였습니다.

즉시 보상이 +5였더라도 기존에 기대했던 것보다 11.5만큼 낮습니다. 이 차이의 10%인 1.15만큼 Q값을 감소시켰습니다.

그런데 한 가지 의문이 생깁니다.

> B에서 직진하면 Q값이 40인데, 이번에 탐험을 위해 좌회전을 선택했다는 이유로 A에서 직진하는 행동의 가치까지 낮춰야 할까요?

## 9-4. Q-Learning

SARSA와 Q-Learning의 수식을 비교해 보겠습니다.

### SARSA

$$
Q(s,a)\leftarrow Q(s,a)+\alpha\left[r+\gamma\underbrace{Q(s',a')}_{\text{실제로 선택한 다음 행동의 가치}}-Q(s,a)\right]
$$

### Q-Learning

$$
Q(s,a)\leftarrow Q(s,a)+\alpha\left[r+\gamma\underbrace{\max_{a'}Q(s',a')}_{\text{다음 상태의 최대 Q값}}-Q(s,a)\right]
$$

두 수식에서 달라진 부분은 한 곳입니다. 다음 상태에서 어떤 Q값을 가져올지가 달라졌습니다.

Chapter 6에서 공부했던 Bellman Optimality Equation에서도 다음 상태에서 선택할 수 있는 행동들의 가치 중 가장 큰 값을 사용했습니다. Q-Learning은 같은 방식으로 다음 상태의 가치를 추정합니다.

### 동일한 경험을 이용한 비교

두 방법을 같은 조건에서 비교하기 위해 SARSA로 업데이트하기 전의 Q-Table을 다시 사용하겠습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | <strong>30</strong> | 20 |
| B | <strong>15</strong> | <strong>40</strong> | 25 |
| C | 5 | 10 | 15 |

Agent의 실제 경험도 동일합니다. A에서 직진하여 +5를 받고 B에 도착했습니다. B에서는 탐험을 위해 좌회전을 선택했습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → 직진 / Reward = 5 → 상태 B. 상태 B → 실제 선택 → 좌회전 / Q = 15. 상태 B → 최대 Q값 → 직진 / Q = 40. 상태 B → 우회전 / Q = 25." width="639" height="273" viewBox="0 0 639 273" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>실제 선택과 최대 Q값 비교</title>
<desc>상태 A → 직진 / Reward = 5 → 상태 B. 상태 B → 실제 선택 → 좌회전 / Q = 15. 상태 B → 최대 Q값 → 직진 / Q = 40. 상태 B → 우회전 / Q = 25.</desc>
<rect width="639" height="273" fill="#fff" rx="10"/>
<path d="M108 137 H267" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M263 133.8 L267 137 L263 140.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M365 124 H378 Q386 124 386 116 V55 Q386 47 394 47 H489" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M485 43.8 L489 47 L485 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M365 137 H489" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="4 4"/>
<path d="M485 133.8 L489 137 L485 140.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M365 150 H373 Q381 150 381 158 V219 Q381 227 389 227 H489" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="4 4"/>
<path d="M485 223.8 L489 227 L485 230.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="123" y="123.5" width="129" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="187.5" y="141.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">직진 / Reward = 5</text>
<rect x="403.5" y="33.5" width="74" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="440.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">실제 선택</text>
<rect x="392.5" y="123.5" width="69" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="427" y="141.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">최대 Q값</text>
<rect x="16" y="110" width="92" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="62" y="141.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="273" y="110" width="92" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="319" y="141.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="495" y="15" width="128" height="64" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="559" y="43.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">좌회전</text>
<text x="559" y="60.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 15</text>
<rect x="495" y="105" width="128" height="64" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="559" y="133.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">직진</text>
<text x="559" y="150.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 40</text>
<rect x="495" y="195" width="128" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="559" y="223.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">우회전</text>
<text x="559" y="240.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 25</text>
</svg>
</div>

SARSA에서는 B에서 선택한 좌회전의 Q값 15를 가져왔습니다.

Q-Learning에서는 B에 도착한 시점에 B행 전체를 확인합니다.

$$
\max_{a'}Q(B,a')=\max\{15,40,25\}=40
$$

이 값을 구하는 데 B에서 실제로 어떤 행동을 선택했는지 알아야 할까요?

세 개의 Q값만 알면 최댓값을 구할 수 있습니다. 따라서 B에서 다음 행동을 선택하기 전에도 A에서 직진한 경험을 이용해 학습할 수 있습니다.

| 구분 | SARSA | Q-Learning |
|---|---|---|
| A에서 실제로 실행한 행동 | 직진 | 직진 |
| B에서 실제로 선택한 행동 | 좌회전 | 좌회전 |
| TD Target 계산에 사용한 B의 행동 | 좌회전 | 직진 |
| 학습에 사용하는 다음 Q값 | 15 | 40 |
| 업데이트할 값 | $$Q(A,\text{직진})$$ | $$Q(A,\text{직진})$$ |

### 이해도 확인 53

동일한 경험에 Q-Learning을 적용해 보겠습니다.

현재 $$Q(A,\text{직진})=30$$이고, Reward는 +5입니다. 할인율은 $$\gamma=0.9$$, 학습률은 $$\alpha=0.1$$입니다.

1. Q-Learning의 TD Target은 얼마인가요?
2. TD Error는 얼마인가요?
3. 업데이트된 $$Q(A,\text{직진})$$은 얼마인가요?
4. 동일한 경험을 사용했는데 SARSA에서는 Q값이 감소하고 Q-Learning에서는 증가한다면, 그 이유는 무엇인가요?
5. 실제로 B에서 선택하지도 않은 직진이라는 행동의 Q값을 이용해서 학습하는 것이 왜 가능할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. TD Target = 5 + 0.9 × 40 = 41입니다.<br>2. TD Error = 41 − 30 = 11입니다.<br>3. \(Q(A,\text{직진})\) = 30 + 0.1 × 11 = 31.1입니다.<br>4. SARSA는 B에서 선택한 좌회전의 Q값 15를 사용했고, Q-Learning은 B에서 가장 높은 직진의 Q값 40을 사용했습니다. 두 목표값이 각각 기존 추정값 30보다 작고 크기 때문에 업데이트 방향이 달라졌습니다.<br>5. 이번에 A에서 직진해 B에 도착했다는 사실을 확인했습니다. B에서부터의 미래 가치는 기존 Q-Table에 있는 추정값으로 계산할 수 있습니다.</div>

Q-Learning의 업데이트 과정을 정리하면 다음과 같습니다.

$$
\begin{aligned}
\text{TD Target}&=5+0.9\times40=41\\
\text{TD Error}&=41-30=11\\
Q_{\text{new}}(A,\text{직진})&=30+0.1\times11=\boxed{31.1}
\end{aligned}
$$

두 방법으로 계산한 결과를 비교해 보겠습니다.

| 구분 | SARSA | Q-Learning |
|---|---:|---:|
| 기존 $$Q(A,\text{직진})$$ | 30 | 30 |
| 실제로 받은 Reward | +5 | +5 |
| 다음 행동의 Q값 | 15 | 40 |
| TD Target | 18.5 | 41 |
| TD Error | −11.5 | +11 |
| 실제 변화량 | −1.15 | +1.1 |
| 업데이트된 $$Q(A,\text{직진})$$ | <strong>28.85</strong> | <strong>31.1</strong> |

두 경우 모두 A에서 직진했고, 보상도 +5로 같습니다. 그런데 <strong>B에 도착한 이후에 어떤 행동을 한다고 보고 계산했는지</strong>에 따라 A에서 직진하는 행동의 가치가 서로 반대 방향으로 업데이트되었습니다.

## 9-5. 실행하지 않은 행동을 어떻게 학습에 사용할 수 있을까?

앞선 문제의 마지막 질문을 조금 더 생각해 보겠습니다.

> 이번에 B에서는 좌회전을 선택했습니다. 그런데 직진하는 행동의 가치가 높다는 것을 어떻게 알 수 있을까요?

먼저 $$Q(B,\text{직진})=40$$이라는 값이 어떻게 만들어졌는지 생각해 봅시다.

예를 들어 과거에 다음과 같은 경험들을 수집했다고 가정하겠습니다.

| Episode | 경험한 행동 | 해당 경험으로 업데이트한 값 |
|---|---|---|
| 1 | B에서 좌회전 | $$Q(B,\text{좌회전})$$ |
| 2 | B에서 직진 | $$Q(B,\text{직진})$$ |
| 3 | B에서 우회전 | $$Q(B,\text{우회전})$$ |
| 4 | B에서 직진 | $$Q(B,\text{직진})$$ |
| ⋮ | ⋮ | ⋮ |

이렇게 여러 번 주행하면서 B에서 직진했을 때의 가치를 현재 40으로 추정하고 있습니다.

이번 Episode의 주행 기록과 과거 경험으로 학습한 정보를 구분해 보겠습니다.

| 구분 | 알고 있는 내용 |
|---|---|
| 이번 경험으로 확인한 정보 | A에서 직진했더니 보상 5를 받고 B에 도착했습니다. |
| 기존에 학습한 정보 | B에서 좌회전, 직진, 우회전의 추정 가치는 각각 15, 40, 25입니다. |

Q-Learning은 이 두 가지 정보를 결합합니다.

$$
\underbrace{5}_{\text{이번에 받은 보상}}+0.9\times\underbrace{40}_{\text{B에서의 최대 추정 가치}}=41
$$

이번 Episode에서 B의 직진을 실행하지 않았더라도 기존에 학습한 Q값을 이용하여 A에서 직진하는 행동의 가치를 업데이트할 수 있습니다. Chapter 8에서 공부한 Bootstrapping을 Q함수에 적용한 것입니다.

그러면 이번 학습이 끝난 후 Q-Table을 다시 살펴보겠습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | <strong>30 → 31.1</strong> | 20 |
| B | 15 | <strong>40</strong> | 25 |
| C | 5 | 10 | 15 |

두 곳에 모두 ‘직진’이라는 단어가 들어가므로 어느 값을 업데이트했는지 헷갈릴 수 있습니다.

- $$Q(A,\text{직진})$$은 이번에 실제로 A에서 직진한 경험을 이용해서 30에서 31.1로 업데이트했습니다.
- $$Q(B,\text{직진})$$은 A의 TD Target을 계산할 때 참조했습니다. 이 값은 여전히 40입니다.

여기서 <strong>B에서 직진하는 행동의 가치가 높다고 추정하고 있다</strong>는 표현이 중요합니다. 이번 경험만으로는 그 추정값 40이 정확한지 확인할 수 없습니다.

만약 이후에 B에서 직진해 보니 기존 예상보다 좋지 않았다면 어떻게 될까요? 이미 31.1로 업데이트한 A의 가치에도 그 사실을 반영할 수 있을까요?

## 9-6. 동일한 경험을 여러 번 활용할 수 있을까?

다음과 같은 경험을 저장해 두었다고 가정하겠습니다.

$$
(s,a,r,s',d)=(A,\text{직진},5,B,0)
$$

| 기호 | 저장한 값 | 의미 |
|---|---|---|
| $$s$$ | A | 현재 상태 |
| $$a$$ | 직진 | A에서 실제로 실행한 행동 |
| $$r$$ | 5 | 직진한 직후 받은 보상 |
| $$s'$$ | B | 도착한 상태 |
| $$d$$ | 0 | B에서 Episode가 종료되지 않음 |

여기서 $$d$$는 종료 여부를 나타냅니다. 종료 상태에 도착하면 $$d=1$$이고, 이후에 받을 보상이 없으므로 TD Target은 $$r$$이 됩니다.

이 두 경우를 하나의 수식으로 표현하면 다음과 같습니다.

$$
\text{TD Target}=r+\gamma(1-d)\max_{a'}Q(s',a')
$$

이번에는 $$d=0$$이므로 앞서 사용한 수식과 동일합니다.

### 첫 번째 학습 시점

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | 30 | 20 |
| B | 15 | <strong>40</strong> | 25 |

앞서 계산한 결과를 다시 가져오겠습니다.

$$
\begin{aligned}
\text{TD Target}&=5+0.9\times40=41\\
Q_{\text{new}}(A,\text{직진})&=30+0.1(41-30)=31.1
\end{aligned}
$$

### 다른 경험들을 추가로 학습한 이후

여러 번 주행해 보니 B에서 직진하는 행동이 기존 예상보다 좋지 않았습니다. 다른 경험들을 학습하는 동안 $$Q(B,\text{직진})$$이 40에서 10으로 변경되었다고 가정하겠습니다.

그동안 $$Q(A,\text{직진})$$은 추가로 업데이트하지 않았습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | 31.1 | 20 |
| B | 15 | <strong>40 → 10</strong> | 25 |

이제 과거에 저장해 두었던 <strong>완전히 동일한 경험</strong>을 다시 꺼냅니다.

$$
(s,a,r,s',d)=(A,\text{직진},5,B,0)
$$

로봇은 A에서 B까지 다시 주행하지 않았습니다.

### 이해도 확인 54

학습률은 0.1, 할인율은 0.9입니다.

1. 현재 B에서 가장 높은 Q값을 갖는 행동은 무엇인가요?
2. 새로운 TD Target은 얼마인가요?
3. 현재 $$Q(A,\text{직진})=31.1$$일 때 업데이트된 값은 얼마인가요?
4. 과거에 저장했던 경험은 전혀 변경되지 않았는데, 왜 TD Target이 변경되었을까요?
5. 이 과정을 보면 하나의 경험을 여러 번 학습에 사용하는 것이 의미가 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 우회전입니다. 현재 B행의 최댓값은 25입니다.<br>2. TD Target = 5 + 0.9 × 25 = 27.5입니다.<br>3. \(Q(A,\text{직진})\) = 31.1 + 0.1 × (27.5 − 31.1) = 30.74입니다.<br>4. 저장한 보상과 다음 상태는 그대로지만, 다른 경험을 학습하면서 B의 최대 Q값이 40에서 25로 바뀌었습니다.<br>5. 의미가 있습니다. B에서 새롭게 학습한 내용을 과거의 A → B 경험에 반영할 수 있습니다. 실제 주행 성능이 개선되었는지는 별도로 평가해야 합니다.</div>

### 두 번째 학습 시점

B에서 직진하는 행동의 Q값은 10으로 변경되었습니다. 그렇다면 이번에는 $$5+0.9\times10$$을 계산하면 될까요?

첫 번째 학습에서 직진의 Q값 40을 가져온 이유를 다시 생각해 보겠습니다. 그때 B에서 선택할 수 있는 행동 중 직진의 Q값이 가장 높았기 때문입니다.

지금은 세 행동의 Q값을 다시 비교해야 합니다.

$$
\max_{a'}Q(B,a')=\max\{15,10,25\}=25
$$

이번에는 우회전의 Q값 25를 사용합니다.

$$
\begin{aligned}
\text{TD Target}&=5+0.9\times25=27.5\\
\text{TD Error}&=27.5-31.1=-3.6\\
Q_{\text{new}}(A,\text{직진})&=31.1+0.1\times(-3.6)=\boxed{30.74}
\end{aligned}
$$

| 구분 | 첫 번째 학습 | 두 번째 학습 |
|---|---:|---:|
| State | A | A |
| Action | 직진 | 직진 |
| Reward | 5 | 5 |
| Next State | B | B |
| 종료 여부 | 0 | 0 |
| B에서 Q값이 가장 높은 행동 | 직진 | 우회전 |
| B의 최대 Q값 | 40 | 25 |
| TD Target | 41 | 27.5 |
| TD Error | +11 | −3.6 |
| 업데이트 전 Q값 | 30 | 31.1 |
| 업데이트 후 Q값 | <strong>31.1</strong> | <strong>30.74</strong> |

위 표에서 처음 다섯 행은 과거에 저장해 두었던 경험입니다. 두 번의 학습에서 모두 동일합니다.

그렇다면 첫 번째 학습에서 계산했던 41은 어디에 저장되어 있었을까요?

앞서 저장한 $$(A,\text{직진},5,B,0)$$을 다시 보시면 그 안에는 41도, B에서 직진했을 때의 추정값 40도 들어 있지 않습니다. <strong>경험을 꺼낼 때마다 그 시점의 Q-Table을 이용해서 TD Target을 다시 계산</strong>했습니다.

동일한 경험을 사용했음에도 다른 경험을 통해 얻은 지식이 반영되면서 학습 결과가 달라졌습니다.

이처럼 과거의 경험을 저장해 두는 공간을 <strong>Replay Buffer</strong>라고 합니다. 저장한 경험을 다시 꺼내 학습하는 방법을 <strong>Experience Replay</strong>라고 합니다.

### 같은 경험을 계속 학습하면 주행 성능도 계속 좋아질까요?

앞선 질문에 대해 이렇게 생각해 볼 수 있습니다.

> 학습이 제대로 진행되었는지에 대한 평가는 해야겠지만, 하나의 경험을 여러 번 학습하면 학습이 진행되기는 하는 것 같습니다.

여기서 <strong>Q값이 업데이트되는 것</strong>과 <strong>실제 주행 성능이 개선되는 것</strong>을 구분해서 생각해 보겠습니다.

방금 업데이트한 A행을 다시 살펴보겠습니다.

| 학습 시점 | 좌회전 | 직진 | 우회전 | Q값이 가장 높은 행동 |
|---|---:|---:|---:|---|
| 학습 전 | 10 | 30 | 20 | 직진 |
| 첫 번째 학습 후 | 10 | 31.1 | 20 | 직진 |
| 두 번째 학습 후 | 10 | 30.74 | 20 | 직진 |

Q값이 두 번 변경되었는데도, A에서 가장 높은 Q값을 갖는 행동은 여전히 직진입니다. 지금 로봇이 가장 높은 Q값을 갖는 행동을 선택한다면 세 경우 모두 똑같이 직진합니다.

이번에는 B의 Q값을 그대로 두고 A에서 직진한 경험 하나만 계속 학습한다고 가정해 보겠습니다. TD Target은 계속 27.5입니다.

$$
Q_{\text{new}}(A,\text{직진})=30.74+0.1(27.5-30.74)=30.416
$$

같은 계산을 반복하면 $$Q(A,\text{직진})$$은 27.5에 점점 가까워집니다.

그런데 실제 환경에서 A에서 직진하면 항상 B에 도착할까요? 바퀴가 미끄러져 다른 상태에 도착할 수도 있고, 같은 B에 도착하더라도 다른 보상을 받을 수 있습니다. 저장한 경험 하나를 여러 번 꺼내 봐도 그 주행에서 관측하지 못한 결과는 알 수 없습니다.

따라서 동일한 경험을 반복해서 학습하는 데에는 의미가 있지만, 제한된 데이터에만 의존하면 잘못된 추정값에 수렴할 수도 있습니다. 실제로 주행 성능이 개선되었는지 확인하려면 학습한 Policy로 여러 번 주행하여 평균 Return이나 목표 도달 성공률 등을 비교해 봐야 합니다.

---

이번 예제에서 로봇은 B에서 탐험을 위해 좌회전을 선택했습니다. SARSA는 그 좌회전의 가치를 사용했고, Q-Learning은 당시 Q값이 가장 높은 직진의 가치를 사용했습니다.

그런데 만약 탐험을 포함한 Policy로 행동을 선택했는데, 우연히 B에서 직진이 선택되었다면 어떻게 될까요?

SARSA와 Q-Learning 모두 $$Q(B,\text{직진})=40$$을 이용해서 학습하게 됩니다. 이번에 선택한 행동이 같으니 두 방법이 학습하는 Policy도 같다고 볼 수 있을까요?

다음 <strong>Chapter 10. On-policy와 Off-policy</strong>에서는 실제로 경험을 수집하는 Policy와 학습의 대상이 되는 Policy를 구분해 보겠습니다.
