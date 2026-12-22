---
title: "Chapter 10. On-policy와 Off-policy"
date: 2026-12-22 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 같은 직진을 선택해도 Policy가 다를 수 있는 이유를 살펴봅니다. PPO와 SAC가 경험을 재사용하는 방식을 비교하고, Stanley Controller로 수집한 주행 기록을 SAC와 MPPI 학습에 활용할 수 있는지 따져 봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 10-1. Behavior Policy와 Target Policy

Chapter 9의 마지막 질문으로 돌아가 보겠습니다.

로봇이 A에서 직진하여 보상 +5를 받고 B에 도착했습니다. 현재 Q-Table은 다음과 같습니다.

| State | 좌회전 | 직진 | 우회전 |
|---|---:|---:|---:|
| A | 10 | <strong>30</strong> | 20 |
| B | 15 | <strong>40</strong> | 25 |

지난번에는 로봇이 B에서 탐험을 위해 좌회전을 선택했습니다. SARSA는 좌회전의 Q값 15를 사용했고, Q-Learning은 직진의 Q값 40을 사용했습니다.

그런데 이번에는 B에서 실제로 직진을 선택했다고 가정하겠습니다. 할인율은 $$\gamma=0.9$$입니다.

| 구분 | SARSA | Q-Learning |
|---|---|---|
| B에서 실제로 선택한 행동 | 직진 | 직진 |
| TD Target 계산에 사용한 값 | $$Q(B,\text{직진})=40$$ | $$\max_{a'}Q(B,a')=40$$ |
| TD Target | $$5+0.9\times40=41$$ | $$5+0.9\times40=41$$ |

이번에는 행동도 같고 TD Target도 같습니다.

그렇다면 두 방법이 같은 Policy를 학습하고 있다고 볼 수 있을까요?

이 질문에 답하기 위해 먼저 Policy를 두 가지 역할로 구분해 보겠습니다.

### Behavior Policy (행동 정책)

로봇이 실제로 Environment와 상호작용하면서 경험을 수집할 때 사용하는 Policy입니다. $$\mu(a\mid s)$$로 표현하겠습니다.

예를 들어 상태 B에서 좌회전할 확률이 10%, 직진할 확률이 80%, 우회전할 확률이 10%라면 $$\mu(\text{직진}\mid B)=0.8$$입니다.

### Target Policy (목표 정책)

Agent가 가치를 평가하거나 개선하려는 대상이 되는 Policy입니다. $$\pi(a\mid s)$$로 표현하겠습니다.

현재 Q값이 가장 큰 행동을 항상 선택하는 Greedy Policy를 학습 대상으로 삼는다면, 상태 B에서는 직진의 Q값이 40으로 가장 높으므로 $$\pi(\text{직진}\mid B)=1$$입니다.

### 예제 1. SARSA

다시 B에서 좌회전을 선택했던 상황을 생각해 보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 B에서 탐험을 포함한 정책으로 선택한 좌회전의 Q값 15를 사용하여 TD Target 18.5를 계산합니다." width="342" height="375" viewBox="0 0 342 375" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>SARSA</title>
<desc>상태 B에서 탐험을 포함한 정책으로 선택한 좌회전의 Q값 15를 사용하여 TD Target 18.5를 계산합니다.</desc>
<rect width="342" height="375" fill="#fff" rx="10"/>
<path d="M171 65 L171 96 M174.1 92.4 L171 96 L167.9 92.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M171 158 L171 189 M174.1 185.4 L171 189 L167.9 185.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M171 261 L171 292 M174.1 288.4 L171 292 L167.9 288.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="116" y="11" width="110" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="171" y="42.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="78" y="104" width="186" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="171" y="135.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">탐험을 포함한 Policy</text>
<rect x="84.5" y="197" width="173" height="64" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="171" y="225.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">이번에 선택한 행동</text>
<text x="171" y="242.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">좌회전</text>
<rect x="46" y="300" width="250" height="62" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="171" y="327.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">TD Target</text>
<text x="171" y="344.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">5 + 0.9 × 15 = 18.5</text>
</svg>
</div>

SARSA에서는 로봇이 B에서 실제로 선택한 다음 행동 $$a'$$을 이용합니다.

$$
\text{TD Target}=r+\gamma Q(s',a')
$$

탐험으로 좌회전이 선택되면 15, 직진이 선택되면 40, 우회전이 선택되면 25를 사용합니다. 따라서 B에서 탐험하는 행동까지 그 정책의 선택 확률에 따라 학습에 반영됩니다.

이처럼 경험을 수집하는 Policy와 학습 대상 Policy가 같은 방식을 <strong>On-policy</strong>라고 합니다.

$$
\boxed{\mu=\pi}
$$

### 예제 2. Q-Learning

이번에도 실제 로봇은 B에서 좌회전을 선택했습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 B에서 실제 행동은 좌회전입니다. 학습에는 직진의 Q값 40을 사용하여 TD Target 41을 계산합니다." width="419" height="394" viewBox="0 0 419 394" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Q-Learning</title>
<desc>상태 B에서 실제 행동은 좌회전입니다. 학습에는 직진의 Q값 40을 사용하여 TD Target 41을 계산합니다.</desc>
<rect width="419" height="394" fill="#fff" rx="10"/>
<path d="M102 71 L102 103 M105.1 99.4 L102 103 L98.9 99.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M139 71 V84 Q139 91 146 91 H300 Q307 91 307 98 L307 105 M310.1 101.4 L307 105 L303.9 101.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M102 176 L102 207 M105.1 203.4 L102 207 L98.9 203.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M307 176 L307 207 M310.1 203.4 L307 207 L303.9 203.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M307 280 L307 311 M310.1 307.4 L307 311 L303.9 307.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="65.5" y="11" width="110" height="60" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="120.5" y="45.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="16" y="111" width="172" height="65" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="102" y="139.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Behavior Policy</text>
<text x="102" y="156.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">탐험 포함</text>
<rect x="228" y="111" width="158" height="65" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="307" y="139.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Target Policy</text>
<text x="307" y="156.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Greedy</text>
<rect x="38" y="215" width="128" height="65" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="102" y="243.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">실제 행동</text>
<text x="102" y="260.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">좌회전</text>
<rect x="224.5" y="215" width="165" height="65" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="307" y="243.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">학습에 사용</text>
<text x="307" y="260.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q(B, 직진) = 40</text>
<rect x="211" y="319" width="192" height="62" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="307" y="346.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">TD Target</text>
<text x="307" y="363.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">5 + 0.9 × 40 = 41</text>
</svg>
</div>

