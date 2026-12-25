---
title: "Chapter 12. Loss Function 및 Gradient Descent"
date: 2026-12-25 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 신경망의 예측이 얼마나 틀렸는지 계산하고 Weight를 직접 업데이트해 봅니다. TD Error가 Gradient와 어떻게 연결되는지 살펴보고, 같은 주행 경험을 MSE와 MAE로 학습한 로봇이 서로 다른 행동을 선택하는 이유를 알아봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 12-1. Loss Function이 필요한 이유

Chapter 11 마지막에 신경망이 어떤 행동의 Q값을 10으로 추정했고, 이번 경험으로 계산한 TD Target은 6이었습니다.

Q-Table을 사용했다면 해당 칸의 값을 6에 조금 더 가깝게 변경하면 됩니다. 그런데 신경망에서는 어떤 Weight와 Bias를 어느 방향으로 얼마나 변경해야 할까요?

우선 Chapter 11에서 사용했던 가장 간단한 신경망으로 돌아가 보겠습니다. 입력이 $$x$$이고 출력이 $$\hat y=wx+b$$인 뉴런 하나가 있습니다. 현재 $$w=2$$, $$b=1$$이므로 예측값은 $$\hat y=2x+1$$입니다.

| Sample | 입력 $$x$$ | 목표값 $$y$$ | 예측값 $$\hat y$$ | 오차 $$y-\hat y$$ |
|---:|---:|---:|---:|---:|
| 1 | 1 | 5 | 3 | 2 |
| 2 | 2 | 7 | 5 | 2 |
| 3 | 3 | 9 | 7 | 2 |

현재 신경망은 모든 Sample에서 2만큼 작은 값을 출력하고 있습니다. 이 경우에는 Bias를 1에서 3으로 바꾸면 세 개의 목표값을 모두 맞힐 수 있습니다.

그런데 어떤 Sample은 목표값보다 크게 예측하고, 어떤 Sample은 작게 예측한다면 어떨까요? Weight를 변경했더니 첫 번째 Sample의 오차는 줄고 두 번째 Sample의 오차는 증가했다면, 변경 전과 후 중 어느 쪽이 더 좋은 신경망일까요?

이것을 비교하려면 현재 신경망이 얼마나 잘못 예측하고 있는지를 하나의 숫자로 표현할 수 있어야 합니다. 이때 사용하는 함수가 <strong>Loss Function(손실 함수)</strong>입니다.

## 12-2. 오차의 평균을 사용하면 안 될까?

가장 먼저 생각할 수 있는 방법은 각 Sample의 오차를 모두 더해서 Sample 수로 나누는 것입니다.

### 이해도 확인 84

| Sample | 목표값 $$y$$ | 예측값 $$\hat y$$ | 오차 $$y-\hat y$$ |
|---:|---:|---:|---:|
| 1 | 10 | 5 | +5 |
| 2 | 10 | 15 | -5 |
| 3 | 10 | 7 | +3 |
| 4 | 10 | 13 | -3 |

1. 네 개의 오차를 단순히 평균하면 얼마인가요?
2. 이 값만 보고 신경망이 정확하게 예측했다고 판단할 수 있을까요?
3. 오차의 평균을 Loss로 사용하면 어떤 문제가 발생할까요?
4. 양수와 음수의 오차가 서로 상쇄되지 않게 하려면 어떻게 하면 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((5-5+3-3)/4=0\)입니다.<br>2. 아니요. 네 개의 예측값이 모두 틀렸습니다.<br>3. 크게 예측한 오차와 작게 예측한 오차가 서로 상쇄됩니다.<br>4. 각 오차를 제곱하거나 절댓값을 취한 후 평균할 수 있습니다.</div>

여기서 한 가지 생각해 볼 부분이 있습니다. 오차가 서로 상쇄되어 Loss가 0이라면 학습도 멈추게 될까요?

예를 들어 네 개의 예측값에 동일한 Bias $$b$$를 추가해 보겠습니다. 오차의 평균은 $$[(5-b)+(-5-b)+(3-b)+(-3-b)]/4=-b$$입니다. 현재 $$b=0$$이면 이 값은 0이지만 기울기는 $$-1$$입니다. 심지어 $$b$$를 계속 증가시키면 오차의 평균을 얼마든지 작게 만들 수 있습니다.

<strong>Loss가 0이라는 것과 Loss의 기울기가 0이라는 것은 서로 다른 이야기입니다.</strong> 뒤에서 실제로 기울기가 0인데도 오차가 남아 있는 경우를 살펴보겠습니다.

## 12-3. MSE (Mean Squared Error)

첫 번째 방법은 오차를 제곱한 후 평균하는 것입니다. 이를 평균 제곱 오차라고 합니다.

$$
\mathrm{MSE}=\frac{1}{N}\sum_{i=1}^{N}(y_i-\hat y_i)^2
$$

앞에서 사용했던 네 개의 Sample을 그대로 가져오겠습니다.

| Sample | 오차 | 제곱 오차 | 오차의 절댓값 |
|---:|---:|---:|---:|
| 1 | +5 | 25 | 5 |
| 2 | -5 | 25 | 5 |
| 3 | +3 | 9 | 3 |
| 4 | -3 | 9 | 3 |
| 평균 | 0 | 17 | 4 |

MSE는 $$(25+25+9+9)/4=17$$입니다. 오차가 양수이든 음수이든 제곱하면 0 이상이므로, 모든 Sample의 예측값이 목표값과 일치해야 MSE가 0이 됩니다.

## 12-4. MAE (Mean Absolute Error)

두 번째 방법은 오차에 절댓값을 취한 후 평균하는 것입니다. 이를 평균 절대 오차라고 합니다.

$$
\mathrm{MAE}=\frac{1}{N}\sum_{i=1}^{N}\lvert y_i-\hat y_i\rvert
$$

동일한 데이터에서 MAE는 $$(5+5+3+3)/4=4$$입니다.

그렇다면 MAE가 4이고 MSE가 17이므로 MAE를 사용했을 때 신경망의 성능이 더 좋은 걸까요? 지금까지 예측값은 한 번도 변경하지 않았습니다. 동일한 예측 결과를 서로 다른 방법으로 평가했기 때문에 숫자가 달라진 것입니다.

이번에는 신경망 두 개를 비교해 보겠습니다.

### 이해도 확인 85

| 구분 | Sample 1 | Sample 2 | Sample 3 | Sample 4 |
|---|---:|---:|---:|---:|
| 목표값 | 10 | 10 | 10 | 10 |
| Network A | 8 | 8 | 8 | 8 |
| Network B | 10 | 10 | 10 | 2 |

1. Network A의 MAE와 MSE는 각각 얼마인가요?
2. Network B의 MAE와 MSE는 각각 얼마인가요?
3. MAE를 기준으로 어느 Network가 더 좋은가요?
4. MSE를 기준으로 어느 Network가 더 좋은가요?
5. 센서의 오측정으로 특정 Sample에서 매우 큰 오차가 발생했다면 MSE와 MAE 중 어느 쪽이 더 큰 영향을 받을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. A의 MAE는 2이고 MSE는 4입니다.<br>2. B의 MAE는 \(8/4=2\)이고 MSE는 \(64/4=16\)입니다.<br>3. 두 Network가 동일합니다.<br>4. MSE가 4인 A입니다.<br>5. MSE입니다. 오차가 커질수록 제곱에 의해 그 영향이 커집니다.</div>

Network B는 네 번 중 세 번을 정확하게 맞혔습니다. 그런데 한 번 발생한 오차 8 때문에 MSE가 Network A의 4배가 되었습니다.

강화학습에서도 비슷한 상황이 발생할 수 있습니다. Replay Buffer에서 경험을 추출했는데 대부분의 TD Error는 1 정도이고, 특정 경험의 TD Error만 100이라면 해당 경험의 제곱 오차는 10,000입니다.

## 12-5. Huber Loss

오차가 작을 때는 제곱 오차를 사용하고, 오차가 클 때는 절댓값에 비례해서 Loss가 증가하도록 만들 수 있을까요?

오차를 $$e=y-\hat y$$라고 하고 두 구간을 구분하는 기준을 $$\delta$$라고 하겠습니다.

$$
L_\delta(e)=
\begin{cases}
\frac12 e^2 & \lvert e\rvert\leq\delta\\
\delta\left(\lvert e\rvert-\frac12\delta\right) & \lvert e\rvert>\delta
\end{cases}
$$

예를 들어 $$\delta=1$$일 때 오차가 0.5이면 $$\frac12\times0.5^2=0.125$$입니다. 오차가 5라면 두 번째 식을 사용하여 $$1\times(5-0.5)=4.5$$가 됩니다.

| 오차의 절댓값 | 제곱 오차 | 절대 오차 | Huber Loss ($$\delta=1$$) |
|---:|---:|---:|---:|
| 0 | 0 | 0 | 0 |
| 0.5 | 0.25 | 0.5 | 0.125 |
| 1 | 1 | 1 | 0.5 |
| 2 | 4 | 2 | 1.5 |
| 5 | 25 | 5 | 4.5 |
| 10 | 100 | 10 | 9.5 |

왜 두 번째 식에서 $$\delta/2$$를 빼는 걸까요? 경계인 $$e=\delta$$를 두 식에 각각 넣어 보면 둘 다 $$\delta^2/2$$가 됩니다. 이 지점에서 기울기도 $$\delta$$로 같습니다.

### 이해도 확인 86

Critic이 세 개의 경험에 대해 다음과 같이 Q값을 예측했습니다. 이번에는 Huber Loss의 $$\delta$$를 2로 설정하겠습니다.

| Sample | TD Target | Critic의 예측값 |
|---:|---:|---:|
| 1 | 10 | 9 |
| 2 | 20 | 22 |
| 3 | 30 | 20 |

1. 각 Sample의 TD Error는 얼마인가요?
2. MSE를 계산할 때 사용하는 각 Sample의 제곱 오차는 얼마인가요?
3. 각 Sample의 Huber Loss는 얼마인가요?
4. 세 번째 Sample에서 제곱 오차와 Huber Loss는 얼마나 차이가 나나요?
5. TD Error가 매우 큰 경험 하나의 영향을 줄이려면 두 방법 중 어떤 것을 사용할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(1,-2,10\)입니다.<br>2. \(1,4,100\)입니다.<br>3. \(\frac12\times1^2=0.5\), \(\frac12\times(-2)^2=2\), \(2(10-1)=18\)입니다.<br>4. 제곱 오차는 100이고 Huber Loss는 18이므로 차이는 82입니다.<br>5. Huber Loss를 사용할 수 있습니다. 큰 오차 구간에서는 오차에 대한 기울기의 크기가 2로 제한됩니다.</div>

두 번째 Sample은 오차가 $$-2$$입니다. 어느 쪽 식을 사용할지 결정할 때는 절댓값 2를 기준으로 판단하고, 첫 번째 식을 적용할 때는 제곱한 결과를 2로 나누어야 합니다.

그런데 오차가 큰 경험이 센서의 오측정으로 발생한 것이라면 그 영향을 줄이는 것이 합리적일 수 있습니다. 만약 로봇이 실제로 장애물과 충돌해서 발생한 경험이라면 어떨까요? 이 질문은 이번 Chapter의 마지막에 다시 살펴보겠습니다.

## 12-6. Gradient Descent (경사하강법)

지금까지는 신경망이 얼마나 잘못 예측했는지를 계산했습니다. 이제 실제로 Weight를 변경해 보겠습니다.

계산을 간단하게 하기 위해 Bias를 제외하고 $$\hat y=wx$$인 신경망을 사용하겠습니다. 입력이 $$x=2$$이고 목표값이 $$y=10$$이라면 예측값은 $$\hat y=2w$$입니다. Sample이 한 개이므로 MSE를 전개하면 다음과 같습니다.

$$
L(w)=(10-2w)^2=4w^2-40w+100=4(w-5)^2
$$

| Weight $$w$$ | 예측값 $$\hat y$$ | Loss |
|---:|---:|---:|
| 2 | 4 | 36 |
| 3 | 6 | 16 |
| 4 | 8 | 4 |
| 5 | 10 | 0 |
| 6 | 12 | 4 |
| 7 | 14 | 16 |
| 8 | 16 | 36 |

$$w=2$$일 때와 $$w=8$$일 때의 Loss는 모두 36입니다. Loss만 전달받았다면 Weight를 증가시켜야 할지 감소시켜야 할지 알 수 있을까요?

### 이해도 확인 87

1. $$w=2$$일 때 Loss를 줄이려면 Weight를 어느 방향으로 변경해야 할까요?
2. $$w=8$$일 때는 어떻게 해야 할까요?
3. $$w=5$$일 때도 Weight를 변경해야 할까요?
4. $$L(w)=4w^2-40w+100$$을 $$w$$에 대해 미분하면 어떻게 되나요?
5. $$w=2,8,5$$에서 각각 기울기는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 증가시켜야 합니다.<br>2. 감소시켜야 합니다.<br>3. 현재 Loss가 0이므로 그대로 유지합니다.<br>4. \(dL/dw=8w-40=8(w-5)\)입니다.<br>5. 순서대로 \(-24,+24,0\)입니다.</div>

기울기가 음수인 지점에서는 오른쪽으로 이동해야 하고, 기울기가 양수인 지점에서는 왼쪽으로 이동해야 합니다. 두 경우 모두 <strong>Gradient와 반대 방향</strong>입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Loss가 36으로 같은 두 지점에서 기울기는 각각 −24와 +24입니다. 두 지점에서 모두 5를 향해 이동합니다." width="640" height="306" viewBox="0 0 640 306" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Gradient와 Weight의 이동 방향</title>
<desc>Loss가 36으로 같은 두 지점에서 기울기는 각각 −24와 +24입니다. 두 지점에서 모두 5를 향해 이동합니다.</desc>
<rect width="640" height="306" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<path d="M56 232L584 232" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="31" y="237" fill="#637587" font-size="14" font-weight="500">0</text>
<path d="M56 184L584 184" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="31" y="189" fill="#637587" font-size="14" font-weight="500">16</text>
<path d="M56 124L584 124" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="31" y="129" fill="#637587" font-size="14" font-weight="500">36</text>
<path d="M56 40L584 40" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="31" y="45" fill="#637587" font-size="14" font-weight="500">64</text>
<text x="33" y="20" fill="#182d42" font-size="15" font-weight="500">Loss</text>
<text x="610" y="237" fill="#182d42" font-size="15" font-weight="500">w</text>
<path d="M72 40 Q320 424 568 40" fill="none" stroke="#2d689e" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
<text x="72" y="254" fill="#182d42" font-size="14" font-weight="500">1</text>
<path d="M72 278L116 278m-5.12 3.14L116 278l-5.12 -3.14" fill="none" stroke="#2d689e" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="134" y="254" fill="#182d42" font-size="14" font-weight="500">2</text>
<path d="M134 124L134 232" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 4"/>
<circle cx="134" cy="124" r="6" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<path d="M134 278L167 278m-5.12 3.14L167 278l-5.12 -3.14" fill="none" stroke="#2d689e" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="196" y="254" fill="#182d42" font-size="14" font-weight="500">3</text>
<path d="M196 278L218 278m-5.12 3.14L218 278l-5.12 -3.14" fill="none" stroke="#2d689e" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="258" y="254" fill="#182d42" font-size="14" font-weight="500">4</text>
<path d="M258 278L269 278m-5.12 3.14L269 278l-5.12 -3.14" fill="none" stroke="#2d689e" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="320" y="254" fill="#182d42" font-size="14" font-weight="500">5</text>
<path d="M320 232L320 232" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 4"/>
<circle cx="320" cy="232" r="6" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<text x="382" y="254" fill="#182d42" font-size="14" font-weight="500">6</text>
<path d="M382 278L371 278m5.12 -3.14L371 278l5.12 3.14" fill="none" stroke="#b35028" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="444" y="254" fill="#182d42" font-size="14" font-weight="500">7</text>
<path d="M444 278L422 278m5.12 -3.14L422 278l5.12 3.14" fill="none" stroke="#b35028" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="506" y="254" fill="#182d42" font-size="14" font-weight="500">8</text>
<path d="M506 124L506 232" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 4"/>
<circle cx="506" cy="124" r="6" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<path d="M506 278L473 278m5.12 -3.14L473 278l5.12 3.14" fill="none" stroke="#b35028" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="568" y="254" fill="#182d42" font-size="14" font-weight="500">9</text>
<path d="M568 278L524 278m5.12 -3.14L524 278l5.12 3.14" fill="none" stroke="#b35028" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="208" y="90" fill="#2d689e" font-size="16" font-weight="700">기울기 −24</text>
<text x="432" y="90" fill="#b35028" font-size="16" font-weight="700">기울기 +24</text>
<text x="320" y="199" fill="#4f7a39" font-size="15" font-weight="700">최솟값</text>
</g>
</svg>
</div>

