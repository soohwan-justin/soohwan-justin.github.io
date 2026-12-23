---
title: "Chapter 11. 신경망의 구조와 동작 원리"
date: 2026-12-23 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 로봇의 경로 오차로 Q값을 추정하는 뉴런 하나에서 출발합니다. 행렬을 직접 곱해 선속도와 각속도를 구하고, SAC의 Actor와 Critic이 배치의 각 행을 어떻게 사용하는지 살펴봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 11-1. 강화학습에 신경망이 필요한 이유

Chapter 9에서 사용했던 Q-Table을 다시 가져오겠습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | 30 | 20 |
| B | 15 | 40 | 25 |
| C | 5 | 10 | 15 |

상태가 3개이고 행동이 3개이므로 Q값을 기록할 칸이 9개면 충분했습니다.

Chapter 10 마지막에는 MPPI에 전달할 6차원 Action을 생각해 봤습니다. 각 차원에서 10가지 값만 선택해도 가능한 행동은 $$10^6$$개였습니다.

이번에는 행동을 100개로 줄여 보겠습니다. 이 정도라면 Q-Table을 사용할 수 있을까요?

모바일 로봇의 상태를 다음 네 가지 값으로 표현한다고 가정하겠습니다.

$$
s=[e_{\mathrm{cte}},e_{\mathrm{heading}},v,\omega]
$$

| State의 구성 요소 | 의미 | 구간 수 |
|---|---|---:|
| $$e_{\mathrm{cte}}$$ | 기준 경로에서 좌우로 벗어난 거리(Cross Track Error) | 400 |
| $$e_{\mathrm{heading}}$$ | 경로 방향과 로봇 방향의 차이(Heading Error) | 360 |
| $$v$$ | 현재 선속도 | 100 |
| $$\omega$$ | 현재 각속도 | 200 |

각 항목을 위와 같이 나누고 모든 조합에 한 행씩 할당하면 다음과 같습니다.

$$
\begin{aligned}
\text{상태 수}&=400\times360\times100\times200\\
&=2{,}880{,}000{,}000\\
\text{Q값 개수}&=2{,}880{,}000{,}000\times100\\
&=288{,}000{,}000{,}000
\end{aligned}
$$

Q값 하나를 4 byte의 float32로 저장한다면 Q값만 약 1.15 TB입니다. 아직 장애물의 위치나 속도, 경로의 형상은 포함하지도 않았습니다.

그런데 메모리가 충분해서 이 표를 전부 만들 수 있다고 해 보겠습니다. 로봇이 한 번도 방문하지 않은 상태의 Q값은 어떻게 채워야 할까요?

## 11-2. Q-Table을 함수로 대체하기

기존에는 상태와 행동이 주어지면 표에서 해당하는 칸을 찾아 숫자를 읽었습니다. 이번에는 상태와 행동을 함수에 입력해서 숫자를 하나 계산해 보겠습니다.

$$
Q(s,a)\approx Q_\theta(s,a)
$$

여기서 $$\theta$$는 함수가 계산에 사용하는 파라미터의 모음입니다. 앞으로 살펴볼 신경망에서는 Weight와 Bias가 여기에 해당합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="같은 상태와 행동으로 표에서 Q값을 조회하거나 신경망으로 계산합니다." width="614" height="192" viewBox="0 0 614 192" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>행동 가치의 두 가지 표현</title>
<desc>같은 상태와 행동으로 표에서 Q값을 조회하거나 신경망으로 계산합니다.</desc>
<rect width="614" height="192" fill="#fff" rx="10"/>
<rect x="18" y="21" width="132" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="84" y="52.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 s, 행동 a</text>
<path d="M150 48 H210 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="216" y="16" width="184" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="308" y="43.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q-Table</text>
<text x="308" y="61.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">해당 칸 조회</text>
<path d="M400 48 H454 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="460" y="21" width="136" height="54" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="528" y="52.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">저장된 Q값</text>
<rect x="18" y="117" width="132" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="84" y="148.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 s, 행동 a</text>
<path d="M150 144 H210 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="216" y="112" width="184" height="64" rx="16" fill="#dfeafa" stroke="#567fdb"/>
<text x="308" y="139.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">신경망</text>
<text x="308" y="157.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">함수에 입력</text>
<path d="M400 144 H454 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="460" y="117" width="136" height="54" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="528" y="148.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">추정한 Q값</text>
</svg>
</div>

표에서 한 칸을 읽는 것과 함수에 값을 입력하는 것 사이에 어떤 차이가 있을까요?

### 이해도 확인 59

로봇이 다음 상태 $$s_1$$에서 직진하는 경험을 여러 번 학습했습니다. 이후 주행 중 $$s_2$$를 처음 만났습니다.

$$
\begin{aligned}
s_1&=[0.15,\ 0.1,\ 0.5,\ 0.2]\\
s_2&=[0.151,\ 0.102,\ 0.51,\ 0.201]
\end{aligned}
$$

두 상태는 Q-Table에서 서로 다른 행에 배정되고, 각 행의 값은 독립적으로 업데이트된다고 가정하겠습니다.

1. Q-Table에서 $$s_1$$의 직진 경험만으로 $$s_2$$의 직진 가치까지 학습할 수 있을까요?
2. 신경망은 $$s_2$$를 처음 입력받아도 Q값을 출력할 수 있을까요?
3. 처음 보는 입력인데도 출력할 수 있는 이유는 무엇인가요? 그 값은 정확할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 상태가 별도의 행이라면 \(s_{1}\)의 칸만 업데이트됩니다. \(s_{2}\)에 초기값이 있더라도 \(s_{1}\)의 경험이 그 칸에 반영된 것은 아닙니다.<br>2. 네. 같은 신경망에 새 입력 \(s_{2}\)를 넣어 계산할 수 있습니다.<br>3. 학습 전에는 초기 파라미터를, 학습 후에는 이미 학습한 Weight와 Bias를 사용합니다. 출력은 가능하지만 정확도는 보장되지 않습니다.</div>

여기서 ‘초기화된 가중치가 있으니 처음 보는 입력도 계산할 수 있다’고 생각할 수 있습니다.

실제로 학습 전에도 계산은 됩니다. 그렇다면 학습 전과 후에는 무엇이 달라질까요?

## 11-3. Generalization (일반화)

행동을 직진으로 고정하고, 나머지 상태 변수도 고정하겠습니다. 입력으로는 CTE 하나만 남습니다. 이 값을 $$x$$라고 하겠습니다.

뉴런 하나가 다음과 같이 계산한다고 가정하겠습니다.

$$
Q_\theta(x)=wx+b
$$

| 기호 | 이름 | 하는 일 |
|---|---|---|
| $$x$$ | Input | 이번 주행에서 관측한 CTE |
| $$w$$ | Weight | 입력에 곱하는 값 |
| $$b$$ | Bias | 곱셈 결과에 더하는 값 |
| $$Q_\theta(x)$$ | Output | 해당 상태에서 직진했을 때의 추정 가치 |

처음에 $$w=0.2$$, $$b=0.1$$로 초기화했다면 $$x=0.15$$를 입력했을 때 다음 값이 나옵니다.

$$
Q_\theta(0.15)=0.2\times0.15+0.1=0.13
$$

이제 여러 번 주행하면서 학습한 결과 $$w=-10$$, $$b=100$$이 되었다고 가정하겠습니다. 학습에 사용한 CTE가 0.1 m와 0.2 m였다면 다음과 같습니다.

| CTE | 계산 | 추정 Q값 |
|---:|---|---:|
| 0.1 m | $$-10\times0.1+100$$ | 99 |
| 0.2 m | $$-10\times0.2+100$$ | 98 |

로봇이 처음으로 0.15 m 벗어났습니다. 이때 다시 가중치를 초기화해야 할까요?

이미 학습해 둔 $$w=-10$$, $$b=100$$을 그대로 사용합니다.

$$
Q_\theta(0.15)=-10\times0.15+100=\boxed{98.5}
$$

0.15 m를 별도로 학습하지 않았는데도 두 값 사이의 추정치를 얻었습니다. 학습한 관계가 새로운 입력에서도 잘 맞는 성질을 <strong>일반화(Generalization)</strong>라고 합니다.

계산 결과가 나온다는 사실만으로 일반화가 잘되었다고 판단할 수는 없습니다. 지금 구한 98.5가 실제 기대 Return에 가까운지는 새로운 주행 결과로 확인해야 합니다.

## 11-4. 파라미터 공유의 의미

Q-Table에서 0.2 m에 해당하는 칸을 수정한다면 다른 행은 그대로 남아 있습니다.

이번에는 0.2 m에서 수집한 경험으로 신경망을 한 번 학습했습니다. 그 결과 Weight만 $$-10$$에서 $$-20$$으로 변경되었다고 가정하겠습니다.

