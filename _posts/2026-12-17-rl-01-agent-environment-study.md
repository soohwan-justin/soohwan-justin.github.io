---
title: "Chapter 1. Agent, Environment, State, Action, Reward"
date: 2026-12-17 22:15:42 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 이동 로봇의 경로와 속도를 예로 들어 에이전트와 환경의 역할, 상태와 관측의 차이, 행동과 보상의 관계를 살펴봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 1-1. Agent와 Environment

먼저 강화학습에서 가장 기본이 되는 두 가지 개념부터 알아보겠습니다.

- <strong>Agent(에이전트)</strong>는 행동을 결정하는 주체입니다.
- <strong>Environment(환경)</strong>는 Agent의 행동을 받아 다음 상황과 보상을 만들어 냅니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Agent → Action aₜ → Environment. Environment → Next State sₜ₊₁, Reward rₜ → Agent." width="520" height="161" viewBox="0 0 520 161" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Agent와 Environment</title>
<desc>Agent → Action aₜ → Environment. Environment → Next State sₜ₊₁, Reward rₜ → Agent.</desc>
<rect width="520" height="161" fill="#fff" rx="10"/>
<path d="M123 55 H357" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M353 51.8 L357 55 L353 58.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M433 85 V121 Q433 129 425 129 H77 Q69 129 69 121 L69 92 M65.9 95.6 L69 92 L72.1 95.6" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="15" y="25" width="108" height="60" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="69" y="59.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Agent</text>
<rect x="363" y="25" width="140" height="60" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="433" y="59.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Environment</text>
<rect x="194" y="41.5" width="92" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="240" y="59.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Action aₜ</text>
<rect x="145" y="115.5" width="190" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="240" y="133.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Next State sₜ₊₁, Reward rₜ</text>
</svg>
</div>

현재 시점을 $$t$$라고 하겠습니다. Agent는 현재 상태 $$s_t$$에서 행동 $$a_t$$를 결정합니다. Environment는 그 결과로 다음 상태 $$s_{t+1}$$과 보상 $$r_t$$를 Agent에게 전달합니다.

이 과정이 계속 반복됩니다.

### 예제 1. 강화학습 모델이 로봇을 직접 제어하는 경우

Gazebo에서 모바일 로봇의 자율주행을 학습한다고 가정하겠습니다. 강화학습 모델이 로봇의 선속도와 각속도를 직접 결정합니다.

$$
a_t=\begin{bmatrix}v_t\\\omega_t\end{bmatrix}
$$

| 구분 | 해당하는 부분 |
|---|---|
| Agent | 강화학습 모델 |
| Environment | Gazebo, 로봇, 장애물, 물리 엔진, 보상 계산 등 |
| Action | 선속도 $$v_t$$, 각속도 $$\omega_t$$ |

이 경우에는 강화학습 모델이 선속도와 각속도 두 값을 결정하므로 Action은 2차원입니다.

### 예제 2. MPPI와 강화학습을 결합하는 경우

이번에는 강화학습 모델이 목표 선속도 $$v_{\mathrm{ref}}$$를 결정하고, MPPI가 실제 로봇에 전달할 선속도 $$v$$와 각속도 $$\omega$$를 계산한다고 가정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="RL Agent → 목표 선속도 → MPPI Controller. MPPI Controller → 선속도, 각속도 → Gazebo / Robot. Gazebo / Robot → Observation, Reward → RL Agent." width="690" height="162" viewBox="0 0 690 162" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>RL Agent와 MPPI의 상호작용</title>
<desc>RL Agent → 목표 선속도 → MPPI Controller. MPPI Controller → 선속도, 각속도 → Gazebo / Robot. Gazebo / Robot → Observation, Reward → RL Agent.</desc>
<rect width="690" height="162" fill="#fff" rx="10"/>
<path d="M122 46 H244" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M240 42.8 L244 46 L240 49.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M388 46 H528" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M524 42.8 L528 46 L524 49.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M604 74 V122 Q604 130 596 130 H77 Q69 130 69 122 L69 81 M65.9 84.6 L69 81 L72.1 84.6" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="16" y="18" width="106" height="56" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="69" y="50.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">RL Agent</text>
<rect x="250" y="18" width="138" height="56" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="319" y="50.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">MPPI Controller</text>
<rect x="534" y="18" width="140" height="56" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="604" y="50.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Gazebo / Robot</text>
<rect x="140" y="32.5" width="86" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="183" y="50.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">목표 선속도</text>
<rect x="404.5" y="32.5" width="107" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="458" y="50.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">선속도, 각속도</text>
<rect x="250.5" y="116.5" width="159" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="330" y="134.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Observation, Reward</text>
</svg>
</div>