Q-Learning에서는 B에서 실제로 어떤 행동을 선택했는지와 관계없이 B행에서 가장 큰 Q값을 가져옵니다.

$$
\text{TD Target}=r+\gamma\max_{a'}Q(s',a')
$$

실제 로봇은 탐험을 포함한 Policy로 주행하면서, 학습할 때는 다음 상태에서 Greedy Policy를 따른다고 가정할 수 있습니다. 이번 예제에서는 $$\mu\ne\pi$$입니다.

이처럼 <strong>경험을 수집한 Policy와 학습 대상 Policy가 달라도 학습할 수 있는 방식</strong>을 Off-policy라고 합니다.

### 이해도 확인 55

Q-Learning을 사용하는 Agent의 Behavior Policy가 다음과 같습니다.

| Action | Behavior Policy | 현재 Q값 |
|---|---:|---:|
| 좌회전 | 10% | 15 |
| 직진 | 80% | 40 |
| 우회전 | 10% | 25 |

Target Policy는 항상 Q값이 가장 큰 행동을 선택하는 Greedy Policy입니다. 그런데 이번에는 우연히 Behavior Policy에서도 직진이 선택되었습니다.

1. 실제로 수행하는 Action은 무엇인가요?
2. TD Target 계산에 사용하는 다음 Action은 무엇인가요?
3. 두 Action이 동일하다면 이번에는 On-policy 학습을 했다고 볼 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 실제로 수행하는 행동은 직진입니다.<br>2. B에서 Q값이 가장 높은 행동도 직진입니다.<br>3. Off-policy입니다. 이번에 선택된 행동은 같지만, 주행할 때 직진할 확률은 80%이고 학습 대상인 Greedy Policy에서 직진할 확률은 100%입니다.</div>

### Action과 Policy의 차이

두 Policy를 나란히 놓고 비교해 보겠습니다.

| Action | Behavior Policy $$\mu(a\mid B)$$ | Target Policy $$\pi(a\mid B)$$ |
|---|---:|---:|
| 좌회전 | 0.1 | 0 |
| 직진 | 0.8 | 1 |
| 우회전 | 0.1 | 0 |

이번 주행 기록에는 ‘직진’이라고만 남아 있습니다. 이 기록 하나를 보고 로봇이 항상 직진하도록 설정되어 있었는지, 80% 확률로 직진하도록 설정되어 있었는지 알 수 있을까요?

같은 상태 B에서 각 Policy로 100번씩 행동을 선택한다고 생각해 보겠습니다. Q-Table과 두 Policy는 그대로 유지합니다.

Behavior Policy에서는 평균적으로 80번 정도 직진하고 나머지 20번은 좌회전이나 우회전을 선택합니다. Target Policy에서는 100번 모두 직진합니다.

이 차이가 학습에 어떻게 나타나는지도 계산해 볼 수 있습니다.

| B에서 선택한 행동 | 선택 확률 | SARSA의 TD Target | Q-Learning의 TD Target |
|---|---:|---:|---:|
| 좌회전 | 0.1 | $$5+0.9\times15=18.5$$ | 41 |
| 직진 | 0.8 | $$5+0.9\times40=41$$ | 41 |
| 우회전 | 0.1 | $$5+0.9\times25=27.5$$ | 41 |

A에서 직진하여 보상 5를 받고 B에 도착한 상황을 고정하고, B에서의 행동 선택만 반복해 보겠습니다. SARSA의 TD Target은 평균적으로 얼마가 될까요?

$$
\begin{aligned}
\mathbb E[\text{SARSA Target}]&=0.1\times18.5+0.8\times41+0.1\times27.5\\
&=1.85+32.8+2.75\\
&=\boxed{37.4}
\end{aligned}
$$

Q-Learning의 TD Target은 세 경우 모두 41입니다.

처음에는 두 방법 모두 41을 사용했습니다. 그런데 B에서 좌회전이나 우회전을 선택하는 경우까지 생각하면 두 방법이 어떤 Policy를 기준으로 가치를 계산하고 있는지 알 수 있습니다.

## 10-2. Off-policy에서는 과거의 경험을 어떻게 사용할 수 있을까?

이번에는 로봇이 학습을 진행하면서 실제로 행동을 선택하는 확률이 다음과 같이 변경되었다고 가정하겠습니다.

| Action | 과거 Policy | 현재 Policy |
|---|---:|---:|
| 좌회전 | 10% | 60% |
| 직진 | 80% | 10% |
| 우회전 | 10% | 30% |

과거에는 상태 A에서 대부분 직진했습니다. 지금은 직진을 선택할 확률이 10%밖에 되지 않습니다.

그런데 Replay Buffer에 과거 Policy로 수집한 다음 경험이 남아 있습니다.

$$
(s,a,r,s',d)=(A,\text{직진},5,B,0)
$$

지금은 직진을 잘 선택하지 않는데, 과거에 직진했던 경험으로 여전히 학습할 수 있을까요?

다음 두 가지 질문을 구분해 보겠습니다.

1. 상태 A에서 로봇이 직진을 선택할 확률은 얼마인가요?
2. 상태 A에서 이미 직진을 선택했다면, 어떤 보상을 받고 어느 상태에 도착하나요?

첫 번째 질문은 Policy에 관한 질문입니다. 위 표에서 80%였던 확률이 10%로 변경되었습니다.

두 번째 질문은 Environment에 관한 질문입니다. 로봇이 직진을 선택할 확률이 낮아졌다고 해서, 동일한 상태에서 동일한 직진 명령을 실행했을 때 로봇이 움직이는 방식까지 달라지는 것은 아닙니다.

Chapter 4에서 공부한 MDP의 표기로 나타내 보겠습니다.

| 구분 | 수식 | 의미 |
|---|---|---|
| 행동 선택 | $$\mu(a\mid s)$$ | 주어진 상태에서 어떤 행동을 선택할 확률 |
| 상태 전이와 보상 | $$P(s',r\mid s,a)$$ | 그 행동을 실행한 뒤 다음 상태와 보상이 주어질 확률 |

환경이 동일하고 State와 Action의 의미가 유지된다면, 과거에 얻은 $$(s,a,r,s')$$도 여전히 그 환경에서 일어난 일을 보여 주는 하나의 표본입니다.

### Replay Buffer에서 경험을 다시 꺼내면

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="과거와 현재 주행에서 얻은 경험을 저장하고, Mini-batch와 현재 Q-Table로 TD Target을 계산하여 실행했던 행동의 Q값을 업데이트합니다." width="504" height="488" viewBox="0 0 504 488" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Replay Buffer와 TD Target</title>
<desc>과거와 현재 주행에서 얻은 경험을 저장하고, Mini-batch와 현재 Q-Table로 TD Target을 계산하여 실행했던 행동의 Q값을 업데이트합니다.</desc>
<rect width="504" height="488" fill="#fff" rx="10"/>
<path d="M116 70 V89 Q116 97 124 97 H190 Q198 97 198 105 L198 117 M201.1 113.4 L198 117 L194.9 113.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M334 70 V89 Q334 97 326 97 H260 Q252 97 252 105 L252 117 M255.1 113.4 L252 117 L248.9 113.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M225 179 L225 210 M228.1 206.4 L225 210 L221.9 206.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M225 275 L225 307 M228.1 303.4 L225 307 L221.9 303.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M360 346 L303 346 M306.6 349.1 L303 346 L306.6 342.9" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M225 375 L225 408 M228.1 404.4 L225 408 L221.9 404.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="26" y="12" width="180" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="116" y="45.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">과거 Policy로 주행</text>
<rect x="244" y="12" width="180" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="334" y="45.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 Policy로 주행</text>
<rect x="145" y="125" width="160" height="54" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="225" y="156.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Replay Buffer</text>
<rect x="144" y="219" width="162" height="56" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="225" y="251.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Mini-batch 추출</text>
<rect x="154" y="317" width="142" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="225" y="350.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">TD Target 계산</text>
<rect x="360" y="317" width="126" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="423" y="350.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 Q-Table</text>
<rect x="98" y="416" width="254" height="58" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="225" y="449.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">실행했던 행동의 Q값 업데이트</text>
</svg>
</div>

Chapter 9에서는 같은 경험을 두 번 꺼내서 학습했습니다. 처음에는 B에서 직진의 Q값이 40으로 가장 높았습니다. 다른 경험을 학습한 후에는 우회전의 Q값이 25로 가장 높았습니다.

| 구분 | 첫 번째 학습 | 두 번째 학습 |
|---|---:|---:|
| A에서 실제로 실행한 행동 | 직진 | 직진 |
| 받은 보상 | 5 | 5 |
| 다음 상태 | B | B |
| B에서 가장 큰 Q값 | 40 | 25 |
| TD Target | $$5+0.9\times40=41$$ | $$5+0.9\times25=27.5$$ |
| 업데이트 후 $$Q(A,\text{직진})$$ | 31.1 | 30.74 |

과거에 A에서 직진했다는 기록은 그대로 둡니다. B에서부터 얻을 것으로 예상하는 가치를 계산할 때는 지금까지 학습한 Q값을 사용합니다.

그렇다면 과거의 Policy를 아예 사람이 작성한 제어기로 바꾸면 어떻게 될까요?

### 이해도 확인 56

기존 모바일 로봇이 Stanley Controller를 이용하여 100시간 동안 주행했습니다. 다음과 같은 형태로 주행 데이터를 저장해 두었습니다.

$$
(s_t,a_t,r_t,s_{t+1},d_t)
$$

우선 기존 제어기와 새로 학습할 Agent 모두 Action으로 선속도와 각속도 $$[v,\omega]$$를 사용하고, State와 Reward의 정의 및 주행 환경도 같다고 가정하겠습니다.

1. 이 데이터를 수집한 Behavior Policy는 무엇인가요?
2. 이 데이터를 SAC의 Replay Buffer에 넣어서 학습할 수 있을까요?
3. PPO의 Rollout Buffer에도 동일한 데이터를 넣어 일반적인 PPO 학습을 진행할 수 있을까요?
4. 기존 로봇이 100시간 동안 한 번도 후진하지 않았다면, 이 데이터만으로 후진의 가치를 정확하게 학습할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 사람이 작성한 Stanley Controller를 포함한 기존 제어 로직이 Behavior Policy입니다.<br>2. 가능합니다. 같은 상태에서 같은 제어 명령을 실행한 결과이므로 SAC의 Critic 학습에 활용할 수 있습니다.<br>3. 일반적인 PPO의 Rollout으로 그대로 사용할 수 없습니다. 기록된 행동은 Stanley Controller가 선택했으므로 PPO가 경험 수집에 사용한 정책의 행동으로 간주할 수 없습니다.<br>4. 후진의 결과를 직접 관측한 데이터가 없으므로 이 기록만으로 후진의 가치를 신뢰성 있게 평가하기 어렵습니다.</div>

### 100시간 동안 한 번도 후진하지 않았다면

예를 들어 막다른 골목에 들어간 로봇이 정지하거나 제자리에서 회전하는 경험만 수집했다고 가정하겠습니다.

| 행동 | 해당 상황에서 수집한 경험 |
|---|---|
| 정지 | 정지한 뒤에도 전방의 장애물이 그대로 남아 있음 |
| 제자리 회전 | 회전하는 동안 장애물과의 거리가 어떻게 바뀌는지 관측함 |
| 후진 | 관측한 결과가 없음 |

학습한 신경망에 후진을 입력하면 Q값이 하나 출력될 수는 있습니다. 하지만 실제로 후진했을 때 장애물에서 벗어나는지, 뒤쪽 장애물에 부딪히는지 확인한 기록이 없습니다.

같은 100시간의 데이터를 여러 번 학습해도 후진한 경험이 새로 생기지는 않습니다. Off-policy에서도 <strong>어떤 상태에서 어떤 행동을 경험했는지</strong>가 중요합니다.

그러면 3번은 어떨까요? Stanley Controller로 수집한 경험에 State, Action, Reward가 모두 들어 있는데, PPO는 왜 이 데이터를 그대로 사용하기 어려울까요?

## 10-3. PPO에서는 다른 Policy로 수집한 경험을 왜 그대로 사용할 수 없을까?

먼저 PPO로 직접 경험을 수집한 경우부터 살펴보겠습니다.

경험을 수집할 때 사용한 Policy를 $$\pi_{\theta_{\text{old}}}$$, 지금 업데이트하고 있는 Policy를 $$\pi_\theta$$라고 하겠습니다.

동일한 상태에서 각 행동을 선택할 확률이 다음과 같이 변경되었습니다.

| Action | 경험 수집 당시 Policy | 현재 Policy |
|---|---:|---:|
| 좌회전 | 0.2 | 0.3 |
| 직진 | 0.6 | 0.5 |
| 우회전 | 0.2 | 0.2 |

경험을 수집할 당시 로봇이 실제로 선택한 행동은 직진이었습니다.

PPO에서는 현재 Policy가 <strong>그때 선택했던 행동을 얼마나 자주 선택하려고 하는지</strong> 수집 당시와 비교합니다. 이때 사용하는 값이 확률비(Probability Ratio)입니다.

보상을 나타내는 $$r_t$$와 구분하기 위해 여기서는 확률비를 $$\rho_t(\theta)$$로 표기하겠습니다.

$$
\boxed{\rho_t(\theta)=\frac{\pi_\theta(a_t\mid s_t)}{\pi_{\theta_{\text{old}}}(a_t\mid s_t)}}
$$

분자와 분모에 들어가는 상태와 행동은 동일합니다. 두 Policy에 똑같은 상태를 입력하고, 두 경우 모두 당시 선택했던 직진의 확률을 가져옵니다.

$$
\rho_t(\theta)=\frac{0.5}{0.6}\approx0.833
$$

직진의 선택 확률이 수집 당시의 약 83.3%가 되었습니다. 현재 직진을 선택할 확률 자체는 50%입니다.

만약 그때 선택했던 행동이 좌회전이나 우회전이었다면 어떻게 될까요?

| 수집 당시 선택한 행동 | 계산 | 확률비 |
|---|---:|---:|
| 좌회전 | $$0.3/0.2$$ | 1.5 |
| 직진 | $$0.5/0.6$$ | 약 0.833 |
| 우회전 | $$0.2/0.2$$ | 1 |

PPO는 이 확률비와 해당 행동이 예상보다 얼마나 좋았는지를 나타내는 Advantage를 함께 사용합니다. 실제 학습에서는 경험 수집 시점에 선택한 행동의 로그 확률을 저장해 두는 경우가 많습니다.

### Stanley Controller의 주행 기록을 넣어 보면

기존 로그에는 다음과 같이 저장되어 있습니다.

$$
(s_t,a_t,r_t,s_{t+1},d_t)
$$

어떤 상태에서 얼마의 선속도와 각속도를 출력했는지는 알 수 있습니다. 그런데 그때 이 행동을 선택한 주체는 사람이 작성한 Stanley Controller였습니다.

이 기록에서 <strong>경험을 수집하던 PPO가 해당 행동을 선택할 확률</strong>을 어디에서 가져올 수 있을까요?

당시에는 PPO가 로봇을 제어하지 않았습니다. 지금 PPO에 과거 상태를 입력하여 그 행동의 확률을 계산할 수는 있습니다. 하지만 그렇게 계산한 값은 당시 데이터를 만들어 낸 정책의 선택 확률을 설명하지 못합니다.

그렇다면 Stanley Controller가 항상 같은 제어값을 출력하므로 분모를 1로 두면 될까요?

간단하게 행동이 세 개인 예제로 돌아가 보겠습니다. 특정 상태에서 기존 제어기가 항상 직진한다면, 좌회전과 우회전은 한 번도 관찰되지 않습니다. 직진 기록의 가중치만 바꿔서는 두 행동을 실행한 결과를 얻을 수 없습니다.

실제 $$[v,\omega]$$처럼 연속적인 행동을 출력하는 PPO에서는 확률비에 확률밀도를 사용합니다. 결정론적 제어기가 출력한 값에 단순히 1을 대입해서 같은 방식으로 비교할 수도 없습니다.

따라서 일반적인 PPO에서는 현재 학습 중인 Policy로 새 Rollout을 수집합니다. 기존 주행 기록을 활용하고 싶다면, 별도의 모방학습으로 제어기의 동작을 먼저 학습한 뒤 PPO로 주행 경험을 수집하는 방법도 생각해 볼 수 있습니다.

### SAC에서는 같은 데이터를 어떻게 사용할까요?

SAC의 Critic을 학습하는 과정을 간단히 살펴보겠습니다.

Replay Buffer에서 과거 경험 하나를 꺼냅니다. 그때 로봇이 실제로 실행했던 행동을 $$a_t$$라고 하겠습니다.

1. 저장된 $$s_t$$와 $$a_t$$를 Critic에 입력해서 $$Q(s_t,a_t)$$를 계산합니다.
2. 저장된 다음 상태 $$s_{t+1}$$을 <strong>현재 Actor</strong>에 입력합니다.
3. 현재 Actor에서 다음 행동 $$a'$$을 샘플링합니다.
4. 저장된 보상과 종료 여부, 다음 행동에 대한 Target Critic의 평가를 이용해서 TD Target을 계산합니다.

$$
a'\sim\pi_\theta(\cdot\mid s_{t+1})
$$

| 구분 | $$a_t$$ | $$a'$$ |
|---|---|---|
| 어느 상태의 행동인가요? | $$s_t$$ | $$s_{t+1}$$ |
| 누가 선택했나요? | 과거에 로봇을 제어한 Policy | 현재 SAC Actor |
| 어디에서 가져오나요? | Replay Buffer | 학습 시점에 새로 샘플링 |
| 어디에 사용하나요? | 현재 Critic의 추정값 계산 | TD Target 계산 |

Chapter 9의 Q-Learning에서는 다음 상태의 Q값 중 최댓값을 가져왔습니다. SAC에서는 현재 Actor가 샘플링한 행동을 두 Target Critic으로 평가하고 엔트로피 항도 반영합니다.

여기서 주목할 부분은 과거에 Stanley Controller가 실행한 행동 $$a_t$$를 그대로 사용하면서도, 그 행동을 선택할 당시의 PPO 확률비를 구하는 과정이 필요 없다는 점입니다.

단, 과거 데이터만 고정해 놓고 계속 학습할 때에는 앞서 살펴본 후진의 예처럼 경험이 부족한 행동의 가치를 잘못 추정할 수 있습니다. 실제 환경과 추가로 상호작용할 수 있는지에 따라서도 학습 방법을 선택해야 합니다.

## 10-4. On-policy도 동일한 경험을 여러 번 사용할 수 있을까?

여기까지 읽으면 한 가지 의문이 생깁니다.

> PPO도 한 번 수집한 경험을 가지고 여러 Epoch 학습하지 않나요? 첫 번째 업데이트가 끝나면 이미 Policy가 바뀌었을 텐데, 두 번째부터는 과거 Policy의 경험을 사용하는 것 아닌가요?

맞습니다. 첫 번째 업데이트 이후에는 경험을 수집한 Policy와 현재 학습 중인 Policy가 달라질 수 있습니다.

그렇다면 PPO가 실제로 어떻게 데이터를 사용하는지 살펴보겠습니다.

### 예제 1. PPO의 Rollout Buffer

현재 Policy $$\pi_0$$로 2,048개의 경험을 수집하고, 이 데이터를 이용해서 10 Epoch 학습한다고 가정하겠습니다.

한 Epoch은 수집한 2,048개의 경험 전체를 한 번씩 사용하는 과정입니다. 아래에서는 각 Epoch이 끝난 시점의 Policy를 $$\pi_1,\pi_2,\ldots,\pi_{10}$$으로 표시하겠습니다.

| 시점 | 경험을 수집한 Policy | 학습 중인 Policy | 사용하는 경험 |
|---|---|---|---|
| 경험 수집 | $$\pi_0$$ | $$\pi_0$$ | 새 경험 2,048개 |
| Epoch 1 | $$\pi_0$$ | $$\pi_0\rightarrow\pi_1$$ | 처음 수집한 2,048개 |
| Epoch 2 | $$\pi_0$$ | $$\pi_1\rightarrow\pi_2$$ | 같은 2,048개 |
| ⋮ | ⋮ | ⋮ | ⋮ |
| Epoch 10 | $$\pi_0$$ | $$\pi_9\rightarrow\pi_{10}$$ | 같은 2,048개 |
| 다음 경험 수집 | $$\pi_{10}$$ | $$\pi_{10}$$ | 새로운 경험 2,048개 |

이때 Epoch 2에서 확률비의 분모에는 $$\pi_0$$와 $$\pi_1$$ 중 어느 Policy가 들어갈까요?

Epoch 1이 끝날 때 Policy는 $$\pi_1$$로 바뀌었습니다. 하지만 지금 꺼낸 경험을 수집한 Policy는 여전히 $$\pi_0$$입니다. 따라서 Epoch 2가 시작되는 시점의 확률비는 다음과 같습니다.

$$
\rho_t=\frac{\pi_1(a_t\mid s_t)}{\pi_0(a_t\mid s_t)}
$$

같은 이유로 Epoch 10이 시작되는 시점에도 분모는 그대로입니다.

$$
\rho_t=\frac{\pi_9(a_t\mid s_t)}{\pi_0(a_t\mid s_t)}
$$

PPO는 수집 당시의 Policy를 기준으로 확률비를 계산하고, Clipping을 이용하여 특정 행동의 확률을 지나치게 바꾸는 방향으로 얻을 수 있는 학습 이득을 제한합니다. 이후 이번 Rollout을 비우고 업데이트된 Policy로 새 경험을 수집합니다.

여기서 10 Epoch을 학습했다는 것은 로봇이 20,480번 움직였다는 뜻일까요?

| 항목 | 계산 결과 |
|---|---:|
| Environment에서 실제로 수집한 경험 | 2,048개 |
| 경험 하나를 학습에 사용한 횟수 | 10회 |
| 전체 경험 사용 횟수 | $$2{,}048\times10=20{,}480$$회 |

Mini-batch 크기를 64로 정하고 각 Mini-batch마다 한 번씩 업데이트한다면, 한 Epoch에 $$2{,}048/64=32$$번, 10 Epoch에 총 320번 업데이트합니다. 경험 수집 횟수, Epoch 수, 실제 업데이트 횟수는 각각 다릅니다.

### 예제 2. SAC의 Replay Buffer

SAC는 Policy가 변경된 이후에도 과거의 경험을 Replay Buffer에 보관할 수 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="초기, 중간, 현재 정책의 경험을 섞어 Mini-batch를 만들고 현재 Actor와 Critic을 학습합니다." width="512" height="402" viewBox="0 0 512 402" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>SAC의 Replay Buffer</title>
<desc>초기, 중간, 현재 정책의 경험을 섞어 Mini-batch를 만들고 현재 Actor와 Critic을 학습합니다.</desc>
<rect width="512" height="402" fill="#fff" rx="10"/>
<path d="M88 74 V95 Q88 103 96 103 H212 Q220 103 220 111 L220 126 M223.1 122.4 L220 126 L216.9 122.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M256 74 L256 126 M259.1 122.4 L256 126 L252.9 122.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M424 74 V95 Q424 103 416 103 H300 Q292 103 292 111 L292 126 M295.1 122.4 L292 126 L288.9 122.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M256 188 L256 220 M259.1 216.4 L256 220 L252.9 216.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M256 294 L256 326 M259.1 322.4 L256 326 L252.9 322.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="13" y="16" width="150" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="88" y="49.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">초기 Policy의 경험</text>
<rect x="181" y="16" width="150" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="256" y="49.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">중간 Policy의 경험</text>
<rect x="349" y="16" width="150" height="58" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="424" y="49.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 Policy의 경험</text>
<rect x="177" y="134" width="158" height="54" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="256" y="165.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Replay Buffer</text>
<rect x="149" y="228" width="214" height="66" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="256" y="257.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">여러 시점의 경험을 섞어</text>
<text x="256" y="274.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Mini-batch 구성</text>
<rect x="153.5" y="334" width="205" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="256" y="365.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 Actor와 Critic 학습</text>
</svg>
</div>

현재 Policy로 새로운 경험을 수집해도 이전 Policy의 경험이 모두 사라지지 않습니다. Buffer에 남아 있는 동안에는 다시 추출될 수 있습니다. 반대로 어떤 경험은 한 번도 추출되지 않은 채 오래되어 삭제될 수도 있습니다.

### 이해도 확인 57

두 Agent가 다음과 같은 방법으로 학습하고 있습니다.

| 구분 | Agent A | Agent B |
|---|---|---|
| 경험 수집 | 현재 Policy로 2,048개 수집 | 주행하면서 Replay Buffer에 계속 저장 |
| 학습 | 같은 경험으로 10 Epoch 학습 | 여러 시점의 경험을 섞어 학습 |
| 학습 이후 | 이번 데이터를 비우고 새 Policy로 다시 수집 | Policy가 변경되어도 기존 경험을 보관 |

1. Agent A와 Agent B는 각각 On-policy와 Off-policy 중 어느 방식에 해당할까요?
2. Agent A도 동일한 경험을 10번 사용하는데, 왜 On-policy로 분류할까요?
3. 실제 모바일 로봇처럼 데이터 수집 비용이 큰 경우, 수집한 경험을 효율적으로 활용하는 데 어느 방식이 유리할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. Agent A는 On-policy, Agent B는 Off-policy 방식입니다.<br>2. A는 현재 Policy로 수집한 한 묶음의 경험을 바탕으로 그 Policy를 개선합니다. 10 Epoch이 끝나면 이번 경험을 비우고 새 Policy로 다시 수집합니다.<br>3. 수집한 데이터를 여러 시점에 재사용할 수 있는 B가 경험 활용 측면에서 유리할 수 있습니다. 실제 성능은 데이터의 다양성과 학습 안정성에도 영향을 받습니다.</div>

여기서 ‘학습이 끝나면 경험을 폐기하므로 On-policy다’라고만 기억하면 조금 애매해집니다.

예를 들어 Q-Learning을 사용할 때 Replay Buffer를 만들지 않고, 매 Step마다 한 번만 학습한 뒤 경험을 바로 버린다고 가정하겠습니다. 그래도 탐험을 포함한 행동 정책으로 주행하면서 Greedy Policy를 대상으로 학습할 수 있습니다.

반대로 PPO는 같은 데이터를 여러 번 사용해도 수집 당시 Policy를 기준으로 한정된 횟수만큼 개선한 뒤 새로 경험을 수집합니다.

<strong>몇 번 재사용했는지만으로는 On-policy와 Off-policy를 구분할 수 없습니다.</strong> 처음에 공부했던 Behavior Policy와 Target Policy의 관계를 함께 살펴봐야 합니다.

## 10-5. 모바일 로봇에 적용해 보기

이해도 확인 56에서는 Stanley Controller로 수집한 100시간의 주행 기록을 SAC의 Replay Buffer에 넣을 수 있다고 했습니다.

이번에는 실제로 적용하려는 구조를 조금 더 구체적으로 살펴보겠습니다.

### 기존 로봇의 주행 구조

기존에는 Stanley Controller를 사용하는 제어 시스템이 선속도 $$v$$와 각속도 $$\omega$$를 결정하고, 로봇이 이 명령을 받아 주행했습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="로봇 상태와 경로를 입력받은 기존 제어 시스템이 로봇에 선속도와 각속도를 전달하고 다음 상태를 관측합니다." width="604" height="170" viewBox="0 0 604 170" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>기존 로봇의 주행 구조</title>
<desc>로봇 상태와 경로를 입력받은 기존 제어 시스템이 로봇에 선속도와 각속도를 전달하고 다음 상태를 관측합니다.</desc>
<rect width="604" height="170" fill="#fff" rx="10"/>
<path d="M148 53 L183 53 M179.4 49.9 L183 53 L179.4 56.1" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M322 53 L458 53 M454.4 49.9 L458 53 L454.4 56.1" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M526 83 V130 Q526 138 518 138 H91 Q83 138 83 130 L83 91 M79.9 94.6 L83 91 L86.1 94.6" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="18" y="23" width="130" height="60" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="83" y="57.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">로봇 상태와 경로</text>
<rect x="190" y="23" width="132" height="60" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="256" y="57.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">기존 제어 시스템</text>
<rect x="465" y="23" width="122" height="60" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="526" y="57.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">모바일 로봇</text>
<rect x="338" y="39" width="104" height="28" rx="14" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="390" y="57.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:400;letter-spacing:0">선속도와 각속도</text>
<rect x="263" y="124" width="84" height="28" rx="14" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="305" y="142.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:400;letter-spacing:0">다음 상태</text>
</svg>
</div>

이때 기록한 Action은 다음과 같이 2차원입니다.

$$
a_t^{\text{Stanley}}=[v,\omega]
$$

### SAC와 MPPI를 결합한 주행 구조

이번에는 SAC가 기준 경로 위 다섯 지점의 횡방향 오프셋 $$d_1,\ldots,d_5$$와 기준 선속도 $$v_{\text{ref}}$$를 결정한다고 가정하겠습니다.

MPPI는 이 입력을 이용하여 로봇에 전달할 선속도와 각속도를 계산합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="SAC Actor가 경로 오프셋과 기준 선속도를 MPPI에 전달합니다. 환경 안에서 MPPI와 로봇이 제어 명령과 주행 상태를 주고받고 다음 상태와 보상이 Agent로 돌아갑니다." width="510" height="478" viewBox="0 0 510 478" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>SAC와 MPPI를 결합한 주행 구조</title>
<desc>SAC Actor가 경로 오프셋과 기준 선속도를 MPPI에 전달합니다. 환경 안에서 MPPI와 로봇이 제어 명령과 주행 상태를 주고받고 다음 상태와 보상이 Agent로 돌아갑니다.</desc>
<rect width="510" height="478" fill="#fff" rx="10"/>
<rect x="17" y="164" width="382" height="297" rx="20" fill="#f8fafc" stroke="#cbd9e5" stroke-width="1"/>
<text x="96" y="191.35" text-anchor="middle" fill="#52677c" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">Environment</text>
<path d="M164 79 L164 211 M167.1 207.4 L164 211 L160.9 207.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M143 277 L143 374 M146.1 370.4 L143 374 L139.9 370.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M237 382 V286 L237 285 M233.9 288.6 L237 285 L240.1 288.6" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 413 H476 Q484 413 484 405 V54 Q484 46 476 46 L251 46 M254.6 49.1 L251 46 L254.6 42.9" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="85" y="13" width="158" height="66" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="164" y="42.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Agent</text>
<text x="164" y="59.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">SAC Actor</text>
<rect x="61" y="117" width="206" height="30" rx="15" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="164" y="136.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:400;letter-spacing:0">경로 오프셋 5개와 기준 선속도</text>
<rect x="105" y="219" width="170" height="58" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="190" y="252.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">MPPI</text>
<rect x="60" y="382" width="260" height="62" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="190" y="417.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">모바일 로봇과 주변 환경</text>
<rect x="47" y="314" width="116" height="30" rx="15" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="105" y="333.36" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">선속도와 각속도</text>
<rect x="222" y="314" width="116" height="30" rx="15" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="280" y="333.36" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">주행 상태 갱신</text>
<rect x="316.5" y="31" width="133" height="30" rx="15" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="383" y="50.36" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">다음 상태와 보상</text>
</svg>
</div>

SAC가 선택하는 Action은 다음과 같이 6차원입니다.

$$
a_t^{\text{SAC}}=[d_1,d_2,d_3,d_4,d_5,v_{\text{ref}}]
$$

여기서 MPPI가 계산한 실제 제어 명령은 $$u=[v,\omega]$$로 구분해서 표시하겠습니다.

| 구분 | 기존 시스템 | SAC + MPPI |
|---|---|---|
| 학습 데이터에서 Action으로 취급하는 값 | $$[v,\omega]$$ | $$[d_1,d_2,d_3,d_4,d_5,v_{\text{ref}}]$$ |
| Action 차원 | 2 | 6 |
| 로봇이 최종적으로 받는 명령 | $$[v,\omega]$$ | $$[v,\omega]$$ |
| 최종 제어 명령을 결정하는 주체 | 기존 제어 시스템 | MPPI |

두 경우 모두 로봇은 선속도와 각속도를 받습니다. 그런데 SAC 입장에서 보면 MPPI도 Environment에 포함됩니다. SAC가 직접 결정한 값과 로봇이 실제로 전달받은 값이 다릅니다.

### 이해도 확인 58 — PART 1 마지막 응용 문제

기존 Stanley Controller로 수집한 데이터에는 2차원 Action이 저장되어 있습니다. 새로 학습하려는 SAC는 MPPI에 6차원 Action을 전달합니다.

1. 기존 주행 기록을 그대로 SAC의 Replay Buffer에 넣어 학습할 수 있을까요?
2. 기존 Action의 차원이 부족하니 나머지 네 자리를 0으로 채우면 될까요?
3. 기존 제어값을 출력하는 6차원 Action을 역으로 계산할 수 있다면, 어떤 조건에서 과거의 경험을 재사용할 수 있을까요?
4. 앞으로 SAC와 MPPI를 함께 사용하여 데이터를 수집한다면 Replay Buffer의 Action에는 SAC의 출력과 MPPI의 출력 중 어느 것을 저장해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 그대로 사용할 수 없습니다. 기존 기록에는 선속도와 각속도가 들어 있고, 새 Agent가 선택해야 하는 것은 경로와 기준 선속도입니다.<br>2. 0을 채우면 크기만 6으로 맞춰집니다. 여섯 값이 각각 어떤 물리량을 의미하는지에 맞춰 계산해야 합니다.<br>3. 계산한 Action을 새 환경에 적용했을 때 한 Step 전체에서 기존 로그의 상태 전이, 보상, 종료 여부를 유효한 표본으로 사용할 수 있어야 합니다. 첫 명령만 일치하는 것으로는 부족합니다.<br>4. SAC가 출력한 6차원 Action을 저장합니다. MPPI의 제어값은 필요하면 별도 로그에 기록할 수 있습니다.</div>

### 0을 채우면 왜 안 될까요?

기존 로봇이 선속도 0.5 m/s, 각속도 0.2 rad/s로 주행했습니다. 이 두 값 뒤에 0을 네 개 붙여 보겠습니다.

$$
[0.5,0.2]\;\longrightarrow\;[0.5,0.2,0,0,0,0]
$$

MPPI는 이 여섯 개의 숫자를 어떻게 해석할까요?

| 위치 | 기존 기록에서의 의미 | 새 시스템에서의 의미 |
|---|---|---|
| 첫 번째 값 0.5 | 선속도 0.5 m/s | 첫 번째 지점의 횡방향 오프셋 0.5 m |
| 두 번째 값 0.2 | 각속도 0.2 rad/s | 두 번째 지점의 횡방향 오프셋 0.2 m |
| 마지막 값 0 | 해당 항목 없음 | 기준 선속도 0 m/s |

배열의 크기는 6으로 맞췄습니다. 그런데 MPPI에 전달한 기준 선속도는 0 m/s가 되었습니다. 각속도 0.2 rad/s는 두 번째 경로 지점을 옆으로 0.2 m 이동하라는 의미로 바뀌었습니다.

그렇다면 각 항목에 대응되는 값을 제대로 계산해서 넣으면 될까요?

### 6차원 Action을 역으로 계산한다는 의미

기존 주행 기록을 보니 상태 $$s_t$$에서 로봇에 전달된 제어 명령이 $$[0.5,0.2]$$였습니다.

이제 같은 상황에서 MPPI에 여러 경로와 기준 선속도를 입력해 봅니다. 그중 첫 제어 명령으로 $$[0.5,0.2]$$가 출력되는 6차원 입력 하나를 찾았습니다. 이 입력을 $$\hat a_t$$라고 하겠습니다.

$$
\text{MPPI}(s_t,\hat a_t)=[0.5,0.2]
$$

이제 과거의 2차원 Action만 $$\hat a_t$$로 교체하고, 나머지 데이터는 그대로 사용해도 될까요?

$$
(s_t,[0.5,0.2],r_t,s_{t+1},d_t)\quad\longrightarrow\quad(s_t,\hat a_t,r_t,s_{t+1},d_t)
$$

이 질문에서 가장 먼저 확인해야 하는 것은 <strong>SAC가 한 번 행동을 선택한 뒤, 다음 행동을 선택할 때까지 로봇이 어떻게 움직였는가</strong>입니다.

### 이해도 확인 58-1

SAC는 5 Hz, MPPI는 20 Hz로 동작한다고 가정하겠습니다.

| 구분 | 동작 주파수 | 실행 주기 |
|---|---:|---:|
| SAC | 5 Hz | $$1/5=0.2$$초 |
| MPPI | 20 Hz | $$1/20=0.05$$초 |

SAC가 6차원 Action을 한 번 출력하면 그다음 Action을 결정하기 전까지 MPPI는 총 $$0.2/0.05=4$$번 실행됩니다.

과거 주행에서 전달했던 제어값과 $$\hat a_t$$를 입력받은 MPPI가 계산한 제어값이 다음과 같다고 하겠습니다. 각 칸은 선속도(m/s)와 각속도(rad/s)의 순서입니다.

| 시점 | 기존 제어값 $$[v,\omega]$$ | MPPI 제어값 $$[v,\omega]$$ |
|---|---|---|
| 0.00초 | <strong>[0.5, 0.2]</strong> | <strong>[0.5, 0.2]</strong> |
| 0.05초 | [0.5, 0.2] | [0.6, 0.3] |
| 0.10초 | [0.5, 0.2] | [0.7, 0.4] |
| 0.15초 | [0.5, 0.2] | [0.8, 0.5] |

1. 첫 번째 제어값이 같으니 0.2초 후 로봇의 위치와 자세도 같다고 볼 수 있을까요?
2. 기존 로그에 저장되어 있던 Next State와 Reward를 변환한 Action의 결과로 그대로 사용할 수 있을까요?
3. 기존 주행 데이터를 새로운 Action으로 변환하려면 Action 외에 무엇을 함께 고려해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 같다고 보장할 수 없습니다. 첫 번째 명령이 같아도 이후 세 번의 선속도와 각속도가 달라집니다.<br>2. 그대로 사용할 근거가 없습니다. 0.2초 동안 로봇이 움직인 경로와 최종 상태가 달라지면 기존 보상도 달라질 수 있습니다.<br>3. 새 Action이 한 Step 동안 만들어 내는 주행 결과를 살펴보고, 상태와 다음 상태의 시점, 구간 보상, 종료 여부가 새 환경의 정의와 일치하는지 확인해야 합니다.</div>

### 0.2초 동안 실제로 얼마나 달라질까요?

계산을 간단하게 하기 위해 로봇이 각 명령을 지연이나 미끄러짐 없이 0.05초씩 정확하게 수행한다고 가정하겠습니다. 우선 주행한 거리부터 비교해 보겠습니다.

$$
\begin{aligned}
L_{\text{Stanley}}&=(0.5+0.5+0.5+0.5)\times0.05=0.10\ \text{m}\\
L_{\text{MPPI}}&=(0.5+0.6+0.7+0.8)\times0.05=0.13\ \text{m}
\end{aligned}
$$

같은 방법으로 로봇의 방향이 얼마나 변했는지도 계산해 보겠습니다.

$$
\begin{aligned}
\Delta\psi_{\text{Stanley}}&=(0.2+0.2+0.2+0.2)\times0.05=0.04\ \text{rad}\\
\Delta\psi_{\text{MPPI}}&=(0.2+0.3+0.4+0.5)\times0.05=0.07\ \text{rad}
\end{aligned}
$$

| 구분 | 기존 주행 | MPPI 주행 | 차이 |
|---|---:|---:|---:|
| 0.2초 동안 주행한 거리 | 0.10 m | 0.13 m | 0.03 m |
| 0.2초 동안 회전한 각도 | 0.04 rad | 0.07 rad | 0.03 rad |

첫 제어 명령은 같았지만 SAC의 다음 의사결정 시점에는 주행 거리가 3 cm, 방향 변화량이 약 1.72° 차이 납니다. 여기서 3 cm는 두 경로를 따라 이동한 길이의 차이입니다.

Next State에 경로와의 횡방향 오차, Heading Error, 현재 선속도가 들어간다면 이 값들이 달라질 수 있습니다. Reward에 경로 진행 거리나 장애물과의 최소 거리가 포함되어 있다면 보상 역시 달라질 수 있습니다.

반대로 우연히 0.2초 후의 위치와 자세가 같았다고 해 보겠습니다. 주행 중간에 한쪽 경로만 장애물 가까이 지나갔다면, 최소 이격 거리에 따라 부여한 Reward도 같다고 할 수 있을까요?

결국 기존 경험을 재사용하려면 새 Action을 적용한 환경에서도 <strong>저장한 다음 상태, 보상, 종료 여부가 그 한 Step에서 나올 수 있는 타당한 결과인지</strong> 확인해야 합니다. 특히 과거 로그가 0.05초 단위라면, SAC의 0.2초에 맞춰 어느 시점의 상태를 사용할지와 구간 보상을 어떻게 계산할지도 정해야 합니다.

### 그렇다면 실제로 어떤 데이터를 저장해야 할까요?

이번에는 처음부터 SAC와 MPPI를 연결해서 주행한다고 가정하겠습니다.

| 시점 | 수행하는 작업 | 저장할 데이터 |
|---|---|---|
| 0.00초 | 현재 로봇과 주변 환경을 관측 | $$s_t$$ |
| 0.00초 | SAC가 경로 오프셋 5개와 기준 선속도를 결정 | $$a_t$$ |
| 0.00~0.20초 | MPPI가 제어 명령을 네 번 계산하고 로봇이 주행 | 구간 보상 계산에 필요한 관측값 및 제어 기록 |
| 0.20초 | 다음 상태를 관측하고 보상과 종료 여부를 평가 | $$s_{t+1},r_t,d_t$$ |

중간에 Episode가 종료되지 않았다면 이 구간 전체가 SAC 입장에서 하나의 경험입니다.

$$
\left(s_t,\underbrace{[d_1,d_2,d_3,d_4,d_5,v_{\text{ref}}]}_{\text{SAC Action}},r_t,s_{t+1},d_t\right)
$$

MPPI가 출력한 네 쌍의 $$[v,\omega]$$도 주행 분석과 보상 계산에 활용할 수 있습니다. 다만 SAC의 Critic이 평가해야 하는 것은 <strong>그 상태에서 SAC가 선택한 경로와 기준 선속도의 가치</strong>입니다. 따라서 Replay Buffer의 Action 칸에는 SAC의 출력을 넣습니다.

이해도 확인 56과 58의 답이 달라진 이유를 정리해 보겠습니다.

| 구분 | 이해도 확인 56 | 이해도 확인 58 |
|---|---|---|
| 기존 데이터의 Action | $$[v,\omega]$$ | $$[v,\omega]$$ |
| SAC가 선택하는 Action | $$[v,\omega]$$ | 경로 오프셋 5개와 기준 선속도 |
| 기존 경험 그대로 사용 | 같은 환경과 데이터 정의를 가정하면 가능 | 그대로 사용하기 어려움 |
| 확인할 사항 | 필요한 상태와 행동을 충분히 경험했는가? | 저장된 결과가 새로운 Action을 실행한 결과로도 타당한가? |

이번 구조에서는 Gazebo에서 SAC와 MPPI를 연결한 뒤 6차원 Action에 대응하는 경험을 새로 수집하는 편이 좋겠습니다. 기존 100시간의 Stanley 주행 기록은 동일한 경로에서 주행 성능을 비교하거나, 관측 데이터로부터 필요한 특징을 추출하는 신경망을 사전 학습할 때 활용할 수 있습니다.

---

## PART 1을 마치며

처음에는 로봇을 움직이는 최종 명령이 $$[v,\omega]$$이므로 이것을 Action이라고 생각하기 쉽습니다. 그런데 MPPI 앞에 SAC를 배치하고 나니 로봇에 전달되는 명령은 그대로인데도 Agent의 Action은 6차원으로 바뀌었습니다.

Chapter 1에서 Agent와 Environment를 어디까지로 정의하는지부터 살펴본 이유가 여기에 있습니다.

이제 마지막으로 Chapter 9의 Q-Table을 다시 생각해 보겠습니다. 당시에는 상태가 A, B, C 세 개였고 행동도 좌회전, 직진, 우회전 세 개뿐이었습니다. 따라서 아홉 칸에 Q값을 기록하면 충분했습니다.

이번에는 SAC가 결정하는 여섯 개의 값을 각각 10가지로만 나누어 보겠습니다. 하나의 상태에서 가능한 행동의 조합이 몇 개나 될까요?

$$
10^6=1{,}000{,}000
$$

상태 하나에만 100만 개의 행동이 생깁니다. 여기에 로봇의 위치, 속도, 경로, 장애물의 위치와 움직임까지 고려하면 지금까지 사용했던 표를 어떻게 구성해야 할까요?

다음 <strong>Chapter 11. 신경망의 구조와 동작 원리</strong>에서는 로봇의 상태를 숫자로 입력했을 때 신경망이 어떤 계산을 거쳐 출력값을 만드는지 살펴보겠습니다.
