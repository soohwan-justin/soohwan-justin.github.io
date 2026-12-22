---
title: "Chapter 8. Temporal Difference"
date: 2026-12-21 09:03:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 같은 주행 기록으로 MC와 TD의 업데이트를 비교하고, 실패의 영향이 전달되는 과정부터 N-step TD, TD(λ), 할인율과 λ의 차이까지 살펴봅니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 8-1. Episode가 끝나기 전에 학습할 수 없을까?

Chapter 7의 마지막 예제를 다시 가져오겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A / V = 10 → +2 → B / V = 4. B / V = 4 → −2 → C / V = 10. C / V = 10 → +20 → 종료 / V = 0." width="640" height="93" viewBox="0 0 640 93" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>현재 추정 가치와 즉시 보상</title>
<desc>A / V = 10 → +2 → B / V = 4. B / V = 4 → −2 → C / V = 10. C / V = 10 → +20 → 종료 / V = 0.</desc>
<rect width="640" height="93" fill="#fff" rx="10"/>
<path d="M108 47 H182" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M178 43.8 L182 47 L178 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M280 47 H354" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M350 43.8 L354 47 L350 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M452 47 H526" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M522 43.8 L526 47 L522 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="127" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="145" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+2</text>
<rect x="299" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="317" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">−2</text>
<rect x="468" y="33.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="489" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+20</text>
<rect x="16" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="62" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<text x="62" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 10</text>
<rect x="188" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="234" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<text x="234" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 4</text>
<rect x="360" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="406" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<text x="406" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 10</text>
<rect x="532" y="15" width="92" height="64" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="578" y="43.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<text x="578" y="60.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 0</text>
</svg>
</div>

할인율은 $$\gamma=0.5$$, 학습률은 $$\alpha=0.1$$입니다.

Monte Carlo에서는 Episode가 종료된 후 $$G_0=2+0.5\times(-2)+0.5^2\times20=6$$을 구했습니다. 이 값을 이용해서 A의 가치를 $$10+0.1(6-10)=9.6$$으로 업데이트했습니다.

이번에는 A에서 출발한 직후로 돌아가 보겠습니다.

로봇이 A에서 B로 이동했습니다. 아직 B에서 다음 행동을 선택하지도 않았습니다.

| 데이터 | 지금 알고 있는 값 |
|---|---|
| 현재 상태 $$s_t$$ | A |
| 실행한 행동 $$a_t$$ | A에서 B로 이동하는 행동 |
| 방금 받은 보상 $$r_t$$ | +2 |
| 도착한 상태 $$s_{t+1}$$ | B |
| 기존 추정값 $$V(A)$$ | 10 |
| 기존 추정값 $$V(B)$$ | 4 |
| B에서부터 실제로 얻게 될 Return $$G_{t+1}$$ | 아직 모름 |

위 그림에서는 앞으로 일어날 일을 모두 보여 드렸지만, 지금까지 로봇이 직접 경험한 보상은 +2 하나뿐입니다.

### TD Target은 무엇일까요?

먼저 Chapter 2에서 공부한 Return의 관계를 살펴보겠습니다.

$$
G_t=r_t+\gamma G_{t+1}
$$

현재 $$r_t$$는 알고 있지만 $$G_{t+1}$$은 아직 모릅니다. 그런데 B에서 출발했을 때 얻을 Return의 기댓값을 지금까지 4라고 추정하고 있었습니다.

그렇다면 일단 그 추정값을 사용해 보면 어떨까요?

$$
\underbrace{r_t+\gamma V(s_{t+1})}_{\text{TD Target}}
=2+0.5\times4=4
$$

이렇게 계산한 4가 <strong>이번 경험을 이용해 현재 추정값을 어느 쪽으로 움직일지 정하는 목표값</strong>입니다.

여기서 B의 기존 추정값도 4이고, 계산한 A의 TD Target도 4입니다. 우연히 숫자가 같습니다. 만약 B의 추정값이 6이었다면 A의 TD Target은 $$2+0.5\times6=5$$가 됩니다.

### TD Error와 가치 업데이트

현재 A의 가치는 10이라고 추정하고 있었습니다. 그런데 방금 계산한 목표값은 4입니다.

목표값에서 현재 추정값을 뺀 차이를 <strong>TD Error</strong>라고 하며 $$\delta_t$$로 표현합니다.

$$
\delta_t=\underbrace{r_t+\gamma V(s_{t+1})}_{\text{TD Target}}-V(s_t)
$$

이 오차에 학습률을 곱해서 기존 추정값에 더하면 다음과 같습니다.

$$
\boxed{
V(s_t)\leftarrow V(s_t)+\alpha
\left[r_t+\gamma V(s_{t+1})-V(s_t)\right]
}
$$

이 방법을 <strong>Temporal Difference Learning</strong>, 그중에서도 한 Step의 경험을 사용하는 방법을 <strong>TD(0)</strong>라고 합니다.

### 이해도 확인 ㊹

현재 $$V(A)=10$$, $$V(B)=4$$이고, A에서 B로 이동하면서 +2를 받았습니다. 할인율은 0.5, 학습률은 0.1입니다.

1. TD Target이 4라면 TD Error는 얼마인가요?
2. 업데이트 후 $$V(A)$$는 얼마인가요?
3. 동일한 Episode에서 MC로 계산했을 때는 9.6이었습니다. 왜 결과가 달라졌을까요?
4. 만약 $$V(B)$$의 추정값이 정확하지 않다면 어떤 문제가 발생할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. TD Error는 4 − 10 = −6입니다.<br>2. V(A) = 10 + 0.1 × (−6) = 9.4입니다.<br>3. MC는 B에서 실제로 얻은 Return 8을 사용했습니다. TD는 B에 도착한 시점의 추정값 4를 사용했습니다. 따라서 A의 목표값도 각각 6과 4로 달라집니다.<br>4. B의 추정 오차가 A의 목표값에도 반영됩니다. 추정 오차가 크면 현재 값을 잘못된 방향으로 업데이트할 수도 있습니다.</div>

| 구분 | MC | TD(0) |
|---|---:|---:|
| A에서 B로 이동하며 받은 Reward | 2 | 2 |
| B 이후에 사용한 값 | $$G_1=8$$ | $$V(B)=4$$ |
| A의 학습 목표 | $$2+0.5\times8=6$$ | $$2+0.5\times4=4$$ |
| A의 기존 추정값 | 10 | 10 |
| 오차 | −4 | −6 |
| 업데이트 후 $$V(A)$$ | <strong>9.6</strong> | <strong>9.4</strong> |

여기서 TD가 실제로 업데이트한 값은 어디일까요? 도착한 위치는 B이지만, 이번 경험으로 업데이트한 값은 <strong>출발했던 상태 A의 가치</strong>입니다.

