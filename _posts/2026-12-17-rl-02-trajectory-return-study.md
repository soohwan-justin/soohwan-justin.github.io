---
title: "Chapter 2. Trajectory, Episode, Return, Discount Factor"
date: 2026-12-17 22:17:44 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 한 번의 상호작용이 에피소드로 이어지는 과정을 따라가며, 할인율과 로봇의 제어 주기가 누적 보상에 미치는 영향을 계산합니다.
math: true
mermaid: true
render_with_liquid: false
---

<style>
.rl-study-answer::selection { color: #fff !important; background: #164b83 !important; }
.rl-study-answer::-moz-selection { color: #fff !important; background: #164b83 !important; }
</style>

## 2-1. Step

강화학습에서 하나의 Step은 Agent가 행동을 결정하고 Environment로부터 그 결과를 받는 한 번의 상호작용입니다.

```mermaid
flowchart LR
    A["현재 상태 s₀"] --> B["행동 선택 a₀"]
    B --> C["Environment"]
    C --> D["다음 상태 s₁"]
    C --> E["보상 r₀"]
```

이때 하나의 경험을 다음과 같이 표현할 수 있습니다.

$$
(s_0,a_0,r_0,s_1)
$$

이를 **Transition**이라고 합니다.

실제 학습 코드에서는 에피소드 종료 여부를 나타내는 정보도 함께 저장하는 경우가 많습니다.

$$
(s_0,a_0,r_0,s_1,d_0)
$$

### 모바일 로봇에서의 Step

이전에 이야기했던 MPPI + RL 구조를 예로 들어보겠습니다.

| 모듈 | 동작 주파수 |
|---|---:|
| RL Agent | 5 Hz |
| MPPI Controller | 20 Hz |
| Motor Controller | 100 Hz |

```mermaid
sequenceDiagram
    participant R as RL Agent
    participant M as MPPI
    participant E as Robot
    E->>R: Observation
    R->>M: 목표 속도 0.5 m/s
    M->>E: 0.00초 제어
    M->>E: 0.05초 제어
    M->>E: 0.10초 제어
    M->>E: 0.15초 제어
    E->>R: 0.20초 Next Observation + Reward
```

RL Agent는 0.2초마다 새로운 행동을 결정합니다.

그동안 MPPI는 4번, Motor Controller는 20번 동작합니다.

하지만 강화학습 관점에서는 이 전체 과정이 **단 하나의 Step**입니다.

---

### 이해도 확인 ⑦

이번에는 다음과 같은 시스템을 가정하겠습니다.

| 모듈 | 동작 주파수 |
|---|---:|
| RL Agent | 10 Hz |
| MPPI Controller | 50 Hz |
| Motor Controller | 100 Hz |

로봇이 출발하여 목표 지점에 도달하기까지 정확히 30초가 걸렸습니다. 모든 모듈은 설정된 주기에 맞게 동작했습니다.

1. 강화학습의 1 Step은 몇 초인가요?
2. 강화학습의 전체 Step 수는 몇 개인가요?
3. 하나의 Step 동안 MPPI는 몇 번 동작하나요?
4. 전체 주행을 통해 수집할 수 있는 Transition은 몇 개인가요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 1 ÷ 10 = 0.1초입니다.<br>2. 30초 × 10 Hz = 300 Step입니다.<br>3. 0.1초 × 50 Hz = 5번입니다.<br>4. 300개입니다. 하나의 Step에서 하나의 Transition이 생성됩니다. 30초 동안 Motor Controller는 3,000번 동작하지만 RL Agent는 300번 행동을 결정하고 결과를 받습니다.</div>


실제로 수집되는 데이터를 살펴보겠습니다.

| Step | 시간 | State | Action | Reward | Next State | Done |
|---:|---|---|---|---:|---|---:|
| 0 | 0.0~0.1초 | $$s_0$$ | $$a_0$$ | 0.1 | $$s_1$$ | 0 |
| 1 | 0.1~0.2초 | $$s_1$$ | $$a_1$$ | 0.2 | $$s_2$$ | 0 |
| 2 | 0.2~0.3초 | $$s_2$$ | $$a_2$$ | 0.3 | $$s_3$$ | 0 |
| 3 | 0.3~0.4초 | $$s_3$$ | $$a_3$$ | 0.2 | $$s_4$$ | 0 |
| ⋮ | ⋮ | ⋮ | ⋮ | ⋮ | ⋮ | ⋮ |
| 298 | 29.8~29.9초 | $$s_{298}$$ | $$a_{298}$$ | 0.1 | $$s_{299}$$ | 0 |
| 299 | 29.9~30.0초 | $$s_{299}$$ | $$a_{299}$$ | 100 | $$s_{300}$$ | 1 |

위 표에서 **한 행이 하나의 Transition**입니다.

각 행의 내부에서는 MPPI가 5번, Motor Controller가 10번 동작했겠지만, RL Agent는 한 번의 행동만 결정했습니다.

이러한 Transition들이 나중에 PPO의 Rollout Buffer나 SAC의 Replay Buffer에 저장됩니다.

### 이해도 확인 ⑧

위 표를 다시 한번 살펴보세요.

총 300개의 Transition을 수집했습니다.

그렇다면 다음 데이터는 각각 몇 개일까요?

1. State (초기 상태와 최종 상태를 포함하여 시간 순서대로 센 개수)
2. Action
3. Reward
4. Done

특히 **1번을 주의해서 생각해 보세요.**

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. State는 301개입니다. 초기 상태 s₀에서 첫 행동을 실행하면 s₁이 되고, 마지막 행동 a₂₉₉를 실행하면 최종 상태 s₃₀₀에 도달합니다. s₀부터 s₃₀₀까지 초기 상태가 하나 더 존재합니다.<br>2. Action은 a₀부터 a₂₉₉까지 300개입니다.<br>3. Reward는 r₀부터 r₂₉₉까지 300개입니다.<br>4. Done은 각 Transition마다 하나씩 300개입니다. 이 예에서는 마지막 값만 1입니다.</div>


---

## 2-2. Trajectory와 Episode

### Trajectory

앞서 살펴본 Transition들을 시간 순서대로 연결한 것을 Trajectory라고 합니다.

일반적으로 그리스 문자 $$\tau$$(타우)로 표현합니다.

$$
\tau=(s_0,a_0,r_0,s_1,a_1,r_1,\dots,s_T)
$$

모바일 로봇에서 Trajectory라고 하면 보통 시간에 따른 로봇의 위치와 자세를 떠올리겠지만, 강화학습에서는 상태와 행동, 보상 등을 포함하는 경험의 시퀀스를 의미합니다.

### Episode

환경이 초기화된 시점부터 종료되는 시점까지의 한 번의 과정을 의미합니다.

예를 들어 모바일 로봇의 학습 환경에서 다음과 같이 종료 조건을 설정했다고 가정하겠습니다.

- 목표 지점 도달
- 장애물 충돌
- 제한 시간 60초 도달

```mermaid
flowchart TD
    A["환경 초기화 Reset"] --> B["로봇 주행"]
    B --> C{"종료 조건 충족?"}
    C -->|"아니오"| B
    C -->|"예"| D["Episode 종료"]
    D --> A
```

세 가지 조건 중 하나라도 만족하면 하나의 Episode가 끝나고, 환경을 초기화하여 새로운 Episode를 시작합니다.

### Trajectory와 Episode의 차이

여기서 중요한 점은 **Trajectory가 반드시 Episode의 전체일 필요는 없다는 것**입니다.

예를 들어 300 Step으로 구성된 하나의 Episode가 있다고 가정하겠습니다.

| 구간 | Step 범위 | Transition 수 |
|---|---|---:|
| Trajectory 1 | 0~99 | 100 |
| Trajectory 2 | 100~199 | 100 |
| Trajectory 3 | 200~299 | 100 |

하나의 Episode를 세 개의 짧은 Trajectory로 나누어 수집할 수도 있습니다. 이러한 부분 구간을 Trajectory Segment 또는 Fragment라고도 합니다.

이 개념은 나중에 PPO의 경험 수집 과정을 이해할 때 중요합니다.

### 이해도 확인 ⑨

RL Agent가 10 Hz로 동작하고 있습니다.

총 세 번의 주행 실험을 진행했습니다.

| 실험 | 주행 시간 | 결과 |
|---|---:|---|
| 첫 번째 | 20초 | 장애물 충돌 |
| 두 번째 | 30초 | 목표 지점 도달 |
| 세 번째 | 60초 | 제한 시간 초과 |

각 실험이 끝날 때마다 환경을 초기화했습니다.

1. 전체 Episode는 몇 개인가요?
2. 전체 Transition은 몇 개인가요?
3. 각 Episode에서 100 Step 단위로 끊어서 Trajectory Segment를 수집한다면 총 몇 개가 만들어질까요?
4. 두 번째 실험의 100번째 Step에서 Trajectory Segment 수집이 끝났다면, 이때 환경을 초기화해야 할까요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 주행을 세 번 진행하고 각각 종료했으므로 3개입니다.<br>2. 첫 번째 200개, 두 번째 300개, 세 번째 600개로 총 1,100개입니다.<br>3. 에피소드별로 2개, 3개, 6개가 만들어지므로 총 11개입니다.<br>4. 초기화하지 않습니다. 두 번째 주행은 300 Step까지 이어집니다. 첫 100 Step을 모은 시점에서 다음 구간을 이어서 수집하면 됩니다.</div>


**경험 수집을 중단하는 시점과 Episode가 종료되는 시점은 서로 다를 수 있습니다.**

나중에 PPO에서는 이 차이 때문에 Bootstrap이라는 개념이 중요해집니다.

---

## 2-3. Return (누적 보상)

앞서 Reward에 대해 공부했습니다.

- Reward $$r_t$$는 현재 행동을 실행한 결과로 얻는 보상
- Return $$G_t$$은 현재 시점부터 Episode가 종료될 때까지 얻는 누적 보상

우선 할인율을 적용하지 않고 생각해 보겠습니다.

$$
G_t=r_t+r_{t+1}+r_{t+2}+\cdots+r_{T-1}
$$

이를 시그마로 표현하면 다음과 같습니다.

$$
\boxed{G_t=\sum_{k=t}^{T-1}r_k}
$$

여기서 $$T$$는 Episode의 전체 Step 수입니다.

### 예제

모바일 로봇이 총 5 Step을 거쳐 목표 지점에 도달했습니다.

| Step | 상황 | Reward |
|---:|---|---:|
| 0 | 전진 | +1 |
| 1 | 전진 | +2 |
| 2 | 장애물 회피 | −3 |
| 3 | 전진 | +4 |
| 4 | 목표 도달 | +10 |

각 시점에서의 Return을 계산해 보겠습니다.

$$
\begin{aligned}
G_0&=1+2-3+4+10=14\\
G_1&=\phantom{1+{}}2-3+4+10=13\\
G_2&=-3+4+10=11\\
G_3&=4+10=14\\
G_4&=10
\end{aligned}
$$

표로 정리하면 다음과 같습니다.

| Step | Reward $$r_t$$ | Return $$G_t$$ |
|---:|---:|---:|
| 0 | +1 | 14 |
| 1 | +2 | 13 |
| 2 | −3 | 11 |
| 3 | +4 | 14 |
| 4 | +10 | 10 |

여기서 주목해야 할 부분은 Step 2입니다.

장애물을 회피하느라 당장 받은 Reward는 −3이지만, 이후에 목표 지점에 도달했기 때문에 Return은 +11입니다.

그리고 위 계산을 자세히 살펴보면 다음과 같은 관계가 성립합니다.

$$
\boxed{G_t=r_t+G_{t+1}}
$$

이 관계는 앞으로 Bellman Equation을 이해하는 데 매우 중요합니다.

### 이해도 확인 ⑩

이번에는 다음과 같은 Reward를 얻었다고 가정하겠습니다.

| Step | Reward | Return |
|---:|---:|---:|
| 0 | +2 | ? |
| 1 | −5 | ? |
| 2 | +3 | ? |
| 3 | +1 | ? |
| 4 | +20 | ? |

1. 각 Step의 Return을 계산해 보세요.
2. 만약 Step 2에서 장애물과 충돌하여 +3 대신 −100의 Reward를 받고 Episode가 즉시 종료됐다면, $$G_0,G_1,G_2$$는 각각 얼마일까요?
3. 두 번째 상황에서 Step 0과 Step 1의 Reward는 변하지 않았는데, Return은 왜 달라지는 걸까요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 마지막 Step부터 계산하면 G₄ = 20, G₃ = 1 + 20 = 21, G₂ = 3 + 21 = 24, G₁ = −5 + 24 = 19, G₀ = 2 + 19 = 21입니다. 시간 순서대로는 [21, 19, 24, 21, 20]입니다.<br>2. 충돌 직후 종료되므로 G₂ = −100입니다. G₁ = −5 − 100 = −105, G₀ = 2 − 105 = −103입니다.<br>3. Return은 현재부터 종료까지의 모든 Reward를 포함합니다. Step 2의 보상이 바뀌고 이후 +1, +20도 사라졌기 때문에 Step 0과 Step 1의 Return도 달라집니다.</div>


### 계산 방향의 차이

예를 들어 Step 2를 기준으로 생각해 보겠습니다.

| Step | Reward | 과거부터 현재까지 | 현재부터 종료까지 |
|---:|---:|:---:|:---:|
| 0 | +2 | 🟢 | |
| 1 | −5 | 🟢 | |
| **2 (현재)** | **+3** | 🟢 | 🟢 |
| 3 | +1 | | 🟢 |
| 4 | +20 | | 🟢 |

과거부터 현재까지 더하면

$$
2-5+3=0
$$

현재부터 미래까지 더하는 Return의 계산은

$$
G_2=3+1+20=24
$$

입니다.

### 왜 뒤에서부터 계산하는가?

앞서 설명했던 수식을 다시 가져오겠습니다.

$$
G_t=r_t+G_{t+1}
$$

이 수식을 사용하면 마지막 Step부터 계산하는 것이 편리합니다.

**Step 4**

$$
G_4=r_4=20
$$

**Step 3**

$$
G_3=r_3+G_4=1+20=21
$$

**Step 2**

$$
G_2=r_2+G_3=3+21=24
$$

이런 식으로 미래의 보상을 현재로 가져오는 것입니다.

### 다시 한번 계산해 볼까요?

| Step | Reward | Return |
|---:|---:|---:|
| 0 | +2 | ? |
| 1 | −5 | ? |
| 2 | +3 | 24 |
| 3 | +1 | 21 |
| 4 | +20 | 20 |

1. $$G_0$$와 $$G_1$$은 각각 얼마일까요?
2. 아래와 같이 Step 2에서 충돌하여 종료됐다면 각 Return은 얼마일까요?

| Step | Reward | Return |
|---:|---:|---:|
| 0 | +2 | ? |
| 1 | −5 | ? |
| 2 | −100 | ? |

이번에는 마지막 Step부터 거꾸로 계산해 보세요.

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. G₁ = −5 + 24 = 19이고 G₀ = 2 + 19 = 21입니다.<br>2. G₂ = −100, G₁ = −5 + (−100) = −105, G₀ = 2 + (−105) = −103입니다.<br>Step 0에서 동일한 보상 +2를 받았음에도 불구하고 이후에 어떤 일이 발생했느냐에 따라 Return은 21과 −103으로 크게 달라집니다.</div>


---

## 2-4. Discount Factor (할인율)

지금까지는 미래의 모든 Reward를 동일한 비중으로 합산했습니다.

$$
G_t=r_t+r_{t+1}+r_{t+2}+r_{t+3}+\cdots
$$

그런데 강화학습에서는 일반적으로 미래의 보상에 할인율 $$\gamma$$(감마)를 적용합니다.

$$
\boxed{G_t=r_t+\gamma r_{t+1}+\gamma^2r_{t+2}+\gamma^3r_{t+3}+\cdots}
$$

$$
0\leq\gamma\leq1
$$

미래로 갈수록 할인율이 반복해서 곱해지는 구조입니다.

예를 들어 $$\gamma=0.9$$라고 가정하겠습니다.

| 시점 | 가중치 | Reward가 100이라면 현재 반영되는 값 |
|---|---:|---:|
| 현재 | $$0.9^0$$ | 100 |
| 1 Step 후 | $$0.9^1$$ | 90 |
| 2 Step 후 | $$0.9^2$$ | 81 |
| 3 Step 후 | $$0.9^3$$ | 72.9 |
| 5 Step 후 | $$0.9^5$$ | 59.05 |
| 10 Step 후 | $$0.9^{10}$$ | 34.87 |
| 20 Step 후 | $$0.9^{20}$$ | 12.16 |
| 50 Step 후 | $$0.9^{50}$$ | 0.52 |

할인율에 따른 미래 보상의 가중치를 그래프로 나타내면 다음과 같습니다.

```mermaid
xychart-beta
    title "할인율에 따른 미래 보상의 가중치 (%)"
    x-axis "미래 Step" [0, 5, 10, 15, 20, 25, 30, 35, 40, 45, 50]
    y-axis "가중치 (%)" 0 --> 100
    line [100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100]
    line [100, 95.1, 90.4, 86.0, 81.8, 77.8, 74.0, 70.3, 66.9, 63.6, 60.5]
    line [100, 77.4, 59.9, 46.3, 35.8, 27.7, 21.5, 16.6, 12.9, 9.9, 7.7]
    line [100, 59.0, 34.9, 20.6, 12.2, 7.2, 4.2, 2.5, 1.5, 0.87, 0.52]
```

위에서부터 각각 $$\gamma=1.0,\ 0.99,\ 0.95,\ 0.9$$입니다.

- $$\gamma=0$$이면 현재 보상만 고려합니다.
- $$\gamma$$가 작을수록 가까운 미래를 중요하게 생각합니다.
- $$\gamma$$가 1에 가까울수록 먼 미래까지 중요하게 생각합니다.
- $$\gamma=1$$이면 모든 보상을 동일한 비중으로 고려합니다.

### 기존 Return 수식과의 관계

기존에는 다음과 같이 계산했었죠.

$$
G_t=r_t+G_{t+1}
$$

할인율을 적용하면 다음과 같이 변경됩니다.

$$
\boxed{G_t=r_t+\gamma G_{t+1}}
$$

이 수식은 꼭 기억해 두세요.

### 이해도 확인 ⑪

앞서 사용했던 예제에 할인율을 적용해 보겠습니다.

계산의 편의를 위해 $$\gamma=0.5$$로 설정하겠습니다.

| Step | Reward | Return |
|---:|---:|---:|
| 0 | +2 | ? |
| 1 | −5 | ? |
| 2 | +3 | ? |
| 3 | +1 | ? |
| 4 | +20 | 20 |

첫 번째 계산은 제가 해보겠습니다.

$$
\begin{aligned}
G_4&=20\\
G_3&=1+0.5\times20\\
&=11
\end{aligned}
$$

1. $$G_2,G_1,G_0$$를 순서대로 계산해 보세요.
2. Step 4에서 받은 보상 +20은 Step 0의 Return에 얼마만큼 기여할까요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. G₂ = 3 + 0.5 × 11 = 8.5<br>   G₁ = −5 + 0.5 × 8.5 = −0.75<br>   G₀ = 2 + 0.5 × (−0.75) = 1.625<br>2. Step 4의 보상은 Step 0에서 네 Step 떨어져 있습니다. 가중치는 0.5⁴ = 0.0625이고 실제로 기여하는 보상값은 0.5⁴ × 20 = 1.25입니다.</div>


---

## 2-5. 왜 할인율을 사용하는가?

크게 세 가지 이유가 있습니다.

### ① 가까운 미래의 보상을 더 중요하게 평가하기 위해

모바일 로봇이 목표 지점에 도달하면 +100의 보상을 받는다고 가정하겠습니다. 다른 보상은 모두 0입니다.

| 구분 | 경로 A | 경로 B |
|---|---:|---:|
| 목표 도달 보상 시점 | 10 Step 후 | 20 Step 후 |
| $$\gamma=1.0$$ | 100 | 100 |
| $$\gamma=0.99$$ | 90.44 | 81.79 |
| $$\gamma=0.9$$ | 34.87 | 12.16 |

할인율이 1이라면 두 경로의 Return은 동일합니다.

하지만 할인율이 1보다 작고 0보다 크다면 더 빨리 목표에 도달하는 경로 A를 선호하게 됩니다.

### ② 무한히 지속되는 환경에서 Return의 발산을 방지하기 위해

매 Step마다 +1의 보상을 무한히 받는 환경을 가정하겠습니다.

할인율이 1이라면

$$
G_t=1+1+1+1+\cdots=\infty
$$

할인율이 0.9라면

$$
G_t=1+0.9+0.9^2+0.9^3+\cdots
$$

무한등비급수에 의해

$$
G_t=\frac{1}{1-0.9}=10
$$

이처럼 보상이 유한한 범위에 있다면 $$\gamma<1$$에서 무한히 지속되는 환경의 Return도 유한하게 유지할 수 있습니다.

### ③ 학습에서 고려할 시간 범위를 조절하기 위해

이 부분은 모바일 로봇에 적용할 때 특히 중요합니다.

할인율은 **Step 단위로 적용**됩니다.

동일하게 $$\gamma=0.99$$를 사용하더라도 RL Agent의 동작 주기에 따라 결과가 달라집니다.

| 실제 미래 시간 | RL 5 Hz | RL 10 Hz | RL 20 Hz |
|---|---:|---:|---:|
| 1초 후 | 95.10% | 90.44% | 81.79% |
| 3초 후 | 86.01% | 73.97% | 54.72% |
| 5초 후 | 77.78% | 60.50% | 36.60% |
| 10초 후 | 60.50% | 36.60% | 13.40% |
| 20초 후 | 36.60% | 13.40% | 1.80% |

따라서 실제 로봇에서는 RL Agent의 동작 주기를 고려하여 할인율을 설정해야 합니다.

### 이해도 확인 ⑫

모바일 로봇에 MPPI + SAC를 적용한다고 가정하겠습니다.

현재 설정은 다음과 같습니다.

- RL Agent 주파수 10 Hz
- MPPI 주파수 50 Hz
- 할인율 $$\gamma=0.99$$

그런데 연산량을 줄이기 위해 RL Agent의 주파수를 **10 Hz에서 5 Hz로 변경**했습니다. MPPI 주파수는 그대로 유지합니다.

1. 할인율을 그대로 사용하면 동일한 실제 시간 기준으로 먼 미래의 보상을 기존보다 더 중요하게 평가할까요, 덜 중요하게 평가할까요?
2. 기존과 동일한 실제 시간 기준의 할인 효과를 유지하려면 $$\gamma$$를 증가시켜야 할까요, 감소시켜야 할까요?
3. 가능하다면 변경해야 하는 $$\gamma$$의 값도 계산해 보세요.

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 더 중요하게 평가합니다. 1초 후의 보상에 곱해지는 가중치가 0.99¹⁰ ≈ 0.9044에서 0.99⁵ ≈ 0.9510으로 커집니다.<br>2. 한 Step의 길이가 두 배가 되었으므로 매 Step에 적용하는 γ를 감소시켜야 합니다.<br>3. γ_new⁵ = 0.99¹⁰이 되어야 하므로 γ_new = 0.99² = 0.9801입니다.<br>일반화하면 γ_new = γ_old^(f_old / f_new)입니다. 여기서 f는 RL Agent의 동작 주파수입니다. 실제 로봇에서 주기가 변경되면 Step당 Reward의 크기도 함께 검토해야 합니다.</div>
