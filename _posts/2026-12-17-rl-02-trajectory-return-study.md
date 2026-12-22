---
title: "Chapter 2. Trajectory, Episode, Return, Discount Factor"
date: 2026-12-17 22:17:44 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 한 번의 상호작용이 에피소드로 이어지는 과정을 따라가며, 할인율과 로봇의 제어 주기가 누적 보상에 미치는 영향을 계산합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 2-1. Step

강화학습에서 하나의 Step은 Agent가 행동을 결정하고 Environment로부터 그 결과를 받는 한 번의 상호작용입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="현재 상태 s₀ → 행동 선택 a₀. 행동 선택 a₀ → Environment. Environment → 다음 상태 s₁. Environment → 보상 r₀." width="682" height="166" viewBox="0 0 682 166" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>한 Step의 상태와 보상</title>
<desc>현재 상태 s₀ → 행동 선택 a₀. 행동 선택 a₀ → Environment. Environment → 다음 상태 s₁. Environment → 보상 r₀.</desc>
<rect width="682" height="166" fill="#fff" rx="10"/>
<path d="M136 83 H170" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M166 79.8 L170 83 L166 86.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M298 83 H332" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M328 79.8 L332 83 L328 86.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M470 76.5 H496 Q504 76.5 504 68.5 V49 Q504 41 512 41 H538" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M534 37.8 L538 41 L534 44.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M470 89.5 H496 Q504 89.5 504 97.5 V117 Q504 125 512 125 H538" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M534 121.8 L538 125 L534 128.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="16" y="56" width="120" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="76" y="87.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">현재 상태 s₀</text>
<rect x="176" y="56" width="122" height="54" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="237" y="87.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 선택 a₀</text>
<rect x="338" y="56" width="132" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="404" y="87.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Environment</text>
<rect x="544" y="14" width="122" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="605" y="45.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">다음 상태 s₁</text>
<rect x="544" y="98" width="122" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="605" y="129.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">보상 r₀</text>
</svg>
</div>

이때 하나의 경험을 다음과 같이 표현할 수 있습니다.

$$
(s_0,a_0,r_0,s_1)
$$

이를 <strong>Transition</strong>이라고 합니다.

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

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Robot이 관측값을 전달하고 RL Agent가 MPPI에 목표 선속도를 보냅니다. 제어 명령 4회 후 0.20초에 다음 관측값과 보상이 돌아옵니다." width="640" height="492" viewBox="0 0 640 492" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>한 Step 동안의 제어 순서</title>
<desc>Robot이 관측값을 전달하고 RL Agent가 MPPI에 목표 선속도를 보냅니다. 제어 명령 4회 후 0.20초에 다음 관측값과 보상이 돌아옵니다.</desc>
<rect width="640" height="492" fill="#fff" rx="10"/>
<path d="M86 65 V480" fill="none" stroke="#99a9b9" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="5 5"/>
<path d="M320 65 V480" fill="none" stroke="#99a9b9" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="5 5"/>
<path d="M554 65 V480" fill="none" stroke="#99a9b9" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" stroke-dasharray="5 5"/>
<rect x="18" y="12" width="136" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="86" y="43.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">RL Agent</text>
<rect x="252" y="12" width="136" height="54" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="320" y="43.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">MPPI</text>
<rect x="486" y="12" width="136" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="554" y="43.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Robot</text>
<path d="M554 116 H90" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M94 112.8 L90 116 L94 119.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="261" y="102.5" width="118" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="320" y="120.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Observation</text>
<path d="M86 172 H316" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M312 168.8 L316 172 L312 175.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="127" y="158.5" width="152" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="203" y="176.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">목표 속도 0.5 m/s</text>
<path d="M320 228 H550" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M546 224.8 L550 228 L546 231.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="378" y="214.5" width="118" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="437" y="232.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.00초 제어</text>
<path d="M320 284 H550" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M546 280.8 L550 284 L546 287.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="378" y="270.5" width="118" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="437" y="288.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.05초 제어</text>
<path d="M320 340 H550" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M546 336.8 L550 340 L546 343.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="378" y="326.5" width="118" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="437" y="344.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.10초 제어</text>
<path d="M320 396 H550" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M546 392.8 L550 396 L546 399.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="378" y="382.5" width="118" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="437" y="400.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.15초 제어</text>
<path d="M554 452 H90" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M94 448.8 L90 452 L94 455.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="192" y="438.5" width="256" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="320" y="456.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.20초 Next Observation + Reward</text>
</svg>
</div>