$$
\begin{aligned}
Q_\theta(x)&=-10x+100\\
Q_{\theta'}(x)&=-20x+100
\end{aligned}
$$

### 이해도 확인 60

1. 학습 후 CTE가 각각 0.1 m, 0.2 m, 0.3 m일 때 Q값은 얼마인가요?
2. 이번에 0.2 m의 경험만 사용했는데 다른 상태의 Q값도 바뀌는 이유는 무엇인가요?
3. 0.1 m의 Q값은 기존에 정확했다면 어떤 문제가 생길 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 0.1 m에서 98, 0.2 m에서 96, 0.3 m에서 94입니다.<br>2. 모든 입력에 같은 Weight와 Bias를 사용하기 때문입니다.<br>3. 0.1 m에서 정확했던 값 99가 98로 바뀌어 오차가 생길 수 있습니다.</div>

| CTE | 학습 전 | 학습 후 | 변화량 |
|---:|---:|---:|---:|
| 0.1 m | 99 | 98 | −1 |
| 0.2 m | 98 | 96 | −2 |
| 0.3 m | 97 | 94 | −3 |

가중치가 바뀌면서 직선의 기울기가 달라졌습니다. 이번에는 학습에 사용하지 않은 0.3 m에서 오히려 출력이 가장 많이 바뀌었습니다.

이제 어떤 경험을 반복 학습할 때 해당 경험의 오차가 줄더라도 다른 상태에서의 성능을 함께 확인해야 하는 이유를 알 수 있습니다.

## 11-5. 왜 신경망에 활성화 함수가 필요할까?

지금까지는 경로의 한쪽으로만 벗어났습니다. 이번에는 CTE의 부호로 경로의 양쪽을 구분해 보겠습니다.

경로의 정중앙에서 직진하는 가치가 가장 높고, 좌우 어느 쪽이든 멀어질수록 같은 비율로 가치가 감소한다고 가정하겠습니다.

| CTE (m) | −0.3 | −0.2 | −0.1 | 0 | +0.1 | +0.2 | +0.3 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 목표 Q값 | 70 | 80 | 90 | 100 | 90 | 80 | 70 |

0에서 오른쪽으로 갈 때는 기울기가 $$-100$$이어야 합니다. 반대로 왼쪽에서 0으로 다가올 때는 기울기가 $$+100$$이어야 합니다. 하나의 직선에 두 기울기를 동시에 지정할 수 있을까요?

그러면 중간에 뉴런을 하나 더 넣어 보겠습니다. 중간 계산 결과를 $$h$$라고 하겠습니다.

$$
\begin{aligned}
h&=w_1x+b_1\\
Q&=w_2h+b_2
\end{aligned}
$$

두 번째 수식에 첫 번째 수식을 대입합니다.

$$
\begin{aligned}
Q&=w_2(w_1x+b_1)+b_2\\
&=\underbrace{w_2w_1}_{W}x+\underbrace{w_2b_1+b_2}_{B}\\
&=Wx+B
\end{aligned}
$$

곱하고 더하는 과정을 두 번 거쳤지만 여전히 직선 하나입니다. Bias까지 포함한 이런 연산을 정확히는 아핀 변환(Affine Transformation)이라고 합니다.

### 이해도 확인 61

1. 같은 방식으로 Hidden Layer를 10개까지 늘리면 위 표를 정확하게 표현할 수 있을까요?
2. 각 Layer의 뉴런 수를 늘리기만 하면 가능할까요?
3. 중간에 어떤 연산을 추가해야 입력 구간에 따라 기울기가 달라질 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 아니요. 각 층이 가중합과 Bias만 사용하면 전체를 하나의 아핀 변환으로 합칠 수 있습니다.<br>2. 뉴런 수만 늘려도 마찬가지입니다. 여러 직선의 가중합과 상수의 합은 여전히 직선입니다.<br>3. ReLU처럼 비선형 연산을 하는 활성화 함수를 층 사이에 넣어야 합니다.</div>

## 11-6. ReLU (Rectified Linear Unit)

우선 입력이 음수이면 0을 출력하고, 양수이면 그대로 통과시키는 함수를 사용해 보겠습니다.

$$
\operatorname{ReLU}(z)=\max(0,z)
$$

이 함수 하나로 어떻게 경로의 왼쪽과 오른쪽을 구분할 수 있을까요?

입력은 $$x$$ 하나입니다. 첫 번째 뉴런에는 $$x$$를 그대로 넣고 두 번째 뉴런에는 부호를 뒤집은 $$-x$$를 넣습니다.

$$
\begin{aligned}
h_1&=\operatorname{ReLU}(x)\\
h_2&=\operatorname{ReLU}(-x)\\
Q&=-100h_1-100h_2+100
\end{aligned}
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="CTE의 양수 성분과 음수 성분 크기에 각각 −100을 곱하고 100을 더합니다." width="662" height="198" viewBox="0 0 662 198" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>부호가 다른 두 ReLU 뉴런</title>
<desc>CTE의 양수 성분과 음수 성분 크기에 각각 −100을 곱하고 100을 더합니다.</desc>
<rect width="662" height="198" fill="#fff" rx="10"/>
<path d="M118 91 H155 Q163 91 163 83 V54 Q163 46 171 46 H216 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M118 107 H155 Q163 107 163 115 V144 Q163 152 171 152 H216 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M382 46 H459 Q467 46 467 54 V83 Q467 91 475 91 H504 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M382 152 H459 Q467 152 467 144 V115 Q467 107 475 107 H504 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="16" y="72" width="102" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="67" y="103.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">CTE  x</text>
<rect x="222" y="16" width="160" height="60" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="302" y="50.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">h₁ = ReLU(x)</text>
<rect x="222" y="122" width="160" height="60" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="302" y="156.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">h₂ = ReLU(−x)</text>
<rect x="399" y="33" width="60" height="26" rx="13" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="429" y="50.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">−100</text>
<rect x="399" y="139" width="60" height="26" rx="13" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="429" y="156.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">−100</text>
<rect x="510" y="66" width="136" height="66" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="578" y="94.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Q값</text>
<text x="578" y="112.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Bias +100</text>
</svg>
</div>

예를 들어 로봇이 경로에서 $$+0.2$$ m 벗어났습니다.

$$
\begin{aligned}
h_1&=\max(0,0.2)=0.2\\
h_2&=\max(0,-0.2)=0\\
Q&=-100\times0.2-100\times0+100=80
\end{aligned}
$$

이번에는 반대 방향으로 0.2 m 벗어났다고 생각해 보세요. 어느 뉴런이 0이 될까요?

### 이해도 확인 62

아래 표의 빈칸을 채워 보세요.

| $$x$$ | $$h_1$$ | $$h_2$$ | $$Q$$ |
|---:|---:|---:|---:|
| −0.3 | ? | ? | ? |
| −0.1 | ? | ? | ? |
| 0 | ? | ? | ? |
| +0.2 | 0.2 | 0 | 80 |
| +0.3 | ? | ? | ? |

1. 두 뉴런이 각각 어느 구간에서 입력에 반응하나요?
2. ReLU를 제거하고 $$h_1=x$$, $$h_2=-x$$를 그대로 사용하면 Q값은 어떻게 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">표의 각 행을 (\(h_{1}\), \(h_{2}\), Q) 순서로 쓰면 −0.3 → (0, 0.3, 70), −0.1 → (0, 0.1, 90), 0 → (0, 0, 100), +0.2 → (0.2, 0, 80), +0.3 → (0.3, 0, 70)입니다.<br>1. \(h_{1}\)은 양수 쪽, \(h_{2}\)는 음수 쪽에서 활성화됩니다. 0에서는 둘 다 0입니다.<br>2. −100x − 100(−x) + 100 = 100입니다. 모든 입력의 Q값이 같아집니다.</div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 뉴런은 반대쪽 이탈 거리에 반응합니다. Q는 중앙에서 100이고 ±0.3 m에서 70입니다." width="582" height="508" viewBox="0 0 582 508" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>CTE에 따른 ReLU와 Q값</title>
<desc>두 뉴런은 반대쪽 이탈 거리에 반응합니다. Q는 중앙에서 100이고 ±0.3 m에서 70입니다.</desc>
<rect width="582" height="508" fill="#fff" rx="10"/>
<text x="94" y="24.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">뉴런 출력</text>
<path d="M72 194 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="45" y="198.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.0</text>
<path d="M72 152.5 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="45" y="156.5" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.1</text>
<path d="M72 111 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="45" y="115.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.2</text>
<path d="M72 69.5 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="45" y="73.5" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.3</text>
<path d="M294 62 V194" fill="none" stroke="#b4c6d6" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M72.00 69.50 L146.00 111.00 L220.00 152.50 L294.00 194.00 L368.00 194.00 L442.00 194.00 L516.00 194.00" fill="none" stroke="#b75d3b" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="72" cy="69.5" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="146" cy="111" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="220" cy="152.5" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="294" cy="194" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="368" cy="194" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="442" cy="194" r="3.7" fill="#b75d3b" stroke="white"/>
<circle cx="516" cy="194" r="3.7" fill="#b75d3b" stroke="white"/>
<path d="M72.00 194.00 L146.00 194.00 L220.00 194.00 L294.00 194.00 L368.00 152.50 L442.00 111.00 L516.00 69.50" fill="none" stroke="#1b4c82" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="72" cy="194" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="146" cy="194" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="220" cy="194" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="294" cy="194" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="368" cy="152.5" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="442" cy="111" r="3.7" fill="#1b4c82" stroke="white"/>
<circle cx="516" cy="69.5" r="3.7" fill="#1b4c82" stroke="white"/>
<text x="155" y="48.4" text-anchor="middle" fill="#b75d3b" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">h₂ = ReLU(−x)</text>
<text x="431" y="48.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">h₁ = ReLU(x)</text>
<text x="72" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.3</text>
<text x="146" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.2</text>
<text x="220" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.1</text>
<text x="294" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.0</text>
<text x="368" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.1</text>
<text x="442" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.2</text>
<text x="516" y="215.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.3</text>
<text x="68" y="247.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Q값</text>
<path d="M72 438 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="442.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">70</text>
<path d="M72 382 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="386.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">80</text>
<path d="M72 326 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="330.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">90</text>
<path d="M72 270 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="274.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">100</text>
<path d="M294 270 V438" fill="none" stroke="#b4c6d6" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M72.00 438.00 L146.00 382.00 L220.00 326.00 L294.00 270.00 L368.00 326.00 L442.00 382.00 L516.00 438.00" fill="none" stroke="#518135" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="72" cy="438" r="3.7" fill="#518135" stroke="white"/>
<circle cx="146" cy="382" r="3.7" fill="#518135" stroke="white"/>
<circle cx="220" cy="326" r="3.7" fill="#518135" stroke="white"/>
<circle cx="294" cy="270" r="3.7" fill="#518135" stroke="white"/>
<circle cx="368" cy="326" r="3.7" fill="#518135" stroke="white"/>
<circle cx="442" cy="382" r="3.7" fill="#518135" stroke="white"/>
<circle cx="516" cy="438" r="3.7" fill="#518135" stroke="white"/>
<text x="72" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.3</text>
<text x="146" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.2</text>
<text x="220" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.1</text>
<text x="294" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.0</text>
<text x="368" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.1</text>
<text x="442" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.2</text>
<text x="516" y="464.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.3</text>
<text x="294" y="491.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">CTE (m)</text>
<text x="294" y="249.7" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q = 100 − 100 |x|</text>
</svg>
</div>

첫 번째 뉴런은 양수 쪽을, 두 번째 뉴런은 음수 쪽을 담당합니다. 두 출력을 더하면 $$h_1+h_2=\lvert x\rvert$$가 됩니다.

$$
\boxed{Q(x)=100-100|x|}
$$

ReLU를 제거하면 $$-100x$$와 $$-100(-x)$$가 서로 상쇄되어 $$Q=100$$만 남습니다. 뉴런의 개수는 동일한데도 표현할 수 있는 함수가 달라졌습니다.

## 11-7. Bias를 이용해서 반응하는 위치 변경하기

실제 경로 추종을 생각해 보겠습니다. 경로의 중앙에서 1 cm만 벗어나도 Q값을 낮춰야 할까요?

이번에는 좌우 10 cm까지는 동일하게 100을 부여하고, 이 범위를 벗어난 거리만큼만 감점하겠습니다. 제어에서 이야기하는 Deadband와 비슷한 형태입니다.

$$
\begin{aligned}
h_1&=\operatorname{ReLU}(x-0.1)\\
h_2&=\operatorname{ReLU}(-x-0.1)\\
Q&=100-100(h_1+h_2)
\end{aligned}
$$

| CTE (m) | $$h_1$$ | $$h_2$$ | Q값 |
|---:|---:|---:|---:|
| −0.3 | 0 | 0.2 | 80 |
| −0.1 | 0 | 0 | 100 |
| 0 | 0 | 0 | 100 |
| +0.1 | 0 | 0 | 100 |
| +0.3 | 0.2 | 0 | 80 |

$$x=-0.3$$일 때 두 번째 뉴런의 입력은 $$-(-0.3)-0.1=0.2$$입니다. 전체 이탈 거리 30 cm 중 허용한 10 cm를 제외한 20 cm만 반영합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="허용 범위 ±0.1 m 이내는 Q가 100으로 일정하고 ±0.3 m에서 80입니다. 점선은 변경 전입니다." width="619" height="302" viewBox="0 0 619 302" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>허용 범위 전후 비교</title>
<desc>허용 범위 ±0.1 m 이내는 Q가 100으로 일정하고 ±0.3 m에서 80입니다. 점선은 변경 전입니다.</desc>
<rect width="619" height="302" fill="#fff" rx="10"/>
<rect x="220" y="57" width="148" height="182" rx="6" fill="#f0f7ec" stroke="#f0f7ec"/>
<text x="294" y="29.7" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">허용 범위 ±0.1 m</text>
<path d="M220 44 V237" fill="none" stroke="#91b077" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 4"/>
<path d="M368 44 V237" fill="none" stroke="#91b077" stroke-width="1" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="3 4"/>
<text x="68" y="41.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Q값</text>
<path d="M72 232 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="236.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">70</text>
<path d="M72 176 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="180.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">80</text>
<path d="M72 120 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="124.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">90</text>
<path d="M72 64 H516" fill="none" stroke="#dee6ed" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="43" y="68.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">100</text>
<path d="M294 64 V232" fill="none" stroke="#b4c6d6" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M72.00 232.00 L146.00 176.00 L220.00 120.00 L294.00 64.00 L368.00 120.00 L442.00 176.00 L516.00 232.00" fill="none" stroke="#8b9eb2" stroke-width="1.7" stroke-linecap="round" stroke-linejoin="round" stroke-dasharray="5 4"/>
<path d="M72.00 176.00 L146.00 120.00 L220.00 64.00 L294.00 64.00 L368.00 64.00 L442.00 120.00 L516.00 176.00" fill="none" stroke="#518135" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="72" cy="176" r="3.7" fill="#518135" stroke="white"/>
<circle cx="146" cy="120" r="3.7" fill="#518135" stroke="white"/>
<circle cx="220" cy="64" r="3.7" fill="#518135" stroke="white"/>
<circle cx="294" cy="64" r="3.7" fill="#518135" stroke="white"/>
<circle cx="368" cy="64" r="3.7" fill="#518135" stroke="white"/>
<circle cx="442" cy="120" r="3.7" fill="#518135" stroke="white"/>
<circle cx="516" cy="176" r="3.7" fill="#518135" stroke="white"/>
<text x="72" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.3</text>
<text x="146" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.2</text>
<text x="220" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.1</text>
<text x="294" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.0</text>
<text x="368" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.1</text>
<text x="442" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.2</text>
<text x="516" y="258.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.3</text>
<text x="294" y="285.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">CTE (m)</text>
<text x="568" y="180.4" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">변경 후</text>
<text x="568" y="236.4" text-anchor="middle" fill="#687c92" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">기존</text>
</svg>
</div>

### 이해도 확인 63

1. 기존 Q함수와 비교했을 때 경로 중앙 부근에서 어떤 차이가 생겼나요?
2. 두 뉴런의 Bias는 각각 얼마이고, 어떤 역할을 하나요?
3. 허용 범위를 좌우 20 cm로 넓히려면 두 뉴런의 식을 어떻게 변경해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 기존에는 0에서 조금만 벗어나도 Q값이 감소했습니다. 지금은 −0.1 m부터 +0.1 m까지 100입니다.<br>2. 두 Bias는 모두 −0.1입니다. 각 방향으로 10 cm를 넘긴 이탈량만 통과시킵니다.<br>3. \(h_{1}\) = ReLU(x − 0.2), \(h_{2}\) = ReLU(−x − 0.2)입니다. 두 Bias를 모두 −0.2로 설정합니다.</div>

허용 거리의 크기는 0.2이지만 두 식에 <strong>더해지는 Bias는 모두 $$\boldsymbol{-0.2}$$</strong>입니다. 입력에 곱하는 Weight가 각각 $$+1$$, $$-1$$이므로 같은 Bias를 더해도 반응하기 시작하는 위치가 서로 반대편에 생깁니다.

## 11-8. Weight와 Bias의 관계

그렇다면 Bias가 $$-0.2$$이면 ReLU는 항상 $$x=0.2$$에서 꺾일까요?

$$
h=\operatorname{ReLU}(wx+b)
$$

입력이 0을 통과하는 기준점은 $$wx+b=0$$을 풀어서 구합니다. $$w\ne0$$일 때 다음과 같습니다.

$$
x_0=-\frac{b}{w}
$$

$$w>0$$이면 기준점 오른쪽에서 활성화되고 $$w<0$$이면 왼쪽에서 활성화됩니다. 활성화된 구간에서 입력에 대한 출력의 기울기는 $$w$$입니다.

### 이해도 확인 64

두 뉴런이 다음과 같이 주어졌습니다.

$$
\begin{aligned}
h_A&=\operatorname{ReLU}(x-0.2)\\
h_B&=\operatorname{ReLU}(5x-1)
\end{aligned}
$$

1. 각 뉴런의 기준점은 얼마인가요?
2. $$x=0.3$$을 입력하면 각각 얼마가 출력되나요?
3. 두 뉴런은 어떤 차이가 있나요?
4. 기준점을 넘어선 뒤 입력 변화에 더 민감한 뉴런은 어느 쪽인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. A는 0.2 ÷ 1 = 0.2, B는 1 ÷ 5 = 0.2입니다.<br>2. A는 0.3 − 0.2 = 0.1, B는 5 × 0.3 − 1 = 0.5입니다.<br>3. 활성화된 구간의 기울기는 각각 1과 5입니다.<br>4. B입니다. 같은 입력 변화에 대한 출력 변화가 A의 5배입니다.</div>

두 번째 식은 $$h_B=\operatorname{ReLU}(5(x-0.2))$$로 다시 쓸 수 있습니다. 두 뉴런 모두 0.2를 넘어서야 반응하지만, 그 이후에는 $$h_B$$가 $$h_A$$의 5배입니다.

지금까지는 원하는 그래프를 먼저 정하고 우리가 직접 Weight와 Bias를 넣었습니다. 실제 학습에서는 이 숫자들을 어떻게 결정할까요? 그 전에 뉴런 수가 수백 개로 늘어났을 때 계산을 어떻게 표현하는지부터 살펴보겠습니다.

## 11-9. 신경망의 행렬 연산

이제부터는 <strong>입력 행렬의 한 행을 하나의 Sample로, 한 열을 하나의 Feature로</strong> 두겠습니다. 로봇의 주행 기록을 CSV로 저장할 때 한 줄에 한 시점의 관측값을 기록하는 것과 같습니다.

### 11-9-1. 하나의 Sample을 입력하는 경우

입력이 2개이고 다음 Layer에는 뉴런이 3개 있습니다. 우선 Bias와 활성화 함수는 생략하겠습니다.

$$
X=\begin{bmatrix}10&20\end{bmatrix}
$$

첫 번째 입력 $$x_1$$과 두 번째 입력 $$x_2$$가 세 뉴런에 모두 연결되어 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="첫째 입력의 가중치는 1, 3, 5이고 둘째 입력의 가중치는 2, 4, 6입니다." width="394" height="350" viewBox="0 0 394 350" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 입력과 세 출력 뉴런의 연결</title>
<desc>첫째 입력의 가중치는 1, 3, 5이고 둘째 입력의 가중치는 2, 4, 6입니다.</desc>
<rect width="394" height="350" fill="#fff" rx="10"/>
<path d="M57 77 H86 Q94 77 94 69 V38 Q94 30 102 30 H234 Q242 30 242 38 V86 Q242 94 250 94 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="15.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="34.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₁₁ = 1</text>
<path d="M60 86 H257 Q265 86 265 94 V161 Q265 169 273 169 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="71.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="90.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₁₂ = 3</text>
<path d="M57 95 H86 Q94 95 94 103 V134 Q94 142 102 142 H280 Q288 142 288 150 V236 Q288 244 296 244 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="127.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="146.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₁₃ = 5</text>
<path d="M57 255 H86 Q94 255 94 247 V216 Q94 208 102 208 H234 Q242 208 242 200 V114 Q242 106 250 106 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="193.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="212.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₂₁ = 2</text>
<path d="M60 264 H257 Q265 264 265 256 V189 Q265 181 273 181 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="249.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="268.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₂₂ = 4</text>
<path d="M57 273 H86 Q94 273 94 281 V312 Q94 320 102 320 H280 Q288 320 288 312 V264 Q288 256 296 256 H320 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="118.5" y="305.5" width="95" height="29" rx="14.5" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="166" y="324.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">w₂₃ = 6</text>
<circle cx="41" cy="86" r="19" fill="#d1e2f2" stroke="#5889ba"/>
<text x="41" y="91.4" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">x₁</text>
<circle cx="41" cy="264" r="19" fill="#d1e2f2" stroke="#5889ba"/>
<text x="41" y="269.4" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">x₂</text>
<circle cx="345" cy="100" r="19" fill="#dfead8" stroke="#618349"/>
<text x="345" y="105.4" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">h₁</text>
<circle cx="345" cy="175" r="19" fill="#dfead8" stroke="#618349"/>
<text x="345" y="180.4" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">h₂</text>
<circle cx="345" cy="250" r="19" fill="#dfead8" stroke="#618349"/>
<text x="345" y="255.4" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">h₃</text>
</svg>
</div>

각 연결선에 있는 숫자를 표로 옮겨 보겠습니다. $$w_{ij}$$에서 $$i$$는 출발하는 입력 번호이고 $$j$$는 도착하는 뉴런 번호입니다.

| 출발하는 입력 | $$h_1$$으로 | $$h_2$$로 | $$h_3$$으로 |
|---|---:|---:|---:|
| $$x_1=10$$ | $$w_{11}=1$$ | $$w_{12}=3$$ | $$w_{13}=5$$ |
| $$x_2=20$$ | $$w_{21}=2$$ | $$w_{22}=4$$ | $$w_{23}=6$$ |

$$h_1$$을 계산할 때는 어떤 숫자를 사용해야 할까요? 첫 번째 뉴런으로 들어오는 연결선 두 개를 따라가면 가중치 1과 2가 나옵니다. 표에서는 첫 번째 <strong>열</strong>입니다.

$$
\begin{aligned}
h_1&=10\times1+20\times2=50\\
h_2&=10\times3+20\times4=110\\
h_3&=10\times5+20\times6=170
\end{aligned}
$$

세 계산을 한 번에 표현한 것이 행렬곱입니다.

$$
\underbrace{\begin{bmatrix}10&20\end{bmatrix}}_{X\ (1\times2)}
\underbrace{\begin{bmatrix}1&3&5\\2&4&6\end{bmatrix}}_{W\ (2\times3)}
=\underbrace{\begin{bmatrix}50&110&170\end{bmatrix}}_{H\ (1\times3)}
$$

여기서 자주 헷갈리는 부분이 있습니다. $$X$$와 $$W$$ 모두 행렬이지만, 행과 열의 의미는 서로 다릅니다.

| 행렬 | 행 | 열 |
|---|---|---|
| 입력 $$X$$ | 몇 번째 Sample인가? | 어떤 입력 Feature인가? |
| 가중치 $$W$$ | 어떤 입력 Feature에서 왔는가? | 어떤 출력 뉴런으로 가는가? |
| 출력 $$H$$ | 몇 번째 Sample의 결과인가? | 어떤 뉴런의 출력인가? |

### 이해도 확인 65

이번에는 입력이 3개이고 출력 뉴런이 2개입니다. Bias와 활성화 함수는 사용하지 않습니다.

$$
X=\begin{bmatrix}2&3&4\end{bmatrix},\qquad
W=\begin{bmatrix}1&4\\2&5\\3&6\end{bmatrix}
$$

1. $$X$$와 $$W$$의 Shape은 각각 어떻게 되나요?
2. $$H=XW$$의 Shape은 어떻게 되나요?
3. $$h_1$$과 $$h_2$$를 직접 계산해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. X는 (1, 3), W는 (3, 2)입니다.<br>2. H는 (1, 2)입니다.<br>3. \(h_{1}\) = 2 × 1 + 3 × 2 + 4 × 3 = 20, \(h_{2}\) = 2 × 4 + 3 × 5 + 4 × 6 = 47입니다.</div>

### 11-9-2. 여러 Sample을 동시에 입력하는 경우

방금 계산한 Sample 외에 두 개의 Sample을 더 가져왔습니다.

$$
X=\begin{bmatrix}2&3&4\\1&2&3\\5&6&7\end{bmatrix},\qquad
W=\begin{bmatrix}1&4\\2&5\\3&6\end{bmatrix}
$$

첫 번째 행을 계산하면 앞에서 구한 $$[20,47]$$이 나옵니다. 두 번째 행을 계산할 때는 새 Weight가 필요할까요?

$$
\begin{aligned}
H_{21}&=1\times1+2\times2+3\times3=14\\
H_{22}&=1\times4+2\times5+3\times6=32
\end{aligned}
$$

첫 번째 행에 사용한 Weight를 그대로 사용했습니다. 세 번째 행도 동일합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="세 입력 행은 같은 가중치 행렬을 사용하고 각 행의 결과가 출력의 같은 행에 놓입니다." width="577" height="178" viewBox="0 0 577 178" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>여러 Sample이 공유하는 가중치</title>
<desc>세 입력 행은 같은 가중치 행렬을 사용하고 각 행의 결과가 출력의 같은 행에 놓입니다.</desc>
<rect width="577" height="178" fill="#fff" rx="10"/>
<text x="96" y="31.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">X  (3 × 3)</text>
<rect x="24" y="50" width="144" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="54" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">2</text>
<text x="96" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3</text>
<text x="138" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">4</text>
<rect x="24" y="88" width="144" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="54" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">1</text>
<text x="96" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">2</text>
<text x="138" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3</text>
<rect x="24" y="126" width="144" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="54" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">5</text>
<text x="96" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">6</text>
<text x="138" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">7</text>
<text x="294" y="31.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">W  (3 × 2)</text>
<rect x="238" y="50" width="112" height="32" rx="9" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="270.5" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">1</text>
<text x="317.5" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">4</text>
<rect x="238" y="88" width="112" height="32" rx="9" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="270.5" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">2</text>
<text x="317.5" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">5</text>
<rect x="238" y="126" width="112" height="32" rx="9" fill="#f5f8fc" stroke="#d6dee3"/>
<text x="270.5" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">3</text>
<text x="317.5" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">6</text>
<text x="488" y="31.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">H  (3 × 2)</text>
<rect x="424" y="50" width="128" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="460.5" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">20</text>
<text x="515.5" y="70.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">47</text>
<rect x="424" y="88" width="128" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="460.5" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">14</text>
<text x="515.5" y="108.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">32</text>
<rect x="424" y="126" width="128" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="460.5" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">38</text>
<text x="515.5" y="146.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">92</text>
<text x="203" y="111.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:22px;font-weight:600;letter-spacing:0">×</text>
<text x="387" y="110.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:20px;font-weight:600;letter-spacing:0">=</text>
</svg>
</div>

$$
H=XW=\begin{bmatrix}20&47\\14&32\\38&92\end{bmatrix}
$$

한 번에 처리하는 Sample 수를 Batch Size라고 하겠습니다. Batch Size가 $$B$$, 입력 Feature 수가 $$N_{\mathrm{in}}$$, 출력 뉴런 수가 $$N_{\mathrm{out}}$$이면 다음 관계가 성립합니다.

$$
\underbrace{X}_{B\times N_{\mathrm{in}}}
\underbrace{W}_{N_{\mathrm{in}}\times N_{\mathrm{out}}}
=\underbrace{H}_{B\times N_{\mathrm{out}}}
$$

### 이해도 확인 66

Replay Buffer에서 경험 256개를 추출했습니다. 각 Observation은 $$[e_{\mathrm{cte}},e_{\mathrm{heading}},v,\omega]$$이고, 첫 번째 Hidden Layer에 뉴런이 128개 있습니다.

1. 입력 행렬 $$X$$의 Shape은 어떻게 되나요?
2. 가중치 행렬 $$W$$의 Shape은 어떻게 되나요?
3. 출력 행렬 $$H$$의 Shape은 어떻게 되나요?
4. Weight는 총 몇 개인가요?
5. Batch Size를 512로 늘리면 Weight 개수도 증가하나요?
6. 학습할 때 256개씩 입력했는데 실제 로봇에서는 현재 Observation 하나만 넣어도 되는 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. X = (256, 4)입니다.<br>2. W = (4, 128)입니다.<br>3. H = (256, 128)입니다.<br>4. 뉴런마다 4개씩 필요하므로 4 × 128 = 512개입니다.<br>5. 아니요. 출력 행 수만 512로 늘어납니다.<br>6. 모든 Sample에 같은 W를 곱하므로 입력이 한 행뿐이어도 (1, 4) × (4, 128)의 계산이 가능합니다.</div>

<strong>뉴런이 128개이므로 Weight도 128개일까요?</strong>

뉴런 하나가 CTE, Heading Error, 선속도, 각속도를 모두 입력받습니다. 이 네 입력에 각각 곱할 값이 필요합니다. 따라서 128은 가중치 행렬의 열 개수이고 실제 Weight 개수는 $$4\times128=512$$개입니다.

또한 한 개만 입력해도 계산되는 이유와 처음 보는 상황에서도 주행을 잘하는 이유를 구분해야 합니다.

| 상황 | 행렬곱 |
|---|---|
| 학습할 때 | $$(256,4)\times(4,128)\rightarrow(256,128)$$ |
| 로봇에서 추론할 때 | $$(1,4)\times(4,128)\rightarrow(1,128)$$ |

한 행만 입력해도 계산이 가능한 이유는 행마다 같은 $$W$$를 사용하기 때문입니다. 처음 보는 주행 상황에서도 그 출력이 적절한지는 앞에서 살펴본 일반화의 문제입니다.

### 11-9-3. 행렬 연산에 Bias 추가하기

출력 뉴런 두 개에 각각 $$+1$$, $$-2$$라는 Bias를 더해 보겠습니다.

$$
b=\begin{bmatrix}1&-2\end{bmatrix}
$$

첫 번째 뉴런에는 어느 Sample이 입력되어도 1을 더하고, 두 번째 뉴런에는 항상 2를 뺍니다. 계산 과정을 펼쳐 쓰면 다음과 같습니다.

$$
Z=\begin{bmatrix}20&47\\14&32\\38&92\end{bmatrix}
+\begin{bmatrix}1&-2\\1&-2\\1&-2\end{bmatrix}
=\begin{bmatrix}21&45\\15&30\\39&90\end{bmatrix}
$$

위 식에는 숫자가 여섯 개 보이지만 학습할 Bias는 두 개입니다. 각 출력 뉴런에 하나씩 두고 모든 Sample에 같은 값을 더합니다. 앞으로는 이 연산을 $$Z=XW+b$$로 줄여 쓰겠습니다.

$$
\boxed{\text{파라미터 수}=N_{\mathrm{in}}N_{\mathrm{out}}+N_{\mathrm{out}}}
$$

### 이해도 확인 67

Batch Size가 64, 입력 Feature가 10개, 출력 뉴런이 256개입니다. Bias를 사용하고 활성화 함수는 생략합니다.

1. $$X$$의 Shape은 어떻게 되나요?
2. $$W$$의 Shape은 어떻게 되나요?
3. Weight는 몇 개인가요?
4. Bias는 몇 개인가요?
5. 학습할 파라미터는 총 몇 개인가요?
6. $$H=XW+b$$의 Shape은 어떻게 되나요?
7. 실제 주행 중 Sample 하나만 입력하면 출력 Shape은 어떻게 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. X = (64, 10)입니다.<br>2. W = (10, 256)입니다.<br>3. 10 × 256 = 2,560개입니다.<br>4. 출력 뉴런마다 1개씩 총 256개입니다.<br>5. 2,560 + 256 = 2,816개입니다.<br>6. H = (64, 256)입니다.<br>7. H = (1, 256)입니다.</div>

### 11-9-4. 행렬 연산에 Activation Function 추가하기

앞에서 ReLU를 적용하기 전의 값과 적용한 뒤의 값을 구분하겠습니다.

$$
\begin{aligned}
Z&=XW+b\\
H&=\operatorname{ReLU}(Z)
\end{aligned}
$$

예를 들어 $$Z$$의 첫 번째 행이 $$[2,2,-2]$$라면 각 원소에 ReLU를 적용한 결과는 $$[2,2,0]$$입니다. 행과 열의 개수는 그대로입니다.

### 이해도 확인 68

다음 세 행렬이 주어졌습니다.

$$
X=\begin{bmatrix}1&2\\3&4\\-1&2\end{bmatrix},\qquad
W_1=\begin{bmatrix}1&-1&2\\2&1&-1\end{bmatrix},\qquad
b_1=\begin{bmatrix}-3&1&-2\end{bmatrix}
$$

1. $$XW_1$$을 계산해 보세요.
2. $$Z_1=XW_1+b_1$$을 계산해 보세요.
3. $$H_1=\operatorname{ReLU}(Z_1)$$을 계산해 보세요.
4. 이 Layer의 학습 파라미터는 몇 개인가요?
5. ReLU를 적용하면서 추가된 학습 파라미터가 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(XW_{1}\) = [[5, 1, 0], [11, 1, 2], [3, 3, −4]]입니다.<br>2. \(Z_{1}\) = [[2, 2, −2], [8, 2, 0], [0, 4, −6]]입니다.<br>3. \(H_{1}\) = [[2, 2, 0], [8, 2, 0], [0, 4, 0]]입니다.<br>4. Weight 6개와 Bias 3개를 합쳐 9개입니다.<br>5. 없습니다. 일반 ReLU는 파라미터 없이 각 원소와 0 중 큰 값을 선택합니다.</div>

세 번째 Sample에 해당하는 $$[-1,2]$$만 따로 확인해 보겠습니다.

$$
\begin{aligned}
[-1,2]W_1&=[-1+4,\ 1+2,\ -2-2]=[3,3,-4]\\
[3,3,-4]+b_1&=[0,4,-6]\\
\operatorname{ReLU}([0,4,-6])&=[0,4,0]
\end{aligned}
$$

전체 Batch에 대해 정리하면 다음과 같습니다.

$$
\underbrace{\begin{bmatrix}5&1&0\\11&1&2\\3&3&-4\end{bmatrix}}_{XW_1}
\xrightarrow{+b_1}
\underbrace{\begin{bmatrix}2&2&-2\\8&2&0\\0&4&-6\end{bmatrix}}_{Z_1}
\xrightarrow{\mathrm{ReLU}}
\underbrace{\begin{bmatrix}2&2&0\\8&2&0\\0&4&0\end{bmatrix}}_{H_1}
$$

### 11-9-5. 여러 Layer 연결하기

첫 번째 Layer에서 출력한 $$H_1$$을 다음 Layer의 입력으로 사용하겠습니다. 이번에는 로봇이 좌회전과 우회전 중 하나를 선택해야 합니다. 출력 두 개는 순서대로 각 행동의 Q값입니다.

$$
H_1=\begin{bmatrix}2&2&0\\8&2&0\\0&4&0\end{bmatrix},\quad
W_2=\begin{bmatrix}1&-1\\-1&2\\2&1\end{bmatrix},\quad
b_2=\begin{bmatrix}1&0\end{bmatrix}
$$

### 이해도 확인 69

1. $$Y=H_1W_2+b_2$$를 계산해 보세요.
2. 각 Sample에서 Greedy Policy가 선택할 행동은 무엇인가요?
3. 첫 번째 Layer까지 포함한 전체 파라미터 수는 몇 개인가요?
4. 마지막 출력에도 ReLU를 적용하면 Q값을 표현할 때 어떤 문제가 생길까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. Y = [[1, 2], [7, −4], [−3, 8]]입니다.<br>2. 각 행에서 더 큰 값을 선택하므로 우회전, 좌회전, 우회전입니다.<br>3. 첫 층 9개, 두 번째 층 3 × 2 + 2 = 8개로 총 17개입니다.<br>4. 음수인 Q값이 모두 0이 됩니다. 손해의 크기가 다른 두 행동을 구분하지 못할 수 있습니다.</div>

$$
\begin{aligned}
H_1W_2&=\begin{bmatrix}0&2\\6&-4\\-4&8\end{bmatrix}\\
Y&=\begin{bmatrix}0&2\\6&-4\\-4&8\end{bmatrix}
+\begin{bmatrix}1&0\\1&0\\1&0\end{bmatrix}
=\begin{bmatrix}1&2\\7&-4\\-3&8\end{bmatrix}
\end{aligned}
$$

| Sample | 좌회전 Q값 | 우회전 Q값 | 선택 |
|---|---:|---:|---|
| 1 | 1 | 2 | 우회전 |
| 2 | 7 | −4 | 좌회전 |
| 3 | −3 | 8 | 우회전 |

이번에는 마지막에 ReLU를 적용해도 세 행동 선택이 바뀌지 않습니다. 그렇다면 문제가 없을까요?

다른 상태에서 좌회전과 우회전의 Q값이 $$[-2,-10]$$이라고 해 보겠습니다. 두 행동을 비교하면 좌회전이 8만큼 유리합니다. 그런데 ReLU를 통과시키면 $$[0,0]$$이 되어 두 행동의 차이가 사라집니다.

Q값은 기대 누적 보상이므로 음수가 될 수 있습니다. 마지막 Layer에 어떤 함수를 적용할지는 <strong>출력되는 값이 무엇을 의미하는가</strong>에 따라 달라집니다.

## 11-10. 출력값에 맞는 Activation Function 선택하기

이번에는 신경망이 좌회전과 우회전의 Q값 대신 로봇에 보낼 목표 선속도를 직접 출력한다고 가정하겠습니다. 마지막 행렬 연산 결과가 $$z=7$$이라고 해서 로봇에 7 m/s를 명령해도 될까요?

### 11-10-1. Sigmoid

로봇이 전진만 가능하고 최고 속도가 1.5 m/s라면, 우선 출력값을 0과 1 사이로 변환한 뒤 1.5를 곱할 수 있습니다.

$$
\sigma(z)=\frac{1}{1+e^{-z}},\qquad v=1.5\sigma(z)
$$

### 이해도 확인 70

1. $$z=0$$이면 선속도는 얼마인가요?
2. $$z$$가 매우 큰 양수이면 어디에 가까워질까요?
3. $$z$$가 절댓값이 매우 큰 음수이면 어디에 가까워질까요?
4. 이 식을 그대로 사용해서 후진할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1.5 × 0.5 = 0.75 m/s입니다.<br>2. 1.5 m/s에 가까워집니다.<br>3. 0 m/s에 가까워집니다.<br>4. 후진할 수 없습니다. 유한한 입력에서 Sigmoid의 출력은 항상 양수입니다.</div>

$$z=0$$에서 Sigmoid의 출력은 0.5입니다. 선속도는 $$1.5\times0.5=0.75$$ m/s가 됩니다. 수학적으로 유한한 $$z$$에 대해 $$0<\sigma(z)<1$$이므로 이 식만으로는 정확히 0인 정지 명령도 만들 수 없습니다.

### 11-10-2. Tanh (Hyperbolic Tangent)

후진과 양방향 회전을 모두 허용하려면 음수와 양수를 출력할 수 있는 함수를 생각해 볼 수 있습니다.

$$
\tanh(z)=\frac{e^z-e^{-z}}{e^z+e^{-z}}
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="입력 0에서 Sigmoid는 0.5, Tanh는 0입니다. Tanh의 하한은 −1이고 Sigmoid의 하한은 0입니다." width="602" height="305" viewBox="0 0 602 305" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Sigmoid와 Tanh</title>
<desc>입력 0에서 Sigmoid는 0.5, Tanh는 0입니다. Tanh의 하한은 −1이고 Sigmoid의 하한은 0입니다.</desc>
<rect width="602" height="305" fill="#fff" rx="10"/>
<path d="M72 259 H552" fill="none" stroke="#e0e7ec" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="46" y="263.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-1</text>
<path d="M72 207 H552" fill="none" stroke="#e0e7ec" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="46" y="211.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-0.5</text>
<path d="M72 155 H552" fill="none" stroke="#95a5b6" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="46" y="159.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0</text>
<path d="M72 103 H552" fill="none" stroke="#e0e7ec" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="46" y="107.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0.5</text>
<path d="M72 51 H552" fill="none" stroke="#e0e7ec" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="46" y="55.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">1</text>
<path d="M312 43 V267" fill="none" stroke="#95a5b6" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M72.00 153.13 L75.00 153.04 L78.00 152.94 L81.00 152.83 L84.00 152.72 L87.00 152.61 L90.00 152.49 L93.00 152.37 L96.00 152.23 L99.00 152.10 L102.00 151.95 L105.00 151.80 L108.00 151.64 L111.00 151.47 L114.00 151.30 L117.00 151.12 L120.00 150.93 L123.00 150.73 L126.00 150.52 L129.00 150.30 L132.00 150.07 L135.00 149.83 L138.00 149.58 L141.00 149.31 L144.00 149.04 L147.00 148.75 L150.00 148.45 L153.00 148.14 L156.00 147.81 L159.00 147.47 L162.00 147.11 L165.00 146.74 L168.00 146.35 L171.00 145.95 L174.00 145.52 L177.00 145.08 L180.00 144.63 L183.00 144.15 L186.00 143.65 L189.00 143.14 L192.00 142.60 L195.00 142.05 L198.00 141.47 L201.00 140.87 L204.00 140.25 L207.00 139.60 L210.00 138.94 L213.00 138.24 L216.00 137.53 L219.00 136.79 L222.00 136.03 L225.00 135.24 L228.00 134.43 L231.00 133.59 L234.00 132.73 L237.00 131.84 L240.00 130.93 L243.00 129.99 L246.00 129.03 L249.00 128.04 L252.00 127.03 L255.00 126.00 L258.00 124.94 L261.00 123.86 L264.00 122.76 L267.00 121.63 L270.00 120.49 L273.00 119.33 L276.00 118.15 L279.00 116.95 L282.00 115.74 L285.00 114.51 L288.00 113.26 L291.00 112.01 L294.00 110.74 L297.00 109.47 L300.00 108.18 L303.00 106.89 L306.00 105.60 L309.00 104.30 L312.00 103.00 L315.00 101.70 L318.00 100.40 L321.00 99.11 L324.00 97.82 L327.00 96.53 L330.00 95.26 L333.00 93.99 L336.00 92.74 L339.00 91.49 L342.00 90.26 L345.00 89.05 L348.00 87.85 L351.00 86.67 L354.00 85.51 L357.00 84.37 L360.00 83.24 L363.00 82.14 L366.00 81.06 L369.00 80.00 L372.00 78.97 L375.00 77.96 L378.00 76.97 L381.00 76.01 L384.00 75.07 L387.00 74.16 L390.00 73.27 L393.00 72.41 L396.00 71.57 L399.00 70.76 L402.00 69.97 L405.00 69.21 L408.00 68.47 L411.00 67.76 L414.00 67.06 L417.00 66.40 L420.00 65.75 L423.00 65.13 L426.00 64.53 L429.00 63.95 L432.00 63.40 L435.00 62.86 L438.00 62.35 L441.00 61.85 L444.00 61.37 L447.00 60.92 L450.00 60.48 L453.00 60.05 L456.00 59.65 L459.00 59.26 L462.00 58.89 L465.00 58.53 L468.00 58.19 L471.00 57.86 L474.00 57.55 L477.00 57.25 L480.00 56.96 L483.00 56.69 L486.00 56.42 L489.00 56.17 L492.00 55.93 L495.00 55.70 L498.00 55.48 L501.00 55.27 L504.00 55.07 L507.00 54.88 L510.00 54.70 L513.00 54.53 L516.00 54.36 L519.00 54.20 L522.00 54.05 L525.00 53.90 L528.00 53.77 L531.00 53.63 L534.00 53.51 L537.00 53.39 L540.00 53.28 L543.00 53.17 L546.00 53.06 L549.00 52.96 L552.00 52.87" fill="none" stroke="#1b4c82" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M72.00 258.93 L75.00 258.92 L78.00 258.91 L81.00 258.91 L84.00 258.90 L87.00 258.89 L90.00 258.87 L93.00 258.86 L96.00 258.84 L99.00 258.83 L102.00 258.81 L105.00 258.79 L108.00 258.77 L111.00 258.74 L114.00 258.72 L117.00 258.69 L120.00 258.65 L123.00 258.62 L126.00 258.58 L129.00 258.53 L132.00 258.49 L135.00 258.43 L138.00 258.37 L141.00 258.31 L144.00 258.23 L147.00 258.15 L150.00 258.06 L153.00 257.97 L156.00 257.86 L159.00 257.74 L162.00 257.61 L165.00 257.46 L168.00 257.30 L171.00 257.13 L174.00 256.93 L177.00 256.71 L180.00 256.48 L183.00 256.22 L186.00 255.93 L189.00 255.61 L192.00 255.26 L195.00 254.87 L198.00 254.45 L201.00 253.98 L204.00 253.47 L207.00 252.90 L210.00 252.28 L213.00 251.60 L216.00 250.85 L219.00 250.03 L222.00 249.14 L225.00 248.15 L228.00 247.08 L231.00 245.90 L234.00 244.62 L237.00 243.22 L240.00 241.70 L243.00 240.05 L246.00 238.25 L249.00 236.31 L252.00 234.21 L255.00 231.94 L258.00 229.49 L261.00 226.87 L264.00 224.06 L267.00 221.06 L270.00 217.85 L273.00 214.45 L276.00 210.85 L279.00 207.05 L282.00 203.06 L285.00 198.88 L288.00 194.51 L291.00 189.98 L294.00 185.30 L297.00 180.47 L300.00 175.53 L303.00 170.48 L306.00 165.37 L309.00 160.20 L312.00 155.00 L315.00 149.80 L318.00 144.63 L321.00 139.52 L324.00 134.47 L327.00 129.53 L330.00 124.70 L333.00 120.02 L336.00 115.49 L339.00 111.12 L342.00 106.94 L345.00 102.95 L348.00 99.15 L351.00 95.55 L354.00 92.15 L357.00 88.94 L360.00 85.94 L363.00 83.13 L366.00 80.51 L369.00 78.06 L372.00 75.79 L375.00 73.69 L378.00 71.75 L381.00 69.95 L384.00 68.30 L387.00 66.78 L390.00 65.38 L393.00 64.10 L396.00 62.92 L399.00 61.85 L402.00 60.86 L405.00 59.97 L408.00 59.15 L411.00 58.40 L414.00 57.72 L417.00 57.10 L420.00 56.53 L423.00 56.02 L426.00 55.55 L429.00 55.13 L432.00 54.74 L435.00 54.39 L438.00 54.07 L441.00 53.78 L444.00 53.52 L447.00 53.29 L450.00 53.07 L453.00 52.87 L456.00 52.70 L459.00 52.54 L462.00 52.39 L465.00 52.26 L468.00 52.14 L471.00 52.03 L474.00 51.94 L477.00 51.85 L480.00 51.77 L483.00 51.69 L486.00 51.63 L489.00 51.57 L492.00 51.51 L495.00 51.47 L498.00 51.42 L501.00 51.38 L504.00 51.35 L507.00 51.31 L510.00 51.28 L513.00 51.26 L516.00 51.23 L519.00 51.21 L522.00 51.19 L525.00 51.17 L528.00 51.16 L531.00 51.14 L534.00 51.13 L537.00 51.11 L540.00 51.10 L543.00 51.09 L546.00 51.09 L549.00 51.08 L552.00 51.07" fill="none" stroke="#518135" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"/>
<circle cx="312" cy="103" r="4" fill="#1b4c82" stroke="white"/>
<circle cx="312" cy="155" r="4" fill="#518135" stroke="white"/>
<text x="72" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-4</text>
<text x="132" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-3</text>
<text x="192" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-2</text>
<text x="252" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">-1</text>
<text x="312" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0</text>
<text x="372" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">1</text>
<text x="432" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">2</text>
<text x="492" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">3</text>
<text x="552" y="289.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">4</text>
<text x="578" y="289.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">z</text>
<path d="M148 22 H180" fill="none" stroke="#1b4c82" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="224" y="26.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Sigmoid</text>
<path d="M353 22 H385" fill="none" stroke="#518135" stroke-width="2.5" stroke-linecap="round" stroke-linejoin="round"/>
<text x="420" y="26.7" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Tanh</text>
</svg>
</div>

선속도 범위를 $$-1.5$$에서 $$+1.5$$ m/s, 각속도 범위를 $$-0.8$$에서 $$+0.8$$ rad/s로 설정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="선속도는 Tanh 출력에 1.5를, 각속도는 0.8을 곱합니다." width="792" height="195" viewBox="0 0 792 195" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 속도의 출력 범위 변환</title>
<desc>선속도는 Tanh 출력에 1.5를, 각속도는 0.8을 곱합니다.</desc>
<rect width="792" height="195" fill="#fff" rx="10"/>
<rect x="11" y="69.5" width="122" height="55" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="72" y="101.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Observation</text>
<path d="M133 97 H162 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="168" y="69.5" width="142" height="55" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="239" y="101.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Neural Network</text>
<path d="M310 89 H321 Q329 89 329 81 V50 Q329 42 337 42 H345 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="351" y="16" width="72" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="387" y="46.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">z_v</text>
<path d="M423 42 H448 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="454" y="16" width="82" height="52" rx="16" fill="#dfeafa" stroke="#567fdb"/>
<text x="495" y="46.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Tanh</text>
<path d="M536 42 H561 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="567" y="16" width="80" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="607" y="46.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">× 1.5</text>
<path d="M647 42 H672 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="678" y="16" width="100" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="728" y="46.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">선속도 v</text>
<path d="M310 105 H321 Q329 105 329 113 V144 Q329 152 337 152 H345 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="351" y="126" width="72" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="387" y="156.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">z_ω</text>
<path d="M423 152 H448 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="454" y="126" width="82" height="52" rx="16" fill="#dfeafa" stroke="#567fdb"/>
<text x="495" y="156.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Tanh</text>
<path d="M536 152 H561 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="567" y="126" width="80" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="607" y="156.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">× 0.8</text>
<path d="M647 152 H672 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="678" y="126" width="100" height="52" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="728" y="156.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">각속도 ω</text>
</svg>
</div>

신경망의 마지막 두 출력이 $$z_v=1$$, $$z_\omega=-2$$이면 다음과 같습니다.

$$
\begin{aligned}
v&=1.5\tanh(1)\approx1.5\times0.7616=1.1424\ \mathrm{m/s}\\
\omega&=0.8\tanh(-2)\approx0.8\times(-0.9640)=-0.7712\ \mathrm{rad/s}
\end{aligned}
$$

#### 전진과 후진의 최대 속도가 다르다면?

최대 후진 속도가 $$-0.5$$ m/s이고 최대 전진 속도는 $$1.5$$ m/s라면 어떻게 해야 할까요?

Tanh의 출력을 $$u$$라고 하고, 실제 명령을 $$v=au+b$$로 두겠습니다. $$u$$가 각각 $$-1$$과 $$+1$$에 접근할 때 원하는 양 끝값이 나오도록 두 식을 세웁니다.

$$
\begin{aligned}
-a+b&=v_{\min}\\
a+b&=v_{\max}
\end{aligned}
$$

두 식을 빼면 범위의 절반인 $$a$$를, 더하면 범위의 중앙값인 $$b$$를 구할 수 있습니다.

$$
\boxed{a=\frac{v_{\max}-v_{\min}}{2},\qquad b=\frac{v_{\max}+v_{\min}}{2}}
$$

따라서 이번 예제에서는 $$v=1.0\tanh(z)+0.5$$입니다.

### 이해도 확인 71

1. $$z\rightarrow+\infty$$일 때 $$v$$는 얼마에 가까워지나요?
2. $$z\rightarrow-\infty$$일 때는 얼마에 가까워지나요?
3. $$z=0$$이면 $$v$$는 얼마인가요?
4. 정지하려면 $$\tanh(z)$$가 얼마여야 하나요?
5. 속도 범위를 $$-1$$에서 $$+2$$ m/s로 변경하면 $$a$$와 $$b$$는 각각 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1.5 m/s입니다.<br>2. −0.5 m/s입니다.<br>3. tanh(0) = 0이므로 0.5 m/s입니다.<br>4. tanh(z) = −0.5일 때 정지합니다.<br>5. a = (2 − (−1)) ÷ 2 = 1.5, b = (2 + (−1)) ÷ 2 = 0.5입니다.</div>

여기서 $$z=0$$이면 $$\tanh(0)=0$$입니다. 따라서 $$v=1.0\times0+0.5=0.5$$ m/s입니다. 비대칭 범위에서는 신경망의 출력 0이 <strong>허용 범위의 중앙값</strong>에 대응합니다.

### 이해도 확인 72

이번에는 선속도와 각속도를 동시에 계산해 보겠습니다.

| 제어값 | 하한 | 상한 |
|---|---:|---:|
| 선속도 $$v$$ | −0.4 m/s | 1.2 m/s |
| 각속도 $$\omega$$ | −0.6 rad/s | 0.6 rad/s |

$$
v=a_1\tanh(z_1)+b_1,\qquad \omega=a_2\tanh(z_2)+b_2
$$

1. $$a_1$$과 $$b_1$$은 각각 얼마인가요?
2. $$a_2$$와 $$b_2$$는 각각 얼마인가요?
3. $$z_1=z_2=0$$이면 두 명령은 얼마인가요?
4. 완전히 정지하려면 $$\tanh(z_1)$$과 $$\tanh(z_2)$$는 각각 얼마여야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(a_{1}\) = 0.8, \(b_{1}\) = 0.4입니다.<br>2. \(a_{2}\) = 0.6, \(b_{2}\) = 0입니다.<br>3. 선속도 0.4 m/s, 각속도 0 rad/s입니다.<br>4. tanh(\(z_{1}\)) = −0.5, tanh(\(z_{2}\)) = 0입니다.</div>

정지 조건을 계산할 때 선속도 하한 $$-0.4$$를 그대로 넣기 쉽습니다. 식에 대입해서 확인해 보겠습니다.

$$
\begin{aligned}
0&=0.8\tanh(z_1)+0.4\\
\tanh(z_1)&=-\frac{0.4}{0.8}=-0.5
\end{aligned}
$$

$$-0.4$$는 실제 선속도의 하한이고 $$-0.5$$는 정지할 때 필요한 Tanh의 출력입니다. 신경망이 Tanh에 입력할 원래 값까지 구하면 $$z_1=\operatorname{arctanh}(-0.5)\approx-0.5493$$입니다.

### 11-10-3. Softmax

이번에는 좌회전, 직진, 우회전 중 하나를 확률적으로 선택하는 Actor를 생각해 보겠습니다.

신경망이 $$Z=[1,2,3]$$을 출력했습니다. 이 숫자들은 아직 확률로 변환하기 전의 점수입니다. 각각을 Logit이라고 합니다.

$$
\pi(a_i\mid s)=\frac{e^{z_i}}{\sum_{j=1}^{K}e^{z_j}}
$$

| 행동 | Logit | 지수 함수 적용 | 전체 합으로 나눈 확률 |
|---|---:|---:|---:|
| 좌회전 | 1 | 2.718 | 0.090 |
| 직진 | 2 | 7.389 | 0.245 |
| 우회전 | 3 | 20.086 | 0.665 |
| 합계 | | 30.193 | 1.000 |

현재 가장 확률이 높은 행동은 우회전입니다. 이 분포에서 샘플링한다면 좌회전이나 직진이 선택될 수도 있습니다.

### 이해도 확인 73

1. $$Z=[0,0,0]$$이면 각 행동의 확률은 얼마인가요?
2. $$Z=[10,10,10]$$이면 어떻게 되나요?
3. Softmax에서 중요한 것은 각 Logit의 절대 크기일까요, Logit 사이의 차이일까요?
4. 세 출력에 각각 Sigmoid를 적용해도 확률의 합이 항상 1이 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 세 행동 모두 1/3입니다.<br>2. 세 행동 모두 1/3입니다.<br>3. Logit 사이의 상대적인 차이입니다.<br>4. 아니요. 예를 들어 세 입력이 모두 0이면 각각 0.5가 되어 합은 1.5입니다.</div>

모든 점수에 같은 상수 $$c$$를 더하면 분자와 분모에 공통으로 $$e^c$$가 곱해집니다.

$$
\frac{e^{z_i+c}}{\sum_j e^{z_j+c}}=\frac{e^c e^{z_i}}{e^c\sum_j e^{z_j}}=\frac{e^{z_i}}{\sum_j e^{z_j}}
$$

따라서 $$[1,2,3]$$, $$[11,12,13]$$, $$[-3,-2,-1]$$은 모두 같은 확률분포를 만듭니다. 가장 큰 Logit을 모든 원소에서 빼도 결과가 같으므로 지수 함수 계산에서 너무 큰 값이 나오는 것을 피할 때도 이 성질을 활용합니다.

### 11-10-4. Activation Function 정리

| 출력이 의미하는 값 | 예시 | 사용할 수 있는 함수 |
|---|---|---|
| 중간 특징 | Hidden Layer의 뉴런 출력 | ReLU |
| 0과 1 사이의 값 | 전진 속도의 비율 | Sigmoid |
| 부호가 있는 제한된 제어값 | 선속도, 각속도 | Tanh와 범위 변환 |
| 여러 행동 중 하나를 선택할 확률 | 이산 행동 Actor | Softmax |
| 기대 누적 보상 | $$V(s)$$, $$Q(s,a)$$ | 별도 범위 제한이 없는 선형 출력층 |

### 이해도 확인 74

이산 행동을 사용하는 PPO Actor입니다. Batch Size는 64이고 Observation은 10차원입니다. Hidden Layer에는 뉴런이 128개 있고, 선택할 수 있는 행동은 4개입니다.

1. 입력 행렬과 Hidden Layer 출력의 Shape은 각각 어떻게 되나요?
2. Logit 행렬의 Shape은 어떻게 되나요?
3. Softmax를 적용한 행렬의 Shape은 어떻게 되나요?
4. 한 행의 합과 전체 행렬 원소의 합은 각각 얼마인가요?
5. 같은 네 행동의 Q값을 출력하는 DQN에도 마지막에 Softmax를 적용하는 것이 적절할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 입력은 (64, 10), Hidden Layer 출력은 (64, 128)입니다.<br>2. 행동이 4개이므로 (64, 4)입니다.<br>3. 각 행의 Logit을 확률로 바꾸어도 (64, 4)입니다.<br>4. 행의 합은 1, 전체 합은 64입니다.<br>5. 일반적인 DQN은 Q값을 직접 출력합니다. Q값은 음수가 될 수도 있고 합이 1일 필요도 없습니다.</div>

입력의 열이 10개였으므로 최종 출력도 10열일 것 같지만, 최종 출력 한 행에는 <strong>한 상태에서 고를 수 있는 네 행동의 확률</strong>이 있어야 합니다.

$$
(64,10)\longrightarrow(64,128)\longrightarrow(64,4)\xrightarrow{\text{Softmax}}(64,4)
$$

각 행 안에서 네 확률을 합하면 1입니다. 전체 64행을 한꺼번에 합하면 64입니다.

## 11-11. Input Layer, Hidden Layer, Output Layer의 역할

Chapter 10에서 이야기했던 SAC와 MPPI 구조를 가져오겠습니다. 우선 Observation을 받아 6차원 행동 하나를 직접 출력하는 결정론적 Actor로 단순화하겠습니다.

| Observation | 구성 | 차원 |
|---|---|---:|
| 경로 오차 | CTE, Heading Error | 2 |
| 로봇의 운동 상태 | 현재 선속도, 각속도 | 2 |
| 장애물 | 36개 방향의 장애물 거리 | 36 |
| 기준 경로 | 경로점 10개의 $$(x,y)$$ 좌표 | 20 |

Hidden Layer 두 개의 뉴런 수는 각각 256개와 128개입니다. 출력은 MPPI에 전달할 횡방향 오프셋 5개와 기준 선속도 1개입니다.

### 이해도 확인 75

Batch Size가 64일 때 다음 값을 구해 보세요.

1. 입력 Feature는 총 몇 개인가요?
2. 출력은 몇 차원인가요?
3. $$X$$의 Shape은 어떻게 되나요?
4. $$W_1$$의 Shape은 어떻게 되나요?
5. $$W_2$$의 Shape은 어떻게 되나요?
6. $$W_3$$의 Shape은 어떻게 되나요?
7. 최종 출력 행렬의 Shape은 어떻게 되나요?
8. 실제 로봇에서 현재 Observation 하나만 입력하면 출력 Shape은 어떻게 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 2 + 2 + 36 + 20 = 60개입니다.<br>2. 오프셋 5개와 기준 선속도 1개로 6차원입니다.<br>3. X = (64, 60)입니다.<br>4. \(W_{1}\) = (60, 256)입니다.<br>5. \(W_{2}\) = (256, 128)입니다.<br>6. \(W_{3}\) = (128, 6)입니다.<br>7. Y = (64, 6)입니다.<br>8. Y = (1, 6)입니다.</div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="관측 60개와 행동 6개 사이에 뉴런 256개와 128개인 두 개의 은닉층이 있습니다." width="618" height="96" viewBox="0 0 618 96" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>경로와 속도를 결정하는 네트워크</title>
<desc>관측 60개와 행동 6개 사이에 뉴런 256개와 128개인 두 개의 은닉층이 있습니다.</desc>
<rect width="618" height="96" fill="#fff" rx="10"/>
<rect x="13" y="15" width="116" height="66" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="71" y="43.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Input</text>
<text x="71" y="61.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(64, 60)</text>
<path d="M129 48 H159 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="165" y="15" width="128" height="66" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="229" y="43.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Hidden 1</text>
<text x="229" y="61.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(64, 256)</text>
<path d="M293 48 H323 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="329" y="15" width="128" height="66" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="393" y="43.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Hidden 2</text>
<text x="393" y="61.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(64, 128)</text>
<path d="M457 48 H487 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="493" y="15" width="112" height="66" rx="16" fill="#dfeafa" stroke="#567fdb"/>
<text x="549" y="43.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Action</text>
<text x="549" y="61.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(64, 6)</text>
</svg>
</div>

입력층은 한 시점의 관측값을 받습니다. 은닉층은 여러 입력을 조합해 다음 계산에 사용할 특징을 만듭니다. 출력층은 이 특징으로부터 원하는 개수의 값을 계산합니다.

앞서 설계한 ReLU 예제에서는 두 뉴런이 각각 좌우의 이탈량을 담당한다는 것을 알고 있었습니다. 학습된 256개 뉴런 각각에 ‘장애물 거리’, ‘경로 곡률’과 같은 의미가 하나씩 정해져 있다고 가정할 수는 없습니다.

| 연결 | Weight 개수 | Bias 개수 | 합계 |
|---|---:|---:|---:|
| $$60\rightarrow256$$ | 15,360 | 256 | 15,616 |
| $$256\rightarrow128$$ | 32,768 | 128 | 32,896 |
| $$128\rightarrow6$$ | 768 | 6 | 774 |
| 전체 | <strong>48,896</strong> | <strong>390</strong> | <strong>49,286</strong> |

## 11-12. Fully Connected Layer와 MLP

11-9에서 입력 두 개가 다음 층의 뉴런 세 개에 각각 연결되어 있었습니다. 이처럼 앞 층의 모든 입력이 다음 층의 각 뉴런에 연결되는 구조를 <strong>Fully Connected Layer</strong> 또는 Dense Layer라고 합니다.

앞에서 구성한 신경망처럼 여러 Fully Connected Layer를 쌓고 은닉층에 비선형 활성화 함수를 적용한 구조를 MLP(Multi-Layer Perceptron)라고 합니다.

$$
\begin{aligned}
H_1&=\operatorname{ReLU}(XW_1+b_1)\\
H_2&=\operatorname{ReLU}(H_1W_2+b_2)\\
Y&=H_2W_3+b_3
\end{aligned}
$$

### Occupancy Grid 전체를 입력하면 어떻게 될까요?

장애물 거리를 36개 방향으로 요약하면 장애물의 상세한 형상은 일부 사라집니다. 그럼 $$200\times200$$ 크기의 Occupancy Grid를 그대로 사용하면 어떨까요?

격자 한 칸에 값 하나가 들어 있다면 한 장을 일렬로 펼쳤을 때 40,000개의 값이 됩니다. 이렇게 배열을 펼치는 연산을 Flatten이라고 합니다.

| 구분 | Network A | Network B |
|---|---|---|
| 경로 오차와 속도 | 4개 | 4개 |
| 장애물 | 거리 36개 | Grid 200 × 200 |
| 경로점 좌표 | 20개 | 20개 |
| Hidden Layer | 256 → 128 | 256 → 128 |
| 출력 | 6개 | 6개 |

### 이해도 확인 76

1. Network B의 입력 Feature는 총 몇 개인가요?
2. Network B의 첫 번째 가중치 행렬 $$W_1$$의 Shape은 어떻게 되나요?
3. 첫 번째 Layer의 Weight는 몇 개인가요?
4. A와 비교했을 때 첫 번째 Layer의 곱셈 횟수와 전체 파라미터 메모리는 각각 몇 배 정도가 될까요?
5. Occupancy Grid를 펼쳐서 MLP에 입력하면 공간적인 관계를 활용하는 데 어떤 어려움이 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 4 + 40,000 + 20 = 40,024개입니다.<br>2. \(W_{1}\) = (40024, 256)입니다.<br>3. 40,024 × 256 = 10,246,144개입니다.<br>4. 첫 층의 곱셈 횟수는 약 667배, 동일한 정밀도에서 전체 파라미터 저장 용량은 약 209배입니다.<br>5. 격자를 펼치더라도 원래 위치는 복원할 수 있습니다. 다만 일반 MLP는 상하좌우의 인접 관계나 다른 위치에서 반복되는 패턴을 자동으로 공유하도록 설계되어 있지 않습니다.</div>

두 네트워크의 두 번째 Layer부터는 크기가 같습니다. 따라서 첫 번째 Layer만 비교할 때와 신경망 전체를 비교할 때는 배수가 달라집니다.

| 항목 | Network A | Network B | B / A |
|---|---:|---:|---:|
| 첫 번째 Layer의 Weight | 15,360 | 10,246,144 | 약 667배 |
| 전체 파라미터 | 49,286 | 10,280,070 | 약 209배 |
| float32 파라미터 용량 | 약 197 KB | 약 41.1 MB | 약 209배 |

여기서는 파라미터 저장 용량만 계산했습니다. 학습 중 사용하는 중간 출력, Gradient, Optimizer 상태는 별도입니다. 첫 번째 Layer의 곱셈 횟수가 667배라고 해서 전체 추론 시간도 667배가 되는 것은 아닙니다.

폭이 200인 Grid에서 어떤 셀의 인덱스가 $$i$$라면, 같은 행의 바로 오른쪽 셀은 $$i+1$$이고 바로 아래 셀은 $$i+200$$입니다. 반대로 한 행의 마지막 칸과 다음 행의 첫 칸은 배열에서 연속되지만 실제로는 멀리 떨어져 있습니다.

원래 크기와 순서를 알면 펼친 배열을 다시 Grid로 복원할 수 있습니다. 문제는 일반적인 Fully Connected Layer가 어느 셀이 이웃인지, 같은 모양의 장애물이 다른 위치에 있어도 비슷한 특징을 추출해야 하는지를 구조적으로 활용하지 않는다는 점입니다. CNN은 주변 셀을 묶어 보고 같은 필터를 여러 위치에 적용합니다.

## 11-13. Forward Propagation 종합 예제

지금까지 배운 연산을 하나의 신경망으로 연결해 보겠습니다.

이번에는 MPPI에 경로를 전달하는 예제에서 잠시 벗어나, CTE와 Heading Error를 입력받아 로봇의 선속도와 각속도를 직접 출력하는 작은 신경망을 사용하겠습니다. 입력 숫자는 계산을 위한 예시입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 Sample이 은닉층, 출력층, Tanh와 속도 범위 변환을 거쳐 각각 두 속도 명령으로 변환됩니다." width="670" height="96" viewBox="0 0 670 96" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>순전파 계산 순서</title>
<desc>두 Sample이 은닉층, 출력층, Tanh와 속도 범위 변환을 거쳐 각각 두 속도 명령으로 변환됩니다.</desc>
<rect width="670" height="96" fill="#fff" rx="10"/>
<rect x="13" y="15" width="84" height="66" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="55" y="43.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">X</text>
<text x="55" y="61.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(2, 2)</text>
<path d="M97 48 H122 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="128" y="15" width="134" height="66" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="195" y="43.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">은닉층 + ReLU</text>
<text x="195" y="61.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(2, 3)</text>
<path d="M262 48 H287 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="293" y="15" width="102" height="66" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="344" y="43.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">출력층</text>
<text x="344" y="61.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(2, 2)</text>
<path d="M395 48 H420 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="426" y="15" width="88" height="66" rx="16" fill="#dfeafa" stroke="#567fdb"/>
<text x="470" y="43.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Tanh</text>
<text x="470" y="61.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(2, 2)</text>
<path d="M514 48 H539 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="545" y="15" width="112" height="66" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="601" y="43.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">속도 변환</text>
<text x="601" y="61.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(2, 2)</text>
</svg>
</div>

입력에서 시작해서 주어진 Weight와 Bias로 최종 출력을 계산하는 과정을 <strong>순전파(Forward Propagation)</strong>라고 합니다. 중간 계산을 생략하지 않고 로봇 두 대의 관측값이 각각 어떤 명령으로 바뀌는지 따라가 보겠습니다.

### STEP 1. Hidden Layer 계산

$$
X=\begin{bmatrix}1&2\\-1&1\end{bmatrix},\quad
W_1=\begin{bmatrix}1&-2&1\\2&1&-1\end{bmatrix},\quad
b_1=\begin{bmatrix}-1&1&0\end{bmatrix}
$$

### 이해도 확인 77

1. Batch Size는 얼마인가요?
2. 한 Sample에 포함된 입력 Feature는 몇 개인가요?
3. $$XW_1$$을 계산해 보세요.
4. $$Z_1=XW_1+b_1$$을 계산해 보세요.
5. $$H_1=\operatorname{ReLU}(Z_1)$$을 계산해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 행이므로 2입니다.<br>2. 각 행에 2개입니다.<br>3. \(XW_{1}\) = [[5, 0, −1], [1, 3, −2]]입니다.<br>4. \(Z_{1}\) = [[4, 1, −1], [0, 4, −2]]입니다.<br>5. \(H_{1}\) = [[4, 1, 0], [0, 4, 0]]입니다.</div>

특히 첫 번째 Sample의 세 번째 뉴런을 확인해 보겠습니다.

$$
\begin{aligned}
(XW_1)_{13}&=1\times1+2\times(-1)=-1\\
(Z_1)_{13}&=-1+0=-1\\
(H_1)_{13}&=\max(0,-1)=0
\end{aligned}
$$

Bias가 0이므로 원래 값 $$-1$$이 유지됩니다. 그다음 ReLU를 적용하는 순간 0이 됩니다.

$$
\underbrace{\begin{bmatrix}5&0&-1\\1&3&-2\end{bmatrix}}_{XW_1}
\xrightarrow{+b_1}
\underbrace{\begin{bmatrix}4&1&-1\\0&4&-2\end{bmatrix}}_{Z_1}
\xrightarrow{\mathrm{ReLU}}
\underbrace{\begin{bmatrix}4&1&0\\0&4&0\end{bmatrix}}_{H_1}
$$

### STEP 2. Output Layer 계산

첫 번째 Layer의 출력 $$H_1$$이 두 번째 Layer의 입력입니다. 출력 뉴런 두 개는 각각 선속도와 각속도를 계산하는 데 사용합니다.

$$
W_2=\begin{bmatrix}
0.25&-0.25\\
-0.25&0.25\\
0.5&0.5
\end{bmatrix},\qquad
b_2=\begin{bmatrix}0.25&-0.25\end{bmatrix}
$$

### 이해도 확인 78

1. $$H_1W_2$$를 계산해 보세요.
2. $$Z_2=H_1W_2+b_2$$를 계산해 보세요.
3. 이 신경망의 전체 학습 파라미터는 몇 개인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(H_{1}W_{2}\) = [[0.75, −0.75], [−1, 1]]입니다.<br>2. \(Z_{2}\) = [[1, −1], [−0.75, 0.75]]입니다.<br>3. 첫 번째 층 9개와 두 번째 층 8개로 총 17개입니다. 출력층 Bias 두 개도 포함합니다.</div>

첫 번째 Sample의 첫 번째 출력은 $$4\times0.25+1\times(-0.25)+0\times0.5=0.75$$입니다. 첫 번째 출력 뉴런의 Bias 0.25를 더하면 1이 됩니다.

$$
Z_2=\begin{bmatrix}0.75&-0.75\\-1&1\end{bmatrix}
+\begin{bmatrix}0.25&-0.25\\0.25&-0.25\end{bmatrix}
=\begin{bmatrix}1&-1\\-0.75&0.75\end{bmatrix}
$$

파라미터를 15개로 계산했다면 마지막에 더한 두 숫자를 확인해 보세요.

| 항목 | Weight | Bias | 합계 |
|---|---:|---:|---:|
| Hidden Layer | $$2\times3=6$$ | 3 | 9 |
| Output Layer | $$3\times2=6$$ | 2 | 8 |
| 전체 | 12 | 5 | <strong>17</strong> |

### STEP 3. Tanh와 Action Scaling

아직 $$Z_2$$의 첫 번째 열을 선속도라고 해석하면 안 됩니다. Tanh를 적용하고 로봇의 속도 범위에 맞춰 단위를 변환해야 합니다.

$$
U=\tanh(Z_2)\approx\begin{bmatrix}
0.7616&-0.7616\\
-0.6351&0.6351
\end{bmatrix}
$$

이해도 확인 72에서 계산한 범위를 다시 사용하겠습니다. $$U$$의 첫 번째 열은 $$u_v$$, 두 번째 열은 $$u_\omega$$입니다.

$$
v=0.8u_v+0.4,\qquad \omega=0.6u_\omega
$$

### 이해도 확인 79

표시된 소수 넷째 자리의 Tanh 값을 사용합니다. 로봇의 전진 방향을 양의 선속도, 반시계 방향을 양의 각속도로 두겠습니다.

1. 첫 번째 Sample의 선속도와 각속도는 각각 얼마인가요?
2. 두 번째 Sample의 선속도와 각속도는 각각 얼마인가요?
3. 각 로봇은 전진과 후진 중 어느 방향으로 이동하며, 차체는 어느 방향으로 회전하나요?
4. 이 과정에서 17개의 파라미터가 변경되었을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. v = 0.8 × 0.7616 + 0.4 = 1.00928 m/s, ω = 0.6 × (−0.7616) = −0.45696 rad/s입니다.<br>2. v = 0.8 × (−0.6351) + 0.4 = −0.10808 m/s, ω = 0.6 × 0.6351 = 0.38106 rad/s입니다.<br>3. 첫 번째는 전진하며 시계 방향, 두 번째는 후진하며 반시계 방향으로 차체가 회전합니다.<br>4. 아니요. 순전파로 출력만 계산했으며 Weight와 Bias는 바뀌지 않았습니다.</div>

| Sample | $$u_v$$ | $$u_\omega$$ | $$v$$ (m/s) | $$\omega$$ (rad/s) | 동작 |
|---|---:|---:|---:|---:|---|
| 1 | 0.7616 | −0.7616 | 1.00928 | −0.45696 | 전진하며 시계 방향으로 회전 |
| 2 | −0.6351 | 0.6351 | −0.10808 | 0.38106 | 후진하며 반시계 방향으로 회전 |

두 번째 Sample의 Tanh 출력은 $$-0.6351$$이지만 선속도는 약 $$-0.108$$ m/s입니다. 비대칭 범위를 사용해서 0.4를 더했기 때문입니다.

$$
v_2=0.8\times(-0.6351)+0.4=-0.10808
$$

처음부터 끝까지 두 행은 서로 다른 주행 상황이었습니다. 두 Sample이 같은 17개 파라미터를 사용했지만 계산 중에 다른 Sample의 관측값을 섞지 않았습니다.

## 11-14. 강화학습에서 Actor와 Critic의 출력층 구조

방금 계산한 네트워크는 로봇이 실행할 행동을 출력했습니다. 그렇다면 그 행동이 얼마나 좋은지를 평가하려면 어떻게 해야 할까요?

Chapter 5에서 공부했던 두 가치 함수와 행동을 선택하는 Policy를 나란히 놓아 보겠습니다.

| 네트워크 | 알고 싶은 것 | 입력 | 출력 |
|---|---|---|---|
| Deterministic Actor | 이 상태에서 어떤 행동을 할까? | $$s$$ | $$a$$ |
| State Value Network | 현재 정책을 따르면 이 상태에서 얼마나 받을까? | $$s$$ | $$V_\pi(s)$$ |
| Action Value Network | 이 상태에서 먼저 이 행동을 하면 얼마나 받을까? | $$s,a$$ | $$Q_\pi(s,a)$$ |

이제 다시 MPPI와 결합하는 예제로 돌아오겠습니다. Observation은 60차원이고, Action은 횡방향 오프셋 5개와 기준 선속도 1개입니다. 여기서는 Observation을 상태 입력 $$s$$로 표시합니다.

### 이해도 확인 80

Batch Size는 256입니다. Action Value Network는 상태와 행동을 입력 단계에서 이어 붙이고 Q값 하나를 출력한다고 가정하겠습니다.

1. Deterministic Actor의 입력과 출력 Shape은 어떻게 되나요?
2. State Value Network의 입력과 출력 Shape은 어떻게 되나요?
3. Action Value Network의 입력과 출력 Shape은 어떻게 되나요?
4. State Value Network는 행동을 입력받지 않아도 되는데, Action Value Network는 왜 행동이 필요할까요?
5. 현재 상태 하나에서 여러 후보 행동의 가치를 비교하려면 입력을 어떻게 구성해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. Actor는 (256, 60) → (256, 6)입니다.<br>2. State Value Network는 (256, 60) → (256, 1)입니다.<br>3. Action Value Network는 (256, 66) → (256, 1)입니다.<br>4. V는 정책을 따라갈 때의 상태 가치입니다. Q는 먼저 어떤 행동을 선택하는지에 따라 달라지므로 여기서는 그 행동도 입력합니다.<br>5. 같은 상태를 후보 수만큼 복사하고 각 행에 서로 다른 후보 행동 하나씩을 연결한 뒤 Q값을 비교합니다.</div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="결정론적 Actor의 출력은 여섯 개이고 상태 가치와 행동 가치의 출력은 각각 하나입니다." width="635" height="272" viewBox="0 0 635 272" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Actor와 두 가지 Critic</title>
<desc>결정론적 Actor의 출력은 여섯 개이고 상태 가치와 행동 가치의 출력은 각각 하나입니다.</desc>
<rect width="635" height="272" fill="#fff" rx="10"/>
<rect x="16" y="15" width="158" height="62" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="95" y="41.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 s</text>
<text x="95" y="59.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 60)</text>
<path d="M174 46 H215 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="221" y="15" width="204" height="62" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="323" y="50.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Deterministic Actor</text>
<path d="M425 46 H466 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="472" y="15" width="146" height="62" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="545" y="41.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 a</text>
<text x="545" y="59.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 6)</text>
<rect x="16" y="105" width="158" height="62" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="95" y="131.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 s</text>
<text x="95" y="149.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 60)</text>
<path d="M174 136 H215 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="221" y="105" width="204" height="62" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="323" y="140.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">State Value Network</text>
<path d="M425 136 H466 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="472" y="105" width="146" height="62" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="545" y="131.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V(s)</text>
<text x="545" y="149.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 1)</text>
<rect x="16" y="195" width="158" height="62" rx="16" fill="#d1e2f2" stroke="#5889ba"/>
<text x="95" y="221.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 s + 행동 a</text>
<text x="95" y="239.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 66)</text>
<path d="M174 226 H215 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="221" y="195" width="204" height="62" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="323" y="230.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Action Value Network</text>
<path d="M425 226 H466 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="472" y="195" width="146" height="62" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="545" y="221.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(s, a)</text>
<text x="545" y="239.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">(256, 1)</text>
</svg>
</div>

#### Actor의 출력이 2개에서 6개로 바뀐 이유

11-13에서는 신경망이 직접 $$[v,\omega]$$를 출력했습니다. 지금은 SAC가 $$[d_1,d_2,d_3,d_4,d_5,v_{\mathrm{ref}}]$$를 선택하고, 이를 받은 MPPI가 최종 $$[v,\omega]$$를 결정합니다.

그러므로 MPPI에 전달하는 행동 행렬의 크기는 $$(256,6)$$입니다.

한 가지 더 구분하겠습니다. 지금까지의 결정론적 Actor 예제에서는 여섯 값을 직접 출력했습니다. 일반적인 연속 행동 SAC에서는 확률분포에서 행동을 샘플링합니다. 대각 가우시안 분포를 사용한다면 평균과 로그 표준편차를 각각 6개씩 계산할 수 있습니다.

| 단계 | Shape | 의미 |
|---|---|---|
| 평균 $$\mu$$ | $$(256,6)$$ | 행동 차원별 분포의 평균 |
| 로그 표준편차 $$\log\sigma$$ | $$(256,6)$$ | 행동 차원별 분포의 퍼짐을 결정 |
| 샘플링과 범위 변환을 거친 행동 $$a$$ | $$(256,6)$$ | MPPI에 전달할 실제 행동 |

분포를 표현하는 데 Sample당 12개의 숫자를 사용하더라도, 선택한 행동은 여전히 6차원입니다.

#### V함수는 모든 행동을 실제로 확인할까요?

이산 행동에서 상태 가치와 행동 가치의 관계는 다음과 같습니다.

$$
V_\pi(s)=\sum_a\pi(a\mid s)Q_\pi(s,a)
$$

Chapter 10의 예제에서 상태 B의 좌회전, 직진, 우회전 추정값은 각각 15, 40, 25였습니다. 이번에는 이 세 값이 모두 같은 정책 $$\pi$$의 행동 가치라고 가정하겠습니다. 이 정책이 세 행동을 각각 0.1, 0.8, 0.1의 확률로 선택한다면 상태 가치는 얼마일까요?

$$
V_\pi(B)=0.1\times15+0.8\times40+0.1\times25=36
$$

B에서 앞으로 정책을 따랐을 때의 기대값이 36입니다. 먼저 좌회전을 한다고 정하면 $$Q_\pi(B,\text{좌회전})=15$$입니다.

V함수의 정의에는 정책에 따른 행동의 평균이 들어 있습니다. 하지만 $$V_\pi(s)$$를 직접 근사하도록 학습한 신경망은 추론할 때 상태를 한 번 입력받아 36에 해당하는 값을 바로 추정할 수 있습니다. 내부에서 행동을 하나씩 실행하거나 모든 Q값을 계산할 필요는 없습니다.

반면 지금 사용하는 $$Q(s,a)$$ 네트워크에는 어떤 행동의 가치를 물어보는지 지정해야 합니다. 11-9-5의 이산 행동 예제처럼 상태만 입력하고 행동별 Q값을 열마다 출력하는 구조도 있습니다. 그때는 출력의 열 번호가 행동을 구분하는 역할을 했습니다.

### 11-14-1. 동일한 상태에서 여러 행동 평가하기

60차원 입력을 전부 쓰면 행과 열을 확인하기 어려우므로 먼저 상태 3개 성분, 행동 2개 성분으로 줄여 보겠습니다.

현재 로봇의 상태는 $$s=[0.1,0.2,0.3]$$ 하나입니다. 평가할 후보 행동은 다음 네 개입니다.

| 후보 | 선속도 $$v$$ | 각속도 $$\omega$$ |
|---|---:|---:|
| 1 | 0.5 | 0 |
| 2 | 0.5 | 0.3 |
| 3 | 0.5 | −0.3 |
| 4 | 0 | 0 |

한 행에 질문 하나를 넣는다고 생각해 보겠습니다. 첫 번째 행에서는 ‘현재 상태에서 1번 행동을 하면 어떨까?’라고 묻고, 두 번째 행에서는 ‘같은 상태에서 2번 행동을 하면 어떨까?’라고 묻습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="각 행에서 같은 상태 세 성분과 후보 행동 두 성분을 열 방향으로 이어 붙이면 Q값이 하나 나옵니다." width="640" height="212" viewBox="0 0 640 212" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>동일 상태에서 네 가지 행동 평가</title>
<desc>각 행에서 같은 상태 세 성분과 후보 행동 두 성분을 열 방향으로 이어 붙이면 Q값이 하나 나옵니다.</desc>
<rect width="640" height="212" fill="#fff" rx="10"/>
<text x="122" y="28.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">State  (4 × 3)</text>
<rect x="23" y="47" width="198" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="62" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.1</text>
<text x="122" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.2</text>
<text x="182" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.3</text>
<rect x="23" y="85" width="198" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="62" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.1</text>
<text x="122" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.2</text>
<text x="182" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.3</text>
<rect x="23" y="123" width="198" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="62" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.1</text>
<text x="122" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.2</text>
<text x="182" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.3</text>
<rect x="23" y="161" width="198" height="32" rx="9" fill="#d1e2f2" stroke="#5889ba"/>
<text x="62" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.1</text>
<text x="122" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.2</text>
<text x="182" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.3</text>
<text x="344" y="28.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Action  (4 × 2)</text>
<rect x="267" y="47" width="154" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="310" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.5</text>
<text x="378" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0</text>
<rect x="267" y="85" width="154" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="310" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.5</text>
<text x="378" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.3</text>
<rect x="267" y="123" width="154" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="310" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0.5</text>
<text x="378" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">−0.3</text>
<rect x="267" y="161" width="154" height="32" rx="9" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="310" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0</text>
<text x="378" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">0</text>
<text x="545" y="28.7" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q  (4 × 1)</text>
<rect x="474" y="47" width="142" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="545" y="67.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(s, a₁)</text>
<rect x="474" y="85" width="142" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="545" y="105.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(s, a₂)</text>
<rect x="474" y="123" width="142" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="545" y="143.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(s, a₃)</text>
<rect x="474" y="161" width="142" height="32" rx="9" fill="#dfead8" stroke="#618349"/>
<text x="545" y="181.7" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(s, a₄)</text>
<text x="244" y="68.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">‖</text>
<path d="M421 63 H468 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="244" y="106.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">‖</text>
<path d="M421 101 H468 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="244" y="144.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">‖</text>
<path d="M421 139 H468 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<text x="244" y="182.4" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:600;letter-spacing:0">‖</text>
<path d="M421 177 H468 m-4 -3 l4 3 -4 3" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
</div>

그림에서 $$\Vert$$는 상태 행렬 $$S$$와 행동 행렬 $$A$$의 같은 행을 좌우로 이어 붙인다는 뜻입니다. 이 연산을 Concatenation이라고 합니다.

$$
X=[S\;\;A]=
\begin{bmatrix}
0.1&0.2&0.3&0.5&0\\
0.1&0.2&0.3&0.5&0.3\\
0.1&0.2&0.3&0.5&-0.3\\
0.1&0.2&0.3&0&0
\end{bmatrix}
$$

Critic에 이 행렬을 한 번 입력하면 네 개의 Q값이 나옵니다.

$$
\begin{bmatrix}
Q(s,a_1)\\Q(s,a_2)\\Q(s,a_3)\\Q(s,a_4)
\end{bmatrix}
\quad\text{Shape}=(4,1)
$$

여기서는 Critic의 입력 구성을 이해하기 위해 후보들을 직접 비교하고 있습니다. 일반적인 SAC의 Actor가 매번 후보 1,000개를 만든 뒤 최댓값을 선택한다는 의미는 아닙니다.

### 이해도 확인 81

상태 60차원, 행동 6차원으로 돌아가겠습니다. 현재 로봇의 상태 <strong>하나</strong>에서 서로 다른 후보 행동 1,000개를 평가합니다.

1. State 행렬의 Shape은 어떻게 되며 어느 행이 반복되나요?
2. Action 행렬의 Shape은 어떻게 되나요?
3. 두 행렬을 이어 붙인 Critic 입력의 Shape은 어떻게 되나요?
4. Q값 출력의 Shape은 어떻게 되나요?
5. 가장 높은 Q값을 받은 후보가 실제 환경에서도 최선의 행동이라는 보장이 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 한 상태를 1,000행 반복하므로 (1000, 60)입니다.<br>2. 서로 다른 행동 1,000개를 쌓아 (1000, 6)이 됩니다.<br>3. 두 행렬의 같은 행을 좌우로 이어 붙이면 (1000, 66)입니다.<br>4. 후보당 Q값 하나씩 (1000, 1)입니다.<br>5. 보장할 수 없습니다. Critic의 추정 오차가 있을 수 있고 실제 최적 행동이 후보에 없을 수도 있습니다.</div>

상태 하나를 관측했는데 왜 $$(1,60)$$을 $$(1000,60)$$으로 만들었을까요?

관측을 1,000번 새로 한 것이 아닙니다. 질문 1,000개에 동일한 조건을 넣어 준 것입니다. 한 행 안에는 언제나 상태 60개 성분과 행동 6개 성분이 들어갑니다.

### 이해도 확인 82

이번에는 상황을 반대로 바꿔 보겠습니다. <strong>서로 다른 상태 128개</strong>에서 <strong>동일한 행동 하나</strong>를 평가하려고 합니다.

1. State 행렬의 Shape은 어떻게 되나요?
2. Action 행렬의 Shape은 어떻게 되나요?
3. Concatenation 결과의 Shape은 어떻게 되나요?
4. Critic의 출력 Shape은 어떻게 되나요?
5. 모든 행이 같은 값을 가지는 행렬은 State와 Action 중 어느 쪽인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 상태 128개이므로 (128, 60)입니다.<br>2. 같은 행동을 128행 반복하므로 (128, 6)입니다.<br>3. 입력은 (128, 66)입니다.<br>4. 출력은 (128, 1)입니다.<br>5. Action입니다. 여기서는 행동을 고정하고 상태를 바꿉니다.</div>

| 구분 | 상태 하나, 행동 1,000개 | 상태 128개, 행동 하나 |
|---|---|---|
| 첫 번째 행 | $$(s,a_1)$$ | $$(s_1,a)$$ |
| 두 번째 행 | $$(s,a_2)$$ | $$(s_2,a)$$ |
| 마지막 행 | $$(s,a_{1000})$$ | $$(s_{128},a)$$ |
| 반복하는 값 | 상태 $$s$$ | 행동 $$a$$ |

어떤 행렬을 반복할지 헷갈린다면 ‘이번 비교에서 무엇을 고정하고 무엇을 바꾸는가?’부터 생각하면 됩니다.

### 11-14-2. 실제 SAC 학습에서의 Batch 구성

지금까지는 Critic에 의도적으로 여러 가지 질문을 만들었습니다. 실제 학습에서는 Replay Buffer에 저장된 경험을 무작위로 256개 추출했다고 가정하겠습니다.

$$
(s_i,a_i,r_i,s'_i,d_i)
$$

여기서 $$i$$는 뽑은 경험의 행 번호입니다. 무작위로 추출했으므로 2행의 상태가 1행의 다음 상태일 필요는 없습니다.

| 데이터 | Shape | $$i$$번째 행의 의미 |
|---|---:|---|
| State | $$(256,60)$$ | 행동을 실행하기 전의 상태 $$s_i$$ |
| Action | $$(256,6)$$ | 그 상태에서 실제로 사용한 행동 $$a_i$$ |
| Reward | $$(256,1)$$ | 그 행동으로 얻은 보상 $$r_i$$ |
| Next State | $$(256,60)$$ | 그 행동 이후의 상태 $$s'_i$$ |
| Done | $$(256,1)$$ | 해당 전이에서의 종료 여부 $$d_i$$ |

이번 예제에서는 스칼라 데이터도 열 하나를 갖는 행렬로 표시했습니다. 이 중 현재 Critic의 입력은 $$[S\;\;A]$$이므로 $$(256,66)$$입니다. 보상, 다음 상태, 종료 여부는 학습 목표를 계산할 때 사용합니다.

### 이해도 확인 83 — Chapter 11 마지막 문제

Replay Buffer에서 경험을 정상적으로 추출한 뒤 실수로 Action 행렬의 행 순서만 섞었습니다. 나머지 행렬은 그대로 두었습니다.

| 행 | 원래 경험 | Action만 섞은 결과 |
|---|---|---|
| 1 | $$(s_1,a_1,r_1,s'_1,d_1)$$ | $$(s_1,a_3,r_1,s'_1,d_1)$$ |
| 2 | $$(s_2,a_2,r_2,s'_2,d_2)$$ | $$(s_2,a_1,r_2,s'_2,d_2)$$ |
| 3 | $$(s_3,a_3,r_3,s'_3,d_3)$$ | $$(s_3,a_2,r_3,s'_3,d_3)$$ |

1. 이 경우에도 Critic의 Forward Propagation은 가능할까요?
2. 이 데이터를 사용하면 Critic이 올바른 행동 가치를 학습할 수 있을까요?
3. 입력 행렬의 Shape만 확인해서 이 오류를 발견할 수 있을까요?
4. 모든 행렬에 동일한 순서 변경을 적용하면 어떻게 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 네. 상태와 행동의 행 수와 열 수가 그대로라서 순전파가 가능합니다.<br>2. 올바른 학습을 기대하기 어렵습니다. 실행한 행동과 실제로 관측한 보상 및 다음 상태의 짝이 달라졌습니다.<br>3. 아니요. 행 순서만 바꾸었으므로 Shape은 같습니다.<br>4. 같은 인덱스 순서로 다섯 항목을 함께 섞으면 한 경험 내부의 대응이 유지됩니다. 이처럼 독립적인 한 Step 전이를 사용하는 경우에는 행 순서를 바꿔도 됩니다.</div>

첫 번째 행을 다시 보겠습니다. Critic에 입력한 질문은 ‘$$s_1$$에서 $$a_3$$을 실행하면 얼마를 받을까?’입니다. 그런데 학습 목표에는 $$a_1$$을 실행해서 얻은 보상 $$r_1$$과 다음 상태 $$s'_1$$이 들어 있습니다.

행렬곱은 정상적으로 실행됩니다. 출력도 예상대로 $$(256,1)$$입니다. 그러나 질문과 그 질문에 연결한 주행 결과가 다릅니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="왼쪽은 행동만 바뀌어 보상과 맞지 않습니다. 오른쪽은 3, 1, 2 순으로 경험 전체를 옮겨 대응이 유지됩니다." width="690" height="195" viewBox="0 0 690 195" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>행 순서와 경험의 대응</title>
<desc>왼쪽은 행동만 바뀌어 보상과 맞지 않습니다. 오른쪽은 3, 1, 2 순으로 경험 전체를 옮겨 대응이 유지됩니다.</desc>
<rect width="690" height="195" fill="#fff" rx="10"/>
<text x="173" y="32.0" text-anchor="middle" fill="#a3473c" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:400;letter-spacing:0">Action만 섞음</text>
<rect x="17.5" y="54.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="45" y="76.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₁</text>
<rect x="81.5" y="54.5" width="55" height="33" rx="16" fill="#fae4e3" stroke="#c87570"/>
<text x="109" y="76.0" text-anchor="middle" fill="#873634" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₃</text>
<rect x="145.5" y="54.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="173" y="76.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₁</text>
<rect x="209.5" y="54.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="237" y="76.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₁</text>
<rect x="273.5" y="54.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="301" y="76.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₁</text>
<rect x="17.5" y="98.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="45" y="120.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₂</text>
<rect x="81.5" y="98.5" width="55" height="33" rx="16" fill="#fae4e3" stroke="#c87570"/>
<text x="109" y="120.0" text-anchor="middle" fill="#873634" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₁</text>
<rect x="145.5" y="98.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="173" y="120.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₂</text>
<rect x="209.5" y="98.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="237" y="120.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₂</text>
<rect x="273.5" y="98.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="301" y="120.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₂</text>
<rect x="17.5" y="142.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="45" y="164.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₃</text>
<rect x="81.5" y="142.5" width="55" height="33" rx="16" fill="#fae4e3" stroke="#c87570"/>
<text x="109" y="164.0" text-anchor="middle" fill="#873634" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₂</text>
<rect x="145.5" y="142.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="173" y="164.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₃</text>
<rect x="209.5" y="142.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="237" y="164.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₃</text>
<rect x="273.5" y="142.5" width="55" height="33" rx="16" fill="#e6f2fc" stroke="#d6dde3"/>
<text x="301" y="164.0" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₃</text>
<text x="516" y="32.0" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:400;letter-spacing:0">경험 전체를 함께 섞음</text>
<rect x="360.5" y="54.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="388" y="76.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₃</text>
<rect x="424.5" y="54.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="452" y="76.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₃</text>
<rect x="488.5" y="54.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="516" y="76.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₃</text>
<rect x="552.5" y="54.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="580" y="76.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₃</text>
<rect x="616.5" y="54.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="644" y="76.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₃</text>
<rect x="360.5" y="98.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="388" y="120.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₁</text>
<rect x="424.5" y="98.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="452" y="120.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₁</text>
<rect x="488.5" y="98.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="516" y="120.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₁</text>
<rect x="552.5" y="98.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="580" y="120.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₁</text>
<rect x="616.5" y="98.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="644" y="120.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₁</text>
<rect x="360.5" y="142.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="388" y="164.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s₂</text>
<rect x="424.5" y="142.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="452" y="164.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">a₂</text>
<rect x="488.5" y="142.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="516" y="164.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">r₂</text>
<rect x="552.5" y="142.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="580" y="164.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">s′₂</text>
<rect x="616.5" y="142.5" width="55" height="33" rx="16" fill="#dfead8" stroke="#618349"/>
<text x="644" y="164.0" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:15px;font-weight:600;letter-spacing:0">d₂</text>
</svg>
</div>

실제로는 먼저 Replay Buffer에서 사용할 인덱스 목록을 한 번 뽑고, 같은 인덱스 목록으로 State, Action, Reward, Next State, Done을 함께 가져오면 각 행의 대응이 유지됩니다.

---

## Chapter 11을 마치며

처음에는 Q-Table 한 칸에 기록한 숫자를 읽었습니다. 이번에는 여러 상태와 행동을 행렬에 넣어서 Q값을 계산했고, 로봇이 실행할 속도 명령까지 직접 구해 봤습니다.

그런데 지금까지의 모든 계산에는 한 가지 공통점이 있습니다. Weight와 Bias가 문제에 주어져 있었습니다.

예를 들어 어떤 행동의 Q값을 신경망이 10으로 추정했고, 이번 경험으로 계산한 TD Target이 6이라면 Q-Table에서는 해당 칸의 값을 바로 조정할 수 있었습니다. 신경망에서는 여러 층의 Weight와 Bias가 함께 작용해서 10이라는 숫자가 나왔습니다.

<strong>어떤 파라미터를 어느 방향으로 얼마나 바꿔야 다음에는 6에 더 가까운 값이 나올까요?</strong>

다음 <strong>Chapter 12. Loss Function 및 Gradient Descent</strong>에서는 예측값과 목표값 사이의 차이를 하나의 숫자로 표현하고, 그 숫자를 줄이는 방향으로 파라미터를 업데이트하는 과정을 살펴보겠습니다.
