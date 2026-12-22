---
title: "Chapter 5. Value Function"
date: 2026-12-21 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 모바일 로봇의 전진과 장애물 회피 예제로 Reward와 Return의 차이를 살펴보고, Policy가 달라질 때 V값과 Q값이 어떻게 바뀌는지 계산합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 5-1. Reward의 기댓값

Chapter 4의 마지막 예제를 다시 가져오겠습니다.

현재 로봇의 위치는 3.0 m입니다.

로봇이 3.5 m에 도달하는 경우는 두 가지가 있었죠?

- 0.5 m 전진을 선택하고 정상적으로 주행하는 경우
- 1.0 m 전진을 선택하고 심한 Slip이 발생하는 경우

지난번에는 두 경우의 확률을 더해서 3.5 m에 도달할 확률을 구했습니다.

이번에는 질문을 조금 바꿔 보겠습니다.

> 로봇이 현재 위치에서 0.5 m 전진하는 것이 좋을까요? 아니면 1.0 m 전진하는 것이 좋을까요?

두 행동을 비교하기 위해 정지는 제외하고, 도착한 위치에 따라 다음과 같이 Reward를 부여하겠습니다.

| Action | 다음 위치 | Transition Probability | Reward |
|---|---:|---:|---:|
| 0.5 m 전진 | 3.3 m | 0.2 | +2 |
| 0.5 m 전진 | 3.5 m | 0.8 | +1 |
| 1.0 m 전진 | 3.5 m | 0.05 | +1 |
| 1.0 m 전진 | 3.8 m | 0.15 | +5 |
| 1.0 m 전진 | 4.0 m | 0.8 | +10 |

### 1.0 m 전진을 선택한 경우

먼저 1.0 m 전진을 <strong>이미 선택했다</strong>고 가정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="현재 위치 3.0 m → 1.0 m 전진. 1.0 m 전진 → 0.05 → 3.5 m / Reward +1. 1.0 m 전진 → 0.15 → 3.8 m / Reward +5. 1.0 m 전진 → 0.8 → 4.0 m / Reward +10." width="562" height="272" viewBox="0 0 562 272" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>1.0 m 전진과 보상의 분포</title>
<desc>현재 위치 3.0 m → 1.0 m 전진. 1.0 m 전진 → 0.05 → 3.5 m / Reward +1. 1.0 m 전진 → 0.15 → 3.8 m / Reward +5. 1.0 m 전진 → 0.8 → 4.0 m / Reward +10.</desc>
<rect width="562" height="272" fill="#fff" rx="10"/>
<path d="M136 137 H173" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M169 133.8 L173 137 L169 140.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M298 124 H311 Q319 124 319 116 V56 Q319 48 327 48 H402" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M398 44.8 L402 48 L398 51.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M298 137 H402" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M398 133.8 L402 137 L398 140.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M298 150 H311 Q319 150 319 158 V218 Q319 226 327 226 H402" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M398 222.8 L402 226 L398 229.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="338.5" y="34.5" width="50" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="363.5" y="52.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0.05</text>
<rect x="325" y="123.5" width="50" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="350" y="141.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0.15</text>
<rect x="342.5" y="212.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="363.5" y="230.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0.8</text>
<rect x="16" y="105" width="120" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="76" y="133.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 위치</text>
<text x="76" y="150.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3.0 m</text>
<rect x="179" y="110" width="119" height="54" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="238.5" y="141.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">1.0 m 전진</text>
<rect x="408" y="16" width="138" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="477" y="44.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3.5 m</text>
<text x="477" y="61.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Reward +1</text>
<rect x="408" y="105" width="138" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="477" y="133.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3.8 m</text>
<text x="477" y="150.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Reward +5</text>
<rect x="408" y="194" width="138" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="477" y="222.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">4.0 m</text>
<text x="477" y="239.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Reward +10</text>
</svg>
</div>

동일한 위치에서 동일한 Action을 실행하더라도 바퀴에 Slip이 얼마나 발생하느냐에 따라 받는 Reward가 달라집니다.