---

## 8-2. Bootstrapping의 문제점

앞에서는 A의 가치를 업데이트하기 위해 현재 추정하고 있는 B의 가치를 사용했습니다.

이렇게 기존 추정값을 이용해 새로운 학습 목표를 구성하는 것을 <strong>Bootstrapping</strong>이라고 합니다.

> 그런데 아직 학습이 충분히 진행되지 않아서 B의 가치가 틀렸다면, 그 값을 이용해 A를 학습해도 괜찮을까요?

이번에는 처음 그림의 경로와 보상이 매번 동일하다고 가정하겠습니다. 그러면 B의 실제 가치는 $$-2+0.5\times20=8$$이고, A의 실제 가치는 $$2+0.5\times8=6$$입니다.

현재 $$V(A)=10$$이므로 올바른 방향으로 학습하려면 A의 추정값이 감소해야 합니다.

| B의 현재 추정값 | A의 TD Target | TD Error | 업데이트 후 $$V(A)$$ |
|---:|---:|---:|---:|
| 4 | $$2+0.5\times4=4$$ | −6 | 9.4 |
| 8 | $$2+0.5\times8=6$$ | −4 | 9.6 |
| 20 | $$2+0.5\times20=12$$ | +2 | 10.2 |

마지막 행을 살펴보겠습니다. 실제 A의 가치는 6인데, 기존의 10에서 오히려 10.2로 증가했습니다. B의 가치를 20으로 너무 높게 평가하고 있었기 때문입니다.

그렇다면 처음에 모든 상태의 가치를 정확히 모르는 상황에서 TD는 어떻게 학습할 수 있을까요?

---

## 8-3. TD에서 가치가 전파되는 과정

이번에는 중간 보상이 모두 0인 환경을 생각해 보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → 0 → B. B → 0 → C. C → +100 → 종료." width="606" height="88" viewBox="0 0 606 88" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>목표 도달 보상의 전파</title>
<desc>A → 0 → B. B → 0 → C. C → +100 → 종료.</desc>
<rect width="606" height="88" fill="#fff" rx="10"/>
<path d="M99 47 H165" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M161 43.8 L165 47 L161 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M254 47 H320" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M316 43.8 L320 47 L316 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M409 47 H497" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M493 43.8 L497 47 L493 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="114" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="132" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0</text>
<rect x="269" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="287" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0</text>
<rect x="428" y="33.5" width="50" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="453" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+100</text>
<rect x="16" y="20" width="83" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="57.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="171" y="20" width="83" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="212.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<rect x="326" y="20" width="83" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="367.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<rect x="503" y="20" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="546.5" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

- 모든 Episode는 A에서 출발하여 동일한 경로로 이동합니다.
- 초기 추정값은 $$V(A)=V(B)=V(C)=0$$입니다.
- 할인율은 $$\gamma=0.9$$입니다.
- 계산 과정을 쉽게 확인하기 위해 학습률은 $$\alpha=1$$로 설정하겠습니다.
- 로봇이 이동할 때마다 그 자리에서 한 번씩 순서대로 업데이트합니다.

학습률이 1이면 $$V_{\mathrm{new}}=V_{\mathrm{old}}+1\times(\text{Target}-V_{\mathrm{old}})=\text{Target}$$입니다.

### 첫 번째 Episode

<strong>STEP 1. A에서 B로 이동</strong>

보상은 0입니다. 이때 B의 추정값도 아직 0이므로 $$V(A)=0+0.9\times0=0$$입니다.

<strong>STEP 2. B에서 C로 이동</strong>

마찬가지로 C의 추정값이 0이므로 $$V(B)=0+0.9\times0=0$$입니다.

<strong>STEP 3. C에서 종료 상태로 이동</strong>

드디어 +100을 받았습니다. 종료 상태에서 앞으로 받을 보상은 없으므로 $$V(C)=100+0.9\times0=100$$입니다.

| 시점 | $$V(A)$$ | $$V(B)$$ | $$V(C)$$ |
|---|---:|---:|---:|
| 시작 | 0 | 0 | 0 |
| A에서 B로 이동한 직후 | 0 | 0 | 0 |
| B에서 C로 이동한 직후 | 0 | 0 | 0 |
| C에서 종료한 직후 | 0 | 0 | <strong>100</strong> |

C의 추정값이 100으로 바뀌었는데 왜 B는 여전히 0일까요?

B를 업데이트한 시점에는 C의 추정값이 0이었습니다. 이번 예제에서는 지나온 경험을 다시 꺼내서 업데이트하지 않았습니다.

### 이해도 확인 ㊺

첫 번째 Episode를 마친 상태에서 계속 주행하겠습니다.

1. 두 번째 Episode가 종료되면 A, B, C의 추정값은 각각 얼마인가요?
2. 세 번째 Episode가 종료되면 어떻게 될까요?
3. 네 번째 Episode에서는 값이 다시 변할까요?
4. 동일한 초기값과 학습률로 MC를 사용하면 첫 번째 Episode가 끝난 직후 각 상태의 추정값은 얼마일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 두 번째에는 A = 0, B = 90, C = 100입니다. A를 업데이트할 때 B는 아직 0입니다.<br>2. 세 번째에는 A = 81, B = 90, C = 100입니다.<br>3. 네 번째에도 81, 90, 100입니다. 이 환경에서는 매번 같은 보상과 상태 전이가 발생합니다.<br>4. MC는 첫 Episode의 실제 Return을 사용합니다. A = \(0.9^{2}\) × 100 = 81, B = 0.9 × 100 = 90, C = 100입니다.</div>

| Episode 종료 시점 | $$V(A)$$ | $$V(B)$$ | $$V(C)$$ |
|---|---:|---:|---:|
| 초기값 | 0 | 0 | 0 |
| Episode 1 | 0 | 0 | <strong>100</strong> |
| Episode 2 | 0 | <strong>90</strong> | 100 |
| Episode 3 | <strong>81</strong> | 90 | 100 |
| Episode 4 | 81 | 90 | 100 |

로봇은 매번 A, B, C 순서로 움직였습니다. 그런데 마지막 보상에 대한 정보는 C, B, A 순서로 전달되었습니다.

---

## 8-4. MC와 TD의 차이 — 분산(Variance)

앞선 예제만 보면 MC는 한 번에 학습하는데 TD는 세 번이나 주행해야 합니다. 그렇다면 MC를 사용하는 것이 항상 더 좋을까요?