이때 강화학습의 관점에서 MPPI는 어디에 해당할까요?

| 구분 | 해당하는 부분 |
|---|---|
| Agent | 강화학습 모델 |
| Environment | MPPI Controller, Gazebo, 로봇, 장애물, 물리 엔진, 보상 계산 등 |
| Action | 목표 선속도 $$v_{\mathrm{ref}}$$ |

로봇에는 여전히 선속도와 각속도 두 값이 전달됩니다. 하지만 강화학습 모델이 직접 결정하는 값은 목표 선속도 하나이므로 Action은 1차원입니다.

<strong>강화학습에서 Action이 무엇인지 알아보려면 Agent가 직접 결정하는 값이 무엇인지 살펴보면 됩니다.</strong>

---

### 이해도 확인 ①

이번에는 강화학습 모델이 MPPI의 Cost Function에 사용되는 가중치를 결정한다고 가정하겠습니다.

$$
w_{\mathrm{path}}=5.0,\qquad
w_{\mathrm{obstacle}}=10.0,\qquad
w_{\mathrm{goal}}=3.0
$$

MPPI는 이 가중치들을 사용하여 다음과 같은 제어값을 출력했습니다.

$$
v=0.6\ \mathrm{m/s},\qquad \omega=0.3\ \mathrm{rad/s}
$$

1. 이 구조에서 Agent는 무엇인가요?
2. Environment에는 어떤 것들이 포함될까요?
3. 강화학습의 Action은 무엇인가요?
4. Action은 몇 차원인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. MPPI의 가중치를 결정하는 강화학습 모델이 Agent입니다.<br>2. MPPI Controller, Gazebo의 로봇과 장애물, 물리 엔진, 보상 계산 등이 Environment에 포함됩니다.<br>3. Action은 \([w_{\mathrm{path}}, w_{\mathrm{obstacle}}, w_{\mathrm{goal}}]\) = [5.0, 10.0, 3.0]입니다.<br>4. 독립적으로 결정하는 가중치가 세 개이므로 3차원입니다. 선속도 0.6 m/s와 각속도 0.3 rad/s는 이 가중치를 받아 MPPI가 계산한 결과입니다.</div>


### 이해도 확인 ②

이번에는 강화학습 모델이 MPPI에 전달할 미래 경로 좌표 5개와 목표 선속도 1개를 출력한다고 가정하겠습니다.

| Point | x (m) | y (m) |
|---|---:|---:|
| $$P_1$$ | 0.5 | 0.1 |
| $$P_2$$ | 1.0 | 0.3 |
| $$P_3$$ | 1.5 | 0.5 |
| $$P_4$$ | 2.0 | 0.3 |
| $$P_5$$ | 2.5 | 0.0 |

$$
v_{\mathrm{ref}}=0.8\ \mathrm{m/s}
$$

이 경우 강화학습의 Action은 무엇이고, 몇 차원일까요? 가능하면 Action을 벡터 형태로도 한번 표현해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">Action은 다섯 경로점의 x, y 좌표와 목표 선속도입니다. 각 Point는 \(P_{i}\) = \([x_{i}, y_{i}]\)로 두 값을 갖습니다.<br>\(a_{t}\) = \([x_{1}, y_{1}, x_{2}, y_{2}, x_{3}, y_{3},\) \(x_{4}, y_{4}, x_{5}, y_{5}, v_{\mathrm{ref}}]^{T}\)<br>   = \([0.5, 0.1, 1.0, 0.3, 1.5, 0.5,\) \(2.0, 0.3, 2.5, 0.0, 0.8]^{T}\)<br>따라서 5 × 2 + 1 = 11차원입니다.</div>