그렇다면 1.0 m 전진을 선택했을 때 평균적으로 얼마의 Reward를 받을 수 있을까요?

각각의 Reward에 해당 결과가 발생할 확률을 곱해서 더하면 됩니다.

$$
\begin{aligned}
\mathbb E[r_t\mid s_t=3.0,a_t=1.0]
&=0.05\times1+0.15\times5+0.8\times10\\
&=0.05+0.75+8\\
&=\boxed{8.8}
\end{aligned}
$$

여기서 한 가지 생각해 보겠습니다.

로봇이 실제로 1.0 m 전진 명령을 한 번 수행했을 때 8.8이라는 Reward를 받을 수 있을까요?

위 표를 보시면 실제로 받을 수 있는 Reward는 1, 5, 10 중 하나입니다.

같은 조건에서 100번 주행했을 때 각각 5번, 15번, 80번씩 도착했다면 평균은 $$(5\times1+15\times5+80\times10)/100=8.8$$입니다.

앞에서 구한 8.8이 바로 <strong>Reward의 기댓값</strong>입니다.

### 이해도 확인 ㉓

1. 0.5 m 전진을 선택했을 때 즉시 보상 $$r_t$$의 기댓값은 얼마인가요?
2. 즉시 보상만 고려한다면 0.5 m 전진과 1.0 m 전진 중 어떤 행동을 선택하는 것이 좋을까요?
3. 만약 4.0 m 지점 바로 앞에 장애물이 있어 다음 Step에서 충돌할 가능성이 매우 높다면, 그래도 1.0 m 전진이 더 좋은 행동이라고 할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 0.5 m 전진 시에는 3.3 m와 3.5 m에 도달하는 두 경우를 고려합니다. 0.2 × 2 + 0.8 × 1 = 0.4 + 0.8 = 1.2입니다.<br>2. 1.0 m 전진입니다. 즉시 보상의 기댓값이 8.8로, 0.5 m 전진의 1.2보다 큽니다.<br>3. 지금 받은 +10만으로는 판단하기 어렵습니다. 다음 Step에서 충돌하여 큰 음의 보상을 받는다면 0.5 m 전진이 더 유리할 수 있습니다.</div>

여기서 중요한 부분은 3번입니다.

4.0 m에 도착해서 +10을 받았는데, 바로 다음 Step에서 충돌하여 −20을 받았다면 어떨까요?

Chapter 2에서 이 두 보상을 함께 고려하기 위해 어떤 값을 사용했었죠?

바로 <strong>Return</strong>입니다.

---

## 5-2. Action Value Function (행동 가치 함수)

먼저 Return의 수식을 다시 살펴보겠습니다.

$$
G_t=r_t+\gamma r_{t+1}+\gamma^2r_{t+2}+\cdots
$$

앞에서는 현재 행동을 수행한 직후에 받는 $$r_t$$의 기댓값을 구했습니다.

이번에는 동일한 상태에서 동일한 행동을 선택했을 때, 앞으로 받게 될 <strong>Return의 기댓값</strong>을 구해 보겠습니다.

이것을 Action Value Function이라고 하며, 일반적으로 <strong>Q함수</strong>라고 부릅니다.

$$
\boxed{Q_\pi(s,a)=\mathbb E_\pi[G_t\mid s_t=s,a_t=a]}
$$

수식을 하나씩 풀어서 설명해 보겠습니다.

- 현재 상태가 $$s$$라는 조건을 $$s_t=s$$로 표현합니다.
- 현재 행동으로 $$a$$를 선택했다는 조건을 $$a_t=a$$로 표현합니다.
- 이후의 행동은 Policy $$\pi$$에 따라 선택합니다.
- 이때 얻을 수 있는 Return $$G_t$$의 기댓값이 $$Q_\pi(s,a)$$입니다.

### 예제 1. 4.0 m 지점 바로 앞에 장애물이 있다면?

앞선 예제에 다음 조건을 추가하겠습니다.

