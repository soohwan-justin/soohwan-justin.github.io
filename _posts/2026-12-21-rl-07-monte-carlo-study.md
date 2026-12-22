---
title: "Chapter 7. Monte Carlo"
date: 2026-12-21 09:02:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 로봇의 주행 기록으로 상태 가치를 추정하고, 점진적 평균과 고정 학습률의 차이를 살펴봅니다. 하나의 Episode에서 방문한 여러 상태의 가치도 직접 업데이트합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 7-1. Monte Carlo가 필요한 이유

Chapter 6에서 공부했던 Bellman Expectation Equation을 다시 가져오겠습니다.

$$
V_\pi(s)=\sum_a\pi(a\mid s)\sum_{s'}P(s'\mid s,a)
\left[R(s,a,s')+\gamma V_\pi(s')\right]
$$

이 수식을 이용해서 상태 A의 가치를 계산하려면 어떤 정보가 필요할까요?

| 기호 | 필요한 정보 |
|---|---|
| $$\pi(a\mid s)$$ | 현재 상태에서 각 행동을 선택할 확률 |
| $$P(s'\mid s,a)$$ | 행동을 실행했을 때 각 다음 상태에 도착할 확률 |
| $$R(s,a,s')$$ | 해당 상태로 이동했을 때 받는 보상의 기댓값 |
| $$V_\pi(s')$$ | 다음 상태에서부터 기대할 수 있는 Return |

지금까지는 문제를 풀 때 이 값들이 주어져 있었습니다.

그런데 실제 모바일 로봇을 생각해 보겠습니다.

로봇에 1.0 m 전진 명령을 보냈더니 바퀴가 미끄러져 0.8 m만 전진했습니다. 이번 주행에서 0.8 m를 이동했다는 것은 알 수 있습니다.

그렇다면 동일한 조건에서 0.8 m를 이동할 <strong>확률</strong>까지 이 한 번의 주행으로 알 수 있을까요?

이번에는 Chapter 5에서 공부했던 V함수의 정의로 돌아가 보겠습니다.

$$
\boxed{V_\pi(s)=\mathbb E_\pi[G_t\mid s_t=s]}
$$

상태 $$s$$에서 출발해서 Policy $$\pi$$를 따를 때 얻는 Return의 기댓값입니다.

여기서 다음과 같은 생각을 해볼 수 있습니다.

> 같은 상태에서 출발해서 동일한 Policy로 여러 번 주행해 보고, 실제로 얻은 Return의 평균을 구하면 되지 않을까요?

이렇게 실제로 경험한 Return을 이용해서 가치를 추정하는 방법이 <strong>Monte Carlo(MC)</strong>입니다.

---

## 7-2. 가장 간단한 Monte Carlo 예제

로봇이 동일한 상태 A에서 출발하여 같은 Policy로 다섯 번 주행했다고 가정하겠습니다.

한 번의 주행이 종료될 때마다 A에서 출발한 시점의 Return을 계산했습니다.

| Episode | Return | 누적 합 | 현재까지의 평균 |
|---:|---:|---:|---:|
| 1 | 100 | 100 | 100 |
| 2 | −50 | 50 | 25 |
| 3 | 80 | 130 | 43.33 |
| 4 | 90 | 220 | 55 |
| 5 | −20 | 200 | 40 |

첫 번째 주행에서 100을 얻었습니다. 두 번째에는 −50을 얻었으므로 두 번의 경험으로 추정한 상태 A의 가치는 $$(100-50)/2=25$$입니다.

같은 방법으로 다섯 번의 경험을 모두 사용하면 다음과 같습니다.

$$
\hat V_5(A)=\frac{100-50+80+90-20}{5}=\boxed{40}
$$

그렇다면 상태 A의 실제 가치가 40이라고 할 수 있을까요?

여기서 두 가지 값을 구분하겠습니다.

- $$V_\pi(A)$$는 현재 Policy를 따랐을 때 얻을 수 있는 Return의 실제 기댓값입니다.
- $$\hat V_5(A)$$는 다섯 번의 경험을 이용해서 추정한 값입니다.

이후에는 표기를 간단하게 하기 위해 경험을 $$n$$개 사용한 추정값을 $$V_n(A)$$라고 표현하겠습니다. 아래첨자 $$n$$은 이번 예제에서 사용한 Episode의 개수입니다.

### 이해도 확인 ㊳

같은 상태에서 같은 Policy로 다섯 번 더 주행했습니다.

| Episode | 6 | 7 | 8 | 9 | 10 |
|---|---:|---:|---:|---:|---:|
| Return | 100 | 80 | 90 | 70 | 60 |

1. 총 10개의 Episode를 사용하면 $$V_{10}(A)$$는 얼마인가요?
2. 동일한 Policy를 사용했는데 왜 다섯 번 주행했을 때와 추정값이 달라졌을까요?
3. 그렇다면 실제 $$V_\pi(A)$$도 함께 변경되었을까요?
4. 10번의 경험으로 계산한 추정값은 5번의 경험으로 계산한 추정값보다 반드시 정확할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 처음 5개의 합은 200, 추가 5개의 합은 400입니다. 따라서 \(V_{10}(A)\) = (200 + 400) ÷ 10 = 60입니다.<br>2. 동일한 Policy를 사용해도 선택한 행동이나 상태 전이 결과가 달라질 수 있습니다. 추가로 얻은 Return의 평균이 기존 평균과 달랐기 때문입니다.<br>3. 시작 상태, 환경, Policy, 할인율이 그대로라면 실제 기댓값은 동일합니다. 이번에 바뀐 값은 경험으로 계산한 추정값입니다.<br>4. 반드시 그렇지는 않습니다. 독립적으로 같은 분포에서 얻은 표본을 충분히 많이 모으면 평균은 기댓값에 가까워지지만, 경험을 추가할 때마다 오차가 감소한다는 보장은 없습니다.</div>

### 경험이 많아졌는데도 오차가 커질 수 있을까요?

예를 들어 실제 $$V_\pi(A)$$가 45였다고 가정해 보겠습니다.

| 사용한 경험 | 추정값 | 실제 가치와의 차이의 절댓값 |
|---|---:|---:|
| 5개 | 40 | 5 |
| 10개 | 60 | 15 |

이번에는 우연히 처음 다섯 번의 평균이 실제 가치에 더 가까웠습니다.

다만 실제로 학습할 때는 정답인 45를 모르기 때문에 두 추정값 중 어느 쪽이 더 정확한지 이 기록만으로 판단할 수는 없습니다.

---

## 7-3. Incremental Monte Carlo

현재까지 10번 주행했고 Return의 평균은 60입니다.

이제 11번째 주행이 끝났다고 가정해 보겠습니다.

11개의 Return을 전부 다시 더하고 11로 나누면 새로운 평균을 구할 수 있습니다. 그런데 100만 번 주행했다면 그때마다 100만 개의 데이터를 모두 더해야 할까요?

### 이전 평균만 알고 있다면?

10개의 평균이 60이라는 것은 10개의 합이 $$10\times60=600$$이라는 의미입니다.

따라서 11번째 Return을 $$G^{(11)}$$이라고 하면 새로운 평균은 $$(10\times60+G^{(11)})/11$$입니다.

여기서 위첨자 $$(11)$$은 11번째 Episode를 의미합니다. 한 Episode 안에서의 시점 $$t$$를 나타내는 $$G_t$$와 구분해 주세요.

이번에는 경험의 개수를 $$n$$으로 두고 일반화해 보겠습니다.

$$
\begin{aligned}
V_n(A)
&=\frac{G^{(1)}+G^{(2)}+\cdots+G^{(n)}}{n}\\
&=\frac{(n-1)V_{n-1}(A)+G^{(n)}}{n}\\
&=\frac{nV_{n-1}(A)-V_{n-1}(A)+G^{(n)}}{n}\\
&=V_{n-1}(A)+\frac{1}{n}\left[G^{(n)}-V_{n-1}(A)\right]
\end{aligned}
$$

두 번째 줄에서 세 번째 줄로 넘어갈 때 $$(n-1)V_{n-1}(A)$$를 풀어 썼습니다. 마지막 줄에서는 분자에 있던 $$nV_{n-1}(A)$$를 따로 분리했습니다.

이제 새로운 경험이 들어올 때 기존 평균과 경험 개수만 기억하면 됩니다.

### 이해도 확인 ㊴

10개의 경험으로 추정한 $$V_{10}(A)$$는 60입니다. 11번째 Episode에서 얻은 Return은 −50입니다.

1. 이번에 얻은 Return과 기존 추정값의 차이는 얼마인가요?
2. 점진적 평균 공식을 이용해서 $$V_{11}(A)$$를 구해 보세요.
3. 이미 10,000개의 경험을 이용해 평균 60을 구한 상태였다면 동일한 −50이 새롭게 들어왔을 때 어느 쪽이 더 크게 변할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 새로운 Return에서 현재 추정값을 빼면 −50 − 60 = −110입니다.<br>2. \(V_{11}(A)\) = 60 + (1/11) × (−110) = 60 − 10 = 50입니다.<br>3. 기존 경험이 10개였을 때 더 크게 변합니다. 기존 경험이 10,000개였다면 60 − 110/10,001 ≈ 59.9890입니다.</div>

처음에 사용했던 평균 공식으로도 확인해 보겠습니다. 기존 Return의 합은 600이므로 $$(600-50)/11=50$$입니다.

계산 방법은 달라졌지만 결과는 정확히 동일합니다.

---

## 7-4. Learning Rate (학습률)

방금 사용한 식에서 $$\frac{1}{n}$$에 주목해 보겠습니다.

| 이번 경험의 순서 $$n$$ | 새 경험에 부여하는 가중치 $$1/n$$ |
|---:|---:|
| 1 | 1 |
| 2 | 0.5 |
| 10 | 0.1 |
| 100 | 0.01 |
| 10,000 | 0.0001 |

경험이 많아질수록 새로운 경험 한 개가 평균에 미치는 영향은 작아집니다.

만약 로봇이 오랫동안 마른 바닥에서 주행하다가 바닥이 젖어 Slip이 자주 발생하기 시작했다면 어떨까요? 과거의 데이터가 매우 많으면 새로운 환경에서 얻은 결과가 평균에 천천히 반영됩니다.

이번에는 $$\frac{1}{n}$$ 자리에 일정한 값 $$\alpha$$를 사용해 보겠습니다. 이 값을 <strong>Learning Rate(학습률)</strong>라고 합니다.

$$
\boxed{
V(A)\leftarrow V(A)+\alpha\left[G-V(A)\right]
}
$$

수식을 세 부분으로 나누어 보겠습니다.

| 항목 | 의미 |
|---|---|
| $$V(A)$$ | 경험을 반영하기 전의 추정값 |
| $$G-V(A)$$ | 이번에 얻은 Return과 현재 추정값의 차이 |
| $$\alpha[G-V(A)]$$ | 현재 추정값에 실제로 더하는 양 |

예를 들어 현재 추정값이 60이고 이번 Return이 −50이라면 오차는 −110입니다. 학습률이 0.1일 때는 −110의 10%인 −11만 반영하므로 새로운 추정값은 49가 됩니다.

같은 경험을 사용한 ㊴번에서는 50이 나왔습니다. 그때의 학습률은 $$1/11$$이었고 지금은 0.1이기 때문입니다.

### 이해도 확인 ㊵

초기 추정값은 $$V_0(A)=0$$이고 학습률은 첫 번째 Episode부터 $$\alpha=0.1$$로 고정하겠습니다.

| Episode | 1 | 2 | 3 |
|---|---:|---:|---:|
| Return | 100 | 50 | −20 |

1. $$V_1(A)$$는 얼마인가요?
2. $$V_2(A)$$는 얼마인가요?
3. $$V_3(A)$$는 얼마인가요?
4. 만약 학습률이 1이라면 최종 추정값은 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V_{1}(A)\) = 0 + 0.1 × (100 − 0) = 10입니다.<br>2. \(V_{2}(A)\) = 10 + 0.1 × (50 − 10) = 14입니다.<br>3. \(V_{3}(A)\) = 14 + 0.1 × (−20 − 14) = 10.6입니다.<br>4. 학습률이 1이면 매번 기존 값에 오차 전체를 더하므로 가장 최근 Return인 −20이 됩니다.</div>

### 첫 번째 Return이 100인데 왜 추정값은 10일까요?

앞에서 단순 평균을 사용했을 때는 첫 번째 경험을 얻은 직후 추정값이 100이었습니다.

그런데 이번에는 처음부터 학습률을 0.1로 고정했습니다.

| 구분 | 첫 번째 학습률 | 첫 번째 업데이트 |
|---|---:|---:|
| 점진적 평균 | $$1/1=1$$ | $$0+1\times(100-0)=100$$ |
| 고정 학습률 | 0.1 | $$0+0.1\times(100-0)=10$$ |

따라서 첫 번째 추정값을 100으로 놓고 이후에만 0.1을 적용하면 100, 95, 83.5가 나옵니다. 첫 번째 경험에서 서로 다른 학습률을 적용한 결과입니다.

고정 학습률의 수식을 한 번 더 정리해 보겠습니다.

$$
\begin{aligned}
V_n&=V_{n-1}+\alpha(G^{(n)}-V_{n-1})\\
&=(1-\alpha)V_{n-1}+\alpha G^{(n)}
\end{aligned}
$$

$$\alpha=0.1$$이면 기존 추정값에 90%, 새로운 Return에 10%의 가중치를 부여합니다.

### 매번 동일한 Return을 받는다면?

이번에는 $$V_0(A)=0$$에서 시작해서 매 Episode마다 정확히 100의 Return을 받는다고 가정하겠습니다. 학습률은 계속 0.1입니다.

| Episode | 업데이트 전 | 오차 | 실제 변화량 | 업데이트 후 |
|---:|---:|---:|---:|---:|
| 1 | 0 | 100 | 10 | 10 |
| 2 | 10 | 90 | 9 | 19 |
| 3 | 19 | 81 | 8.1 | 27.1 |

### 이해도 확인 ㊶

1. 네 번째 경험을 반영한 $$V_4(A)$$는 얼마인가요?
2. 다섯 번째 경험을 반영한 $$V_5(A)$$는 얼마인가요?
3. 이 과정을 계속 반복하면 추정값은 어디에 가까워질까요?
4. 학습률은 계속 0.1로 동일한데 왜 매번 변화량이 작아질까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V_{4}(A)\) = 27.1 + 0.1 × (100 − 27.1) = 34.39입니다.<br>2. \(V_{5}(A)\) = 34.39 + 0.1 × (100 − 34.39) = 40.951입니다.<br>3. 매번 동일하게 100을 받는 조건에서는 100에 가까워집니다.<br>4. 100에 가까워질수록 100과 현재 추정값의 차이가 작아집니다. 매번 남은 오차의 10%를 반영하기 때문에 오차의 90%가 남습니다.</div>

4번을 수식으로 확인해 보겠습니다. 현재 오차를 $$e_n=100-V_n$$으로 두겠습니다.

$$
\begin{aligned}
e_{n+1}&=100-V_{n+1}\\
&=100-\left[V_n+0.1(100-V_n)\right]\\
&=0.9(100-V_n)=0.9e_n
\end{aligned}
$$

매번 오차에 곱해지는 값은 $$1-\alpha=0.9$$입니다. 처음 오차가 100이었으므로 $$n$$번 업데이트한 뒤 남은 오차는 $$100\times0.9^n$$입니다.

그런데 충분히 학습해서 추정값이 99.9까지 올라갔다면 이제 추정값은 거의 변하지 않을까요?

### 이해도 확인 ㊷

현재 $$V(A)=99.9$$입니다. 학습률은 0.1이고 이번에는 로봇이 장애물에 충돌하여 Return이 −100이 되었습니다.

1. 이번 경험의 오차는 얼마인가요?
2. 실제 변화량은 얼마인가요?
3. 업데이트 후 $$V(A)$$는 얼마인가요?
4. 이전까지 변화량은 매우 작았습니다. 그런데 이번에는 왜 갑자기 크게 변했을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 오차는 −100 − 99.9 = −199.9입니다.<br>2. 실제 변화량은 0.1 × (−199.9) = −19.99입니다.<br>3. 새로운 추정값은 99.9 − 19.99 = 79.91입니다.<br>4. 학습률은 그대로입니다. 이번에 얻은 Return이 기존 추정값과 크게 달라지면서 반영하는 오차도 커졌습니다.</div>

㊶번에서 변화량이 계속 줄어들었던 이유는 매번 똑같이 100을 받았기 때문입니다. 실제 주행처럼 Return이 계속 달라지는 경우에는 고정 학습률을 사용하면 충분히 많은 경험을 쌓아도 추정값이 평균 주변에서 계속 변할 수 있습니다.

---

## 7-5. 하나의 Episode를 이용한 여러 상태의 가치 학습

지금까지는 매번 A에서 출발해서 A의 가치만 업데이트했습니다.

그런데 실제로 로봇이 A에서 출발해서 B와 C를 거쳐 목적지까지 주행했다면, B와 C에서부터 주행한 경험도 이미 얻은 것 아닐까요?

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A / t = 0 → +2 → B / t = 1. B / t = 1 → −2 → C / t = 2. C / t = 2 → +20 → 종료." width="630" height="93" viewBox="0 0 630 93" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Episode의 시점별 보상</title>
<desc>A / t = 0 → +2 → B / t = 1. B / t = 1 → −2 → C / t = 2. C / t = 2 → +20 → 종료.</desc>
<rect width="630" height="93" fill="#fff" rx="10"/>
<path d="M106 47 H182" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M178 43.8 L182 47 L178 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M278 47 H354" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M350 43.8 L354 47 L350 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M450 47 H526" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M522 43.8 L526 47 L522 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="126" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="144" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+2</text>
<rect x="298" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="316" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">−2</text>
<rect x="467" y="33.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="488" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+20</text>
<rect x="16" y="15" width="90" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="61" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<text x="61" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">t = 0</text>
<rect x="188" y="15" width="90" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="233" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<text x="233" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">t = 1</text>
<rect x="360" y="15" width="90" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="405" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<text x="405" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">t = 2</text>
<rect x="532" y="20" width="82" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="573" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

할인율은 $$\gamma=0.5$$, 학습률은 $$\alpha=0.1$$입니다. 주행 전에 가지고 있던 추정값은 다음과 같습니다.

| State | A | B | C | 종료 |
|---|---:|---:|---:|---:|
| 현재 추정값 | 10 | 4 | 10 | 0 |

### 마지막 상태 C부터 계산해 보겠습니다

C에 도착한 이후에는 +20을 받고 Episode가 종료됩니다. 따라서 $$G_2=20$$입니다.

C의 기존 추정값은 10이므로 $$V_{\mathrm{new}}(C)=10+0.1(20-10)=11$$입니다.

이제 한 Step 전으로 돌아가서 B의 Return을 구하려고 합니다. 다음 두 식 중 어느 것이 맞을까요?

- $$G_1=-2+0.5\times20$$
- $$G_1=-2+0.5\times11$$

20은 이번 주행에서 C부터 실제로 얻은 Return입니다. 11은 이 경험을 반영해서 새로 계산한 C의 추정값입니다.

Monte Carlo에서는 이번 주행에서 실제로 얻은 Return을 사용합니다. 따라서 첫 번째 식을 사용합니다.

### 이해도 확인 ㊸

1. B에서부터 얻은 Return $$G_1$$은 얼마인가요?
2. 업데이트 후 $$V(B)$$는 얼마인가요?
3. A에서부터 얻은 Return $$G_0$$은 얼마인가요?
4. 업데이트 후 $$V(A)$$는 얼마인가요?
5. 만약 로봇이 A에서 B로 이동한 직후이고 아직 Episode가 끝나지 않았다면, 현재까지 관측한 보상만으로 이번 Episode의 $$G_0$$을 완전히 계산할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(G_{1}\) = −2 + 0.5 × 20 = 8입니다.<br>2. V(B) = 4 + 0.1 × (8 − 4) = 4.4입니다.<br>3. \(G_{0}\) = 2 + 0.5 × 8 = 6입니다. 직접 계산해도 2 + 0.5 × (−2) + \(0.5^{2}\) × 20 = 6입니다.<br>4. V(A) = 10 + 0.1 × (6 − 10) = 9.6입니다.<br>5. 현재까지 관측한 보상은 +2뿐입니다. 이후 실제로 받을 −2와 +20을 아직 관측하지 못했으므로 이번 주행의 완전한 Return을 계산할 수 없습니다.</div>

하나의 Episode에서 얻은 결과를 표로 정리해 보겠습니다.

| State | 기존 추정값 | 실제 Return | 오차 | 업데이트 후 |
|---|---:|---:|---:|---:|
| C | 10 | 20 | +10 | 11 |
| B | 4 | 8 | +4 | 4.4 |
| A | 10 | 6 | −4 | 9.6 |

### 뒤에서부터 계산하면 미래의 보상에 더 큰 가중치가 들어갈까요?

C의 Return부터 계산하긴 했지만 A에서 바라본 +20에는 할인율이 두 번 곱해집니다.

$$
\begin{aligned}
G_2&=20\\
G_1&=-2+0.5G_2\\
G_0&=2+0.5G_1\\
&=2+0.5(-2+0.5\times20)\\
&=2-1+5=6
\end{aligned}
$$

뒤에서부터 계산하는 이유는 이미 계산한 $$G_{t+1}$$을 활용할 수 있기 때문입니다. 현재 시점에서 멀리 떨어진 보상일수록 할인율이 더 많이 곱해집니다.

---

마지막으로 ㊸번의 5번을 다시 생각해 보겠습니다.

로봇이 A에서 B로 이동해서 +2를 받았습니다. 지금까지 수집한 경험은 $$(A,a_0,+2,B)$$입니다. 이번 주행이 종료되려면 아직 시간이 많이 남아 있습니다.

그런데 우리는 주행 전부터 B의 가치를 4라고 추정하고 있었습니다.

> 앞으로 실제로 받을 보상을 기다리는 동안, 현재 알고 있는 B의 추정값 4를 이용해서 A의 가치를 먼저 업데이트할 수는 없을까요?

다음 <strong>Chapter 8. Temporal Difference</strong>에서는 동일한 예제로 A에서 B까지 한 번만 이동한 직후에 학습해 보겠습니다.