### 이해도 확인 ③

이번에는 기존에 주행해야 하는 Segment Path가 있다고 가정하겠습니다.

강화학습 모델은 기존 경로상의 5개 지점에서 각각 횡방향으로 얼마나 이동할지 결정합니다. 그리고 목표 선속도도 함께 결정합니다.

| Point | 횡방향 Offset |
|---|---:|
| $$P_1$$ | +0.1 m |
| $$P_2$$ | +0.3 m |
| $$P_3$$ | +0.5 m |
| $$P_4$$ | +0.3 m |
| $$P_5$$ | 0.0 m |

$$
v_{\mathrm{ref}}=0.8\ \mathrm{m/s}
$$

1. 이 경우 Action을 벡터 형태로 표현하면 어떻게 될까요?
2. Action은 몇 차원인가요?
3. 앞선 예제와 마찬가지로 경로점 5개와 목표 선속도를 사용하고 있는데, 왜 Action의 차원이 달라질까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(a_{t}\) = \([0.1, 0.3, 0.5, 0.3, 0.0, 0.8]^{T}\)입니다.<br>2. 횡방향 Offset 5개와 목표 선속도 1개를 합쳐 6차원입니다.<br>3. 앞에서는 각 점의 x, y를 모두 결정했습니다. 이번에는 기준 경로의 위치와 횡방향이 이미 정해져 있으므로 점마다 횡방향 이동량 하나만 정하면 좌표를 계산할 수 있습니다. 그래서 5 × 2 + 1이 5 × 1 + 1로 줄어듭니다.</div>


---

## 1-2. State와 Observation

이번에는 State와 Observation의 차이에 대해 알아보겠습니다.

<strong>State(상태)</strong>는 환경의 실제 상태를 의미합니다. <strong>Observation(관측)</strong>은 Agent가 센서 등을 통해 실제로 얻을 수 있는 정보입니다.

모바일 로봇을 예로 들어보겠습니다.

| State | Observation |
|---|---|
| 로봇의 실제 위치와 자세 | Localization으로 추정한 위치와 자세 |
| 로봇의 실제 속도 | 센서를 통해 추정한 속도 |
| 모든 장애물의 실제 위치와 속도 | LiDAR 등으로 관측한 장애물 정보 |
| 사람의 실제 위치와 속도 | Perception 모듈이 추정한 사람의 위치와 속도 |
| 장애물 뒤에 가려진 사람의 상태 | 센서에 보이지 않는다면 해당 정보가 없을 수 있음 |

시뮬레이션에서는 환경 내부의 실제 상태를 알 수 있더라도 실제 로봇에 탑재된 센서로는 그중 일부만 알 수 있습니다.

### 이해도 확인 ④

로봇 전방에 사람이 한 명 있습니다. 로봇은 정지해 있고 두 상황에서 사람의 현재 위치는 동일합니다.

| 구분 | 상황 A | 상황 B |
|---|---|---|
| 사람의 현재 위치 | (3, 0) m | (3, 0) m |
| 사람의 속도 | −1 m/s | +1 m/s |
| 운동 방향 | 로봇에 접근 | 로봇에서 멀어짐 |

LiDAR를 통해 사람의 현재 위치만 알 수 있다고 가정하겠습니다. 속도 정보와 과거 관측 데이터는 제공되지 않습니다.