- 전진 명령을 수행하고 한 번 더 행동하면 Episode가 종료됩니다.
- 현재 Policy로는 4.0 m에 도착하면 다음 Step에서 반드시 장애물과 충돌하여 −20을 받습니다.
- 나머지 위치에서는 다음 Step의 Reward가 0입니다.
- 할인율은 $$\gamma=0.9$$입니다.

먼저 로봇이 1.0 m 전진을 선택했고, Slip이 발생하지 않아 4.0 m에 도착했다고 가정하겠습니다.

현재 Step에서 받은 Reward는 +10이고, 다음 Step에서 받은 Reward는 −20입니다.

따라서 이 경우의 Return은 다음과 같습니다.

$$
\begin{aligned}
G_t&=r_t+\gamma r_{t+1}\\
&=10+0.9\times(-20)\\
&=10-18\\
&=\boxed{-8}
\end{aligned}
$$

그렇다면 $$Q_\pi(3.0,1.0)$$은 −8일까요?

아직 3.5 m와 3.8 m에 도착하는 경우가 남아 있습니다.

| 다음 위치 | 전이 확률 | $$r_t$$ | $$r_{t+1}$$ | $$G_t$$ |
|---|---:|---:|---:|---:|
| 3.5 m | 0.05 | +1 | 0 | 1 |
| 3.8 m | 0.15 | +5 | 0 | 5 |
| 4.0 m | 0.8 | +10 | −20 | −8 |

### 이해도 확인 ㉔

1. 위 표를 이용하여 $$Q_\pi(3.0,1.0)$$을 계산해 보세요.
2. 0.5 m 전진을 선택한 경우에는 3.3 m와 3.5 m에서 모두 다음 Reward가 0입니다. $$Q_\pi(3.0,0.5)$$는 얼마인가요?
3. Q값을 기준으로 판단한다면 어떤 행동을 선택하는 것이 좋을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(Q_{\pi}(3.0, 1.0)\) = 0.05 × 1 + 0.15 × 5 + 0.8 × (−8) = 0.05 + 0.75 − 6.4 = −5.6입니다.<br>2. \(Q_{\pi}(3.0, 0.5)\) = 0.2 × (2 + 0.9 × 0) + 0.8 × (1 + 0.9 × 0) = 1.2입니다.<br>3. 0.5 m 전진입니다. 현재 Policy로 계속 주행하면 0.5 m 전진의 기대 Return이 1.0 m 전진보다 6.8만큼 큽니다.</div>

처음 계산했던 결과와 비교해 보겠습니다.

| Action | Reward의 기댓값 | Return의 기댓값 $$Q_\pi(s,a)$$ |
|---|---:|---:|
| 0.5 m 전진 | 1.2 | <strong>1.2</strong> |
| 1.0 m 전진 | <strong>8.8</strong> | −5.6 |

1.0 m 전진의 경우 처음에 계산했던 8.8을 그대로 이용해도 같은 결과를 얻을 수 있습니다.

$$
\begin{aligned}
Q_\pi(3.0,1.0)
&=\underbrace{8.8}_{\text{현재 Reward의 기댓값}}
+\underbrace{0.9\times0.8\times(-20)}_{\text{할인된 다음 Reward의 기댓값}}\\
&=8.8-14.4\\
&=\boxed{-5.6}
\end{aligned}
$$

즉시 보상만 비교했을 때는 1.0 m 전진이 더 좋았습니다. 그런데 다음 Step에서의 충돌까지 고려하니 0.5 m 전진이 더 좋은 행동이 되었습니다.

---

## 5-3. State Value Function (상태 가치 함수)

앞에서 구한 두 행동의 Q값은 $$Q_\pi(3.0,0.5)=1.2$$와 $$Q_\pi(3.0,1.0)=-5.6$$입니다.

이번에는 현재 로봇의 위치가 3.0 m라는 것만 알고 있고, 아직 어떤 Action을 선택할지는 결정하지 않았습니다.

> 현재 위치에서부터 로봇이 자신의 Policy에 따라 주행한다면 평균적으로 얼마의 Return을 얻을 수 있을까요?

이 질문에 대한 답이 State Value Function, 즉 <strong>V함수</strong>입니다.