이번에는 C에서 마지막 행동을 했을 때 성공할 수도 있고 실패할 수도 있다고 가정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → 0 → B. B → 0 → C. C → 90% / +100 → 성공 후 종료. C → 10% / −100 → 실패 후 종료." width="641" height="174" viewBox="0 0 641 174" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>성공과 실패에 따른 마지막 보상</title>
<desc>A → 0 → B. B → 0 → C. C → 90% / +100 → 성공 후 종료. C → 10% / −100 → 실패 후 종료.</desc>
<rect width="641" height="174" fill="#fff" rx="10"/>
<path d="M82 88 H143" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M139 84.8 L143 88 L139 91.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M215 88 H276" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M272 84.8 L276 88 L272 91.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M348 81.5 H361 Q369 81.5 369 73.5 V51 Q369 43 377 43 H487" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M483 39.8 L487 43 L483 46.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M348 94.5 H361 Q369 94.5 369 102.5 V125 Q369 133 377 133 H487" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M483 129.8 L487 133 L483 136.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="94.5" y="74.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="112.5" y="92.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0</text>
<rect x="227.5" y="74.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="245.5" y="92.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0</text>
<rect x="385.5" y="29.5" width="91" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="431" y="47.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">90% / +100</text>
<rect x="385.5" y="119.5" width="91" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="431" y="137.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">10% / −100</text>
<rect x="16" y="61" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="49" y="92.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="149" y="61" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="182" y="92.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<rect x="282" y="61" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="315" y="92.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<rect x="493" y="16" width="132" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="559" y="47.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">성공 후 종료</text>
<rect x="493" y="106" width="132" height="54" rx="16" fill="#f8dfdd" stroke="#c17a74" stroke-width="1"/>
<text x="559" y="137.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">실패 후 종료</text>
</svg>
</div>

할인율은 0.9입니다. 먼저 각 상태의 실제 가치를 계산해 보겠습니다.

$$
\begin{aligned}
V_\pi(C)&=0.9\times100+0.1\times(-100)=80\\
V_\pi(B)&=0+0.9\times80=72\\
V_\pi(A)&=0+0.9\times72=64.8
\end{aligned}
$$

첫 번째 줄의 0.9는 <strong>성공할 확률</strong>이고, 두 번째와 세 번째 줄의 0.9는 <strong>할인율</strong>입니다. 우연히 두 값이 같습니다.

학습이 충분히 진행되어 현재 추정값이 각각 64.8, 72, 80으로 정확하다고 가정하겠습니다.

### 이해도 확인 ㊻

이번 Episode에서 10%의 확률로 발생하는 실패를 경험했습니다. 실제로 받은 Reward는 순서대로 0, 0, −100입니다. 학습률은 여전히 1입니다.

1. MC에서 이번 Episode의 $$G_0,G_1,G_2$$는 각각 얼마인가요?
2. MC로 업데이트한 후 A, B, C의 추정값은 얼마인가요?
3. TD로 A에서 B로 이동한 직후 $$V(A)$$는 얼마인가요?
4. TD로 B에서 C로 이동한 직후 $$V(B)$$는 얼마인가요?
5. TD로 C에서 실패한 직후 $$V(C)$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. C에서 −100, B에서 0.9 × (−100) = −90, A에서 0.9 × (−90) = −81입니다. 따라서 \(G_{0}\), \(G_{1}\), \(G_{2}\)는 −81, −90, −100입니다.<br>2. 학습률이 1이므로 MC 추정값은 A = −81, B = −90, C = −100입니다.<br>3. A를 업데이트할 때 B는 72입니다. 따라서 A = 0 + 0.9 × 72 = 64.8입니다.<br>4. B를 업데이트할 때 C는 아직 80입니다. 따라서 B = 0 + 0.9 × 80 = 72입니다.<br>5. C에서 −100을 받고 종료되므로 C = −100 + 0.9 × 0 = −100입니다.</div>

### 잘 이해되지 않는다면, 실패가 언제 발생했는지 생각해 보겠습니다

같은 Episode를 MC와 TD가 각각 어떤 순서로 처리하는지 살펴보겠습니다.

| 시점 | MC에서 알고 있는 내용 | TD에서 수행한 계산 |
|---|---|---|
| A에서 B로 이동 | 보상 0을 기록합니다. | $$V(A)=0+0.9\times72=64.8$$ |
| B에서 C로 이동 | 보상 0을 기록합니다. | $$V(B)=0+0.9\times80=72$$ |
| C에서 실패 | −100을 기록하고 전체 Return을 계산합니다. | $$V(C)=-100+0.9\times0=-100$$ |

MC가 A의 가치를 계산할 때는 이미 마지막에 실패했다는 사실을 알고 있습니다. 그래서 −100에 할인율을 두 번 곱한 −81을 목표로 사용합니다.

반면 TD가 A를 업데이트할 때는 아직 B에 도착했을 뿐입니다. C에 도착하지도 않았는데 앞으로 실패할 것이라는 사실을 알 수 있을까요?

그래서 그 시점에 알고 있는 $$V(B)=72$$를 사용했습니다.

| 구분 | $$V(A)$$ | $$V(B)$$ | $$V(C)$$ |
|---|---:|---:|---:|
| 실패 이전 | 64.8 | 72 | 80 |
| MC로 업데이트 | −81 | −90 | −100 |
| TD로 업데이트 | 64.8 | 72 | −100 |

그런데 여기서 끝내면 TD에서는 이전 상태가 실패의 영향을 전혀 받지 않는 것처럼 보입니다. 한 번 더 주행해 보겠습니다.

### 이해도 확인 ㊼

첫 번째 Episode에서 실패한 직후 TD 추정값은 A가 64.8, B가 72, C가 −100입니다.

두 번째 Episode에서는 <strong>성공해서 마지막에 +100을 받았습니다.</strong> 학습률은 1입니다.

1. A에서 B로 이동했을 때 $$V(A)$$는 얼마인가요?
2. B에서 C로 이동했을 때 $$V(B)$$는 얼마인가요?
3. C에서 성공하여 종료했을 때 $$V(C)$$는 얼마인가요?
4. 이번에는 성공했는데도 B의 추정값이 음수가 될 수 있는 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. A = 0 + 0.9 × 72 = 64.8입니다.<br>2. B = 0 + 0.9 × (−100) = −90입니다.<br>3. C = 100 + 0.9 × 0 = 100입니다. 종료 상태의 가치가 0이어도 방금 받은 보상 +100은 포함됩니다.<br>4. B가 업데이트되는 시점에는 아직 두 번째 Episode의 성공 보상을 받지 않았습니다. 첫 번째 Episode에서 실패한 후 남아 있던 C의 추정값 −100을 사용합니다.</div>

3번에서 혹시 0이라고 생각하셨나요? 종료 상태의 V값이 0이고, 종료 상태로 이동하면서 받은 보상은 +100입니다. 두 값을 구분해야 합니다.

### 이해도 확인 ㊽

두 번째 Episode가 끝난 시점의 추정값은 A가 64.8, B가 −90, C가 100입니다. 세 번째와 네 번째 Episode에서도 연속으로 성공했다고 가정하겠습니다.

