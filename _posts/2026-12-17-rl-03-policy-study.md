---
title: "Chapter 3. Policy"
date: 2026-12-17 22:19:28 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 장애물까지의 거리에 따라 로봇의 속도를 결정하는 예제로 결정론적 정책과 확률적 정책을 비교하고, 신경망으로 정책을 표현합니다.
math: true
mermaid: true
render_with_liquid: false
---

<style>
.rl-study-answer::selection { color: #fff !important; background: #164b83 !important; }
.rl-study-answer::-moz-selection { color: #fff !important; background: #164b83 !important; }
</style>

## 3-1. Policy란?

Policy(정책)는 **주어진 상태에서 어떤 행동을 선택할지 결정하는 규칙**입니다.

일반적으로 그리스 문자 $$\pi$$(파이)로 표현합니다.

예를 들어 모바일 로봇이 장애물과의 거리에 따라 속도를 결정한다고 가정하겠습니다.

| 장애물과의 거리 | 목표 선속도 |
|---|---:|
| 3 m 이상 | 1.0 m/s |
| 2 m 이상 ~ 3 m 미만 | 0.7 m/s |
| 1 m 이상 ~ 2 m 미만 | 0.3 m/s |
| 1 m 미만 | 0.0 m/s |

이를 코드로 작성하면 다음과 같습니다.

```python
def policy(distance):
    if distance >= 3.0:
        return 1.0
    elif distance >= 2.0:
        return 0.7
    elif distance >= 1.0:
        return 0.3
    else:
        return 0.0
```

이 함수도 하나의 Policy입니다.

$$
a_t=\pi(s_t)
$$

- $$s_t$$는 장애물과의 거리
- $$\pi$$는 속도를 결정하는 규칙
- $$a_t$$는 목표 선속도

여기서는 설명을 위해 장애물과의 거리만으로 상태를 표현한다고 가정하겠습니다.

$$
\begin{aligned}
\pi(3.5)&=1.0\\
\pi(2.5)&=0.7\\
\pi(1.5)&=0.3\\
\pi(0.5)&=0.0
\end{aligned}
$$

이처럼 사람이 직접 작성한 규칙도 Policy가 될 수 있습니다.

강화학습에서는 이러한 행동 결정 규칙을 경험을 통해 개선해 나갑니다.

### 이해도 확인 ⑬

기존에 사용하고 있는 **Stanley Controller**를 생각해 보겠습니다.

Stanley Controller는 대략 다음과 같은 정보를 입력받습니다.

- Cross Track Error
- Heading Error
- 현재 선속도

그리고 미리 정의된 제어 수식과 Gain을 사용하여 조향 또는 회전 제어값을 계산합니다.

1. Stanley Controller도 강화학습에서 정의하는 Policy의 관점으로 해석할 수 있을까요?
2. 그렇다면 State와 Action에 해당하는 것은 각각 무엇일까요?
3. Stanley Controller와 강화학습으로 학습한 Policy의 가장 큰 차이점은 무엇이라고 생각하시나요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 네. 현재 정보를 입력받아 행동을 결정하는 규칙이므로 Policy로 해석할 수 있습니다.<br>2. 입력을 State로 간주하면 sₜ = [e_cte, e_heading, vₜ]ᵀ입니다. Differential Drive 로봇에서 Stanley Controller가 각속도만 계산한다면 aₜ = [ω_cmd]입니다. 선속도 결정 로직까지 포함한 전체 Controller를 하나의 Policy로 보면 aₜ = [v_cmd, ω_cmd]ᵀ입니다.<br>3. Stanley Controller에서는 일반적으로 사람이 제어 수식을 설계하고 Gain을 튜닝합니다. 신경망 기반 강화학습에서는 사람이 신경망 구조를 설계하고, Agent가 경험과 Reward를 이용해 Weight와 Bias 등을 학습합니다.</div>


결국 둘 다 입력을 받아 행동을 결정하는 함수라는 점은 같습니다.

---

## 3-2. Deterministic Policy와 Stochastic Policy

Policy는 크게 두 가지로 구분할 수 있습니다.

### ① Deterministic Policy (결정론적 정책)

$$
\boxed{a_t=\pi(s_t)}
$$

동일한 상태가 입력되면 항상 동일한 행동을 출력합니다.

예를 들어 전방 장애물과의 거리가 2.5 m라면 다음과 같습니다.

| 실행 횟수 | State | Action |
|---:|---:|---:|
| 1 | 2.5 m | 0.7 m/s |
| 2 | 2.5 m | 0.7 m/s |
| 3 | 2.5 m | 0.7 m/s |
| 4 | 2.5 m | 0.7 m/s |
| 5 | 2.5 m | 0.7 m/s |

앞서 설명한 Stanley Controller가 대표적인 예입니다.

### ② Stochastic Policy (확률적 정책)

$$
\boxed{a_t\sim\pi(\cdot\mid s_t)}
$$

주어진 상태에서 행동에 대한 확률분포를 결정하고, 해당 분포에서 행동을 샘플링합니다.

예를 들어 전방 장애물과의 거리가 2.5 m일 때 Policy가 다음과 같은 확률분포를 출력한다고 가정하겠습니다.

| Action | 선택 확률 |
|---|---:|
| 0.0 m/s | 5% |
| 0.3 m/s | 15% |
| 0.7 m/s | 60% |
| 1.0 m/s | 20% |

이 분포에서 샘플링하면 다음과 같은 결과가 나올 수 있습니다.

| 실행 횟수 | State | Action |
|---:|---:|---:|
| 1 | 2.5 m | 0.7 m/s |
| 2 | 2.5 m | 1.0 m/s |
| 3 | 2.5 m | 0.7 m/s |
| 4 | 2.5 m | 0.3 m/s |
| 5 | 2.5 m | 0.7 m/s |

동일한 상태에서도 서로 다른 행동이 선택될 수 있습니다.

PPO와 SAC는 모두 이러한 확률적 정책을 사용하여 학습합니다.

### 이해도 확인 ⑭

여기서 한번 생각해 봅시다.

강화학습을 통해 로봇을 학습시키려고 합니다.

현재 신경망의 학습이 충분히 이루어지지 않아 장애물과의 거리가 2.5 m일 때 0.3 m/s로 주행하는 것이 가장 좋다고 판단하고 있습니다.

하지만 실제로는 0.7 m/s로 주행하는 것이 더 좋은 누적 보상을 얻을 수 있다고 가정하겠습니다.

1. Deterministic Policy를 사용하고 별도의 탐험 로직도 없다면 어떤 문제가 발생할 수 있을까요?
2. Stochastic Policy를 사용하면 이러한 문제를 어떻게 해결할 수 있을까요?
3. 학습이 모두 끝나고 실제 로봇에 배포할 때도 계속 확률적으로 행동을 선택하는 것이 좋을까요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 정책이 고정되어 있고 동일한 상태가 반복된다면 계속 0.3 m/s만 선택합니다. 0.7 m/s로 주행했을 때 더 좋은 결과를 얻을 수 있다는 사실을 경험하기 어렵습니다.<br>2. 0.7 m/s를 선택할 확률이 있다면 그 행동도 시도할 수 있습니다. 기대보다 좋은 누적 보상을 가져온 경험을 바탕으로 해당 행동의 선택 확률을 높이는 방향으로 학습할 수 있습니다.<br>3. 추가 학습 없이 실제 로봇을 운용한다면 결정론적 추론부터 평가하는 것이 좋습니다. 같은 상황에서 불필요한 제어값 변동을 줄일 수 있기 때문입니다. 과제 특성에 따라 확률적 정책이 유리할 수도 있으므로 두 방식의 성능을 비교할 수 있습니다.</div>


### Exploration과 Exploitation

예를 들어 학습에 따라 각 행동의 선택 확률이 다음과 같이 달라질 수 있습니다.

| Action | 학습 초기 | 학습 중간 | 학습 후기 |
|---|---:|---:|---:|
| 0.0 m/s | 10% | 5% | 2% |
| 0.3 m/s | 60% | 35% | 8% |
| 0.7 m/s | 20% | 45% | 85% |
| 1.0 m/s | 10% | 15% | 5% |

이 과정에서 중요한 두 가지 개념이 등장합니다.

- **Exploration(탐험)** — 다른 행동을 시도하여 새로운 정보를 얻는 것
- **Exploitation(활용)** — 지금까지 학습한 정보를 바탕으로 좋은 행동을 선택하는 것

### 실제 로봇에서도 확률적으로 행동해야 할까?

여기서 **Generalization(일반화)**과 **Exploration(탐험)**을 구분해야 합니다.

예를 들어 신경망이 학습 과정에서 다음과 같은 데이터를 경험했다고 가정하겠습니다.

| 장애물 거리 | 학습된 적절한 속도 |
|---|---:|
| 1.0 m | 0.2 m/s |
| 1.5 m | 0.4 m/s |
| 2.0 m | 0.6 m/s |
| 2.5 m | 0.8 m/s |
| 3.0 m | 1.0 m/s |

그런데 실제 로봇에서 처음 경험하는 2.3 m라는 거리가 입력되었습니다.

신경망이 일반화를 잘했다면 다음과 같은 출력을 만들어낼 수 있습니다.

$$
\pi_\theta(2.3)=0.72
$$

2.3 m라는 상황을 직접 학습하지 않았더라도 기존에 학습한 관계를 바탕으로 적절한 행동을 계산할 수 있습니다.

이것이 **일반화 능력**입니다.

확률적 행동을 추가한다고 해서 일반화 능력이 보장되지는 않습니다.

### PPO와 SAC에서는 어떻게 할까?

일반적인 연속 행동 정책을 예로 들어보겠습니다.

신경망이 다음과 같은 정규분포의 파라미터를 출력한다고 가정하겠습니다.

$$
\mu=0.72,\qquad\sigma=0.15
$$

**학습할 때**

$$
a\sim\mathcal N(0.72,0.15^2)
$$

**실제 로봇에서 결정론적으로 추론할 때**

$$
a=\mu=0.72
$$

| 실행 횟수 | 학습 시 Sampling | 결정론적 추론 |
|---:|---:|---:|
| 1 | 0.65 | 0.72 |
| 2 | 0.83 | 0.72 |
| 3 | 0.54 | 0.72 |
| 4 | 0.91 | 0.72 |
| 5 | 0.76 | 0.72 |

※ SAC의 tanh 변환과 실제 속도 범위 변환은 설명을 위해 생략했습니다.

모바일 로봇에 학습된 정책을 배포할 때는 일반적으로 결정론적 추론부터 평가하는 것을 추천합니다. 동일한 상황에서 불필요한 제어값 변동을 줄일 수 있기 때문입니다. 물론 문제의 특성에 따라 확률적 정책이 더 유리한 경우도 있습니다.

### 이해도 확인 ⑮

이번에는 MPPI + SAC 구조를 가정하겠습니다.

SAC가 MPPI에 전달할 목표 선속도를 결정합니다.

신경망의 학습은 완료되었고, 실제 로봇에서는 추가 학습을 하지 않습니다.

동일한 Observation에서 SAC가 다음과 같은 분포를 출력합니다.

$$
\mu=0.6,\qquad\sigma=0.2
$$

1. 실제 로봇에서 매번 이 분포를 Sampling하여 목표 선속도를 결정하면 어떤 문제가 발생할 수 있을까요?
2. 결정론적 추론을 사용하더라도 Observation이 달라지면 Action이 달라질 수 있을까요?
3. 학습 중에는 확률적으로 행동하고, 실제 배포 시에는 결정론적으로 행동하는 이유를 설명해 보세요.

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 같은 Observation에서도 목표 속도가 매번 달라질 수 있습니다. MPPI에 전달하는 목표가 흔들려 불필요한 가감속이 발생할 수 있습니다.<br>2. 네. 고정된 정책도 입력이 달라지면 다른 출력을 계산할 수 있습니다. 다만 서로 다른 입력이 같은 행동으로 이어질 수도 있습니다.<br>3. 학습할 때는 여러 행동의 결과를 경험하며 더 유리한 행동을 찾습니다. 추가 학습이 없는 배포 단계에서는 학습한 관계를 활용해 일관되고 예측 가능한 명령을 얻는 것이 중요할 수 있습니다.</div>


### Observation이 다르면 State도 달라질까?

반드시 그런 것은 아닙니다.

예를 들어 로봇과 장애물이 모두 정지해 있지만 LiDAR 측정값에 노이즈가 발생하는 경우를 생각해 보겠습니다.

| 측정 시점 | 실제 거리 (State) | 측정 거리 (Observation) |
|---:|---:|---:|
| 1 | 2.50 m | 2.51 m |
| 2 | 2.50 m | 2.48 m |
| 3 | 2.50 m | 2.53 m |

이 경우 State는 동일하지만 Observation은 달라집니다.

또한 Observation이 달라지더라도 Policy가 동일한 Action을 출력할 수 있습니다.

결정론적 정책에서 보장되는 관계는 다음과 같습니다. 정책이 고정되어 있고 입력이 Observation뿐이라고 가정하겠습니다.

$$
o_1=o_2\implies\pi(o_1)=\pi(o_2)
$$

하지만 서로 다른 Observation이 반드시 서로 다른 Action을 만든다는 보장은 없습니다.

---

## 3-3. Policy의 수학적 표현

앞으로 강화학습 수식을 공부하면서 매우 자주 등장하는 표현입니다.

### Deterministic Policy

$$
a=\pi_\theta(s)
$$

### Stochastic Policy

$$
a\sim\pi_\theta(\cdot\mid s)
$$

여기서 새로운 변수 $$\theta$$(세타)가 등장했습니다.

**$$\theta$$는 Policy를 구성하는 파라미터들의 집합입니다.**

### Stanley Controller로 생각해 보기

간단한 형태의 Stanley 조향 제어 수식을 가져와 보겠습니다. 여기서는 $$v>0$$으로 가정합니다.

$$
\delta=e_\theta+\tan^{-1}\left(\frac{k e_{\mathrm{cte}}}{v}\right)
$$

이때 조절할 수 있는 파라미터가 Gain $$k$$ 하나라면

$$
\theta=[k]
$$

라고 표현할 수 있습니다.

### Neural Network로 생각해 보기

다음과 같은 간단한 신경망이 있다고 가정하겠습니다.

```mermaid
flowchart LR
    X1(("x₁")) --> H1(("h₁"))
    X1 --> H2(("h₂"))
    X1 --> H3(("h₃"))
    X2(("x₂")) --> H1
    X2 --> H2
    X2 --> H3
    H1 --> Y(("a"))
    H2 --> Y
    H3 --> Y
```

- Input Layer 뉴런 2개
- Hidden Layer 뉴런 3개
- Output Layer 뉴런 1개

신경망에서는 모든 Weight와 Bias가 $$\theta$$에 해당합니다.

$$
\theta=\{W_1,b_1,W_2,b_2\}
$$

강화학습에서 Policy를 학습한다는 것은 결국 **더 높은 기대 누적 보상을 얻을 수 있도록 $$\theta$$를 변경하는 과정**입니다.

### 이해도 확인 ⑯

위 신경망에서 모든 뉴런이 다음 Layer의 모든 뉴런과 연결되어 있고, Hidden Layer와 Output Layer의 각 뉴런에 Bias가 하나씩 있다고 가정하겠습니다.

1. Input Layer에서 Hidden Layer로 연결되는 Weight는 몇 개인가요?
2. Hidden Layer에서 Output Layer로 연결되는 Weight는 몇 개인가요?
3. 전체 Bias는 몇 개인가요?
4. 결과적으로 학습해야 하는 파라미터는 총 몇 개인가요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. 입력 2개가 각각 은닉 뉴런 3개에 연결되므로 2 × 3 = 6개입니다.<br>2. 은닉 뉴런 3개가 출력 뉴런 1개에 연결되므로 3 × 1 = 3개입니다.<br>3. 은닉 뉴런마다 하나씩 3개, 출력 뉴런에 1개가 있으므로 4개입니다.<br>4. Weight 9개와 Bias 4개를 합쳐 총 13개입니다.</div>


### Weight의 개수

다시 신경망을 그려보겠습니다. 이번에는 각 연결선에 Weight를 표시하겠습니다.

```mermaid
flowchart LR
    X1(("x₁")) -->|"w₁"| H1(("h₁"))
    X1 -->|"w₂"| H2(("h₂"))
    X1 -->|"w₃"| H3(("h₃"))
    X2(("x₂")) -->|"w₄"| H1
    X2 -->|"w₅"| H2
    X2 -->|"w₆"| H3
    H1 -->|"w₇"| Y(("a"))
    H2 -->|"w₈"| Y
    H3 -->|"w₉"| Y
```

**각각의 연결선마다 독립적인 Weight가 하나씩 존재합니다.**

따라서

- Input → Hidden Layer의 Weight는 $$2\times3=6$$개
- Hidden → Output Layer의 Weight는 $$3\times1=3$$개

총 9개입니다.

### Bias의 개수

Hidden Layer의 각 뉴런에서 어떤 계산이 이루어지는지 살펴보겠습니다.

$$
h_1=f(w_1x_1+w_4x_2+b_1)
$$

$$
h_2=f(w_2x_1+w_5x_2+b_2)
$$

$$
h_3=f(w_3x_1+w_6x_2+b_3)
$$

여기서 $$f$$는 활성화 함수입니다.

Output Layer에서도 다음과 같은 계산이 이루어집니다.

$$
a=w_7h_1+w_8h_2+w_9h_3+b_4
$$

따라서 Bias는 총 4개입니다.

### 전체 파라미터 개수

| 구간 | Weight | Bias | 합계 |
|---|---:|---:|---:|
| Input → Hidden | 6 | 3 | 9 |
| Hidden → Output | 3 | 1 | 4 |
| **전체** | **9** | **4** | **13** |

따라서 이 신경망의 학습 대상인 $$\theta$$는 다음과 같습니다.

$$
\theta=\begin{bmatrix}w_1,w_2,\cdots,w_9,b_1,b_2,b_3,b_4\end{bmatrix}
$$

총 13개의 값을 학습하게 됩니다.

완전연결층(Fully Connected Layer)에서 Bias를 사용하는 경우 다음 공식으로 계산할 수 있습니다.

$$
\boxed{
\text{파라미터 개수}=
\underbrace{N_{\mathrm{in}}\times N_{\mathrm{out}}}_{\text{Weight}}
+\underbrace{N_{\mathrm{out}}}_{\text{Bias}}
}
$$

### 이해도 확인 ⑰

이번에는 실제 모바일 로봇의 Policy Network를 가정해 보겠습니다.

```mermaid
flowchart LR
    A["Input Layer 4개"] --> B["Hidden Layer 1 · 64개"]
    B --> C["Hidden Layer 2 · 64개"]
    C --> D["Output Layer 2개"]
```

- Input은 CTE, Heading Error, 현재 선속도, 현재 각속도
- Output은 목표 선속도, 목표 각속도
- 모든 Layer는 Fully Connected
- 각 연산 Layer는 Bias 사용

아래 표의 빈칸을 계산해 보세요.

| 구간 | Weight | Bias | 합계 |
|---|---:|---:|---:|
| Input → Hidden 1 | ? | ? | ? |
| Hidden 1 → Hidden 2 | ? | ? | ? |
| Hidden 2 → Output | ? | ? | ? |
| **전체** | **?** | **?** | **?** |

이 정도 크기의 신경망을 사용하면 강화학습을 통해 총 몇 개의 파라미터를 학습하게 될까요?

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">Input → Hidden 1에서 Weight는 4 × 64 = 256개, Bias는 64개로 합계 320개입니다.<br>Hidden 1 → Hidden 2에서 Weight는 64 × 64 = 4,096개, Bias는 64개로 합계 4,160개입니다.<br>Hidden 2 → Output에서 Weight는 64 × 2 = 128개, Bias는 2개로 합계 130개입니다.<br>전체 Weight = 256 + 4,096 + 128 = 4,480개<br>전체 Bias = 64 + 64 + 2 = 130개<br>전체 파라미터 = 4,480 + 130 = 4,610개입니다.<br>각 Layer 사이의 Weight는 별도로 존재하므로 각 구간에서 곱한 후 구간별 결과를 더해야 합니다. 이 Policy Network를 학습한다는 것은 4,610개의 파라미터를 조절하여 기대 누적 보상을 최대화하는 과정입니다.</div>


### 이해도 확인 ⑱

한 번만 더 계산해 보겠습니다.

```mermaid
flowchart LR
    A["Input 10"] --> B["Hidden 1 · 128"]
    B --> C["Hidden 2 · 64"]
    C --> D["Output 3"]
```

1. 전체 Weight 개수는 몇 개인가요?
2. 전체 Bias 개수는 몇 개인가요?
3. 전체 학습 파라미터 개수는 몇 개인가요?

계산식만 작성하셔도 됩니다.

**모범 답안** · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer" style="background:#fff !important;color:#fff !important;border:1px solid #d4deea;border-left:4px solid #7697bc;border-radius:6px;padding:0.85em 1em;line-height:1.85;cursor:text;user-select:text;-webkit-user-select:text;text-shadow:none;white-space:normal;">1. Weight = 10 × 128 + 128 × 64 + 64 × 3 = 1,280 + 8,192 + 192 = 9,664개입니다.<br>2. Bias = 128 + 64 + 3 = 195개입니다.<br>3. 전체 학습 파라미터는 9,664 + 195 = 9,859개입니다.</div>


신경망의 구체적인 연산 과정과 파라미터가 업데이트되는 원리는 PART 2에서 자세히 다루겠습니다.