$$
\boxed{V_\pi(s)=\mathbb E_\pi[G_t\mid s_t=s]}
$$

앞에서 공부한 Q함수와 나란히 놓고 비교해 보겠습니다.

$$
\begin{aligned}
Q_\pi(s,a)&=\mathbb E_\pi[G_t\mid s_t=s,\ a_t=a]\\
V_\pi(s)&=\mathbb E_\pi[G_t\mid s_t=s]
\end{aligned}
$$

차이점이 보이시나요?

V함수에는 $$a_t=a$$라는 조건이 없습니다.

그렇다면 현재 어떤 행동을 할지 모르는 상황에서 어떻게 Return의 기댓값을 구할 수 있을까요?

Chapter 3에서 공부한 <strong>Policy</strong>를 이용하면 됩니다.

### V함수는 어떻게 계산할까?

현재 로봇의 Policy가 다음과 같다고 가정하겠습니다.

| Action | $$\pi(a\mid s)$$ | $$Q_\pi(s,a)$$ |
|---|---:|---:|
| 0.5 m 전진 | 0.4 | 1.2 |
| 1.0 m 전진 | 0.6 | −5.6 |

로봇이 0.5 m 전진을 선택할 확률은 40%입니다. 이 행동을 선택했을 때 기대할 수 있는 Return은 1.2입니다.

나머지 60%의 확률로 1.0 m 전진을 선택하며, 이때 기대할 수 있는 Return은 −5.6입니다.

따라서 두 행동의 Q값에 각각의 선택 확률을 곱해서 더하면 됩니다.

$$
\begin{aligned}
V_\pi(3.0)
&=\pi(0.5\mid3.0)Q_\pi(3.0,0.5)\\
&\quad+\pi(1.0\mid3.0)Q_\pi(3.0,1.0)
\end{aligned}
$$

가능한 행동이 더 많아진다면 어떻게 될까요?

각 행동에 대해 동일한 계산을 반복하면 됩니다. 이산적인 Action에 대해 일반화하면 다음과 같습니다.

$$
\boxed{V_\pi(s)=\sum_a\pi(a\mid s)Q_\pi(s,a)}
$$

### 이해도 확인 ㉕

이번에는 학습을 통해 3.0 m에서의 Policy가 다음과 같이 변경되었다고 가정하겠습니다.

전진 후의 각 위치에서 선택하는 행동은 기존과 동일합니다.

| Action | 기존 Policy | 변경된 Policy | Q값 |
|---|---:|---:|---:|
| 0.5 m 전진 | 0.4 | 0.9 | 1.2 |
| 1.0 m 전진 | 0.6 | 0.1 | −5.6 |

1. 기존 Policy에서 $$V_{\pi_{\mathrm{old}}}(3.0)$$은 얼마인가요?
2. 변경된 Policy에서 $$V_{\pi_{\mathrm{new}}}(3.0)$$은 얼마인가요?
3. 현재 로봇의 위치도 동일하고 Environment도 동일합니다. 그런데 왜 같은 State의 V값이 달라질까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V_{\mathrm{old}}(3.0)\) = 0.4 × 1.2 + 0.6 × (−5.6) = 0.48 − 3.36 = −2.88입니다.<br>2. \(V_{\mathrm{new}}(3.0)\) = 0.9 × 1.2 + 0.1 × (−5.6) = 1.08 − 0.56 = 0.52입니다.<br>3. 행동을 선택하는 확률이 달라지면 이후에 어떤 상태를 얼마나 자주 방문하는지도 달라집니다. 이 예제에서는 충돌로 이어지는 4.0 m에 도착할 확률이 낮아지면서 기대 Return이 증가했습니다.</div>

3번에 대해 조금 더 생각해 보겠습니다.

> 행동이 달라지면 미래의 State도 달라지니까.

실제로 얼마나 달라지는지 Chapter 4에서 계산했던 방법으로 확인해 보겠습니다.

4.0 m에 도달하려면 먼저 1.0 m 전진을 선택해야 하고, 그다음 Slip이 발생하지 않아야 합니다.