1. 세 번째 Episode가 종료된 후 A, B, C의 추정값은 얼마인가요?
2. 네 번째 Episode가 종료된 후에는 얼마인가요?
3. 학습률이 1인 이번 예제에서 첫 번째 실패의 영향은 TD에서 어떻게 전달되었나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 세 번째에는 A = 0.9 × (−90) = −81, B = 0.9 × 100 = 90, C = 100입니다.<br>2. 네 번째에는 A = 0.9 × 90 = 81, B = 90, C = 100입니다.<br>3. 첫 번째 실패의 영향이 첫 Episode에서는 C, 두 번째에서는 B, 세 번째에서는 A에 나타납니다. 이 조건에서는 앞 상태에 늦게 전달된 것입니다.</div>

| Episode | 실제 결과 | $$V(A)$$ | $$V(B)$$ | $$V(C)$$ |
|---|---|---:|---:|---:|
| 초기 | — | 64.8 | 72 | 80 |
| 1 | 실패 | 64.8 | 72 | <strong>−100</strong> |
| 2 | 성공 | 64.8 | <strong>−90</strong> | 100 |
| 3 | 성공 | <strong>−81</strong> | 90 | 100 |
| 4 | 성공 | 81 | 90 | 100 |

표에서 음수가 나타나는 위치를 따라가 보세요. 실패는 한 번 발생했는데 그 영향은 세 번째 Episode까지 남아 있습니다.

여기까지는 학습률을 1로 설정했기 때문에 각 상태가 직전 목표값으로 완전히 바뀌었습니다. 이제 학습률을 줄여 보겠습니다.

---

## 8-5. 학습률에 따른 MC와 TD의 차이

다시 실패하기 전으로 돌아가겠습니다. 초기 추정값은 A가 64.8, B가 72, C가 80입니다.

이번에는 학습률만 $$\alpha=0.1$$로 변경하고 첫 번째 Episode에서 동일하게 실패했다고 가정하겠습니다.

### Monte Carlo

실제로 경험한 Return은 여전히 A에서 −81, B에서 −90, C에서 −100입니다. 이번에는 기존 추정값과의 차이를 10%만 반영합니다.

$$
\begin{aligned}
V(A)&=64.8+0.1(-81-64.8)=50.22\\
V(B)&=72+0.1(-90-72)=55.8\\
V(C)&=80+0.1(-100-80)=62
\end{aligned}
$$

### Temporal Difference

A에서 B로 이동했을 때 TD Target은 64.8입니다. 기존 추정값도 64.8이므로 오차가 0입니다. B에서도 동일하게 오차가 0입니다.

C에서 마지막으로 −100을 받은 후에야 $$V(C)=80+0.1(-100-80)=62$$가 됩니다.

| 첫 번째 실패 직후 | $$V(A)$$ | $$V(B)$$ | $$V(C)$$ |
|---|---:|---:|---:|
| 초기값 | 64.8 | 72 | 80 |
| MC | 50.22 | 55.8 | 62 |
| TD | 64.8 | 72 | 62 |

이제 두 번째 Episode에서 다시 B에서 C로 이동했습니다. 이번에는 C의 추정값이 80에서 62로 변경되어 있습니다.

### 이해도 확인 ㊾

이번에는 $$V(B)$$의 변화에만 집중해 보겠습니다.

$$
V_{\mathrm{new}}(B)=72+0.1(0+0.9\times62-72)
$$

1. TD Target은 얼마인가요?
2. TD Error는 얼마인가요?
3. 업데이트된 $$V(B)$$는 얼마인가요?
4. MC에서는 한 번의 실패로 $$V(B)$$가 72에서 55.8로 감소했습니다. TD에서는 실패의 영향이 B까지 전달되었을 때 얼마만큼 감소했나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. TD Target은 0 + 0.9 × 62 = 55.8입니다.<br>2. TD Error는 55.8 − 72 = −16.2입니다.<br>3. V(B) = 72 + 0.1 × (−16.2) = 72 − 1.62 = 70.38입니다.<br>4. 이번 한 번의 B 업데이트에서 TD는 1.62만큼 감소했습니다. MC는 실패한 Episode에서 16.2만큼 감소했습니다.</div>

### 55.8과 70.38 중 어떤 값이 B에 저장될까요?

이 부분은 앞에서 MC로 구한 결과도 55.8이기 때문에 헷갈릴 수 있습니다.

| 항목 | 계산 | 값 |
|---|---|---:|
| 기존 추정값 | $$V(B)$$ | 72 |
| 이번 목표값 | $$0+0.9\times62$$ | 55.8 |
| 목표값까지의 차이 | $$55.8-72$$ | −16.2 |
| 실제 변화량 | $$0.1\times(-16.2)$$ | −1.62 |
| 새로 저장할 추정값 | $$72-1.62$$ | <strong>70.38</strong> |

바로 앞까지는 학습률이 1이었기 때문에 TD Target과 업데이트 후의 값이 같았습니다. 지금은 학습률이 0.1입니다. 기존 값 72에서 목표값 55.8까지의 거리 중 10%만큼 이동합니다.

한 번의 실패로 C의 추정값이 18만큼 낮아졌습니다. 그 영향이 다음번 B 업데이트에서 $$\gamma\times18=16.2$$만큼 목표값을 낮추고, 이 중 10%가 실제 B의 변화량이 됩니다.

이후에도 C의 값이 80보다 낮게 유지되면 B에 계속 영향을 줍니다. 1.62는 이번 한 번의 업데이트에서 발생한 변화량입니다.

---

## 8-6. MC와 TD의 Bias-Variance Trade-off

앞에서 공부한 두 가지 상황을 다시 생각해 보겠습니다.

- MC에서는 마지막에 성공했는지 실패했는지에 따라 A의 학습 목표가 81 또는 −81이 되었습니다.
- TD에서는 B의 추정값을 72로 고정한 상태라면 A에서 B로 이동하는 순간의 목표값은 항상 64.8이었습니다.

그렇다면 목표값이 일정하기만 하면 좋은 것일까요?

만약 B의 가치를 계속 20이라고 잘못 추정하고 있다면 A의 TD Target은 매번 $$0+0.9\times20=18$$이 됩니다. 매번 같은 값이 나오지만 실제 가치인 64.8과 상당한 차이가 있습니다.

이 두 가지 특성을 구분하기 위해 <strong>Bias(편향)</strong>와 <strong>Variance(분산)</strong>를 살펴보겠습니다.

| 구분 | 무엇을 비교하나요? |
|---|---|
| Bias | 반복해서 얻은 추정값의 기댓값이 실제 값에서 얼마나 벗어나 있는가? |
| Variance | 추정값들이 자기 자신의 평균 주변에서 얼마나 퍼져 있는가? |