RL Agent는 0.2초마다 새로운 행동을 결정합니다.

그동안 MPPI는 4번, Motor Controller는 20번 동작합니다.

하지만 강화학습 관점에서는 이 전체 과정이 <strong>단 하나의 Step</strong>입니다.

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

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1 ÷ 10 = 0.1초입니다.<br>2. 30초 × 10 Hz = 300 Step입니다.<br>3. 0.1초 × 50 Hz = 5번입니다.<br>4. 300개입니다. 하나의 Step에서 하나의 Transition이 생성됩니다. 30초 동안 Motor Controller는 3,000번 동작하지만 RL Agent는 300번 행동을 결정하고 결과를 받습니다.</div>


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

위 표에서 <strong>한 행이 하나의 Transition</strong>입니다.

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

특히 <strong>1번을 주의해서 생각해 보세요.</strong>

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. State는 301개입니다. 초기 상태 \(s_{0}\)에서 첫 행동을 실행하면 \(s_{1}\)이 되고, 마지막 행동 \(a_{299}\)를 실행하면 최종 상태 \(s_{300}\)에 도달합니다. \(s_{0}\)부터 \(s_{300}\)까지 초기 상태가 하나 더 존재합니다.<br>2. Action은 \(a_{0}\)부터 \(a_{299}\)까지 300개입니다.<br>3. Reward는 \(r_{0}\)부터 \(r_{299}\)까지 300개입니다.<br>4. Done은 각 Transition마다 하나씩 300개입니다. 이 예에서는 마지막 값만 1입니다.</div>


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

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="초기화 후 로봇이 주행합니다. 종료 조건을 충족하지 못하면 주행을 계속하고 충족하면 Episode를 종료한 뒤 다시 초기화합니다." width="403" height="447" viewBox="0 0 403 447" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Episode의 시작과 종료</title>
<desc>초기화 후 로봇이 주행합니다. 종료 조건을 충족하지 못하면 주행을 계속하고 충족하면 Episode를 종료한 뒤 다시 초기화합니다.</desc>
<rect width="403" height="447" fill="#fff" rx="10"/>
<path d="M193 68 L193 105 M196.1 101.4 L193 105 L189.9 101.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M193 165 L193 201 M196.1 197.4 L193 201 L189.9 197.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M193 308 L193 372 M196.1 368.4 L193 372 L189.9 368.4" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M292 258 H350 Q358 258 358 250 V146 Q358 138 350 138 L269 138 M272.6 141.1 L269 138 L272.6 134.9" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M112 405 H30 Q22 405 22 397 V49 Q22 41 30 41 L93 41 M89.4 37.9 L93 41 L89.4 44.1" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="99" y="14" width="188" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="193" y="45.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">환경 초기화 Reset</text>
<rect x="123" y="111" width="140" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="193" y="142.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">로봇 주행</text>
<path d="M187 211 Q193 207 199 211 L289 253 Q297 258 289 263 L199 305 Q193 309 187 305 L97 263 Q89 258 97 253 Z" stroke="#567fdb" fill="#dfeafa"/>
<text x="193" y="262.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료 조건 충족?</text>
<rect x="327.5" y="185.5" width="61" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="358" y="203.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">아니오</text>
<rect x="175" y="326.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="193" y="344.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">예</text>
<rect x="112" y="378" width="162" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="193" y="409.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">Episode 종료</text>
</svg>
</div>

세 가지 조건 중 하나라도 만족하면 하나의 Episode가 끝나고, 환경을 초기화하여 새로운 Episode를 시작합니다.

### Trajectory와 Episode의 차이

여기서 중요한 점은 <strong>Trajectory가 반드시 Episode의 전체일 필요는 없다는 것</strong>입니다.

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

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 주행을 세 번 진행하고 각각 종료했으므로 3개입니다.<br>2. 첫 번째 200개, 두 번째 300개, 세 번째 600개로 총 1,100개입니다.<br>3. 에피소드별로 2개, 3개, 6개가 만들어지므로 총 11개입니다.<br>4. 초기화하지 않습니다. 두 번째 주행은 300 Step까지 이어집니다. 첫 100 Step을 모은 시점에서 다음 구간을 이어서 수집하면 됩니다.</div>