| 구분 | 1.0 m 전진을 선택할 확률 | 선택 후 4.0 m에 도달할 확률 | 3.0 m에서 4.0 m에 도달할 전체 확률 |
|---|---:|---:|---:|
| 기존 Policy | 0.6 | 0.8 | 0.48 |
| 변경된 Policy | 0.1 | 0.8 | 0.08 |

1.0 m 전진을 선택했을 때 4.0 m에 도달할 확률은 여전히 80%입니다.

그런데 로봇이 1.0 m 전진 자체를 선택하는 빈도가 줄어들면서 실제로 4.0 m에 도달할 확률은 48%에서 8%로 감소했습니다.

이 예제에서는 4.0 m에 도달하면 다음 Step에서 반드시 충돌하므로 충돌 확률 역시 48%에서 8%로 감소합니다.

이제 왜 같은 위치에서도 Policy에 따라 V값이 달라지는지 이해할 수 있습니다.

---

## 5-4. Policy가 변경되면 Q값도 달라질까?

여기서 한 가지 의문이 생깁니다.

앞선 예제에서 Policy를 변경했을 때 V값은 −2.88에서 0.52로 변경되었습니다.

그런데 Q값은 1.2와 −5.6을 그대로 사용했습니다.

> Q함수는 현재 State와 Action이 이미 정해져 있는데, 왜 $$Q(s,a)$$라고 쓰지 않고 $$Q_\pi(s,a)$$라고 쓸까요?

다시 Q함수의 정의를 가져오겠습니다.

$$
Q_\pi(s_t,a_t)=
\mathbb E_\pi[r_t+\gamma r_{t+1}+\gamma^2r_{t+2}+\cdots
\mid s_t,a_t]
$$

현재 행동 $$a_t$$는 이미 정해져 있습니다. 그렇다면 다음 행동 $$a_{t+1}$$과 그다음 행동 $$a_{t+2}$$는 어떻게 결정될까요?

두 행동 모두 Policy $$\pi$$에 따라 결정됩니다.

### 예제 2. 장애물 회피를 학습한 모바일 로봇

이번에는 계산을 단순하게 하기 위해 Slip이 발생하지 않는 새로운 예제를 살펴보겠습니다.

로봇이 상태 $$s_0$$에서 전진 $$a_0$$을 수행하면 항상 +2의 Reward를 받고 장애물 앞인 $$s_1$$에 도착합니다.

장애물 앞에서는 회피와 직진 중 하나를 선택합니다. 회피하면 +10을 받고, 직진하면 장애물과 충돌하여 −20을 받습니다. 두 경우 모두 Episode가 종료됩니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="현재 상태 s₀ → 전진 a₀ / +2 → 장애물 앞 s₁. 장애물 앞 s₁ → 회피 / +10 → 회피 성공 후 종료. 장애물 앞 s₁ → 직진 / −20 → 충돌 후 종료." width="712" height="186" viewBox="0 0 712 186" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>장애물 앞에서의 행동과 보상</title>
<desc>현재 상태 s₀ → 전진 a₀ / +2 → 장애물 앞 s₁. 장애물 앞 s₁ → 회피 / +10 → 회피 성공 후 종료. 장애물 앞 s₁ → 직진 / −20 → 충돌 후 종료.</desc>
<rect width="712" height="186" fill="#fff" rx="10"/>
<path d="M138 96 H267" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M263 92.8 L267 96 L263 99.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M398 89.5 H411 Q419 89.5 419 81.5 V55 Q419 47 427 47 H532" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M528 43.8 L532 47 L528 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M398 102.5 H411 Q419 102.5 419 110.5 V137 Q419 145 427 145 H532" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M528 141.8 L532 145 L528 148.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="157" y="82.5" width="91" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="202.5" y="100.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">전진 a₀ / +2</text>
<rect x="437" y="33.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="478.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">회피 / +10</text>
<rect x="437" y="131.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="478.5" y="149.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">직진 / −20</text>
<rect x="16" y="69" width="122" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="77" y="100.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 상태 s₀</text>
<rect x="273" y="69" width="125" height="54" rx="16" fill="#fff1cd" stroke="#c8a45e" stroke-width="1"/>
<text x="335.5" y="100.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">장애물 앞 s₁</text>
<rect x="538" y="20" width="158" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="617" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">회피 성공 후 종료</text>
<rect x="538" y="118" width="158" height="54" rx="16" fill="#f8dfdd" stroke="#c17a74" stroke-width="1"/>
<text x="617" y="149.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">충돌 후 종료</text>
</svg>
</div>