### 이해도 확인 ㊿

실제 값이 100인 대상을 두 가지 방법으로 추정했습니다. 다섯 번의 결과를 보고 각 방법의 특성을 비교해 보세요.

| 방법 | 1회 | 2회 | 3회 | 4회 | 5회 | 평균 |
|---|---:|---:|---:|---:|---:|---:|
| A | 50 | 150 | 80 | 120 | 100 | 100 |
| B | 79 | 81 | 80 | 82 | 78 | 80 |

1. 표에서 평균이 실제 값에 더 크게 치우쳐 있는 방법은 어느 쪽인가요?
2. Variance가 더 큰 방법은 어느 쪽인가요?
3. 실제 주행 결과에 따라 Target이 크게 달라지는 MC는 어느 쪽 특성에 가까울까요?
4. 잘못 추정된 다음 상태의 V값을 계속 사용하는 TD는 어느 쪽 특성에 가까울까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. B입니다. 다섯 번의 평균이 80으로 실제 값 100보다 20만큼 낮습니다.<br>2. A입니다. 평균은 100이지만 개별 결과가 50부터 150까지 넓게 분포합니다.<br>3. 이 예제에서는 A에 가깝습니다. 실제로 관측한 Return에 여러 Step의 무작위성이 반영됩니다.<br>4. 이 예제에서는 B에 가깝습니다. 다음 상태의 추정값이 한쪽으로 치우쳐 있으면 현재 목표값에도 그 영향이 반영됩니다.</div>

표의 다섯 번은 두 개념을 구분하기 위한 예시입니다. 편향을 엄밀하게 정의할 때는 가능한 실험을 반복했을 때의 기댓값을 사용합니다.

이제 로봇 예제에 대입해 보겠습니다. MC에서 A의 실제 Return은 성공하면 81, 실패하면 −81입니다. 그 기댓값은 $$0.9\times81+0.1\times(-81)=64.8$$입니다.

TD에서는 정확한 $$V_\pi(B)=72$$를 사용하면 A의 목표값이 64.8이 됩니다. 이 예제에서는 A에서 B로 이동할 때의 보상과 도착 상태가 항상 같기 때문에 B의 추정값을 고정하면 이 목표값의 분산은 0입니다.

실제 환경에서는 첫 Step의 보상이나 다음 상태도 달라질 수 있습니다. 따라서 TD Target 자체가 항상 일정한 것은 아닙니다.

| 구분 | Monte Carlo | 1-step TD |
|---|---|---|
| 목표값 | 실제 Return $$G_t$$ | $$r_t+\gamma V(s_{t+1})$$ |
| 실제 경험을 사용하는 범위 | Episode 종료까지 | 한 Step |
| 이후의 추정값 사용 | 사용하지 않음 | 사용함 |
| 목표값의 편향 | 같은 Policy로 끝까지 수집한 Return은 해당 가치의 불편 추정량 | 다음 상태의 추정 오차로 편향이 생길 수 있음 |
| 목표값의 분산 | 커질 수 있음 | 줄어드는 경우가 많음 |

여기서 한 가지 생각해 보겠습니다.

> TD는 한 Step만 실제로 경험하고 MC는 끝까지 경험합니다. 그렇다면 두 Step이나 세 Step만 경험한 뒤에 추정값을 사용하는 방법도 있을까요?

---

## 8-7. N-step TD

다시 Chapter 7의 마지막 예제로 돌아가겠습니다. 처음 세 상태의 추정값도 원래대로 놓겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A / V = 10 → +2 → B / V = 4. B / V = 4 → −2 → C / V = 10. C / V = 10 → +20 → 종료 / V = 0." width="640" height="93" viewBox="0 0 640 93" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>현재 추정 가치와 즉시 보상</title>
<desc>A / V = 10 → +2 → B / V = 4. B / V = 4 → −2 → C / V = 10. C / V = 10 → +20 → 종료 / V = 0.</desc>
<rect width="640" height="93" fill="#fff" rx="10"/>
<path d="M108 47 H182" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M178 43.8 L182 47 L178 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M280 47 H354" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M350 43.8 L354 47 L350 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M452 47 H526" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M522 43.8 L526 47 L522 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="127" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="145" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+2</text>
<rect x="299" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="317" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">−2</text>
<rect x="468" y="33.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="489" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+20</text>
<rect x="16" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="62" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<text x="62" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 10</text>
<rect x="188" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="234" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<text x="234" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 4</text>
<rect x="360" y="15" width="92" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="406" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<text x="406" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 10</text>
<rect x="532" y="15" width="92" height="64" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="578" y="43.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<text x="578" y="60.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 0</text>
</svg>
</div>

이번에는 할인율이 $$\gamma=0.5$$입니다. 지금부터 비교할 값은 모두 <strong>상태 A의 학습 목표</strong>입니다. 각각을 계산하는 동안 표에 주어진 추정값을 고정하겠습니다.

### 1-step TD

A에서 B로 한 번 이동했습니다. 실제로 받은 보상은 $$r_0$$ 하나이고, 나머지는 B의 추정값을 사용합니다.

$$
G_0^{(1)}=r_0+\gamma V(B)
$$

### 2-step TD

이번에는 B에서 C까지 한 번 더 이동합니다. B 이후의 가치를 $$V(B)$$로 대체하던 부분에 실제로 받은 $$r_1$$과 C의 추정값을 넣어 보겠습니다.

$$
\begin{aligned}
G_0^{(2)}&=r_0+\gamma\left[r_1+\gamma V(C)\right]\\
&=r_0+\gamma r_1+\gamma^2V(C)
\end{aligned}
$$

여기서 $$V(C)$$에 할인율이 두 번 곱해지는 이유는 A에서 C까지 두 Step을 이동했기 때문입니다.

### 3-step TD

세 번째 행동까지 수행하면 종료 상태에 도착합니다. 종료 상태의 가치는 0입니다.

$$
\begin{aligned}
G_0^{(3)}
&=r_0+\gamma r_1+\gamma^2r_2+\gamma^3V(\text{종료})\\
&=r_0+\gamma r_1+\gamma^2r_2
\end{aligned}
$$

### 이해도 확인 ㊿-1

1. 1-step TD Target은 얼마인가요?
2. 2-step TD Target은 얼마인가요?
3. 3-step TD Target은 얼마인가요?
4. Monte Carlo Target은 얼마인가요?
5. 이번 예제에서 3-step TD와 MC의 결과가 동일한 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1-step은 2 + 0.5 × 4 = 4입니다.<br>2. 2-step은 2 + 0.5 × (−2) + \(0.5^{2}\) × 10 = 2 − 1 + 2.5 = 3.5입니다.<br>3. 3-step은 2 + 0.5 × (−2) + \(0.5^{2}\) × 20 + \(0.5^{3}\) × 0 = 6입니다.<br>4. MC는 2 − 1 + 5 = 6입니다.<br>5. A에서 출발해서 정확히 세 Step 뒤에 Episode가 종료됩니다. 이후에 더할 추정값이 0이므로 동일한 보상 세 개를 사용합니다.</div>