1. 상황 A와 상황 B의 State는 동일할까요?
2. 두 상황의 Observation은 동일할까요?
3. 현재 Observation만 입력받는 강화학습 모델이 두 상황을 구분하여 서로 다른 행동을 의도적으로 선택할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. State는 다릅니다. 위치는 같지만 사람의 속도와 운동 방향이 다릅니다.<br>2. Observation은 두 경우 모두 [3, 0]으로 같습니다. 현재 위치만 관측하기 때문입니다.<br>3. 현재 Observation만 사용하는 고정된 정책은 두 상황을 구분할 수 없습니다. 확률적 정책이라면 우연히 다른 행동을 뽑을 수 있지만 접근 중인지 멀어지는 중인지에 따라 행동을 다르게 선택할 근거가 없습니다.<br>수식으로 쓰면 \(s_{A}\) ≠ \(s_{B}\)이지만 \(o_{A}\) = \(o_{B}\)이므로 \(\pi _{\theta}(a \mid  o_{A})\) = \(\pi _{\theta}(a \mid  o_{B})\)입니다. 두 상황에서 동일한 행동 확률분포를 출력하게 됩니다.</div>


이러한 문제는 나중에 공부할 <strong>POMDP(Partially Observable Markov Decision Process)</strong>와 관련이 있습니다.

---

## 1-3. Observation에 과거 정보를 추가한다면?

앞선 예제에서 사람의 속도를 직접 측정할 수 없다고 가정했었죠.

이번에는 0.1초 간격으로 측정한 과거 위치 데이터를 추가해 보겠습니다. 로봇은 정지해 있다고 가정합니다.

| 측정 시점 | 상황 A | 상황 B |
|---|---:|---:|
| $$t-2$$ | 3.2 m | 2.8 m |
| $$t-1$$ | 3.1 m | 2.9 m |
| $$t$$ | 3.0 m | 3.0 m |

기존 Observation은 다음과 같습니다.

$$
o_A=[3.0]
$$

$$
o_B=[3.0]
$$

과거 데이터를 포함한 Observation은 다음과 같습니다.

$$
o_A=[3.2,\ 3.1,\ 3.0]
$$

$$
o_B=[2.8,\ 2.9,\ 3.0]
$$

이제 신경망은 두 상황을 구분할 수 있게 됩니다.

이처럼 여러 시점의 관측 데이터를 쌓아서 입력하는 방법을 <strong>Frame Stacking</strong>이라고 합니다.

### 이해도 확인 ⑤

이번에는 실제 모바일 로봇에 적용하는 상황을 생각해 봅시다.

사람의 움직임을 강화학습 모델에 전달하기 위해 두 가지 방법을 고려하고 있습니다.

<strong>방법 A. 과거 위치 데이터 입력</strong>

$$
o_t=[x_{t-2},x_{t-1},x_t]
$$

<strong>방법 B. 현재 위치와 추정 속도 입력</strong>

$$
o_t=[x_t,v_t]
$$

두 방법 모두 동일한 센서 데이터를 기반으로 하며, 방법 B에서는 Perception 모듈이 과거 위치를 이용해 속도를 추정합니다.

실제 모바일 로봇에 어떤 방법을 적용하시겠어요? 그리고 그 이유는 무엇인가요?

이번 질문은 정해진 정답이 없습니다. 두 방법의 장단점을 생각해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">Perception 모듈의 속도 추정 성능이 충분하다면 방법 B를 우선적으로 사용하겠습니다. 입력 차원이 작고 이미 계산된 물리량을 제공하므로 신경망이 위치의 변화에서 속도와 관련된 특징을 학습해야 하는 부담을 줄일 수 있습니다.<br>다만 최근에 감속했는지까지 중요하다면 방법 A가 유리할 수 있습니다. 여러 시점의 위치 변화가 남아 있기 때문입니다. 이 경우 방법 B에 가속도나 짧은 관측 이력을 추가하는 방안도 고려할 수 있습니다.</div>


### 현재 위치와 속도를 알면 과거 위치도 알 수 있을까?

등속 운동을 가정하면 과거 위치를 다음과 같이 추정할 수 있습니다.

$$
\hat{x}_{t-1}=x_t-v_t\Delta t
$$