그래프 아래의 화살표는 Weight를 변경하는 방향을 나타냅니다. 왼쪽의 2에서는 오른쪽으로, 오른쪽의 8에서는 왼쪽으로 조금씩 이동하면 두 경우 모두 Loss가 감소합니다.

## 12-7. Gradient Descent 업데이트 수식

방향은 알았습니다. 그렇다면 한 번에 얼마나 이동해야 할까요?

$$
w_{\mathrm{new}}=w_{\mathrm{old}}-\alpha\frac{dL}{dw}
$$

여기서 $$\alpha$$를 Learning Rate(학습률)라고 합니다. 현재 $$w_0=2$$이고 $$\alpha=0.1$$이라면 기울기가 $$-24$$이므로 $$w_1=2-0.1\times(-24)=4.4$$입니다.

변경된 Weight로 다시 예측하면 $$\hat y=4.4\times2=8.8$$이고, Loss는 $$(10-8.8)^2=1.44$$입니다. 동일한 과정을 반복해 보겠습니다.

| 업데이트 횟수 | $$w$$ | 예측값 | Loss | 현재 기울기 |
|---:|---:|---:|---:|---:|
| 0 | 2 | 4 | 36 | -24 |
| 1 | 4.4 | 8.8 | 1.44 | -4.8 |
| 2 | 4.88 | 9.76 | 0.0576 | -0.96 |
| 3 | 4.976 | 9.952 | 0.002304 | -0.192 |
| 4 | 4.9952 | 9.9904 | 0.00009216 | -0.0384 |

Learning Rate는 계속 0.1인데 Weight의 변화량은 점점 작아집니다. 최솟값에 가까워지면서 기울기의 절댓값이 작아졌기 때문입니다.

그렇다면 Learning Rate를 크게 설정하면 더 빠르게 최솟값에 도달할 수 있을까요?

### 이해도 확인 88

동일한 Loss Function $$L(w)=4w^2-40w+100$$을 사용합니다. 초기 Weight는 $$w_0=2$$이고, 이번에는 Learning Rate를 $$\alpha=0.25$$로 변경하겠습니다.

1. 첫 번째 업데이트 이후 $$w_1$$은 얼마인가요?
2. 두 번째 업데이트 이후 $$w_2$$는 얼마인가요?
3. 세 번째 업데이트 이후 $$w_3$$은 얼마인가요?
4. 이 과정을 계속 반복하면 $$w=5$$에 수렴할까요?
5. 매번 Gradient와 반대 방향으로 이동했는데도 이러한 결과가 나오는 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(2-0.25\times(-24)=8\)입니다.<br>2. \(8-0.25\times24=2\)입니다.<br>3. 다시 8입니다.<br>4. 아니요. 2와 8을 반복하며 Loss도 계속 36입니다.<br>5. 한 번에 6만큼 이동합니다. 최솟값을 만드는 지점까지의 거리는 3이므로 반대편으로 같은 거리만큼 넘어갑니다.</div>

## 12-8. Learning Rate와 수렴 조건

앞선 문제에서 $$w=2$$이면 기울기는 $$-24$$이고, $$w=8$$이면 기울기는 $$+24$$입니다. 어느 쪽에서 시작하더라도 반대편으로 넘어가고 있습니다.

그렇다면 최솟값을 만드는 $$w=5$$까지 한 번에 이동할 수 있는 Learning Rate는 얼마일까요? $$2-\alpha(-24)=5$$를 풀면 $$\alpha=0.125$$입니다. 다른 위치에서 출발하더라도 동일한 결과가 나오는지 확인해 보겠습니다.

$$
\begin{aligned}
w_{t+1}&=w_t-\alpha(8w_t-40)\\
&=w_t-8\alpha(w_t-5)\\
w_{t+1}-5&=(1-8\alpha)(w_t-5)
\end{aligned}
$$

현재 Weight와 최적 Weight의 차이를 $$e_t=w_t-5$$라고 정의하면 위 수식은 $$e_{t+1}=(1-8\alpha)e_t$$가 됩니다.

여기서 $$e_t$$는 예측값과 목표값의 차이가 아닙니다. 현재 Weight가 5에서 얼마나 떨어져 있는지를 부호까지 포함하여 나타낸 값입니다.

| Learning Rate | $$1-8\alpha$$ | $$w_0$$ | $$w_1$$ | $$w_2$$ | $$w_3$$ | 결과 |
|---:|---:|---:|---:|---:|---:|---|
| 0.1 | 0.2 | 2 | 4.4 | 4.88 | 4.976 | 수렴 |
| 0.125 | 0 | 2 | 5 | 5 | 5 | 한 번에 수렴 |
| 0.2 | -0.6 | 2 | 6.8 | 3.92 | 5.648 | 진동하며 수렴 |
| 0.25 | -1 | 2 | 8 | 2 | 8 | 진동 |
| 0.3 | -1.4 | 2 | 9.2 | -0.88 | 13.232 | 진동하며 발산 |

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="초기 Weight 2에서 시작하여 학습률 0.1, 0.2, 0.25, 0.3을 각각 적용한 결과입니다." width="640" height="300" viewBox="0 0 640 300" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Learning Rate에 따른 Weight의 변화</title>
<desc>초기 Weight 2에서 시작하여 학습률 0.1, 0.2, 0.25, 0.3을 각각 적용한 결과입니다.</desc>
<rect width="640" height="300" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<text x="162" y="28" fill="#2d689e" font-size="16" font-weight="700">α = 0.1    수렴</text>
<path d="M45 88L284 88" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="28" y="93" fill="#637587" font-size="13" font-weight="500">5</text>
<text x="45" y="145" fill="#637587" font-size="12" font-weight="500">0</text>
<text x="92" y="145" fill="#637587" font-size="12" font-weight="500">1</text>
<text x="139" y="145" fill="#637587" font-size="12" font-weight="500">2</text>
<text x="186" y="145" fill="#637587" font-size="12" font-weight="500">3</text>
<text x="233" y="145" fill="#637587" font-size="12" font-weight="500">4</text>
<text x="280" y="145" fill="#637587" font-size="12" font-weight="500">5</text>
<path d="M45 127 L92 95.8 L139 89.56 L186 88.31 L233 88.06 L280 88.01" fill="none" stroke="#2d689e" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="45" cy="127" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="92" cy="95.8" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="139" cy="89.56" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="186" cy="88.31" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="233" cy="88.06" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="280" cy="88.01" r="4.3" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<text x="469" y="28" fill="#4f7a39" font-size="16" font-weight="700">α = 0.2    진동하며 수렴</text>
<path d="M352 88L591 88" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="335" y="93" fill="#637587" font-size="13" font-weight="500">5</text>
<text x="352" y="145" fill="#637587" font-size="12" font-weight="500">0</text>
<text x="399" y="145" fill="#637587" font-size="12" font-weight="500">1</text>
<text x="446" y="145" fill="#637587" font-size="12" font-weight="500">2</text>
<text x="493" y="145" fill="#637587" font-size="12" font-weight="500">3</text>
<text x="540" y="145" fill="#637587" font-size="12" font-weight="500">4</text>
<text x="587" y="145" fill="#637587" font-size="12" font-weight="500">5</text>
<path d="M352 127 L399 64.6 L446 102.04 L493 79.58 L540 93.05 L587 84.97" fill="none" stroke="#4f7a39" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="352" cy="127" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<circle cx="399" cy="64.6" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<circle cx="446" cy="102.04" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<circle cx="493" cy="79.58" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<circle cx="540" cy="93.05" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<circle cx="587" cy="84.97" r="4.3" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<text x="162" y="173" fill="#92632c" font-size="16" font-weight="700">α = 0.25    진동</text>
<path d="M45 233L284 233" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="28" y="238" fill="#637587" font-size="13" font-weight="500">5</text>
<text x="45" y="290" fill="#637587" font-size="12" font-weight="500">0</text>
<text x="92" y="290" fill="#637587" font-size="12" font-weight="500">1</text>
<text x="139" y="290" fill="#637587" font-size="12" font-weight="500">2</text>
<text x="186" y="290" fill="#637587" font-size="12" font-weight="500">3</text>
<text x="233" y="290" fill="#637587" font-size="12" font-weight="500">4</text>
<text x="280" y="290" fill="#637587" font-size="12" font-weight="500">5</text>
<path d="M45 272 L92 194 L139 272 L186 194 L233 272 L280 194" fill="none" stroke="#92632c" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="45" cy="272" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<circle cx="92" cy="194" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<circle cx="139" cy="272" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<circle cx="186" cy="194" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<circle cx="233" cy="272" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<circle cx="280" cy="194" r="4.3" fill="#92632c" stroke="#fff" stroke-width="1.4"/>
<text x="469" y="173" fill="#b35028" font-size="16" font-weight="700">α = 0.3    진동하며 발산</text>
<path d="M352 233L591 233" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="335" y="238" fill="#637587" font-size="13" font-weight="500">5</text>
<text x="352" y="290" fill="#637587" font-size="12" font-weight="500">0</text>
<text x="399" y="290" fill="#637587" font-size="12" font-weight="500">1</text>
<text x="446" y="290" fill="#637587" font-size="12" font-weight="500">2</text>
<text x="493" y="290" fill="#637587" font-size="12" font-weight="500">3</text>
<text x="540" y="290" fill="#637587" font-size="12" font-weight="500">4</text>
<text x="587" y="290" fill="#637587" font-size="12" font-weight="500">5</text>
<path d="M352 241.25 L399 221.45 L446 249.17 L493 210.36 L540 264.69 L587 188.63" fill="none" stroke="#b35028" stroke-width="2.3" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="352" cy="241.25" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="399" cy="221.45" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="446" cy="249.17" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="493" cy="210.36" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="540" cy="264.69" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="587" cy="188.63" r="4.3" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
</g>
</svg>
</div>

각 그래프의 가로축은 업데이트 횟수이고 세로축은 Weight입니다. 점선은 목표로 하는 Weight 5를 나타냅니다. 발산하는 경우에는 변화량이 커서 세로축의 범위를 넓혔습니다.

진동한다고 해서 무조건 발산하는 것은 아닙니다. $$1-8\alpha=-0.6$$이면 업데이트할 때마다 부호는 바뀌지만 5까지의 거리는 이전 거리의 60%가 됩니다.

따라서 임의의 초기값에서 수렴하려면 $$\lvert1-8\alpha\rvert\lt 1$$이어야 합니다. 부등식을 풀면 $$-1\lt 1-8\alpha\lt 1$$이므로 <strong>$$\boldsymbol{0\lt \alpha\lt 0.25}$$</strong>입니다.

그렇다면 다른 Loss Function을 사용하더라도 Learning Rate를 0.25보다 작게 설정하면 될까요?

### 이해도 확인 89

이번에 사용할 Loss Function은 $$L(w)=(w-3)^2$$입니다.

1. Loss를 최소화하는 Weight는 얼마인가요?
2. $$dL/dw$$는 어떻게 되나요?
3. 한 번의 업데이트로 최솟값에 도달하는 Learning Rate는 얼마인가요?
4. 수렴할 수 있는 Learning Rate의 범위는 어떻게 되나요?
5. $$\alpha=0.8$$이라면 어떤 형태로 수렴하거나 발산할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(w=3\)입니다.<br>2. \(2(w-3)\)입니다.<br>3. \(w_{t+1}-3=(1-2\alpha)(w_t-3)\)이므로 \(\alpha=0.5\)입니다.<br>4. \(\lvert1-2\alpha\rvert\lt1\)을 풀면 \(0\lt\alpha\lt1\)입니다.<br>5. \(1-2\times0.8=-0.6\)이므로 진동하며 수렴합니다.</div>

두 함수 모두 아래로 볼록한 2차 함수입니다. 그런데 첫 번째 함수에서는 $$\alpha=0.8$$이면 발산하고, 두 번째 함수에서는 수렴합니다. 최솟값에서 똑같이 1만큼 떨어진 위치의 기울기 크기가 각각 8과 2이기 때문입니다.

## 12-9. MSE를 사용하면 항상 최솟값을 찾을 수 있을까?

지금까지는 Weight가 한 개였습니다. Weight가 두 개라면 Gradient와 반대 방향으로 이동한다는 것을 어떻게 표현할 수 있을까요?

먼저 Loss Function을 $$L(w_1,w_2)=2(w_1-5)^2+4(w_2-3)^2$$으로 정하겠습니다. $$w_1$$에 대해 미분할 때는 $$w_2$$를 고정하고, $$w_2$$에 대해 미분할 때는 $$w_1$$을 고정합니다. 두 편미분 결과를 모으면 Gradient가 됩니다.