| 방법 | 실제로 사용한 Reward | 마지막에 사용한 추정값 | Target |
|---|---|---|---:|
| 1-step | +2 | $$V(B)=4$$ | 4 |
| 2-step | +2, −2 | $$V(C)=10$$ | 3.5 |
| 3-step | +2, −2, +20 | $$V(\text{종료})=0$$ | 6 |
| MC | +2, −2, +20 | 없음 | 6 |

2-step에서 3-step으로 넘어갈 때 마지막 항을 살펴보세요. 2-step의 마지막 10은 C에 도착한 시점의 추정값이고, 3-step의 마지막 20은 C에서 행동을 실행해 실제로 받은 보상입니다.

일반적으로 $$n$$번째 Step까지 Episode가 이어진다면 다음과 같이 표현할 수 있습니다.

$$
G_t^{(n)}
=\sum_{k=0}^{n-1}\gamma^k r_{t+k}+\gamma^n V(s_{t+n})
$$

그 전에 Episode가 끝나면 종료 시점까지의 보상만 사용합니다.

그렇다면 1-step, 2-step, 3-step 중 하나를 꼭 선택해야 할까요? 방금 구한 세 가지 Target을 일정한 비율로 섞어서 사용할 수도 있지 않을까요?

---

## 8-8. TD(λ)와 λ-Return

앞에서 계산한 Target을 다시 가져오겠습니다.

| 구분 | 1-step | 2-step | 3-step |
|---|---:|---:|---:|
| Target | 4 | 3.5 | 6 |

세 값을 단순히 평균하면 $$(4+3.5+6)/3=4.5$$입니다.

이번에는 각 Target에 부여할 가중치를 $$\lambda$$라는 하나의 파라미터로 조절해 보겠습니다. $$\lambda$$의 범위는 0부터 1까지입니다.

### 가중치는 어떻게 정할까요?

처음에 사용할 수 있는 전체 가중치가 1이라고 생각해 보겠습니다.

1. 1-step에 전체의 $$1-\lambda$$를 사용합니다. 남는 가중치는 $$\lambda$$입니다.
2. 2-step에 남은 가중치의 $$1-\lambda$$를 사용합니다. 따라서 이번에 사용하는 양은 $$\lambda(1-\lambda)$$이고 남는 양은 $$\lambda^2$$입니다.
3. 세 번째 Step에서 Episode가 종료됩니다. 더 긴 Return은 없으므로 남아 있는 $$\lambda^2$$를 전부 3-step에 사용합니다.

이렇게 여러 길이의 Return을 가중평균한 값을 <strong>λ-Return</strong>이라고 합니다. 이번처럼 세 Step이 남아 있다면 다음과 같습니다.

$$
\boxed{
G_t^\lambda
=(1-\lambda)G_t^{(1)}
+(1-\lambda)\lambda G_t^{(2)}
+\lambda^2G_t^{(3)}
}
$$

마지막 항에만 $$(1-\lambda)$$가 붙지 않는 이유가 보이시나요? 마지막에도 일부만 배분하면 더 이상 사용할 곳이 없는 가중치가 남습니다.

실제로 세 가중치를 더해 보면 $$(1-\lambda)+(1-\lambda)\lambda+\lambda^2=1$$입니다.

### 이해도 확인 ㊿-2

이번에는 $$\lambda=0.8$$로 설정하겠습니다. 앞에서 계산한 $$G_t^{(1)}=4$$, $$G_t^{(2)}=3.5$$, $$G_t^{(3)}=6$$을 사용합니다.

1. 1-step, 2-step, 3-step의 가중치는 각각 얼마인가요?
2. 가중치의 합은 얼마인가요?
3. 최종적으로 $$G_t^\lambda$$는 얼마인가요?
4. $$\lambda=0$$이면 어떤 학습 방법과 동일한 Target이 될까요?
5. $$\lambda=1$$이면 어떤 학습 방법과 동일한 Target이 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 1-step은 1 − 0.8 = 0.2, 2-step은 0.2 × 0.8 = 0.16, 3-step은 \(0.8^{2}\) = 0.64입니다.<br>2. 0.2 + 0.16 + 0.64 = 1입니다.<br>3. 0.2 × 4 + 0.16 × 3.5 + 0.64 × 6 = 0.8 + 0.56 + 3.84 = 5.2입니다.<br>4. \(\lambda\) = 0이면 첫 번째 항만 남으므로 1-step TD, 즉 TD(0)의 목표값입니다.<br>5. \(\lambda\) = 1이면 마지막 항만 남습니다. 이번 예제에서는 Episode 종료까지 수집했으므로 MC의 목표값입니다.</div>

가중치를 구하는 과정은 이해했는데, 4번과 5번에서 다음과 같은 의문이 생길 수 있습니다.

> $$\lambda=0$$이면 마지막 $$G_t$$만 남고, $$\lambda=1$$이면 마지막 $$G_t$$만 없어지는 것 아닌가요? 이게 어떤 의미인지 잘 모르겠습니다.

첫 번째 항에는 $$1-\lambda$$가 곱해지고 마지막 항에는 $$\lambda^2$$가 곱해집니다. 직접 대입해 보겠습니다.

### ① λ = 0인 경우

$$
\begin{aligned}
G_t^\lambda
&=(1-0)G_t^{(1)}+(1-0)\times0\times G_t^{(2)}+0^2G_t^{(3)}\\
&=1\times G_t^{(1)}+0+0\\
&=G_t^{(1)}=r_t+\gamma V(s_{t+1})
\end{aligned}
$$

첫 번째 항만 남습니다. A에서 B로 이동하며 받은 +2와 B의 추정값 4를 사용하므로 Target은 $$2+0.5\times4=4$$입니다.

### ② λ = 1인 경우

$$
\begin{aligned}
G_t^\lambda
&=(1-1)G_t^{(1)}+(1-1)\times1\times G_t^{(2)}+1^2G_t^{(3)}\\
&=0+0+1\times G_t^{(3)}\\
&=G_t^{(3)}=r_t+\gamma r_{t+1}+\gamma^2r_{t+2}
\end{aligned}
$$

마지막 항만 남습니다. 이 예제에서는 세 Step 후에 Episode가 종료되므로 실제로 받은 세 개의 보상을 사용합니다. 따라서 MC와 동일하게 Target은 6입니다.

### ③ λ를 조금씩 변경하면 어떻게 될까요?