학습 전에는 로봇이 장애물을 회피할 확률이 20%에 불과했습니다.

학습을 충분히 진행한 후에는 장애물을 회피할 확률이 90%로 증가했다고 가정하겠습니다.

| $$s_1$$에서의 Action | Reward | 학습 전 Policy | 학습 후 Policy |
|---|---:|---:|---:|
| 회피 | +10 | 0.2 | 0.9 |
| 직진 | −20 | 0.8 | 0.1 |

할인율은 $$\gamma=0.9$$입니다.

### 이해도 확인 ㉖

1. 학습 전 장애물 앞에서의 상태 가치 $$V_{\pi_{\mathrm{old}}}(s_1)$$은 얼마인가요?
2. 학습 후 장애물 앞에서의 상태 가치 $$V_{\pi_{\mathrm{new}}}(s_1)$$은 얼마인가요?
3. 학습 전 최초 전진 행동의 가치 $$Q_{\pi_{\mathrm{old}}}(s_0,a_0)$$은 얼마인가요?
4. 학습 후 최초 전진 행동의 가치 $$Q_{\pi_{\mathrm{new}}}(s_0,a_0)$$은 얼마인가요?

먼저 장애물 앞에서 받게 될 보상의 기댓값을 구한 후, 한 Step 전으로 돌아와 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V_{\mathrm{old}}(s_{1})\) = 0.2 × 10 + 0.8 × (−20) = 2 − 16 = −14입니다.<br>2. \(V_{\mathrm{new}}(s_{1})\) = 0.9 × 10 + 0.1 × (−20) = 9 − 2 = 7입니다.<br>3. \(Q_{\mathrm{old}}(s_{0}, a_{0})\) = 2 + 0.9 × (−14) = 2 − 12.6 = −10.6입니다.<br>4. \(Q_{\mathrm{new}}(s_{0}, a_{0})\) = 2 + 0.9 × 7 = 2 + 6.3 = 8.3입니다.</div>

### 3번과 4번을 조금 더 자세히 살펴보겠습니다

학습 전의 Q값을 처음부터 전개하면 다음과 같습니다.

$$
\begin{aligned}
Q_{\pi_{\mathrm{old}}}(s_0,a_0)
&=2+0.9\times0.2\times10-0.9\times0.8\times20\\
&=2+0.9\times\underbrace{(0.2\times10-0.8\times20)}_{V_{\pi_{\mathrm{old}}}(s_1)}\\
&=2+0.9\times(-14)\\
&=\boxed{-10.6}
\end{aligned}
$$

학습 후에도 동일한 방법으로 계산할 수 있습니다.

$$
\begin{aligned}
Q_{\pi_{\mathrm{new}}}(s_0,a_0)
&=2+0.9\times0.9\times10-0.9\times0.1\times20\\
&=2+0.9\times\underbrace{(0.9\times10-0.1\times20)}_{V_{\pi_{\mathrm{new}}}(s_1)}\\
&=2+0.9\times7\\
&=\boxed{8.3}
\end{aligned}
$$

계산 결과를 표로 비교해 보겠습니다.

| 구분 | 학습 전 | 학습 후 |
|---|---:|---:|
| 현재 State | $$s_0$$ | $$s_0$$ |
| 현재 Action | 전진 $$a_0$$ | 전진 $$a_0$$ |
| 즉시 Reward | +2 | +2 |
| 다음 State | $$s_1$$ | $$s_1$$ |
| 다음 State에서 회피할 확률 | 20% | 90% |
| $$V_\pi(s_1)$$ | −14 | 7 |
| <strong>$$\boldsymbol{Q_\pi(s_0,a_0)}$$</strong> | <strong>−10.6</strong> | <strong>8.3</strong> |