<strong>경험 수집을 중단하는 시점과 Episode가 종료되는 시점은 서로 다를 수 있습니다.</strong>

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

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 마지막 Step부터 계산하면 \(G_{4}\) = 20, \(G_{3}\) = 1 + 20 = 21, \(G_{2}\) = 3 + 21 = 24, \(G_{1}\) = −5 + 24 = 19, \(G_{0}\) = 2 + 19 = 21입니다. 시간 순서대로는 [21, 19, 24, 21, 20]입니다.<br>2. 충돌 직후 종료되므로 \(G_{2}\) = −100입니다. \(G_{1}\) = −5 − 100 = −105, \(G_{0}\) = 2 − 105 = −103입니다.<br>3. Return은 현재부터 종료까지의 모든 Reward를 포함합니다. Step 2의 보상이 바뀌고 이후 +1, +20도 사라졌기 때문에 Step 0과 Step 1의 Return도 달라집니다.</div>


### 계산 방향의 차이

예를 들어 Step 2를 기준으로 생각해 보겠습니다.

| Step | Reward | 과거부터 현재까지 | 현재부터 종료까지 |
|---:|---:|:---:|:---:|
| 0 | +2 | 🟢 | |
| 1 | −5 | 🟢 | |
| <strong>2 (현재)</strong> | <strong>+3</strong> | 🟢 | 🟢 |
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

<strong>Step 4</strong>

$$
G_4=r_4=20
$$

<strong>Step 3</strong>

$$
G_3=r_3+G_4=1+20=21
$$

<strong>Step 2</strong>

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

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(G_{1}\) = −5 + 24 = 19이고 \(G_{0}\) = 2 + 19 = 21입니다.<br>2. \(G_{2}\) = −100, \(G_{1}\) = −5 + (−100) = −105, \(G_{0}\) = 2 + (−105) = −103입니다.<br>Step 0에서 동일한 보상 +2를 받았음에도 불구하고 이후에 어떤 일이 발생했느냐에 따라 Return은 21과 −103으로 크게 달라집니다.</div>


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

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="미래 0~50 Step에서 할인율 1.0, 0.99, 0.95, 0.9 순으로 가중치를 표시합니다. 50 Step의 가중치는 각각 100%, 60.5%, 7.7%, 0.52%입니다." width="690" height="391" viewBox="0 0 690 391" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>할인율에 따른 미래 보상의 가중치 (%)</title>
<desc>미래 0~50 Step에서 할인율 1.0, 0.99, 0.95, 0.9 순으로 가중치를 표시합니다. 50 Step의 가중치는 각각 100%, 60.5%, 7.7%, 0.52%입니다.</desc>
<rect width="690" height="391" fill="#fff" rx="10"/>
<text x="330" y="30.36" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:16px;font-weight:400;letter-spacing:0">할인율에 따른 미래 보상의 가중치 (%)</text>
<text x="66" y="54.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">가중치 (%)</text>
<path d="M68 322 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="326.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0</text>
<path d="M68 272 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="276.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">20</text>
<path d="M68 222 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="226.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">40</text>
<path d="M68 172 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="176.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">60</text>
<path d="M68 122 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="126.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">80</text>
<path d="M68 72 H588" fill="none" stroke="#dbe3ec" stroke-width="1" stroke-linejoin="round" stroke-linecap="round" />
<text x="43" y="76.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">100</text>
<text x="68" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">0</text>
<text x="120" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">5</text>
<text x="172" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">10</text>
<text x="224" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">15</text>
<text x="276" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">20</text>
<text x="328" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">25</text>
<text x="380" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">30</text>
<text x="432" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">35</text>
<text x="484" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">40</text>
<text x="536" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">45</text>
<text x="588" y="347.02" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12px;font-weight:600;letter-spacing:0">50</text>
<text x="328" y="373.36" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:400;letter-spacing:0">미래 Step</text>
<path d="M68 72 V322 H588" fill="none" stroke="#97a6b4" stroke-width="1.1" stroke-linejoin="round" stroke-linecap="round" />
<path d="M68 72 L120 72 L172 72 L224 72 L276 72 L328 72 L380 72 L432 72 L484 72 L536 72 L588 72" fill="none" stroke="#27578a" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" />
<circle cx="68" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="120" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="172" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="224" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="276" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="328" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="380" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="432" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="484" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="536" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<circle cx="588" cy="72" r="2.9" fill="#27578a" stroke="white" stroke-width=".65"/>
<text x="636" y="76.36" text-anchor="middle" fill="#27578a" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">γ = 1.0</text>
<path d="M68 72 L120 84.25 L172 96 L224 107 L276 117.5 L328 127.5 L380 137 L432 146.25 L484 154.75 L536 163 L588 170.75" fill="none" stroke="#4584d1" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" />
<circle cx="68" cy="72" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="120" cy="84.25" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="172" cy="96" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="224" cy="107" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="276" cy="117.5" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="328" cy="127.5" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="380" cy="137" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="432" cy="146.25" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="484" cy="154.75" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="536" cy="163" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<circle cx="588" cy="170.75" r="2.9" fill="#4584d1" stroke="white" stroke-width=".65"/>
<text x="636" y="175.10" text-anchor="middle" fill="#4584d1" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">γ = 0.99</text>
<path d="M68 72 L120 128.5 L172 172.25 L224 206.25 L276 232.5 L328 252.75 L380 268.25 L432 280.5 L484 289.75 L536 297.25 L588 302.75" fill="none" stroke="#518135" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" />
<circle cx="68" cy="72" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="120" cy="128.5" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="172" cy="172.25" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="224" cy="206.25" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="276" cy="232.5" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="328" cy="252.75" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="380" cy="268.25" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="432" cy="280.5" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="484" cy="289.75" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="536" cy="297.25" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<circle cx="588" cy="302.75" r="2.9" fill="#518135" stroke="white" stroke-width=".65"/>
<text x="636" y="303.36" text-anchor="middle" fill="#518135" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">γ = 0.95</text>
<path d="M68 72 L120 174.5 L172 234.75 L224 270.5 L276 291.5 L328 304 L380 311.5 L432 315.75 L484 318.25 L536 319.825 L588 320.7" fill="none" stroke="#b96742" stroke-width="2" stroke-linejoin="round" stroke-linecap="round" />
<circle cx="68" cy="72" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="120" cy="174.5" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="172" cy="234.75" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="224" cy="270.5" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="276" cy="291.5" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="328" cy="304" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="380" cy="311.5" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="432" cy="315.75" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="484" cy="318.25" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="536" cy="319.825" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<circle cx="588" cy="320.7" r="2.9" fill="#b96742" stroke="white" stroke-width=".65"/>
<text x="636" y="327.36" text-anchor="middle" fill="#b96742" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:13px;font-weight:600;letter-spacing:0">γ = 0.9</text>
</svg>
</div>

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

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(G_{2}\) = 3 + 0.5 × 11 = 8.5<br>   \(G_{1}\) = −5 + 0.5 × 8.5 = −0.75<br>   \(G_{0}\) = 2 + 0.5 × (−0.75) = 1.625<br>2. Step 4의 보상은 Step 0에서 네 Step 떨어져 있습니다. 가중치는 \(0.5^{4}\) = 0.0625이고 실제로 기여하는 보상값은 \(0.5^{4}\) × 20 = 1.25입니다.</div>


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