$$
\nabla L=
\begin{bmatrix}
\partial L/\partial w_1\\
\partial L/\partial w_2
\end{bmatrix}
=
\begin{bmatrix}
4(w_1-5)\\
8(w_2-3)
\end{bmatrix}
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="등고선의 중심은 (5, 3)입니다. 각 위치에서 음의 Gradient를 따라 이동하며 (1, 5)에서는 한 번에 (2, 4)로 이동합니다." width="640" height="368" viewBox="0 0 640 368" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 Weight에 대한 경사하강법</title>
<desc>등고선의 중심은 (5, 3)입니다. 각 위치에서 음의 Gradient를 따라 이동하며 (1, 5)에서는 한 번에 (2, 4)로 이동합니다.</desc>
<rect width="640" height="368" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<path d="M75 40L75 322" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="75" y="346" fill="#637587" font-size="14" font-weight="500">0</text>
<path d="M124 40L124 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="124" y="346" fill="#637587" font-size="14" font-weight="500">1</text>
<path d="M173 40L173 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="173" y="346" fill="#637587" font-size="14" font-weight="500">2</text>
<path d="M222 40L222 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="222" y="346" fill="#637587" font-size="14" font-weight="500">3</text>
<path d="M271 40L271 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="271" y="346" fill="#637587" font-size="14" font-weight="500">4</text>
<path d="M320 40L320 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="320" y="346" fill="#637587" font-size="14" font-weight="500">5</text>
<path d="M369 40L369 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="369" y="346" fill="#637587" font-size="14" font-weight="500">6</text>
<path d="M418 40L418 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="418" y="346" fill="#637587" font-size="14" font-weight="500">7</text>
<path d="M467 40L467 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="467" y="346" fill="#637587" font-size="14" font-weight="500">8</text>
<path d="M516 40L516 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="516" y="346" fill="#637587" font-size="14" font-weight="500">9</text>
<path d="M565 40L565 322" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="565" y="346" fill="#637587" font-size="14" font-weight="500">10</text>
<path d="M75 322L565 322" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="327" fill="#637587" font-size="14" font-weight="500">0</text>
<path d="M75 275L565 275" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="280" fill="#637587" font-size="14" font-weight="500">1</text>
<path d="M75 228L565 228" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="233" fill="#637587" font-size="14" font-weight="500">2</text>
<path d="M75 181L565 181" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="186" fill="#637587" font-size="14" font-weight="500">3</text>
<path d="M75 134L565 134" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="139" fill="#637587" font-size="14" font-weight="500">4</text>
<path d="M75 87L565 87" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="92" fill="#637587" font-size="14" font-weight="500">5</text>
<path d="M75 40L565 40" fill="none" stroke="#d9e1e9" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="51" y="45" fill="#637587" font-size="14" font-weight="500">6</text>
<text x="74" y="22" fill="#182d42" font-size="15" font-weight="500">w₂</text>
<text x="592" y="326" fill="#182d42" font-size="15" font-weight="500">w₁</text>
<ellipse cx="320" cy="181" rx="49" ry="33.23" fill="none" stroke="#9fbed8" stroke-width="1.3"/>
<ellipse cx="320" cy="181" rx="98" ry="66.47" fill="none" stroke="#9fbed8" stroke-width="1.3"/>
<ellipse cx="320" cy="181" rx="147" ry="99.7" fill="none" stroke="#9fbed8" stroke-width="1.3"/>
<ellipse cx="320" cy="181" rx="196" ry="132.94" fill="none" stroke="#9fbed8" stroke-width="1.3"/>
<path d="M75 322L90.06 304.67m-0.82 4.93L90.06 304.67l-4.77 1.5" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 275L93.37 260.91m-1.79 4.67L93.37 260.91l-4.97 0.52" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 228L96.84 219.62m-3.04 3.97L96.84 219.62l-4.92 -0.91" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 181L98.52 181m-4.26 2.61L98.52 181l-4.26 -2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 134L96.84 142.38m-4.92 0.91L96.84 142.38l-3.04 -3.97" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 87L93.37 101.09m-4.97 -0.52L93.37 101.09l-1.79 -4.67" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M75 40L90.06 57.33m-4.77 -1.5L90.06 57.33l-0.82 -4.93" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 322L137.05 303.23m-0.29 4.99L137.05 303.23l-4.58 2.01" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 275L140.63 259.05m-1.27 4.84L140.63 259.05l-4.89 1.06" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 228L145.04 217.91m-2.71 4.2L145.04 217.91l-4.97 -0.51" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 181L147.52 181m-4.26 2.61L147.52 181l-4.26 -2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 134L145.04 144.09m-4.97 0.51L145.04 144.09l-2.71 -4.2" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 40L137.05 58.77m-4.58 -2.01L137.05 58.77l-0.29 -4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 322L183.52 301.82m0.35 4.99L183.52 301.82l-4.29 2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 275L187.11 256.95m-0.57 4.97L187.11 256.95l-4.68 1.75" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 228L192.57 215.49m-2.18 4.5L192.57 215.49l-5 0.09" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 181L196.52 181m-4.26 2.61L196.52 181l-4.26 -2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 87L187.11 105.05m-4.68 -1.75L187.11 105.05l-0.57 -4.97" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M173 40L183.52 60.18m-4.29 -2.57L183.52 60.18l0.35 -4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 322L229.44 300.6m1.07 4.88L229.44 300.6l-3.87 3.17" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 275L232.52 254.82m0.35 4.99L232.52 254.82l-4.29 2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 228L238.63 212.05m-1.27 4.84L238.63 212.05l-4.89 1.06" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 181L245.52 181m-4.26 2.61L245.52 181l-4.26 -2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 134L238.63 149.95m-4.89 -1.06L238.63 149.95l-1.27 -4.84" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 87L232.52 107.18m-4.29 -2.57L232.52 107.18l0.35 -4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M222 40L229.44 61.4m-3.87 -3.17L229.44 61.4l1.07 -4.88" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 322L274.87 299.75m1.85 4.65L274.87 299.75l-3.3 3.75" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 275L276.7 253.11m1.45 4.78L276.7 253.11l-3.6 3.47" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 228L281.52 207.82m0.35 4.99L281.52 207.82l-4.29 2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 181L294.52 181m-4.26 2.61L294.52 181l-4.26 -2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 134L281.52 154.18m-4.29 -2.57L281.52 154.18l0.35 -4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 87L276.7 108.89m-3.6 -3.47L276.7 108.89l1.45 -4.78" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M271 40L274.87 62.25m-3.3 -3.75L274.87 62.25l1.85 -4.65" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 322L320 299.44m2.61 4.26L320 299.44l-2.61 4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 275L320 252.44m2.61 4.26L320 252.44l-2.61 4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 228L320 205.44m2.61 4.26L320 205.44l-2.61 4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 134L320 156.56m-2.61 -4.26L320 156.56l2.61 -4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 87L320 109.56m-2.61 -4.26L320 109.56l2.61 -4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 40L320 62.56m-2.61 -4.26L320 62.56l2.61 -4.26" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 322L365.13 299.75m3.3 3.75L365.13 299.75l-1.85 4.65" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 275L363.3 253.11m3.6 3.47L363.3 253.11l-1.45 4.78" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 228L358.48 207.82m4.29 2.57L358.48 207.82l-0.35 4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 181L345.48 181m4.26 -2.61L345.48 181l4.26 2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 134L358.48 154.18m-0.35 -4.99L358.48 154.18l4.29 -2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 87L363.3 108.89m-1.45 -4.78L363.3 108.89l3.6 -3.47" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M369 40L365.13 62.25m-1.85 -4.65L365.13 62.25l3.3 -3.75" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 322L410.56 300.6m3.87 3.17L410.56 300.6l-1.07 4.88" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 275L407.48 254.82m4.29 2.57L407.48 254.82l-0.35 4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 228L401.37 212.05m4.89 1.06L401.37 212.05l1.27 4.84" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 181L394.48 181m4.26 -2.61L394.48 181l4.26 2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 134L401.37 149.95m1.27 -4.84L401.37 149.95l4.89 -1.06" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 87L407.48 107.18m-0.35 -4.99L407.48 107.18l4.29 -2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M418 40L410.56 61.4m-1.07 -4.88L410.56 61.4l3.87 -3.17" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 322L456.48 301.82m4.29 2.57L456.48 301.82l-0.35 4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 275L452.89 256.95m4.68 1.75L452.89 256.95l0.57 4.97" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 228L447.43 215.49m5 0.09L447.43 215.49l2.18 4.5" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 181L443.48 181m4.26 -2.61L443.48 181l4.26 2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 134L447.43 146.51m2.18 -4.5L447.43 146.51l5 -0.09" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 87L452.89 105.05m0.57 -4.97L452.89 105.05l4.68 -1.75" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M467 40L456.48 60.18m-0.35 -4.99L456.48 60.18l4.29 -2.57" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 322L502.95 303.23m4.58 2.01L502.95 303.23l0.29 4.99" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 275L499.37 259.05m4.89 1.06L499.37 259.05l1.27 4.84" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 228L494.96 217.91m4.97 -0.51L494.96 217.91l2.71 4.2" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 181L492.48 181m4.26 -2.61L492.48 181l4.26 2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 134L494.96 144.09m2.71 -4.2L494.96 144.09l4.97 0.51" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 87L499.37 102.95m1.27 -4.84L499.37 102.95l4.89 -1.06" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M516 40L502.95 58.77m0.29 -4.99L502.95 58.77l4.58 -2.01" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 322L549.94 304.67m4.77 1.5L549.94 304.67l0.82 4.93" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 275L546.63 260.91m4.97 0.52L546.63 260.91l1.79 4.67" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 228L543.16 219.62m4.92 -0.91L543.16 219.62l3.04 3.97" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 181L541.48 181m4.26 -2.61L541.48 181l4.26 2.61" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 134L543.16 142.38m3.04 -3.97L543.16 142.38l4.92 0.91" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 87L546.63 101.09m1.79 -4.67L546.63 101.09l4.97 -0.52" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M565 40L549.94 57.33m0.82 -4.93L549.94 57.33l4.77 -1.5" fill="none" stroke="#2d689e" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M124 87L173 134m-9.77 -2.13L173 134l-2.53 -9.67" fill="none" stroke="#b35028" stroke-width="3" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="124" cy="87" r="5" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="320" cy="181" r="6" fill="#4f7a39" stroke="#fff" stroke-width="1.4"/>
<rect x="128" y="59" width="48" height="20" fill="#fff" rx="5"/>
<text x="152" y="74" fill="#b35028" font-size="15" font-weight="700">(1, 5)</text>
<rect x="182" y="142" width="48" height="20" fill="#fff" rx="5"/>
<text x="206" y="157" fill="#b35028" font-size="15" font-weight="700">(2, 4)</text>
<rect x="326" y="190" width="48" height="20" fill="#fff" rx="5"/>
<text x="350" y="205" fill="#4f7a39" font-size="15" font-weight="700">(5, 3)</text>
</g>
</svg>
</div>

파란 화살표는 각 위치에서의 $$-\nabla L$$ 방향을 보여 줍니다. 방향을 비교하기 쉽도록 길이를 맞췄습니다. 주황색 화살표는 아래 식으로 계산한 한 번의 업데이트입니다. 예를 들어 $$(w_1,w_2)=(1,5)$$에서는 Gradient가 $$(-16,16)$$입니다. 따라서 $$w_1$$을 증가시키고 $$w_2$$를 감소시켜야 합니다.

$$\alpha=0.0625$$로 한 번 업데이트하면 $$(1,5)-0.0625(-16,16)=(2,4)$$입니다. 실제로 Loss를 계산해 보면 48에서 22로 감소했습니다.

그런데 여기서 한 가지 의문이 생깁니다. MSE는 오차를 제곱하는 함수이므로 항상 이와 같은 2차 함수가 되는 것 아닐까요?

이번에는 Chapter 11에서 공부한 것처럼 층을 하나 더 추가해 보겠습니다. 첫 번째 층에서 $$h=w_1x$$를 계산하고, 두 번째 층에서 $$\hat y=w_2h$$를 계산합니다. $$x=1$$, $$y=1$$이라면 다음과 같습니다.

$$
L(w_1,w_2)=(1-w_1w_2)^2=1-2w_1w_2+w_1^2w_2^2
$$

예측값 $$\hat y$$에 대해서는 여전히 2차 함수입니다. 그런데 두 Weight를 함께 놓고 보면 $$w_1^2w_2^2$$ 항이 존재합니다.

| $$w_1$$ | $$w_2$$ | 예측값 $$w_1w_2$$ | Loss |
|---:|---:|---:|---:|
| 1 | 1 | 1 | 0 |
| 2 | 0.5 | 1 | 0 |
| 0.5 | 2 | 1 | 0 |
| -1 | -1 | 1 | 0 |
| 0 | 0 | 0 | 1 |

이미 최솟값을 만드는 파라미터 조합이 여러 개 존재합니다. 그렇다면 마지막 행에서 출발하면 위의 조합 중 하나를 찾아갈 수 있을까요?

### 이해도 확인 90

$$L(w_1,w_2)=(1-w_1w_2)^2$$이고, 두 Weight를 모두 0으로 초기화했습니다.

1. $$w_1$$에 대해 편미분하면 어떻게 되나요?
2. $$w_2$$에 대해 편미분하면 어떻게 되나요?
3. $$w_1=w_2=0$$에서 두 편미분 값은 각각 얼마인가요?
4. 이 상태에서 경사하강법을 적용하면 Weight가 변경될까요?
5. 현재 Loss는 얼마인가요? 최솟값에 도달한 상태인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(\partial L/\partial w_1=-2w_2(1-w_1w_2)\)입니다.<br>2. \(\partial L/\partial w_2=-2w_1(1-w_1w_2)\)입니다.<br>3. 둘 다 0입니다.<br>4. 일반적인 경사하강법에서는 두 Weight가 모두 그대로 유지됩니다.<br>5. Loss는 1입니다. \(w_1w_2=1\)인 경우 Loss가 0이므로 최솟값에 도달하지 못했습니다.</div>

## 12-10. Saddle Point (안장점)

두 Weight가 모두 0일 때 Gradient가 0입니다. 그렇다면 이 지점은 Local Minimum일까요?

원점에서 아주 조금씩 이동해 보겠습니다.

| 이동 방향 | $$(w_1,w_2)$$ | Loss | 변화 |
|---|---|---:|---|
| 현재 위치 | $$(0,0)$$ | 1 | 기준 |
| $$w_1$$만 증가 | $$(0.1,0)$$ | 1 | 동일 |
| $$w_2$$만 증가 | $$(0,0.1)$$ | 1 | 동일 |
| 같은 방향 | $$(0.1,0.1)$$ | 0.9801 | 감소 |
| 서로 반대 방향 | $$(0.1,-0.1)$$ | 1.0201 | 증가 |

두 Weight를 같은 방향으로 변경하면 $$(1-0.01)^2=0.9801$$이고, 반대 방향으로 변경하면 $$(1+0.01)^2=1.0201$$입니다.

이동 거리를 0.1보다 훨씬 작게 줄여도 두 방향에서 Loss가 증가하거나 감소하는 경향은 같습니다. $$w_1=w_2=t$$인 방향에서는 $$(1-t^2)^2$$이고, $$w_1=-w_2=t$$인 방향에서는 $$(1+t^2)^2$$이기 때문입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 Weight를 함께 0.1로 늘리면 Loss가 0.9801로 감소하고 서로 반대로 움직이면 1.0201로 증가합니다." width="640" height="283" viewBox="0 0 640 283" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>안장점을 지나는 두 방향의 Loss</title>
<desc>두 Weight를 함께 0.1로 늘리면 Loss가 0.9801로 감소하고 서로 반대로 움직이면 1.0201로 증가합니다.</desc>
<rect width="640" height="283" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<text x="176" y="26" fill="#2768a5" font-weight="700" font-size="16">같은 방향   (t, t)</text>
<text x="460" y="26" fill="#bc4d26" font-weight="700" font-size="16">반대 방향   (t, −t)</text>
<path d="M82 241.39999999999995H578" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="54" y="246.39999999999995" fill="#617589" font-weight="500" font-size="13">0.92</text>
<path d="M82 57V245" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="82" y="266" fill="#617589" font-weight="500" font-size="13">-0.2</text>
<path d="M82 196.20000000000005H578" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="54" y="201.20000000000005" fill="#617589" font-weight="500" font-size="13">0.96</text>
<path d="M206 57V245" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="206" y="266" fill="#617589" font-weight="500" font-size="13">-0.1</text>
<path d="M82 151H578" fill="none" stroke="#8b9eb2" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="54" y="156" fill="#617589" font-weight="500" font-size="13">1.00</text>
<path d="M330 57V245" fill="none" stroke="#9fb1c1" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="330" y="266" fill="#617589" font-weight="500" font-size="13">0</text>
<path d="M82 105.79999999999995H578" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="54" y="110.79999999999995" fill="#617589" font-weight="500" font-size="13">1.04</text>
<path d="M454 57V245" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="454" y="266" fill="#617589" font-weight="500" font-size="13">0.1</text>
<path d="M82 60.59999999999992H578" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="54" y="65.59999999999992" fill="#617589" font-weight="500" font-size="13">1.08</text>
<path d="M578 57V245" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="578" y="266" fill="#617589" font-weight="500" font-size="13">0.2</text>
<text x="52" y="44" fill="#203951" font-weight="500" font-size="14">Loss</text>
<text x="603" y="266" fill="#203951" font-weight="500" font-size="14">t</text>
<path d="M82 58.79L88.2 63.43L94.4 67.94L100.6 72.33L106.8 76.59L113 80.73L119.2 84.74L125.4 88.63L131.6 92.4L137.8 96.05L144 99.58L150.2 102.98L156.4 106.27L162.6 109.44L168.8 112.48L175 115.41L181.2 118.22L187.4 120.91L193.6 123.49L199.8 125.95L206 128.29L212.2 130.51L218.4 132.62L224.6 134.61L230.8 136.49L237 138.25L243.2 139.9L249.4 141.43L255.6 142.85L261.8 144.15L268 145.34L274.2 146.42L280.4 147.38L286.6 148.23L292.8 148.97L299 149.59L305.2 150.1L311.4 150.49L317.6 150.77L323.8 150.94L330 151L336.2 150.94L342.4 150.77L348.6 150.49L354.8 150.1L361 149.59L367.2 148.97L373.4 148.23L379.6 147.38L385.8 146.42L392 145.34L398.2 144.15L404.4 142.85L410.6 141.43L416.8 139.9L423 138.25L429.2 136.49L435.4 134.61L441.6 132.62L447.8 130.51L454 128.29L460.2 125.95L466.4 123.49L472.6 120.91L478.8 118.22L485 115.41L491.2 112.48L497.4 109.44L503.6 106.27L509.8 102.98L516 99.58L522.2 96.05L528.4 92.4L534.6 88.63L540.8 84.74L547 80.73L553.2 76.59L559.4 72.33L565.6 67.94L571.8 63.43L578 58.79" fill="none" stroke="#bc4d26" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M82 239.59L88.2 235.3L94.4 231.11L100.6 227.02L106.8 223.04L113 219.15L119.2 215.37L125.4 211.69L131.6 208.12L137.8 204.64L144 201.28L150.2 198.02L156.4 194.86L162.6 191.81L168.8 188.87L175 186.04L181.2 183.31L187.4 180.69L193.6 178.18L199.8 175.78L206 173.49L212.2 171.3L218.4 169.23L224.6 167.27L230.8 165.42L237 163.68L243.2 162.05L249.4 160.53L255.6 159.12L261.8 157.83L268 156.64L274.2 155.57L280.4 154.61L286.6 153.77L292.8 153.03L299 152.41L305.2 151.9L311.4 151.51L317.6 151.23L323.8 151.06L330 151L336.2 151.06L342.4 151.23L348.6 151.51L354.8 151.9L361 152.41L367.2 153.03L373.4 153.77L379.6 154.61L385.8 155.57L392 156.64L398.2 157.83L404.4 159.12L410.6 160.53L416.8 162.05L423 163.68L429.2 165.42L435.4 167.27L441.6 169.23L447.8 171.3L454 173.49L460.2 175.78L466.4 178.18L472.6 180.69L478.8 183.31L485 186.04L491.2 188.87L497.4 191.81L503.6 194.86L509.8 198.02L516 201.28L522.2 204.64L528.4 208.12L534.6 211.69L540.8 215.37L547 219.15L553.2 223.04L559.4 227.02L565.6 231.11L571.8 235.3L578 239.59" fill="none" stroke="#2768a5" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="330" cy="151" r="5" fill="#203951" stroke="white" stroke-width="1.5"/>
<text x="330" y="125" fill="#203951" font-weight="600" font-size="13">원점</text>
<circle cx="454" cy="128.28699999999998" r="5" fill="#bc4d26" stroke="white" stroke-width="1.5"/>
<text x="437" y="111.28699999999998" fill="#bc4d26" font-weight="700" font-size="14">1.0201</text>
<circle cx="454" cy="173.48700000000002" r="5" fill="#2768a5" stroke="white" stroke-width="1.5"/>
<text x="437" y="198.48700000000002" fill="#2768a5" font-weight="700" font-size="14">0.9801</text>
</g>
</svg>
</div>