현재 State, Action, Reward, 다음 State까지 모두 동일합니다.

그런데 장애물 앞에 도착한 <strong>이후의 행동</strong>이 달라지면서 장애물 앞까지 전진하는 행동의 가치도 달라졌습니다.

앞선 ㉕번에서는 현재 위치에서 전진 거리를 선택하는 확률만 변경했습니다. 전진 후에는 기존과 동일하게 행동했기 때문에 각 전진 명령의 Q값을 그대로 사용할 수 있었습니다.

이번 ㉖번에서는 전진 거리를 이미 결정한 상태에서 그다음 행동을 선택하는 확률을 변경했습니다. 그래서 첫 번째 전진 명령의 Q값도 달라진 것입니다.

<strong>Q함수에서 고정하는 행동은 현재 행동 하나뿐입니다.</strong> 이것이 Q함수에도 $$\pi$$가 붙는 이유입니다.

### 그렇다면 과거에 수집했던 경험은 어떻게 될까요?

학습 초기에 로봇이 전진한 후 장애물을 회피하지 못하고 실제로 충돌했다고 가정하겠습니다.

이때 얻은 Return은 $$G_0=2+0.9\times(-20)=-16$$입니다.

이후 로봇이 장애물을 잘 회피하게 되었다고 해서 과거에 주행했던 Episode의 Return이 8.3으로 바뀔까요?

과거에 실제로 받은 보상은 +2와 −20이므로 그 Episode의 Return은 여전히 −16입니다.

그런데 첫 번째 Step의 경험만 따로 꺼내 보면 $$(s_0,a_0,r_0,s_1)=(s_0,\text{전진},+2,s_1)$$입니다.

이 경험을 통해 알 수 있는 것은 전진 명령을 실행했더니 +2를 받고 장애물 앞에 도착했다는 사실입니다.

여기까지의 기록에는 장애물 앞에서 <strong>다음에 어떤 행동을 선택할지</strong>가 들어 있지 않습니다.

따라서 같은 환경에서 이 경험을 다시 사용할 때, $$s_1$$에서 현재 Policy를 따른다면 앞으로 얼마의 Return을 얻을 수 있을지 다시 평가할 수 있습니다.

| 값 | 의미 |
|---:|---|
| −16 | 과거에 실제로 충돌했던 한 Episode의 Return |
| −10.6 | 학습 전 Policy에서 최초 전진 행동의 기대 Return |
| 8.3 | 학습 후 Policy에서 최초 전진 행동의 기대 Return |

나중에 공부할 SAC(Soft Actor-Critic)에서는 Replay Buffer에 저장된 과거 경험을 꺼내고, 다음 상태에서의 행동은 현재 Policy를 이용해 다시 샘플링합니다. 실제 SAC의 학습 목표에는 Target Q Network와 엔트로피 항도 들어갑니다.

여기서 8.3을 계산할 수 있었던 이유는 학습 후 회피 확률이 90%라고 주어졌기 때문입니다. 과거의 충돌 기록 한 건만으로 실제 회피율이 90%까지 개선되었는지는 알 수 없습니다. 이를 확인하려면 변경된 Policy로 다시 주행해 보아야 합니다.

---

㉖번에서는 $$Q_\pi(s_0,a_0)=2+0.9V_\pi(s_1)$$로 계산했습니다. 전진하면 항상 $$s_1$$에 도착했기 때문에 다음 상태의 V값을 하나만 사용했습니다.

그런데 처음 예제처럼 1.0 m 전진을 명령했을 때 3.5 m, 3.8 m, 4.0 m 중 한 곳에 도착한다면 어떻게 될까요?

어느 위치의 V값을 사용해야 할까요? 그리고 각 위치에서 받는 Reward는 어떻게 반영해야 할까요?

다음 <strong>Chapter 6. Bellman Equation</strong>에서는 처음에 계산했던 −5.6을 다음 상태들의 V값을 이용하여 다시 구해 보겠습니다.