할인율은 <strong>Step 단위로 적용</strong>됩니다.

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

그런데 연산량을 줄이기 위해 RL Agent의 주파수를 <strong>10 Hz에서 5 Hz로 변경</strong>했습니다. MPPI 주파수는 그대로 유지합니다.

1. 할인율을 그대로 사용하면 동일한 실제 시간 기준으로 먼 미래의 보상을 기존보다 더 중요하게 평가할까요, 덜 중요하게 평가할까요?
2. 기존과 동일한 실제 시간 기준의 할인 효과를 유지하려면 $$\gamma$$를 증가시켜야 할까요, 감소시켜야 할까요?
3. 가능하다면 변경해야 하는 $$\gamma$$의 값도 계산해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 더 중요하게 평가합니다. 1초 후의 보상에 곱해지는 가중치가 \(0.99^{10}\) ≈ 0.9044에서 \(0.99^{5}\) ≈ 0.9510으로 커집니다.<br>2. 한 Step의 길이가 두 배가 되었으므로 매 Step에 적용하는 \(\gamma\)를 감소시켜야 합니다.<br>3. \(\gamma _{\mathrm{new}}^{5}\) = \(0.99^{10}\)이 되어야 하므로 \(\gamma _{\mathrm{new}}\) = \(0.99^{2}\) = 0.9801입니다.<br>일반화하면 \(\gamma _{\mathrm{new}}\) = \(\gamma _{\mathrm{old}}^{\frac{f_{\mathrm{old}}}{f_{\mathrm{new}}}}\)입니다. 여기서 f는 RL Agent의 동작 주파수입니다. 실제 로봇에서 주기가 변경되면 Step당 Reward의 크기도 함께 검토해야 합니다.</div>