그래프의 가로축은 원점에서 두 Weight를 바꾼 양을 나타내는 $$t$$입니다. 원점에서 파란 곡선을 따라가면 양쪽 모두 내리막이고, 주황 곡선을 따라가면 양쪽 모두 오르막입니다. 그래서 두 방향의 기울기가 모두 0인 지점에서도 Loss를 더 줄일 수 있습니다.

| 구분 | 의미 |
|---|---|
| Global Minimum | 전체 영역에서 Loss가 가장 작은 지점 |
| Local Minimum | 충분히 가까운 주변에서 현재보다 Loss가 작은 곳이 없는 지점 |
| Saddle Point | Gradient가 0이지만 아무리 가까운 곳에도 Loss가 더 큰 지점과 더 작은 지점이 모두 존재하는 경우 |

따라서 $$(0,0)$$은 Saddle Point입니다. MSE를 사용하더라도 신경망의 모든 Weight에 대해 전역 최솟값을 찾는 것이 일반적으로 보장되지는 않습니다.

이번에는 두 Weight를 모두 0으로 초기화하지 않고 다른 위치에서 시작해 보겠습니다.

### 이해도 확인 91

$$L(w_1,w_2)=(1-w_1w_2)^2$$에서 $$w_1=0.5$$, $$w_2=0.2$$, $$\alpha=0.1$$입니다.

1. 현재 Loss는 얼마인가요?
2. $$\partial L/\partial w_1$$은 얼마인가요?
3. $$\partial L/\partial w_2$$는 얼마인가요?
4. 한 번 업데이트한 이후 $$w_1,w_2$$는 각각 얼마인가요?
5. 업데이트 이후 Loss는 증가했나요, 감소했나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((1-0.5\times0.2)^2=0.9^2=0.81\)입니다.<br>2. \(-2\times0.2\times0.9=-0.36\)입니다.<br>3. \(-2\times0.5\times0.9=-0.9\)입니다.<br>4. \(w_1=0.5+0.036=0.536\), \(w_2=0.2+0.09=0.29\)입니다.<br>5. \((1-0.536\times0.29)^2\approx0.7133\)으로 감소했습니다.</div>

앞에서 계산했던 0.9801은 두 Weight가 모두 0.1인 경우입니다. 이번에는 두 Weight의 곱이 0.1이므로 1에서 0.1을 뺀 다음 제곱해야 합니다.

### 이해도 확인 92

동일한 함수에서 이번에는 $$w_1=2$$, $$w_2=1$$, $$\alpha=0.1$$로 변경하겠습니다.

1. 현재 Loss는 얼마인가요?
2. $$\partial L/\partial w_1$$은 얼마인가요?
3. $$\partial L/\partial w_2$$는 얼마인가요?
4. 업데이트 이후 $$w_1,w_2$$는 각각 얼마인가요?
5. 업데이트 이후 Loss는 얼마인가요?
6. 두 Weight가 모두 증가했나요, 감소했나요? 그 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((1-2\times1)^2=1\)입니다.<br>2. \(-2\times1\times(-1)=2\)입니다.<br>3. \(-2\times2\times(-1)=4\)입니다.<br>4. \(w_1=1.8\), \(w_2=0.6\)입니다.<br>5. \((1-1.8\times0.6)^2=0.0064\)입니다.<br>6. 두 Gradient가 모두 양수이므로 두 Weight 모두 감소했습니다.</div>

앞선 두 문제에서 $$\alpha$$는 동일했습니다. 첫 번째 문제에서는 두 Weight가 모두 증가했고, 두 번째 문제에서는 모두 감소했습니다. 첫 번째는 두 Weight의 곱이 1보다 작았고, 두 번째는 1보다 컸습니다.

## 12-11. 경사하강법과 TD Learning의 관계

이제 Chapter 8에서 공부했던 TD Learning의 업데이트 수식을 다시 가져오겠습니다.