| $$\lambda$$ | 1-step 가중치 | 2-step 가중치 | 3-step 가중치 | 최종 Target |
|---:|---:|---:|---:|---:|
| 0 | 100% | 0% | 0% | 4 |
| 0.2 | 80% | 16% | 4% | 4 |
| 0.5 | 50% | 25% | 25% | 4.375 |
| 0.8 | 20% | 16% | 64% | 5.2 |
| 0.9 | 10% | 9% | 81% | 5.575 |
| 1 | 0% | 0% | 100% | 6 |

$$\lambda=0$$과 $$\lambda=0.2$$의 Target은 우연히 4로 같습니다. 하지만 0.2일 때는 $$0.8\times4+0.16\times3.5+0.04\times6$$으로 세 가지 Return을 모두 사용했습니다.

여기까지는 각 시점에서 앞으로 몇 Step의 경험을 활용할지 살펴보는 방식으로 TD(λ)를 설명했습니다. 이처럼 미래 방향으로 여러 Return을 구성해 보는 관점을 <strong>Forward View</strong>라고 합니다.

| 특성 | $$\lambda$$가 0에 가까울수록 | $$\lambda$$가 1에 가까울수록 |
|---|---|---|
| 큰 가중치를 받는 쪽 | 짧은 Step의 Return | 긴 Step의 Return |
| 실제로 관측한 미래 보상의 활용 | 적음 | 많음 |
| 가까운 다음 상태의 추정값에 대한 의존도 | 높음 | 낮음 |
| Bootstrapping에 의한 Bias | 커질 수 있음 | 작아지는 경향 |
| Variance | 작아지는 경향 | 커지는 경향 |

### 이해도 확인 ㊿-3

1. 현재 Critic의 학습이 충분히 진행되지 않아 V값의 추정 정확도가 매우 낮습니다. 추정값에 대한 의존도를 낮추고 싶다면 $$\lambda$$를 증가시켜야 할까요, 감소시켜야 할까요?
2. 환경의 무작위성이 커서 동일한 행동을 수행하더라도 매 Episode마다 Return의 변동이 심합니다. Critic의 정확도는 충분히 높다고 가정할 때, Variance를 줄이고 싶다면 $$\lambda$$를 어느 방향으로 변경하는 것이 좋을까요?
3. 할인율 $$\gamma$$와 지금 공부한 $$\lambda$$는 모두 미래의 데이터에 가중치를 부여하는 것처럼 보입니다. 두 파라미터의 역할은 어떻게 다를까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(\lambda\)를 증가시킵니다. 더 긴 구간의 실제 보상을 이용하는 Return에 큰 가중치를 부여합니다.<br>2. \(\lambda\)를 감소시키는 방향을 고려할 수 있습니다. 신뢰할 수 있는 다음 상태의 추정값을 일찍 활용하면 이후의 무작위성이 목표값에 미치는 영향을 줄일 수 있습니다.<br>3. \(\gamma\)는 각 시점의 보상을 현재 시점에서 얼마나 중요하게 평가할지 정합니다. \(\lambda\)는 같은 가치를 추정하기 위해 서로 다른 길이의 Return을 어떤 비율로 사용할지 정합니다.</div>

---

## 8-9. γ와 λ의 차이

3번에 대해 이런 생각이 들 수 있습니다.

> 할인율은 상태 가치 $$V$$에 곱해지고, $$\lambda$$는 Return $$G$$에 곱해지는 것 아닌가요?

1-step TD의 식과 λ-Return의 식만 놓고 보면 그렇게 보일 수 있습니다. 이번에는 두 파라미터를 각각 변경하면서 무엇이 달라지는지 살펴보겠습니다.

### ① 할인율 γ (Discount Factor)

Return을 처음부터 전개하면 $$G_t=r_t+\gamma r_{t+1}+\gamma^2r_{t+2}+\cdots$$입니다.

할인율은 미래의 Reward에도 곱해집니다. 예를 들어 현재보다 열 Step 뒤의 보상 $$r_{t+10}$$이 +100이라면 현재 시점의 Return에 반영되는 양은 $$\gamma^{10}\times100$$입니다.

| $$\gamma$$ | 현재 시점에 반영되는 값 |
|---:|---:|
| 1 | 100 |
| 0.99 | 약 90.44 |
| 0.9 | 약 34.87 |
| 0.5 | 약 0.098 |
| 0 | 0 |

1-step TD에서 $$V(s_{t+1})$$에 $$\gamma$$를 곱했던 이유도 같습니다. 다음 상태에서 평가한 보상들을 현재 시점의 가치로 환산하기 위해 한 Step만큼 할인하는 것입니다.

### ② λ (Lambda)

이번에는 다음과 같은 환경을 가정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → Reward = 0 → 상태 B / 추정 V = 60. 상태 B / 추정 V = 60 → Reward = 100 → 종료." width="624" height="93" viewBox="0 0 624 93" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>상태 B의 추정 가치와 실제 보상</title>
<desc>상태 A → Reward = 0 → 상태 B / 추정 V = 60. 상태 B / 추정 V = 60 → Reward = 100 → 종료.</desc>
<rect width="624" height="93" fill="#fff" rx="10"/>
<path d="M115 47 H242" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M238 43.8 L242 47 L238 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M371 47 H517" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M513 43.8 L517 47 L513 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="134.5" y="33.5" width="88" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="178.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Reward = 0</text>
<rect x="392.5" y="33.5" width="103" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="444" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Reward = 100</text>
<rect x="16" y="20" width="99" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="65.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="248" y="15" width="123" height="64" rx="16" fill="#dfeafa" stroke="#567fdb" stroke-width="1"/>
<text x="309.5" y="43.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<text x="309.5" y="60.19" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">추정 V = 60</text>
<rect x="523" y="20" width="85" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="565.5" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

할인율은 $$\gamma=0.9$$로 고정하겠습니다. B에서 실제로 받는 보상은 100이지만 아직 학습이 충분히 진행되지 않아 $$V(B)=60$$이라고 추정하고 있습니다.

| 구분 | 계산 | Target |
|---|---|---:|
| 1-step TD | $$0+0.9\times60$$ | 54 |
| 2-step TD (MC) | $$0+0.9\times100$$ | 90 |

이번에는 두 Step 후에 종료되므로 $$G_0^\lambda=(1-\lambda)G_0^{(1)}+\lambda G_0^{(2)}$$입니다. 여기서 $$\lambda$$만 변경해 보겠습니다.

| $$\lambda$$ | 계산 | Target |
|---:|---|---:|
| 0 | $$1\times54+0\times90$$ | 54 |
| 0.2 | $$0.8\times54+0.2\times90$$ | 61.2 |
| 0.5 | $$0.5\times54+0.5\times90$$ | 72 |
| 0.8 | $$0.2\times54+0.8\times90$$ | 82.8 |
| 1 | $$0\times54+1\times90$$ | 90 |