공분산을 이용하면 이러한 추정의 불확실성도 표현할 수 있습니다. 다만 공분산 자체가 과거 위치 정보를 복원해 주는 것은 아닙니다.

예를 들어 다음 두 상황을 생각해 보겠습니다.

| 시점 | 상황 A | 상황 B |
|---|---:|---:|
| $$t-2$$ | 3.2 m | 3.5 m |
| $$t-1$$ | 3.1 m | 3.1 m |
| $$t$$ | 3.0 m | 3.0 m |
| 최근 0.1초간 평균 속도 | −1 m/s | −1 m/s |

방법 B에서 최근 두 위치로 속도를 추정한다면 두 Observation은 동일합니다.

하지만 상황 A는 등속 운동을 하고 있고, 상황 B는 접근 속도가 줄어들었습니다.

즉, <strong>Observation의 차원을 줄이는 과정에서 일부 정보가 손실될 수 있습니다.</strong> 이 점도 설계할 때 고려해야 합니다.

---

## 1-4. Reward

이제 Chapter 1의 마지막 개념입니다.

Reward는 Agent가 행동을 수행한 결과에 대해 Environment가 제공하는 <strong>스칼라 값</strong>입니다.

예를 들어 모바일 로봇의 Reward를 다음과 같이 설계했다고 가정하겠습니다.

| 조건 | Reward |
|---|---:|
| 목표 방향으로 1 m 진행할 때마다 | +1 |
| 매 Step | −0.1 |
| 장애물과 충돌 | −100 |
| 목표 지점 도달 | +100 |

각 조건에 해당하는 보상은 합산합니다.

어떤 로봇이 한 Step 동안 목표 방향으로 0.3 m 이동했고, 충돌하거나 목표에 도달하지 않았다면

$$
r_t=0.3-0.1=0.2
$$

가 됩니다.

여기서 매우 중요한 개념이 하나 있습니다.

<strong>강화학습의 궁극적인 목표는 미래에 받을 누적 보상의 기댓값을 최대화하는 것입니다.</strong>

### 이해도 확인 ⑥

로봇의 전방에 움직이는 사람이 있다고 가정하겠습니다.

로봇은 두 가지 행동을 선택할 수 있고, 각각 다음과 같은 결과가 발생한다고 가정하겠습니다.

| 시점 | 행동 A (계속 전진) | 행동 B (잠시 정지 후 전진) |
|---|---:|---:|
| $$t$$ | +1 | −0.1 |
| $$t+1$$ | +1 | −0.1 |
| $$t+2$$ | −100 (충돌) | +1 |
| $$t+3$$ | 종료 | +1 |
| $$t+4$$ | — | +100 (목표 도달) |

아직 할인율은 고려하지 않겠습니다.

1. 현재 시점 $$t$$의 Reward만 고려한다면 어떤 행동을 선택해야 할까요?
2. 미래의 모든 Reward를 고려한다면 어떤 행동을 선택해야 할까요?
3. 각 행동의 누적 보상은 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 행동 A입니다. 현재 시점의 보상은 +1로 행동 B의 −0.1보다 큽니다.<br>2. 행동 B입니다. 잠시 멈추면서 작은 손해를 보지만 이후 충돌을 피하고 목표에 도달합니다.<br>3. \(G_{A}\) = 1 + 1 − 100 = −98입니다.<br>   \(G_{B}\) = −0.1 − 0.1 + 1 + 1 + 100 = 101.8입니다.</div>


여기서 앞으로 우리가 공부할 강화학습의 핵심적인 문제가 등장합니다.

> 로봇은 현재 시점에서 미래에 어떤 보상을 받을지 모르는데, 어떻게 어떤 행동이 더 좋은 행동이라는 것을 알 수 있을까?

이 문제를 해결하기 위해 Value Function, Bellman Equation, MC, TD, Actor-Critic 등의 개념이 등장합니다.

앞으로 공부하면서 이 질문을 계속 기억해 두시면 좋겠습니다.