$$
V(s)\leftarrow V(s)+\alpha\left[r+\gamma V(s')-V(s)\right]
$$

방금까지 경사하강법에서는 Gradient를 빼고 있었습니다. 그런데 TD Learning에서는 TD Error를 더하고 있습니다. 서로 다른 방법으로 학습하고 있는 걸까요?

TD Target을 $$T=r+\gamma V(s')$$라고 하겠습니다. 이번 업데이트에서는 먼저 계산한 $$T$$를 고정하고, 현재 상태의 추정값 $$V(s)$$만 변경하겠습니다.

$$
\begin{aligned}
L&=\frac12(T-V(s))^2\\
\frac{\partial L}{\partial V(s)}
&=\frac12\times2(T-V(s))\times(-1)\\
&=-(T-V(s))=-\mathrm{TD\ Error}
\end{aligned}
$$

앞에 계수 $$1/2$$를 붙인 이유는 제곱을 미분하면서 나오는 2를 상쇄하기 위해서입니다. Loss를 최소화하는 위치는 같지만 같은 Learning Rate에서 업데이트 크기는 달라집니다.

이제 경사하강법 수식에 대입해 보겠습니다.

$$
\begin{aligned}
V_{\mathrm{new}}(s)
&=V(s)-\alpha\frac{\partial L}{\partial V(s)}\\
&=V(s)-\alpha[-(T-V(s))]\\
&=V(s)+\alpha[r+\gamma V(s')-V(s)]
\end{aligned}
$$

Chapter 8의 식과 동일해졌습니다. Gradient가 TD Error의 음수이기 때문에 Gradient를 빼면 TD Error를 더하게 됩니다.

여기서 중요한 가정은 <strong>이번 업데이트 동안 TD Target을 고정한다</strong>는 것입니다. 같은 신경망으로 $$V(s)$$와 $$V(s')$$를 계산하더라도, 현재 상태의 예측값을 통해서만 Gradient를 구합니다. 이런 방식을 Semi-gradient라고 합니다.

### 이해도 확인 93

로봇이 상태 A에서 B로 이동하여 보상 5를 받았습니다. 현재 $$V(A)=30$$, $$V(B)=50$$이고 $$\gamma=0.9$$, $$\alpha=0.1$$입니다. B는 종료 상태가 아닙니다.

1. TD Target은 얼마인가요?
2. TD Error는 얼마인가요?
3. Loss $$L=\frac12(T-V(A))^2$$의 값은 얼마인가요?
4. $$V(A)$$에 대한 Gradient는 얼마인가요?
5. 경사하강법을 적용한 이후 $$V(A)$$는 얼마인가요?
6. 기존 TD Learning의 업데이트 수식을 적용한 결과와 동일한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(5+0.9\times50=50\)입니다.<br>2. \(50-30=20\)입니다.<br>3. \(\frac12\times20^2=200\)입니다.<br>4. \(-(50-30)=-20\)입니다.<br>5. \(30-0.1\times(-20)=32\)입니다.<br>6. 네. \(30+0.1\times20=32\)입니다.</div>

## 12-12. 신경망을 이용한 TD Learning

지금까지는 Table에 저장된 $$V(A)$$를 직접 변경했습니다. 이번에는 신경망이 $$\hat V(s)=wx$$로 Value를 계산한다고 가정하겠습니다.

| State | 기존 Table의 Value | 신경망 입력 $$x$$ | $$w=15$$일 때 신경망의 출력 |
|---|---:|---:|---:|
| A | 30 | 2 | 30 |
| B | 50 | 3 | 45 |
| C | 70 | 4 | 60 |

A의 현재 추정값은 둘 다 30입니다. 업데이트 방식만 비교할 수 있도록 앞에서 구한 A의 TD Target 50을 그대로 사용하겠습니다. 이번 표에서 신경망이 출력한 B의 값 45를 이용해 Target을 다시 계산하지 않습니다.

이번에는 무엇에 대해 미분해야 할까요? 신경망에 저장되어 있는 값은 30이 아니라 Weight인 15입니다. 따라서 Loss Function $$L=\frac12(T-wx)^2$$의 기울기를 Weight $$w$$에 대해 구해야 합니다.

$$
\frac{\partial L}{\partial w}=-(T-wx)x=-\underbrace{(T-\hat V(s))}_{\mathrm{TD\ Error}}x
$$

### 이해도 확인 94

$$w=15$$, $$x_A=2$$, $$x_B=3$$, $$x_C=4$$입니다. A에 대한 TD Target은 50이고 Learning Rate는 0.1입니다. 이번에는 A에서 얻은 경험 하나만 사용하겠습니다.

1. 현재 $$\hat V(A)$$는 얼마인가요?
2. TD Error는 얼마인가요?
3. $$\partial L/\partial w$$는 얼마인가요?
4. 업데이트 이후 Weight는 얼마인가요?
5. 업데이트 이후 $$\hat V(A),\hat V(B),\hat V(C)$$는 각각 얼마인가요?
6. B와 C의 Value도 변경되었나요? 그 이유는 무엇인가요?
7. 기존 Table 방식으로 계산한 $$V(A)=32$$와 동일한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(15\times2=30\)입니다.<br>2. \(50-30=20\)입니다.<br>3. \(-(50-30)\times2=-40\)입니다.<br>4. \(15-0.1\times(-40)=19\)입니다.<br>5. \(19\times2=38\), \(19\times3=57\), \(19\times4=76\)입니다.<br>6. 네. 세 상태 모두 동일한 Weight를 사용합니다.<br>7. 아니요. Table에서는 32가 되었고 신경망에서는 38이 되었습니다.</div>

| State | Table 업데이트 전 | Table 업데이트 후 | 신경망 업데이트 전 | 신경망 업데이트 후 |
|---|---:|---:|---:|---:|
| A | 30 | 32 | 30 | 38 |
| B | 50 | 50 | 45 | 57 |
| C | 70 | 70 | 60 | 76 |

B와 C의 값까지 변경되는 이유는 Chapter 11에서 공부했던 파라미터 공유로 설명할 수 있습니다. 그런데 A에서의 TD Error도 20이고 Learning Rate도 0.1인데, 왜 한쪽은 2만큼 증가하고 다른 쪽은 8만큼 증가했을까요?

## 12-13. 입력값의 크기가 학습에 미치는 영향

앞으로 TD Error를 $$\delta=T-\hat V(s)$$로 표시하겠습니다. 앞에서 Huber Loss의 구간을 구분할 때도 $$\delta$$를 사용했지만 여기서는 의미가 다릅니다.

Weight를 업데이트하면 $$w_{\mathrm{new}}=w+\alpha\delta x$$입니다. 변경된 Weight에 동일한 입력을 다시 넣어 보겠습니다.

$$
\begin{aligned}
\hat V_{\mathrm{new}}(s)
&=w_{\mathrm{new}}x\\
&=(w+\alpha\delta x)x\\
&=\hat V(s)+\alpha\delta x^2
\end{aligned}
$$

입력값 $$x$$가 두 번 곱해졌습니다. 첫 번째는 Weight의 Gradient를 계산할 때이고, 두 번째는 변경된 Weight로 Value를 계산할 때입니다.

| 구분 | Value 변화량 | 앞선 문제에 대입한 결과 |
|---|---|---:|
| Table | $$\alpha\delta$$ | $$0.1\times20=2$$ |
| 신경망 $$\hat V=wx$$ | $$\alpha\delta x^2$$ | $$0.1\times20\times2^2=8$$ |

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Table은 Value에 2를 더합니다. 신경망은 Weight를 4만큼 늘리고 입력 2를 곱하므로 Value가 8만큼 늘어납니다." width="640" height="204" viewBox="0 0 640 204" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Table과 신경망에서 한 번의 업데이트가 미치는 영향</title>
<desc>Table은 Value에 2를 더합니다. 신경망은 Weight를 4만큼 늘리고 입력 2를 곱하므로 Value가 8만큼 늘어납니다.</desc>
<rect width="640" height="204" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<path d="M155 93H171Q180 93 180 84V55Q180 46 189 46H207" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M202 42l5 4 -5 4" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M155 111H171Q180 111 180 120V149Q180 158 189 158H207" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M202 154l5 4 -5 4" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M405 46H457" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M452 42l5 4 -5 4" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M405 158H457" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M452 154l5 4 -5 4" fill="none" stroke="#8d9296" stroke-width="1.2" stroke-linecap="round" stroke-linejoin="round"/>
<text x="432" y="146" fill="#2768a5" font-weight="600" font-size="14">× 2</text>
<rect x="10" y="66" width="145" height="72" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="82.5" y="96.5" fill="#203951" font-weight="650" font-size="15">TD Error = 20</text>
<text x="82.5" y="117.5" fill="#203951" font-weight="500" font-size="15">α = 0.1</text>
<rect x="210" y="12" width="195" height="68" rx="15" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="307.5" y="40.5" fill="#1b4c82" font-weight="650" font-size="15">Table</text>
<text x="307.5" y="61.5" fill="#1b4c82" font-weight="500" font-size="15">ΔV = 0.1 × 20</text>
<rect x="210" y="124" width="195" height="68" rx="15" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="307.5" y="152.5" fill="#1b4c82" font-weight="650" font-size="15">신경망   x = 2</text>
<text x="307.5" y="173.5" fill="#1b4c82" font-weight="500" font-size="15">Δw = 0.1 × 20 × 2</text>
<rect x="460" y="12" width="170" height="68" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="545" y="40.5" fill="#203951" font-weight="650" font-size="15">V(A)   30 → 32</text>
<text x="545" y="61.5" fill="#203951" font-weight="500" font-size="15">변화량   +2</text>
<rect x="460" y="124" width="170" height="68" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="545" y="152.5" fill="#203951" font-weight="650" font-size="15">V(A)   30 → 38</text>
<text x="545" y="173.5" fill="#203951" font-weight="500" font-size="15">변화량   +8</text>
</g>
</svg>
</div>

그림에서 신경망의 Weight는 15에서 19로 4만큼 증가합니다. 같은 입력 $$x=2$$를 다시 넣으면 출력은 $$4\times2=8$$만큼 증가합니다.

그렇다면 현재 출력값이 동일하더라도 입력값의 크기가 다르면 학습 결과가 달라질까요?

### 이해도 확인 95

이번에는 서로 다른 신경망 A와 B를 비교하겠습니다. 두 신경망 모두 $$\hat V=wx$$를 사용하며 TD Target은 50, Learning Rate는 0.1입니다.

| 신경망 | 입력 $$x$$ | Weight $$w$$ | 현재 Value |
|---|---:|---:|---:|
| A | 2 | 15 | 30 |
| B | 10 | 3 | 30 |

1. A와 B의 TD Error는 각각 얼마인가요?
2. 각 Weight의 Gradient는 얼마인가요?
3. 업데이트 이후 각각의 Weight는 얼마인가요?
4. 동일한 입력을 다시 넣으면 각각의 Value는 얼마인가요?
5. 두 신경망 모두 Loss가 감소했나요?
6. B의 Value 변화량을 A와 동일하게 만들려면 B의 Learning Rate를 얼마로 설정해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 신경망 모두 20입니다.<br>2. A는 \(-20\times2=-40\), B는 \(-20\times10=-200\)입니다.<br>3. A는 \(15+4=19\), B는 \(3+20=23\)입니다.<br>4. A는 38이고 B는 230입니다.<br>5. A의 Loss는 200에서 72로 감소했지만 B는 200에서 16,200으로 증가했습니다.<br>6. \(\alpha_B\times20\times10^2=8\)이므로 \(\alpha_B=0.004\)입니다.</div>

B의 경우 목표값이 50인데 한 번에 230까지 이동했습니다. Gradient의 부호가 잘못된 것일까요? 현재 예측값은 30이므로 Weight를 증가시키는 방향은 맞습니다. 문제는 한 번에 이동한 크기입니다.

Learning Rate를 0.02로 줄여 보겠습니다. 첫 번째 업데이트 결과는 $$w=3+0.02\times20\times10=7$$이고, Value는 70입니다.

### 이해도 확인 96

$$x=10$$, $$T=50$$, $$\alpha=0.02$$를 계속 유지하겠습니다.

| 업데이트 횟수 | Weight | Value | Loss |
|---:|---:|---:|---:|
| 0 | 3 | 30 | 200 |
| 1 | 7 | 70 | 200 |

1. 두 번째 업데이트 이후 Weight, Value, Loss는 각각 얼마인가요?
2. 세 번째 업데이트 이후에는 어떻게 되나요?
3. 이 상태에서 학습을 계속하면 어떻게 될까요?
4. Learning Rate를 0.02보다 크게 설정하면 어떻게 될까요?
5. 수렴하기 위한 Learning Rate의 범위는 어떻게 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. TD Error가 \(50-70=-20\)으로 바뀝니다. Weight는 \(7-4=3\), Value는 30, Loss는 200입니다.<br>2. 다시 Weight는 7, Value는 70, Loss는 200입니다.<br>3. 30과 70 사이를 계속 진동합니다.<br>4. 이 초기값에서는 진동하며 발산합니다.<br>5. \(0\lt\alpha\lt0.02\)입니다.</div>

앞에서 Weight와 최적 Weight 사이의 거리를 사용했던 것처럼 이번에는 목표값과 Value의 차이를 $$e_t=T-\hat V_t$$라고 하겠습니다.

$$
\begin{aligned}
e_{t+1}&=T-(\hat V_t+\alpha e_tx^2)\\
&=(1-\alpha x^2)e_t
\end{aligned}
$$

따라서 입력과 Target이 고정된 이 예제에서 $$x\ne0$$이면 수렴 조건은 $$\lvert1-\alpha x^2\rvert\lt 1$$, 즉 $$0\lt \alpha\lt 2/x^2$$입니다. $$x=10$$을 대입하면 경계값이 0.02가 됩니다.

## 12-14. 입력 특성이 여러 개인 경우

모바일 로봇의 Observation으로 경로에서 벗어난 거리와 목표 지점까지 남은 거리를 함께 사용한다고 가정하겠습니다.

| 입력 | 의미 | 현재 값 | Weight | $$w_ix_i$$ |
|---|---|---:|---:|---:|
| $$x_1$$ | Cross Track Error | 0.1 m | 10 | 1 |
| $$x_2$$ | Goal Distance | 100 m | 0.29 | 29 |

현재 Value는 $$\hat V=w_1x_1+w_2x_2=30$$입니다. TD Target이 50이면 TD Error는 20입니다. 동일한 Loss를 각각의 Weight에 대해 편미분해 보겠습니다.

$$
\begin{aligned}
\frac{\partial L}{\partial w_1}&=-\delta x_1=-20\times0.1=-2\\
\frac{\partial L}{\partial w_2}&=-\delta x_2=-20\times100=-2{,}000
\end{aligned}
$$

두 Gradient의 크기는 1,000배 차이가 납니다. 그렇다면 두 Weight의 변경이 Value에 미치는 영향도 1,000배 차이가 날까요?

### 이해도 확인 97

현재 $$w_1=10$$, $$w_2=0.29$$이고 Learning Rate는 $$\alpha=0.0001$$입니다.

1. 업데이트 이후 $$w_1$$은 얼마인가요?
2. 업데이트 이후 $$w_2$$는 얼마인가요?
3. $$w_1$$의 변화에 의한 Value 변화량 $$\Delta V_1$$은 얼마인가요?
4. $$w_2$$의 변화에 의한 Value 변화량 $$\Delta V_2$$는 얼마인가요?
5. 두 변화량은 몇 배 차이가 나나요?
6. 이 결과를 보고 Goal Distance가 CTE보다 그만큼 중요하다고 판단할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(10-0.0001\times(-2)=10.0002\)입니다.<br>2. \(0.29-0.0001\times(-2000)=0.49\)입니다.<br>3. \(\Delta V_1=0.0002\times0.1=0.00002\)입니다.<br>4. \(\Delta V_2=0.2\times100=20\)입니다.<br>5. \(20/0.00002=1{,}000{,}000\)배입니다.<br>6. 아니요. 입력값 자체의 크기가 달라서 발생한 차이입니다.</div>

Weight의 변화량은 1,000배 차이가 납니다. 그런데 Value의 변화량을 구할 때는 각각의 입력값을 한 번 더 곱해야 합니다.

$$
\Delta V_i=\Delta w_i x_i=\alpha\delta x_i^2
$$

만약 Goal Distance의 단위만 m에서 cm로 바꾼다면 100이 10,000이 됩니다. 로봇의 위치도 목적지도 그대로입니다. 입력의 단위를 바꿨다는 이유로 목표 지점까지의 거리가 더 중요한 정보가 된 것은 아닙니다.

## 12-15. 입력 데이터 정규화 (Normalization)

앞선 문제에서 Goal Distance를 100으로 나누어 보겠습니다. 입력이 100에서 1로 변경되었으므로 기존과 동일한 Value를 출력하도록 $$w_2$$도 0.29에서 29로 변경하겠습니다.

| 구분 | CTE | Goal Distance | 현재 Value |
|---|---|---|---:|
| 변경 전 | $$10\times0.1$$ | $$0.29\times100$$ | 30 |
| 변경 후 | $$10\times0.1$$ | $$29\times1$$ | 30 |

### 이해도 확인 98

$$x_1=0.1$$, $$x_2=1.0$$, $$w_1=10$$, $$w_2=29$$입니다. TD Target은 50이고 이번에는 Learning Rate를 0.1로 설정하겠습니다.

1. 현재 Value는 얼마인가요?
2. 두 Weight의 Gradient는 각각 얼마인가요?
3. 업데이트 이후 두 Weight는 각각 얼마인가요?
4. 각각의 Weight가 변경되면서 발생한 Value 변화량은 얼마인가요?
5. 기존에는 100만 배 차이가 났습니다. 지금은 몇 배 차이가 나나요?
6. 정규화를 적용하면 두 입력의 중요도가 동일해지는 것일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(10\times0.1+29\times1=30\)입니다.<br>2. \(-2,-20\)입니다.<br>3. \(w_1=10.2\), \(w_2=31\)입니다.<br>4. \(\Delta V_1=0.2\times0.1=0.02\), \(\Delta V_2=2\times1=2\)입니다.<br>5. \(2/0.02=100\)배입니다.<br>6. 아니요. 입력의 수치 범위를 조정했습니다. 어떤 정보가 예측에 유용한지는 학습 데이터와 목표에 따라 달라집니다.</div>

| 비교 항목 | 정규화 전 | 정규화 후 |
|---|---:|---:|
| 입력값의 크기 차이 | 1,000배 | 10배 |
| Gradient의 크기 차이 | 1,000배 | 10배 |
| 각 Weight 변경에 따른 Value 변화량의 비율 | 1,000,000배 | 100배 |

두 문제에서 Learning Rate도 변경했습니다. 그런데 같은 문제 안에서 두 변화량의 비율을 계산하면 공통으로 곱해진 $$\alpha$$와 $$\delta$$가 약분됩니다. 이 비율이 바뀐 이유는 두 입력값의 비율이 바뀌었기 때문입니다.

## 12-16. 정규화 방법

앞에서는 Goal Distance를 100으로 나누었습니다. 그런데 CTE는 음수가 될 수 있고, Heading Error는 $$-\pi$$부터 $$\pi$$까지의 값을 가집니다. 이러한 입력을 동일한 범위로 변경하려면 어떻게 해야 할까요?

입력의 최솟값과 최댓값을 알고 있다면 Min-Max Normalization을 사용할 수 있습니다.

| 변경하려는 범위 | 계산 방법 |
|---|---|
| $$[0,1]$$ | $$x'=\dfrac{x-x_{\min}}{x_{\max}-x_{\min}}$$ |
| $$[-1,1]$$ | $$x'=2\dfrac{x-x_{\min}}{x_{\max}-x_{\min}}-1$$ |

예를 들어 선속도의 범위가 0~2 m/s이고 현재 선속도가 1.5 m/s라면 $$[0,1]$$로 변환한 결과는 0.75입니다. 이 값을 2배 한 후 1을 빼면 $$[-1,1]$$에서의 값은 0.5입니다.

### 이해도 확인 99

다음 Observation을 모두 $$[-1,1]$$로 정규화하겠습니다.

| Observation | 최솟값 | 최댓값 | 현재 값 |
|---|---:|---:|---:|
| CTE | -2 | 2 | -0.4 |
| Heading Error | $$-\pi$$ | $$\pi$$ | $$\pi/2$$ |
| Linear Velocity | 0 | 2 | 1.5 |
| Angular Velocity | -1 | 1 | -0.3 |
| Goal Distance | 0 | 100 | 30 |

1. CTE의 정규화 결과는 얼마인가요?
2. Heading Error는 얼마인가요?
3. Linear Velocity는 얼마인가요?
4. Angular Velocity는 얼마인가요?
5. Goal Distance는 얼마인가요?
6. 실제 주행 중 Goal Distance가 150 m로 입력되면 정규화 결과는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(2(1.6/4)-1=-0.2\)입니다.<br>2. \((\pi/2)/\pi=0.5\)입니다.<br>3. \(2(1.5/2)-1=0.5\)입니다.<br>4. 기존 범위가 이미 \([-1,1]\)이므로 \(-0.3\)입니다.<br>5. \(2(30/100)-1=-0.4\)입니다.<br>6. \(2(150/100)-1=2\)입니다.</div>

마지막 결과는 2입니다. 분명히 $$[-1,1]$$로 정규화했는데 1보다 큰 숫자가 나왔습니다. 처음에 가정한 최댓값 100을 실제 입력이 초과했기 때문입니다.

## 12-17. Clipping

정규화한 결과가 1보다 크면 1로, -1보다 작으면 -1로 제한해 보겠습니다. 이러한 연산을 Clipping이라고 합니다.

Goal Distance가 $$d$$일 때 $$d'=2d/100-1$$을 계산한 후, 신경망에는 $$d_{\mathrm{input}}=\operatorname{clip}(d',-1,1)$$을 전달합니다.

| Goal Distance | 정규화 결과 | Clipping 이후 |
|---:|---:|---:|
| 0 m | -1.0 | -1.0 |
| 25 m | -0.5 | -0.5 |
| 50 m | 0.0 | 0.0 |
| 75 m | 0.5 | 0.5 |
| 100 m | 1.0 | 1.0 |
| 150 m | 2.0 | 1.0 |
| 300 m | 5.0 | 1.0 |

### 이해도 확인 100

1. Goal Distance가 100 m인 상황과 300 m인 상황을 현재 신경망이 해당 입력만으로 구분할 수 있을까요?
2. Clipping을 적용하면 어떤 정보가 손실되나요?
3. 목표 지점으로부터 10 m 이내에 들어왔을 때만 감속하면 된다면 100 m와 300 m를 구분하지 못하는 것이 문제가 될까요?
4. 남은 주행 거리와 배터리 잔량을 고려하여 행동을 결정해야 한다면 어떨까요?
5. 그렇다면 Clipping의 범위는 무엇을 기준으로 설정해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 경우 모두 1이므로 구분할 수 없습니다.<br>2. 범위를 얼마나 벗어났는지에 대한 정보가 손실됩니다.<br>3. 10 m 이내의 감속 여부만 판단한다면 두 경우를 구분할 필요가 없습니다.<br>4. 문제가 될 수 있습니다. 배터리 잔량이 같더라도 남은 거리에 따라 행동이 달라질 수 있습니다.<br>5. 현재 시스템에서 행동을 결정하기 위해 어느 구간까지 구분해야 하는지를 기준으로 정합니다.</div>

같은 로봇의 동일한 센서 데이터라도 어디에 사용할 것인지에 따라 필요한 범위가 달라질 수 있습니다.

## 12-18. Standardization (표준화)

선속도나 각속도는 로봇의 사양을 이용하여 범위를 정할 수 있습니다. 그런데 학습을 시작하기 전에 모든 입력의 최솟값과 최댓값을 알 수 있을까요?

이번에는 데이터의 평균 $$\mu$$와 표준편차 $$\sigma$$를 사용하겠습니다. 표준화한 값 $$x'=(x-\mu)/\sigma$$는 현재 값이 평균에서 표준편차의 몇 배만큼 떨어져 있는지를 나타냅니다.

예를 들어 CTE의 평균이 0 m이고 표준편차가 0.2 m일 때 현재 CTE가 -0.4 m라면, 평균보다 표준편차의 2배만큼 작은 값이므로 결과는 -2입니다.

### 이해도 확인 101

| Observation | 평균 $$\mu$$ | 표준편차 $$\sigma$$ | 현재 값 |
|---|---:|---:|---:|
| CTE | 0 | 0.2 | -0.4 |
| Linear Velocity | 0.8 | 0.4 | 1.2 |
| Angular Velocity | 0 | 0.5 | -0.25 |
| Goal Distance | 50 | 20 | 150 |

1. CTE의 표준화 결과는 얼마인가요?
2. Linear Velocity는 얼마인가요?
3. Angular Velocity는 얼마인가요?
4. Goal Distance는 얼마인가요?
5. 표준화하면 모든 데이터가 $$[-1,1]$$ 범위에 들어오나요?
6. 특정 입력의 표준편차가 0이라면 어떤 문제가 발생할까요?
7. 표준화와 Clipping을 함께 사용할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(-0.4/0.2=-2\)입니다.<br>2. \((1.2-0.8)/0.4=1\)입니다.<br>3. \(-0.25/0.5=-0.5\)입니다.<br>4. \((150-50)/20=5\)입니다.<br>5. 아니요. 표준화 결과에는 정해진 상한과 하한이 없습니다.<br>6. 분모가 0이 됩니다. 부동소수점 연산에서 \(0/0\)은 NaN이 될 수 있고, 0이 아닌 값을 0으로 나누면 무한대가 나올 수 있습니다.<br>7. 네. 표준화한 값을 필요한 범위로 제한할 수 있습니다.</div>

예를 들어 로봇이 정지한 상태에서 처음 100개의 데이터를 수집했다면 선속도의 평균과 표준편차가 모두 0일 수 있습니다. 101번째에도 정지해 있다면 $$0/0$$이 되고, 주행을 시작했다면 0이 아닌 선속도를 0으로 나누게 됩니다.

이를 방지하기 위해 분산에 작은 양수 $$\epsilon$$을 더하여 $$x'=(x-\mu)/\sqrt{\sigma^2+\epsilon}$$과 같이 계산할 수 있습니다. 다만 분모가 매우 작으면 새로운 입력의 표준화 결과가 상당히 커질 수 있습니다. 앞에서 공부한 Clipping을 함께 사용하는 이유 중 하나입니다.

## 12-19. 강화학습에서의 입력 데이터 표준화

그렇다면 평균과 표준편차는 언제 계산해야 할까요?

지도학습에서는 학습을 시작하기 전에 준비된 학습 데이터로 평균과 표준편차를 계산할 수 있습니다. 그런데 강화학습에서는 현재 Policy로 행동을 수행하면서 새로운 경험을 수집합니다.

예를 들어 학습 초기에는 로봇이 기준 경로에서 자주 벗어나지만, 학습이 진행되면서 경로를 잘 추종하게 되었다고 가정하겠습니다. 처음에 수집한 CTE와 나중에 수집한 CTE는 같은 분포를 가질까요?

로봇이 주행하는 환경이 동일하더라도 Policy가 변경되면 방문하는 상태가 달라질 수 있습니다. 세 가지 방법을 생각해 보겠습니다.

| 방법 | 평균과 표준편차를 계산하는 시점 |
|---|---|
| A | 처음 수집한 Observation 1,000개로 계산하고 이후 고정 |
| B | 새로운 Observation을 수집할 때마다 기존 통계에 반영 |
| C | 학습할 때마다 현재 Mini-batch에 포함된 데이터만 사용 |

### 이해도 확인 102

1. 학습하면서 Observation의 분포가 달라지는 상황에서 세 가지 방법 중 어느 방법을 사용하면 좋을까요?
2. 방법 A에는 어떤 문제가 있을까요?
3. 방법 C를 사용하면 동일한 Observation을 입력하더라도 표준화된 값이 달라질 수 있을까요?
4. 학습을 완료한 후 실제 로봇에 배포할 때도 평균과 표준편차를 계속 업데이트해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 여기서는 새로운 경험을 누적하여 반영하는 B를 사용하겠습니다.<br>2. 초기 1,000개 이후에 발생한 분포 변화를 반영할 수 없습니다.<br>3. 네. 동일한 Observation이라도 함께 추출된 다른 Sample에 따라 평균과 표준편차가 달라집니다.<br>4. 학습한 Policy를 고정해 평가하거나 배포하는 이번 예제에서는 학습 시 저장한 통계도 함께 고정합니다.</div>

방법 C에서 현재 CTE가 0.2 m라고 가정하겠습니다. 첫 번째 Mini-batch의 평균이 0이고 표준편차가 0.1이면 표준화 결과는 2입니다. 두 번째 Mini-batch의 평균이 0.2이고 표준편차가 0.1이면 결과가 0이 됩니다.

동일한 위치에 있는 로봇이 다른 Sample과 함께 추출되었다는 이유로 서로 다른 값을 입력받게 됩니다.

## 12-20. Running Mean

방법 B를 사용하려고 합니다. 지금까지 Observation을 100만 개 수집했다면 새로운 Observation이 들어올 때마다 기존 100만 개의 데이터를 모두 더해서 평균을 다시 계산해야 할까요?

기존 데이터가 $$n$$개이고 평균이 $$\mu_{\mathrm{old}}$$라면 기존 데이터의 합은 $$n\mu_{\mathrm{old}}$$입니다. 새로 수집한 Batch가 $$m$$개이고 평균이 $$\mu_{\mathrm{batch}}$$라면 새 데이터의 합도 $$m\mu_{\mathrm{batch}}$$로 구할 수 있습니다.

$$
\mu_{\mathrm{new}}=\frac{n\mu_{\mathrm{old}}+m\mu_{\mathrm{batch}}}{n+m}
$$

### 이해도 확인 103

기존 CTE 데이터 900개의 평균은 0.4 m입니다. 이번에 새로 수집한 100개의 평균은 0.1 m입니다.

1. 전체 Sample 수는 몇 개인가요?
2. 전체 평균은 얼마인가요?
3. 두 평균을 더해서 2로 나눈 값 0.25를 사용하면 안 되는 이유는 무엇인가요?
4. 기존 데이터가 계속 누적되면 동일한 크기의 새 Batch가 전체 평균에 미치는 영향은 어떻게 될까요?
5. 학습이 진행되면서 Observation의 분포가 크게 달라지면 어떤 문제가 생길 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1,000개입니다.<br>2. \((900\times0.4+100\times0.1)/1000=0.37\) m입니다.<br>3. 평균 0.4를 만드는 데이터는 900개이고 평균 0.1을 만드는 데이터는 100개입니다.<br>4. 새로운 Batch의 비중이 점점 작아집니다.<br>5. 최근 분포가 달라져도 전체 평균에는 천천히 반영됩니다.</div>

전체 평균을 구하는 식을 조금 변형해 보겠습니다.

$$
\mu_{\mathrm{new}}=\mu_{\mathrm{old}}+
\frac{m}{n+m}(\mu_{\mathrm{batch}}-\mu_{\mathrm{old}})
$$

이번에는 새로운 평균과 기존 평균의 차이 중 $$100/1000=0.1$$만큼 반영했습니다. 기존 데이터가 9,900개라면 같은 100개를 수집하더라도 $$100/10000=0.01$$만큼만 반영합니다.

## 12-21. EMA (Exponential Moving Average)

그렇다면 기존 데이터가 얼마나 많이 누적되어 있든 새로운 Batch의 평균을 항상 10%씩 반영할 수 있을까요?

앞선 수식에서 $$m/(n+m)$$을 일정한 값 $$\beta$$로 변경해 보겠습니다.

$$
\begin{aligned}
\mu_{\mathrm{new}}
&=(1-\beta)\mu_{\mathrm{old}}+\beta\mu_{\mathrm{batch}}\\
&=\mu_{\mathrm{old}}+\beta(\mu_{\mathrm{batch}}-\mu_{\mathrm{old}})
\end{aligned}
$$

기존 평균이 0.4이고 새로운 Batch의 평균이 0.1이라면 $$\beta=0.1$$일 때 $$0.9\times0.4+0.1\times0.1=0.37$$입니다. 앞에서 계산한 값과 동일합니다.

평균이 0.1인 데이터가 100개 더 들어오면 어떻게 될까요?

| 방법 | 첫 번째 업데이트 | 두 번째 업데이트 |
|---|---:|---:|
| Running Mean | 0.37 | $$(1000\times0.37+100\times0.1)/1100\approx0.3455$$ |
| EMA | 0.37 | $$0.9\times0.37+0.1\times0.1=0.343$$ |

첫 번째에는 새 Batch의 비중이 두 방법 모두 10%였습니다. 두 번째에는 Running Mean에서 약 9.09%가 되었고 EMA에서는 여전히 10%입니다.

### 이해도 확인 104

초기 평균이 $$\mu_0=100$$이고 $$\beta=0.2$$입니다. 이후 모든 Batch의 평균이 0이라고 가정하겠습니다.

1. 첫 번째 업데이트 이후 평균은 얼마인가요?
2. 두 번째 업데이트 이후 평균은 얼마인가요?
3. 세 번째 업데이트 이후 평균은 얼마인가요?
4. $$n$$번 업데이트한 이후의 평균을 수식으로 표현하면 어떻게 되나요?
5. $$\beta$$가 커질수록 새로운 데이터에 민감해질까요, 둔감해질까요?
6. $$\beta$$가 지나치게 크면 어떤 문제가 발생할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(0.8\times100=80\)입니다.<br>2. \(0.8\times80=64\)입니다.<br>3. \(0.8\times64=51.2\)입니다.<br>4. \(\mu_n=\mu_0(1-\beta)^n=100\times0.8^n\)입니다.<br>5. 새로운 Batch를 더 많이 반영하므로 민감해집니다.<br>6. Batch마다 잡음이 존재한다면 추정한 평균도 크게 흔들릴 수 있습니다.</div>

100이라는 초기값이 첫 번째에는 80만큼, 두 번째에는 64만큼, 세 번째에는 51.2만큼 남아 있습니다. 과거 데이터의 영향이 지수적으로 감소하므로 지수 이동 평균이라고 합니다.

## 12-22. Running Variance

평균을 업데이트하는 방법은 알았습니다. 표준화를 하려면 표준편차도 필요합니다. 그렇다면 분산도 각 Batch의 분산에 Sample 수를 곱한 후 전체 Sample 수로 나누면 될까요?

### 이해도 확인 105

Batch A에 $$[2,2,2,2]$$가 들어 있고 Batch B에 $$[8,8]$$이 들어 있습니다. 이번 Chapter에서는 분산을 계산할 때 편차 제곱의 합을 Sample 수로 나누겠습니다.

1. Batch A의 평균과 분산은 각각 얼마인가요?
2. Batch B의 평균과 분산은 각각 얼마인가요?
3. 전체 데이터 6개의 평균은 얼마인가요?
4. 전체 데이터 6개의 분산은 얼마인가요?
5. 두 Batch의 분산만 이용하여 전체 분산을 계산할 수 있을까요?
6. 원본 데이터를 저장하지 않고 다음 Batch와 합치려면 어떤 정보를 저장해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 평균은 2이고 분산은 0입니다.<br>2. 평균은 8이고 분산은 0입니다.<br>3. \((4\times2+2\times8)/6=4\)입니다.<br>4. \([4(2-4)^2+2(8-4)^2]/6=8\)입니다.<br>5. 아니요. 두 Batch의 분산은 모두 0이지만 전체 분산은 8입니다.<br>6. 각 Batch의 Sample 수, 평균, 분산이 필요합니다.</div>

각각의 분산이 모두 0인데 전체 분산은 왜 8이 되었을까요?

| 데이터 | 자기 Batch의 평균 | 자기 평균과의 차이 | 전체 평균과의 차이 | 전체 평균 기준 편차 제곱 |
|---|---:|---:|---:|---:|
| A의 2 | 2 | 0 | -2 | 4 |
| B의 8 | 8 | 0 | 4 | 16 |

A에 있는 2는 A의 평균으로부터는 전혀 떨어져 있지 않습니다. 그런데 전체 평균 4를 기준으로 보면 2만큼 떨어져 있습니다. B의 8도 마찬가지입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="2에 Sample 네 개와 8에 Sample 두 개가 모여 있습니다. 전체 평균 4에서 각각 2와 4만큼 떨어져 있습니다." width="640" height="188" viewBox="0 0 640 188" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>각 Batch의 평균과 전체 평균</title>
<desc>2에 Sample 네 개와 8에 Sample 두 개가 모여 있습니다. 전체 평균 4에서 각각 2와 4만큼 떨어져 있습니다.</desc>
<rect width="640" height="188" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<path d="M59 147L589 147" fill="none" stroke="#637587" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M65 147L65 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="65" y="173" fill="#637587" font-size="14" font-weight="500">0</text>
<path d="M129 147L129 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="129" y="173" fill="#637587" font-size="14" font-weight="500">1</text>
<path d="M193 147L193 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="193" y="173" fill="#637587" font-size="14" font-weight="500">2</text>
<path d="M257 147L257 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="257" y="173" fill="#637587" font-size="14" font-weight="500">3</text>
<path d="M321 147L321 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="321" y="173" fill="#637587" font-size="14" font-weight="500">4</text>
<path d="M385 147L385 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="385" y="173" fill="#637587" font-size="14" font-weight="500">5</text>
<path d="M449 147L449 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="449" y="173" fill="#637587" font-size="14" font-weight="500">6</text>
<path d="M513 147L513 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="513" y="173" fill="#637587" font-size="14" font-weight="500">7</text>
<path d="M577 147L577 152" fill="none" stroke="#637587" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="577" y="173" fill="#637587" font-size="14" font-weight="500">8</text>
<circle cx="193" cy="134" r="7.7" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="193" cy="118" r="7.7" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="193" cy="102" r="7.7" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="193" cy="86" r="7.7" fill="#2d689e" stroke="#fff" stroke-width="1.4"/>
<circle cx="577" cy="134" r="7.7" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<circle cx="577" cy="118" r="7.7" fill="#b35028" stroke="#fff" stroke-width="1.4"/>
<path d="M321 43L321 148" fill="none" stroke="#4f7a39" stroke-width="2" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="321" y="28" fill="#4f7a39" font-size="16" font-weight="700">전체 평균 4</text>
<path d="M315 66L193 66m5.12 -3.14L193 66l5.12 3.14" fill="none" stroke="#2d689e" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M327 66L577 66m-5.12 3.14L577 66l-5.12 -3.14" fill="none" stroke="#b35028" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"/>
<text x="254" y="56" fill="#2d689e" font-size="15" font-weight="500">거리 2</text>
<text x="453" y="56" fill="#b35028" font-size="15" font-weight="500">거리 4</text>
<text x="112" y="103" fill="#2d689e" font-size="16" font-weight="700">Batch A</text>
<text x="112" y="126" fill="#2d689e" font-size="15" font-weight="500">4개</text>
<text x="511" y="107" fill="#b35028" font-size="16" font-weight="700">Batch B</text>
<text x="511" y="130" fill="#b35028" font-size="15" font-weight="500">2개</text>
</g>
</svg>
</div>

만약 Sample 수와 평균만 저장한다면 어떨까요? $$[2,2,2,2]$$와 $$[1,1,3,3]$$은 모두 Sample 수가 4이고 평균이 2입니다. 그런데 첫 번째 분산은 0이고 두 번째 분산은 1입니다. 따라서 기존 Batch 안에서 얼마나 퍼져 있었는지도 함께 저장해야 합니다.

## 12-23. Running Variance 계산 방법

Batch A에 포함된 값 하나를 $$x$$라고 하겠습니다. 전체 평균 $$\mu$$와의 차이는 $$x-\mu=(x-\mu_A)+(\mu_A-\mu)$$로 나눌 수 있습니다.

양변을 제곱한 후 Batch A 전체에 대해 평균을 구하면 어떻게 될까요?

$$
\begin{aligned}
\frac{1}{n_A}\sum_{i\in A}(x_i-\mu)^2
&=\frac{1}{n_A}\sum_{i\in A}(x_i-\mu_A)^2\\
&\quad+2(\mu_A-\mu)\frac{1}{n_A}\sum_{i\in A}(x_i-\mu_A)\\
&\quad+(\mu_A-\mu)^2\\
&=\sigma_A^2+(\mu_A-\mu)^2
\end{aligned}
$$

자기 평균으로부터의 편차를 모두 더하면 0이므로 가운데 항이 사라집니다. 결국 Batch 내부의 분산에 해당 Batch의 평균과 전체 평균 사이의 거리 제곱을 더하면 됩니다.

동일하게 B까지 계산한 후 Sample 수에 따라 가중 평균하면 다음과 같습니다.

$$
\sigma^2=
\frac{n_A[\sigma_A^2+(\mu_A-\mu)^2]+n_B[\sigma_B^2+(\mu_B-\mu)^2]}{n_A+n_B}
$$

앞선 문제에서는 두 Batch 내부의 분산이 모두 0이었으므로 $$[4(0+4)+2(0+16)]/6=8$$입니다. 이번에는 내부 분산도 존재하는 경우를 계산해 보겠습니다.

### 이해도 확인 106

| 구분 | Sample 수 | 평균 | 분산 |
|---|---:|---:|---:|
| Batch A | 4 | 2 | 1 |
| Batch B | 2 | 8 | 4 |

1. 전체 평균 $$\mu$$는 얼마인가요?
2. $$\sigma_A^2+(\mu_A-\mu)^2$$은 얼마인가요?
3. $$\sigma_B^2+(\mu_B-\mu)^2$$은 얼마인가요?
4. 전체 분산은 얼마인가요?
5. 전체 표준편차는 얼마인가요?
6. 다음 Batch가 들어올 때까지 저장해야 하는 값은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((4\times2+2\times8)/6=4\)입니다.<br>2. \(1+(2-4)^2=5\)입니다.<br>3. \(4+(8-4)^2=20\)입니다.<br>4. \((4\times5+2\times20)/6=10\)입니다.<br>5. \(\sqrt{10}\approx3.162\)입니다.<br>6. \(n=6,\ \mu=4,\ \sigma^2=10\)입니다.</div>

다음에 새로운 Batch가 들어오면 방금 저장한 세 개의 값을 Batch A로 사용하고, 새로 들어온 데이터를 Batch B로 사용하면 됩니다.

## 12-24. 다차원 Observation의 정규화

지금까지는 CTE 하나만 사용했습니다. 이번에는 CTE, 선속도, 각속도를 동시에 사용해 보겠습니다.

| Sample | CTE (m) | Linear Velocity (m/s) | Angular Velocity (rad/s) |
|---:|---:|---:|---:|
| 1 | -0.2 | 0.4 | 0.1 |
| 2 | 0 | 0.8 | 0 |
| 3 | 0.2 | 1.2 | -0.1 |
| 평균 | 0 | 0.8 | 0 |

Observation의 Shape은 $$(3,3)$$입니다. 9개의 숫자를 전부 더해서 9로 나누면 될까요?

첫 번째 열은 거리이고 두 번째 열은 선속도이며 세 번째 열은 각속도입니다. 따라서 각 열을 독립적으로 계산합니다. Running Mean은 $$[0,0.8,0]$$이고 Shape은 $$(1,3)$$입니다. Running Variance도 $$(1,3)$$입니다. 세 가지 정보를 동시에 세 번 관측했으므로 Sample Count는 3입니다.

### 이해도 확인 107

Chapter 11에서 사용했던 Observation 60차원, Action 6차원인 로봇으로 돌아가겠습니다. 기존에 10,000개의 Observation을 수집했고 이번에 256개를 추가로 수집했습니다. 평균과 분산은 행 하나를 유지하여 표시하겠습니다.

1. 새로 수집한 Observation Batch의 Shape은 어떻게 되나요?
2. Running Mean의 Shape은 어떻게 되나요?
3. Running Variance의 Shape은 어떻게 되나요?
4. 새로운 Batch의 평균을 계산하면 Shape은 어떻게 되나요?
5. 업데이트 이후 Sample Count는 얼마인가요?
6. 새 Batch를 정규화하면 Shape은 어떻게 되나요?
7. 학습을 완료한 후 로봇에서 Observation 하나를 입력할 때도 저장한 통계를 사용할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((256,60)\)입니다.<br>2. \((1,60)\)입니다.<br>3. \((1,60)\)입니다.<br>4. 256개 행에 대해 열별 평균을 계산하므로 \((1,60)\)입니다.<br>5. 10,256입니다.<br>6. \((256,60)\)입니다.<br>7. 네. 각 입력 성분에 학습할 때 저장한 해당 열의 평균과 분산을 적용합니다.</div>

Action은 6차원인데 왜 66이 나오지 않았을까요? Chapter 11에서 66은 Critic에 State와 Action을 연결하여 입력했을 때의 차원입니다. 지금은 Observation 60개 성분에 대한 통계를 계산하고 있습니다.

### 이해도 확인 108

이번에는 PPO에서 Observation 60차원, Action 6차원인 로봇의 경험을 수집하고 있습니다.

| 항목 | 값 |
|---|---:|
| 기존에 수집한 경험 | 1,000,000개 |
| 이번에 수집한 경험 | 2,048개 |
| Mini-batch Size | 64 |

이번 경험으로 Running Mean과 Running Variance를 업데이트한 후 Mini-batch 단위로 학습하겠습니다.

1. 업데이트 이후 Sample Count는 얼마인가요?
2. 업데이트 이후 Running Mean의 Shape은 무엇인가요?
3. 이번에 수집한 경험 전체를 정규화하면 Shape은 무엇인가요? (Observation 기준)
4. 정규화된 데이터에서 하나의 Mini-batch를 추출하면 Shape은 무엇인가요?
5. 이번에 수집한 경험으로 총 몇 개의 Mini-batch를 구성할 수 있나요? (중복 없이)
6. Running Mean과 Running Variance를 유지하기 위해 기존 100만 개의 Observation을 모두 메모리에 저장하고 있어야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1,002,048개입니다.<br>2. \((1,60)\)입니다.<br>3. \((2048,60)\)입니다.<br>4. \((64,60)\)입니다.<br>5. \(2048/64=32\)개입니다.<br>6. 아니요. 이전까지의 Sample 수, 평균, 분산을 저장해 두면 됩니다.</div>

경험을 여러 Epoch에 걸쳐 학습하더라도 이번에 새로 수집한 Observation은 2,048개입니다. 같은 경험을 다시 학습할 때마다 Sample Count에 2,048을 더하면 동일한 관측을 중복해서 반영하게 됩니다.

그런데 지금까지 경사하강법을 계산할 때는 대부분 Sample을 한 개씩 사용했습니다. Mini-batch에 64개가 들어 있다면 Weight도 64번 업데이트할까요?

## 12-25. Batch Gradient Descent

계산을 위해 Sample을 세 개로 줄이겠습니다. 신경망은 $$\hat y_i=wx_i$$이고 각 Sample의 Loss는 $$L_i=\frac12(y_i-wx_i)^2$$입니다.

한 Batch 안에서 어떤 Sample은 Weight를 늘려야 오차가 줄고, 다른 Sample은 Weight를 줄여야 오차가 줄어든다면 어떻게 해야 할까요?

세 개의 Loss를 평균한 후 미분해 보겠습니다.

$$
\begin{aligned}
L_{\mathrm{batch}}&=\frac{L_1+L_2+L_3}{3}\\
\frac{\partial L_{\mathrm{batch}}}{\partial w}
&=\frac13\left(\frac{\partial L_1}{\partial w}
+\frac{\partial L_2}{\partial w}
+\frac{\partial L_3}{\partial w}\right)
\end{aligned}
$$

<strong>Loss의 평균을 미분한 결과와 각각의 Loss를 미분한 후 평균한 결과가 동일합니다.</strong> 이때 세 개의 Gradient는 모두 동일한 Weight에서 계산합니다.

### 이해도 확인 109

현재 $$w=2$$, $$\alpha=0.1$$입니다. 각 Sample의 Gradient는 $$\partial L_i/\partial w=-(y_i-wx_i)x_i$$입니다.

| Sample | 입력 $$x$$ | 목표값 $$y$$ | 예측값 $$\hat y$$ |
|---:|---:|---:|---:|
| 1 | 1 | 4 | 2 |
| 2 | 2 | 5 | 4 |
| 3 | 3 | 3 | 6 |

1. 각 Sample의 Loss는 얼마인가요?
2. 평균 Loss는 얼마인가요?
3. 각 Sample의 Weight에 대한 Gradient는 얼마인가요?
4. 평균 Gradient는 얼마인가요?
5. 업데이트 이후 Weight는 얼마인가요?
6. 첫 번째와 두 번째 Sample은 Weight를 증가시키는 방향인가요, 감소시키는 방향인가요?
7. 전체 Batch를 사용했을 때 Weight는 어느 방향으로 변경되나요? 그 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 순서대로 \(2,\frac12,\frac92\)입니다.<br>2. \((2+0.5+4.5)/3=7/3\)입니다.<br>3. \(-2\times1=-2\), \(-1\times2=-2\), \(-(-3)\times3=9\)입니다.<br>4. \((-2-2+9)/3=5/3\)입니다.<br>5. \(2-0.1\times5/3=11/6\approx1.8333\)입니다.<br>6. 두 Gradient가 모두 음수이므로 Weight를 증가시키는 방향입니다.<br>7. 감소합니다. 세 번째 Gradient의 크기가 앞선 두 Gradient의 크기를 더한 값보다 큽니다.</div>

세 개 중 두 개가 Weight를 증가시키는 방향인데도 실제 Weight는 감소했습니다. 각 Sample이 원하는 방향뿐만 아니라 Gradient의 크기까지 함께 반영되었기 때문입니다.

| Sample | 오차 $$y-\hat y$$ | Loss | Gradient | 개별적으로 업데이트할 경우 |
|---:|---:|---:|---:|---|
| 1 | 2 | 2 | -2 | 증가 |
| 2 | 1 | 0.5 | -2 | 증가 |
| 3 | -3 | 4.5 | 9 | 감소 |
| 평균 | 0 | $$7/3$$ | $$5/3$$ | 감소 |

여기서 오차의 평균은 0입니다. 그런데 Gradient의 평균은 $$5/3$$입니다. 각 오차에 서로 다른 입력값이 곱해졌기 때문입니다.

앞에서 구성한 32개의 Mini-batch도 동일합니다. Mini-batch 하나의 평균 Loss로 한 번씩 업데이트한다면 경험 2,048개를 한 번씩 사용하는 동안 총 32번 업데이트합니다.

## 12-26. Gradient가 서로 상쇄되는 경우

이번에는 두 Sample의 입력값을 동일하게 만들어 보겠습니다.

### 이해도 확인 110

현재 $$w=3$$, $$\alpha=0.1$$이고 앞에서 사용한 것과 동일하게 $$L_i=\frac12(y_i-wx_i)^2$$입니다.

| Sample | 입력 $$x$$ | 목표값 $$y$$ | 예측값 $$\hat y$$ |
|---:|---:|---:|---:|
| 1 | 1 | 5 | 3 |
| 2 | 1 | 1 | 3 |

1. 각 Sample의 Loss는 얼마인가요?
2. 평균 Loss는 얼마인가요?
3. 각 Sample의 Gradient는 얼마인가요?
4. 평균 Gradient는 얼마인가요?
5. 업데이트 이후 Weight는 얼마인가요?
6. 동일한 Batch로 학습을 계속하면 Weight가 변경될까요?
7. 그렇다면 현재 Weight는 잘못 학습된 것일까요? 이 Batch에서 최적의 Weight는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 Sample 모두 2입니다.<br>2. 평균 Loss도 2입니다.<br>3. 첫 번째는 \(-2\), 두 번째는 \(+2\)입니다.<br>4. \((-2+2)/2=0\)입니다.<br>5. \(3-0.1\times0=3\)입니다.<br>6. 같은 Batch에 일반적인 경사하강법을 반복하면 변경되지 않습니다.<br>7. 현재 \(w=3\)이 이 Batch의 평균 Loss를 최소화합니다.</div>

두 Sample 모두 틀렸고 Loss도 2인데 더 이상 학습되지 않습니다. 처음에 오차가 서로 상쇄되는 문제를 해결하기 위해 제곱을 사용했습니다. 그런데 이번에는 Gradient가 서로 상쇄되었습니다. 이것도 문제가 있는 것일까요?

직접 Weight를 변경해 보겠습니다.

| $$w$$ | 첫 번째 Loss | 두 번째 Loss | 평균 Loss |
|---:|---:|---:|---:|
| 1 | 8 | 0 | 4 |
| 2 | 4.5 | 0.5 | 2.5 |
| 3 | 2 | 2 | <strong>2</strong> |
| 4 | 0.5 | 4.5 | 2.5 |
| 5 | 0 | 8 | 4 |

첫 번째 Sample을 정확하게 맞히려면 $$w=5$$여야 하고, 두 번째 Sample을 정확하게 맞히려면 $$w=1$$이어야 합니다. 동일한 입력 1에 대해 신경망이 한 번은 5를, 한 번은 1을 출력할 수는 없습니다.

평균 Loss를 전개하면 $$L(w)=\frac14[(5-w)^2+(1-w)^2]=\frac12(w-3)^2+2$$입니다. $$w=3$$에서 Loss가 2보다 작아질 수 없다는 것을 확인할 수 있습니다.

그런데 두 목표값 5와 1의 평균을 구하면 얼마인가요? 방금 구한 최적 Weight와 동일한 3입니다. 우연히 일치한 것일까요?

## 12-27. MSE와 기댓값의 관계

이번에는 동일한 입력 $$x=1$$에 대해 목표값을 네 개 수집했다고 가정하겠습니다.

| Sample | 입력 $$x$$ | 목표값 $$y$$ | 예측값 $$\hat y$$ |
|---:|---:|---:|---|
| 1 | 1 | 5 | $$w$$ |
| 2 | 1 | 5 | $$w$$ |
| 3 | 1 | 5 | $$w$$ |
| 4 | 1 | 1 | $$w$$ |

앞에서와 같이 MSE의 절반을 Loss로 사용하겠습니다. Sample이 네 개이므로 $$L(w)=\frac18[3(5-w)^2+(1-w)^2]$$입니다.

### 이해도 확인 111

1. 네 개의 목표값의 평균은 얼마인가요?
2. $$L(w)$$를 $$w$$에 대해 미분하면 어떻게 되나요?
3. Gradient가 0이 되는 $$w$$는 얼마인가요?
4. 이 값은 1번에서 계산한 평균과 동일한가요?
5. 5가 나올 확률이 75%이고 1이 나올 확률이 25%라면 기댓값은 얼마인가요?
6. 강화학습에서 기댓값을 추정할 때 MSE를 사용하는 이유를 설명할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((5+5+5+1)/4=4\)입니다.<br>2. \([3(w-5)+(w-1)]/4=w-4\)입니다.<br>3. \(w=4\)입니다.<br>4. 네. 두 값 모두 4입니다.<br>5. \(0.75\times5+0.25\times1=4\)입니다.<br>6. 같은 입력에 대해 여러 Target이 관측될 때 평균 제곱 오차를 최소화하는 출력은 그 Target들의 평균입니다. 확률분포에 대해 계산하면 조건부 기댓값이 됩니다.</div>

Sample이 $$N$$개라면 어떻게 될까요? 동일한 입력에 대한 예측값을 $$w$$라고 하겠습니다.

$$
\begin{aligned}
L(w)&=\frac{1}{2N}\sum_{i=1}^{N}(y_i-w)^2\\
\frac{dL}{dw}&=\frac1N\sum_{i=1}^{N}(w-y_i)
=w-\frac1N\sum_{i=1}^{N}y_i
\end{aligned}
$$

Gradient가 0이 되는 지점은 $$w=\frac1N\sum_i y_i$$입니다. 이번 예제에서 4라는 목표값은 단 한 번도 관측되지 않았습니다. 그럼에도 신경망은 4를 출력할 때 평균 제곱 오차가 가장 작습니다.

Chapter 5에서 공부한 행동 가치 함수도 다시 생각해 보겠습니다. $$Q_\pi(s,a)=\mathbb E_\pi[G_t\mid S_t=s,A_t=a]$$입니다. 같은 상태에서 같은 행동을 선택하더라도 그 이후에 어떤 일이 발생하는지에 따라 Return이 달라질 수 있습니다.

Return을 직접 Target으로 사용하면 그 Return의 평균을 추정합니다. TD Learning에서는 이번에 계산한 TD Target을 고정하고 그 값에 가까워지도록 학습합니다. 이때 한 번 계산한 TD Target과 실제 Return의 기댓값이 항상 일치하는 것은 아닙니다.

## 12-28. MAE를 사용하면 어떻게 될까?

앞에서 사용했던 데이터 $$Y=[5,5,5,1]$$을 그대로 사용하겠습니다. 이번에는 Loss Function만 MAE로 변경하겠습니다.

$$
L(w)=\frac14\left(3\lvert5-w\rvert+\lvert1-w\rvert\right)
$$

### 이해도 확인 112

1. $$w=1$$일 때 MAE는 얼마인가요?
2. $$w=3$$일 때 MAE는 얼마인가요?
3. $$w=4$$일 때 MAE는 얼마인가요?
4. $$w=5$$일 때 MAE는 얼마인가요?
5. MAE를 최소화하는 Weight는 얼마인가요?
6. MSE를 최소화하는 Weight와 동일한가요?
7. MAE를 최소화하는 값은 데이터의 평균과 중앙값 중 어느 쪽인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((4+4+4+0)/4=3\)입니다.<br>2. \((2+2+2+2)/4=2\)입니다.<br>3. \((1+1+1+3)/4=1.5\)입니다.<br>4. \((0+0+0+4)/4=1\)입니다.<br>5. \(w=5\)입니다.<br>6. 아니요. MSE에서는 \(w=4\)였습니다.<br>7. 중앙값입니다.</div>

| $$w$$ | MAE |
|---:|---:|
| 1 | 3 |
| 3 | 2 |
| 4 | 1.5 |
| 5 | <strong>1</strong> |

여기서 최솟값은 1이고, 최솟값을 만드는 Weight는 <strong>$$\boldsymbol{w=5}$$</strong>입니다.

기존 데이터를 오름차순으로 정렬하면 $$Y=[1,5,5,5]$$입니다. 평균은 $$(1+5+5+5)/4=4$$이고 중앙값은 $$(5+5)/2=5$$입니다.

| Loss Function | 최적 출력값 | 통계적 의미 |
|---|---:|---|
| MSE | 4 | 평균(Mean) |
| MAE | 5 | 중앙값(Median) |

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="목표값이 5, 5, 5, 1일 때 MSE는 w가 4일 때 3으로 가장 작고 MAE는 w가 5일 때 1로 가장 작습니다." width="640" height="261" viewBox="0 0 640 261" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>같은 네 목표값을 MSE와 MAE로 학습한 결과</title>
<desc>목표값이 5, 5, 5, 1일 때 MSE는 w가 4일 때 3으로 가장 작고 MAE는 w가 5일 때 1로 가장 작습니다.</desc>
<rect width="640" height="261" fill="#fff" rx="10"/>
<g style="font-family:'Lato','Noto Sans CJK KR','Noto Sans KR','Apple SD Gothic Neo','Malgun Gothic',sans-serif;letter-spacing:0" text-anchor="middle">
<text x="166" y="25" fill="#2768a5" font-weight="700" font-size="17">MSE</text>
<path d="M46 221h240" fill="none" stroke="#617589" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="27" y="226" fill="#617589" font-weight="500" font-size="13">0</text>
<path d="M46 173h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="27" y="178" fill="#617589" font-weight="500" font-size="13">4</text>
<path d="M46 125h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="27" y="130" fill="#617589" font-weight="500" font-size="13">8</text>
<path d="M46 77h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="27" y="82" fill="#617589" font-weight="500" font-size="13">12</text>
<text x="46" y="242" fill="#203951" font-weight="500" font-size="13">1</text>
<text x="94" y="242" fill="#203951" font-weight="500" font-size="13">2</text>
<text x="142" y="242" fill="#203951" font-weight="500" font-size="13">3</text>
<text x="190" y="242" fill="#203951" font-weight="500" font-size="13">4</text>
<path d="M190 185V221" fill="none" stroke="#2768a5" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="238" y="242" fill="#203951" font-weight="500" font-size="13">5</text>
<text x="286" y="242" fill="#203951" font-weight="500" font-size="13">6</text>
<path d="M46 77L49 81.45L52 85.81L55 90.08L58 94.25L61 98.33L64 102.31L67 106.2L70 110L73 113.7L76 117.31L79 120.83L82 124.25L85 127.58L88 130.81L91 133.95L94 137L97 139.95L100 142.81L103 145.58L106 148.25L109 150.83L112 153.31L115 155.7L118 158L121 160.2L124 162.31L127 164.33L130 166.25L133 168.08L136 169.81L139 171.45L142 173L145 174.45L148 175.81L151 177.08L154 178.25L157 179.33L160 180.31L163 181.2L166 182L169 182.7L172 183.31L175 183.83L178 184.25L181 184.58L184 184.81L187 184.95L190 185L193 184.95L196 184.81L199 184.58L202 184.25L205 183.83L208 183.31L211 182.7L214 182L217 181.2L220 180.31L223 179.33L226 178.25L229 177.08L232 175.81L235 174.45L238 173L241 171.45L244 169.81L247 168.08L250 166.25L253 164.33L256 162.31L259 160.2L262 158L265 155.7L268 153.31L271 150.83L274 148.25L277 145.58L280 142.81L283 139.95L286 137" fill="none" stroke="#2768a5" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="190" cy="185" r="5" fill="#2768a5" stroke="white" stroke-width="1.5"/>
<text x="166" y="56" fill="#2768a5" font-weight="650" font-size="15">평균   w = 4</text>
<text x="307" y="242" fill="#203951" font-weight="500" font-size="14">w</text>
<text x="486" y="25" fill="#4d7c36" font-weight="700" font-size="17">MAE</text>
<path d="M366 221h240" fill="none" stroke="#617589" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="347" y="226" fill="#617589" font-weight="500" font-size="13">0</text>
<path d="M366 173h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="347" y="178" fill="#617589" font-weight="500" font-size="13">1</text>
<path d="M366 125h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="347" y="130" fill="#617589" font-weight="500" font-size="13">2</text>
<path d="M366 77h240" fill="none" stroke="#dbe6ef" stroke-width="1" stroke-linecap="round" stroke-linejoin="round"/>
<text x="347" y="82" fill="#617589" font-weight="500" font-size="13">3</text>
<text x="366" y="242" fill="#203951" font-weight="500" font-size="13">1</text>
<text x="414" y="242" fill="#203951" font-weight="500" font-size="13">2</text>
<text x="462" y="242" fill="#203951" font-weight="500" font-size="13">3</text>
<text x="510" y="242" fill="#203951" font-weight="500" font-size="13">4</text>
<text x="558" y="242" fill="#203951" font-weight="500" font-size="13">5</text>
<path d="M558 173V221" fill="none" stroke="#4d7c36" stroke-width="1.3" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="4 4"/>
<text x="606" y="242" fill="#203951" font-weight="500" font-size="13">6</text>
<path d="M366 77L369 78.5L372 80L375 81.5L378 83L381 84.5L384 86L387 87.5L390 89L393 90.5L396 92L399 93.5L402 95L405 96.5L408 98L411 99.5L414 101L417 102.5L420 104L423 105.5L426 107L429 108.5L432 110L435 111.5L438 113L441 114.5L444 116L447 117.5L450 119L453 120.5L456 122L459 123.5L462 125L465 126.5L468 128L471 129.5L474 131L477 132.5L480 134L483 135.5L486 137L489 138.5L492 140L495 141.5L498 143L501 144.5L504 146L507 147.5L510 149L513 150.5L516 152L519 153.5L522 155L525 156.5L528 158L531 159.5L534 161L537 162.5L540 164L543 165.5L546 167L549 168.5L552 170L555 171.5L558 173L561 170L564 167L567 164L570 161L573 158L576 155L579 152L582 149L585 146L588 143L591 140L594 137L597 134L600 131L603 128L606 125" fill="none" stroke="#4d7c36" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="558" cy="173" r="5" fill="#4d7c36" stroke="white" stroke-width="1.5"/>
<text x="486" y="56" fill="#4d7c36" font-weight="650" font-size="15">중앙값   w = 5</text>
<text x="627" y="242" fill="#203951" font-weight="500" font-size="14">w</text>
</g>
</svg>
</div>

왼쪽 그래프는 계수 $$1/2$$를 붙이기 전의 MSE입니다. $$w=4$$에서 MSE는 $$3$$이고 오른쪽 그래프에서 $$w=5$$일 때 MAE는 $$1$$입니다. 여기서는 각 곡선이 가장 낮아지는 가로축의 위치를 비교합니다.

왜 이런 차이가 발생할까요? 예측값을 4에서 5로 변경해 보겠습니다. 목표값이 5인 Sample 세 개의 절대 오차는 각각 1씩 줄어들고, 목표값이 1인 Sample 하나의 절대 오차는 3에서 4로 1만큼 증가합니다. 전체 절대 오차의 합은 2만큼 감소합니다.

동일한 변경을 제곱 오차로 계산하면 앞의 세 개에서 총 3이 줄어들지만 마지막 하나에서는 9에서 16으로 7이 증가합니다. 이번에는 전체 제곱 오차의 합이 4만큼 증가합니다.

| 오차의 절댓값 | MSE의 개별 손실 | MAE의 개별 손실 |
|---:|---:|---:|
| 1 | 1 | 1 |
| 2 | 4 | 2 |
| 5 | 25 | 5 |
| 10 | 100 | 10 |
| 100 | 10,000 | 100 |

MSE는 큰 오차에 훨씬 민감합니다. MAE는 오차의 크기에 비례하여 손실이 증가하므로 극단적인 데이터의 영향을 상대적으로 적게 받습니다.

## 12-29. 강화학습에서 Loss Function 선택의 영향

이제 모바일 로봇의 장애물 회피 상황을 가정해 보겠습니다. 동일한 상태에서 두 행동을 각각 5번씩 수행하여 다음과 같은 Return을 얻었습니다.

| Episode | 행동 A (고속 주행) | 행동 B (저속 주행) |
|---:|---:|---:|
| 1 | 10 | 3 |
| 2 | 10 | 3 |
| 3 | 10 | 3 |
| 4 | 10 | 3 |
| 5 | -100 (충돌) | 3 |

각 행동의 출력값을 독립적으로 학습할 수 있고, 충분히 학습하여 Loss의 최솟값에 도달했다고 가정하겠습니다.

### 이해도 확인 113

1. MSE를 사용하면 행동 A의 추정 Q값은 얼마인가요?
2. MSE를 사용하면 행동 B의 추정 Q값은 얼마인가요?
3. MAE를 사용하면 행동 A의 추정값은 얼마인가요?
4. MAE를 사용하면 행동 B의 추정값은 얼마인가요?
5. MSE를 사용하고 Greedy Policy를 적용하면 어떤 행동을 선택하나요?
6. MAE를 사용하고 Greedy Policy를 적용하면 어떤 행동을 선택하나요?
7. 이러한 상황에서 MAE를 사용하여 Q Function을 학습하면 어떤 문제가 발생할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \((10+10+10+10-100)/5=-12\)입니다.<br>2. 다섯 번 모두 3이므로 평균은 3입니다.<br>3. \([-100,10,10,10,10]\)의 중앙값은 10입니다.<br>4. 중앙값도 3입니다.<br>5. \(3\gt-12\)이므로 저속 주행인 B입니다.<br>6. \(10\gt3\)이므로 고속 주행인 A입니다.<br>7. 충돌로 인한 큰 손실이 중앙값을 바꾸지 못해 평균 Return이 낮은 고속 주행을 계속 선택할 수 있습니다.</div>

| 구분 | MSE | MAE |
|---|---:|---:|
| 행동 A (고속 주행) | -12 | 10 |
| 행동 B (저속 주행) | 3 | 3 |
| 선택하는 행동 | 저속 주행 | 고속 주행 |
| 추정하는 통계량 | 평균 | 중앙값 |

충돌 시 Return을 -100에서 -1,000으로 변경하면 어떻게 될까요? MSE를 사용한 행동 A의 추정값은 $$(40-1000)/5=-192$$로 변경됩니다. 그런데 MAE를 사용한 추정값은 여전히 10입니다.

앞에서 센서 오측정으로 인한 큰 오차의 영향을 줄이고 싶었습니다. 이번에는 그 큰 음의 Return이 로봇이 실제로 충돌한 결과입니다. 따라서 Critic이 평균 Return을 추정해야 한다면, 실제 충돌처럼 드물지만 중요한 경험이 추정값에 얼마나 반영되는지도 살펴봐야 합니다.

## 12-30. MSE를 사용하면 안전이 보장될까?

그렇다면 MSE를 사용하면 항상 안전한 행동을 선택할까요? 이번에는 충돌 확률이 매우 낮은 상황을 가정해 보겠습니다.

| 행동 | 결과 | 확률 | Return |
|---|---|---:|---:|
| A (고속 주행) | 정상 주행 | 99% | 10 |
| A (고속 주행) | 충돌 | 1% | -100 |
| B (저속 주행) | 정상 주행 | 100% | 3 |

충분한 경험을 수집하여 실제 기댓값을 정확하게 학습했다고 가정하겠습니다.

### 이해도 확인 114 — Chapter 12 마지막 문제

1. 행동 A의 Return 기댓값은 얼마인가요?
2. 행동 B의 Return 기댓값은 얼마인가요?
3. MSE로 학습한 Q Network에 Greedy Policy를 적용하면 어떤 행동을 선택하나요?
4. 충돌 확률이 1%라는 조건에서 행동 B를 선택하게 하려면 충돌 시 Return을 -100에서 얼마까지 낮춰야 할까요? 두 행동의 기댓값이 같아지는 경계값을 구해도 됩니다.
5. MSE를 사용한다는 사실만으로 실제 모바일 로봇의 안전을 보장할 수 있을까요?
6. 향후 MPPI와 강화학습을 결합한다면 충돌 방지를 강화학습의 Reward 설계에만 맡겨도 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(0.99\times10+0.01\times(-100)=8.9\)입니다.<br>2. \(1\times3=3\)입니다.<br>3. 기댓값이 8.9인 A를 선택합니다.<br>4. 충돌 시 Return이 \(-690\)이면 두 기댓값이 같습니다. B를 더 선호하려면 \(-690\)보다 작아야 합니다.<br>5. 아니요. 충돌 확률이 1%인데도 고속 주행을 선택했습니다.<br>6. Reward로 충돌 회피 행동을 학습할 수 있지만 그것만으로 충돌 방지를 보장할 수는 없습니다.</div>

### 충돌 페널티 계산

충돌 시 Return을 $$-C$$라고 가정하겠습니다. 두 행동의 기댓값이 같아지는 조건은 다음과 같습니다.

$$
\begin{aligned}
0.99\times10+0.01\times(-C)&=3\\
9.9-0.01C&=3\\
C&=\frac{6.9}{0.01}=690
\end{aligned}
$$

따라서 페널티의 크기 $$C$$는 690이고, 이때 충돌 시 Return은 $$-690$$입니다. 정확히 이 값에서는 두 행동의 기댓값이 같으므로 반드시 B를 선택한다고 말할 수는 없습니다.

그런데 충돌 확률이 더 낮아진다면 어떻게 될까요? 충돌 확률을 $$p$$라고 하면 $$(1-p)10-pC=3$$이므로 경계값은 $$C=7/p-10$$입니다.

예를 들어 충돌 확률이 1%일 때 페널티의 크기를 690에서 700으로 올리면, 고속 주행의 기대 Return은 $$9.9-7=2.9$$가 됩니다. 이때는 저속 주행의 기대 Return인 3이 더 큽니다.

| 충돌 확률 | 두 행동의 기댓값이 같아지는 충돌 Return |
|---:|---:|
| 10% | -60 |
| 1% | -690 |
| 0.1% | -6,990 |
| 0.01% | -69,990 |

충돌 확률이 낮아질수록 필요한 페널티의 절댓값이 커집니다. 그렇다고 충돌 페널티를 무작정 크게 설정하면 앞서 공부했던 문제가 다시 발생할 수 있습니다.

- 충돌 경험이 포함된 Batch에서 MSE가 급격히 증가할 수 있습니다.
- TD Error가 커지면서 Gradient의 크기도 커질 수 있습니다.
- 동일한 Learning Rate에서 한 번의 업데이트로 Weight가 크게 변경될 수 있습니다.
- 충돌을 피하기 위해 지나치게 보수적인 행동을 학습할 수도 있습니다.

여기서 계산한 값은 충돌한 경우의 <strong>Return</strong>입니다. 충돌하기 전까지 받은 보상이나 할인율을 고려한다면 충돌한 Step에서 부여할 Reward와는 값이 달라질 수 있습니다.

### 강화학습과 MPPI의 역할 분담

강화학습의 Reward만으로 충돌 회피 행동을 학습시키는 것은 가능합니다. 다만 안전을 보장하기는 어렵습니다.

지금까지 공부한 기대 Return 최대화 목적함수는 $$J(\pi)=\mathbb E_\pi[G_0]$$입니다. 여기에는 충돌 확률이 반드시 0이어야 한다는 제약조건이 없습니다. 앞선 문제에서도 Q값은 정확하게 계산되었습니다. 그럼에도 로봇은 충돌 확률이 1%인 행동을 선택했습니다.

따라서 향후 구현하려는 시스템에서는 다음과 같은 역할 분담을 고려할 수 있습니다.

| 구성 요소 | 역할 |
|---|---|
| PPO / SAC | 주행 전략 및 Reference 생성 |
| MPPI | 동역학을 고려한 궤적 최적화 및 충돌 회피 |
| Safety Controller | 독립적인 위험 감지 및 정지 판단 |

강화학습의 출력은 Chapter 10에서 정의했던 $$a=[P_1,P_2,P_3,P_4,P_5,v_{\mathrm{ref}}]$$입니다. 다섯 지점에서의 횡방향 Offset과 기준 선속도를 결정합니다.

강화학습이 위험한 Reference를 생성하더라도 하위 제어 계층에서 이를 검증하고 제한할 수 있도록 설계하는 방향입니다. 물론 MPPI 자체도 충돌 회피를 보장하지는 않습니다.

---

## Chapter 12를 마치며

이번 Chapter의 첫 번째 문제에서는 오차의 평균이 0이었지만 네 개의 예측값이 모두 틀렸습니다. 이후에는 평균 Loss가 2인데도 Gradient가 0이었고, 마지막에는 행동의 가치를 정확하게 학습했는데도 충돌 위험이 있는 행동을 선택했습니다.

| 학습 내용 | 핵심 개념 |
|---|---|
| Loss Function | MSE, MAE, Huber Loss |
| Gradient Descent | Gradient와 Learning Rate |
| 수렴 조건 | 진동, 수렴, 발산 |
| 비선형 최적화 | Local Minimum, Saddle Point |
| TD Learning | TD Error와 Gradient의 관계 |
| Normalization | Min-Max, Standardization, Clipping |
| 통계 업데이트 | Running Mean, Variance, EMA |
| Batch Learning | Gradient 평균과 상쇄 |
| Loss의 통계적 의미 | 평균과 중앙값 |
| 강화학습 적용 | 기댓값 최대화와 안전성의 관계 |

이제 Chapter 11에서 만들었던 신경망을 다시 생각해 보겠습니다.

$$
\begin{aligned}
Z_1&=XW_1+b_1\\
H_1&=\operatorname{ReLU}(Z_1)\\
Z_2&=H_1W_2+b_2\\
H_2&=\operatorname{ReLU}(Z_2)\\
\hat Y&=H_2W_3+b_3
\end{aligned}
$$

지금까지는 $$\hat y=wx$$와 같이 간단한 신경망을 사용했기 때문에 Loss에 $$wx$$를 대입하고 직접 미분할 수 있었습니다. 그런데 위 신경망의 마지막 식에는 $$W_1$$이 보이지 않습니다.

<strong>첫 번째 층의 Weight가 변경되면 최종 Loss가 얼마나 달라지는지 어떻게 계산할 수 있을까요?</strong>

다음 <strong>Chapter 13. Backpropagation (역전파)</strong>에서는 각 층에서 계산한 결과를 재사용하면서 출력층부터 첫 번째 층까지 Gradient를 구하는 과정을 살펴보겠습니다.