A에서 출발해 실제로 얻게 되는 Return은 여전히 90입니다. 현재 B의 추정값이 60이기 때문에 어떤 길이의 Return을 얼마나 사용하는지에 따라 학습 목표가 달라졌습니다.

이제 학습이 충분히 진행되어 $$V(B)=100$$이 되었다고 생각해 보세요. 이때는 1-step도 90이고 2-step도 90이므로 어떤 비율로 섞더라도 90입니다.

<strong>$$\boldsymbol{\gamma}$$는 가치 함수의 정의에 영향을 주고, $$\boldsymbol{\lambda}$$는 그 가치를 추정하는 방법에 영향을 줍니다.</strong>

| 파라미터 | 역할 | 핵심 질문 |
|---|---|---|
| $$\alpha$$ | Learning Rate | 오차를 얼마나 반영할 것인가? |
| $$\gamma$$ | Discount Factor | 미래의 보상을 얼마나 중요하게 평가할 것인가? |
| $$\lambda$$ | Return 혼합 비율 | 몇 Step까지의 실제 경험을 활용한 Return에 얼마나 무게를 둘 것인가? |

### 이해도 확인 ㊿-4

두 Agent가 동일한 환경에서 동일한 Policy를 평가하고 있습니다. 두 Agent 모두 정확한 가치 함수를 추정할 수 있다고 가정하겠습니다.

| 파라미터 | Agent A | Agent B |
|---|---:|---:|
| $$\alpha$$ | 0.1 | 0.1 |
| $$\gamma$$ | 0.9 | 0.9 |
| $$\lambda$$ | 0 | 1 |

1. 최종적으로 두 Agent가 추정해야 하는 실제 $$V_\pi(s)$$는 동일할까요, 다를까요?
2. 이번에는 $$\lambda$$가 동일하고 $$\gamma$$가 각각 0.5와 0.99라면 실제 $$V_\pi(s)$$는 동일할까요?
3. $$\lambda=0$$이면 미래의 Reward를 고려하지 않는다고 말할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 동일합니다. 같은 Policy와 같은 할인율로 정의된 기대 Return을 추정합니다.<br>2. 일반적으로 다릅니다. 위 예제에서 A의 실제 가치는 할인율 0.5일 때 50이고 0.99일 때 99입니다.<br>3. 아닙니다. 1-step TD Target에는 \(\gamma V(s_{t+1})\)이 있습니다. 다음 상태의 가치에 이후의 기대 누적 보상이 이미 포함되어 있습니다.</div>

### λ가 같아도 γ가 달라지면 실제 V값이 달라질까요?

두 Agent가 똑같이 주행해서 0과 100의 보상을 받았다고 해 보겠습니다. 이번에는 B의 가치도 정확하게 100이라고 알고 있습니다.

$$
\begin{aligned}
\gamma=0.5&\quad\Rightarrow\quad V_\pi(A)=0+0.5\times100=50\\
\gamma=0.99&\quad\Rightarrow\quad V_\pi(A)=0+0.99\times100=99
\end{aligned}
$$

두 Agent가 관측한 보상은 같습니다. 하지만 한 Step 뒤에 받는 100을 현재 얼마나 중요하게 평가하는지가 다릅니다.

| 조건 | 의미 |
|---|---|
| $$\gamma=0$$ | 현재의 즉시 보상만 고려 |
| $$\gamma=1$$ | 이번처럼 종료되는 Episode에서 미래 보상을 할인하지 않음 |
| $$\lambda=0$$ | 한 Step 이후의 가치를 다음 상태의 추정값으로 반영 |
| $$\lambda=1$$ | Episode 종료까지 수집했다면 실제 보상만으로 Return 계산 |

### 이해도 확인 ㊿-5

마지막으로 두 파라미터를 동시에 변경해 보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → Reward = 2 → 상태 B. 상태 B → Reward = 10 → 종료." width="594" height="88" viewBox="0 0 594 88" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>할인율과 실제 보상</title>
<desc>상태 A → Reward = 2 → 상태 B. 상태 B → Reward = 10 → 종료.</desc>
<rect width="594" height="88" fill="#fff" rx="10"/>
<path d="M116 47 H245" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M241 43.8 L245 47 L241 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M351 47 H485" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M481 43.8 L485 47 L481 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="136.5" y="33.5" width="88" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="180.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Reward = 2</text>
<rect x="370" y="33.5" width="96" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="418" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">Reward = 10</text>
<rect x="16" y="20" width="100" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="66" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="251" y="20" width="100" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="301" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="491" y="20" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="534.5" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

두 Agent 모두 정확한 가치 함수를 학습했다고 가정하겠습니다.

| 파라미터 | Agent A | Agent B |
|---|---:|---:|
| $$\gamma$$ | 0 | 0.9 |
| $$\lambda$$ | 1 | 0 |

1. Agent A의 $$V(A)$$는 얼마인가요?
2. Agent B의 $$V(A)$$는 얼마인가요?
3. Agent A는 MC 방식이고 Agent B는 TD 방식입니다. 둘 중 실제로 미래 보상을 더 중요하게 평가하는 Agent는 누구인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. Agent A는 Episode 끝까지 관찰했지만 할인율이 0이므로 2 + 0 × 10 = 2입니다.<br>2. Agent B는 B의 가치가 10임을 알고 있으므로 2 + 0.9 × 10 = 11입니다.<br>3. Agent B입니다. 한 Step만 직접 경험했어도 다음 상태의 가치에 포함된 미래 보상 10을 현재 가치에 9만큼 반영했습니다.</div>

| 구분 | Agent A | Agent B |
|---|---|---|
| 학습 방법 | MC | TD(0) |
| 미래 보상을 반영하는 과정 | 실제로 받은 10에 0을 곱함 | $$V(B)=10$$에 0.9를 곱함 |
| $$V(A)$$ | <strong>2</strong> | <strong>11</strong> |

Episode의 마지막까지 직접 관찰하는 것과 미래의 보상을 중요하게 생각하는 것은 서로 다른 문제입니다. 나중에 PPO의 GAE를 공부할 때도 이 두 파라미터가 다시 등장합니다.

---

지금까지는 TD를 이용해서 상태의 가치 $$V(s_t)$$를 업데이트했습니다.

그런데 로봇이 현재 상태 A의 가치가 20이라는 사실을 알게 되었다고 가정해 보겠습니다. 여기서 좌회전을 해야 할까요? 직진을 해야 할까요? 아니면 우회전을 해야 할까요?

다음 <strong>Chapter 9. SARSA와 Q-Learning</strong>에서는 TD를 이용해서 각 행동의 가치 $$Q(s_t,a_t)$$를 직접 학습해 보겠습니다.
