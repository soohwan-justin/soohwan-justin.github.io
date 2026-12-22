---
title: "Chapter 6. Bellman Equation"
date: 2026-12-21 09:01:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 다음 상태의 가치로 현재의 V값과 Q값을 구하고, 로봇의 행동 선택과 상태 전이 예제로 Bellman Expectation Equation과 Bellman Optimality Equation을 비교합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 6-1. Bellman Equation이 필요한 이유

Chapter 5의 마지막 예제에서 로봇이 전진하면 항상 장애물 앞에 도착했습니다.

이때 전진 행동의 Q값을 어떻게 계산했었죠?

전진하면서 받은 Reward가 +2이고 할인율이 0.9였으므로 $$Q_\pi(s_0,a_0)=2+0.9V_\pi(s_1)$$로 계산했습니다.

그런데 $$V_\pi(s_1)$$에는 그다음에 받을 Reward가 어떻게 포함되어 있는 걸까요?

### 예제 1. 다음 상태의 가치를 알고 있다면?

먼저 각 상태에서 선택할 수 있는 Action이 하나뿐이고, 항상 그림과 같이 이동한다고 가정하겠습니다. 할인율은 $$\gamma=0.9$$입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → +2 → 상태 B. 상태 B → +4 → 상태 C. 상태 C → +10 → 종료." width="645" height="88" viewBox="0 0 645 88" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>상태별 즉시 보상</title>
<desc>상태 A → +2 → 상태 B. 상태 B → +4 → 상태 C. 상태 C → +10 → 종료.</desc>
<rect width="645" height="88" fill="#fff" rx="10"/>
<path d="M109 47 H186" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M182 43.8 L186 47 L182 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M285 47 H362" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M358 43.8 L362 47 L358 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M461 47 H538" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M534 43.8 L538 47 L534 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="129.5" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="147.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+2</text>
<rect x="305.5" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="323.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+4</text>
<rect x="478.5" y="33.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="499.5" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+10</text>
<rect x="16" y="20" width="93" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="62.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="192" y="20" width="93" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="238.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 B</text>
<rect x="368" y="20" width="93" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="414.5" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 C</text>
<rect x="544" y="20" width="85" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="586.5" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

상태 A에서 출발하면 순서대로 2, 4, 10의 Reward를 받습니다. 매번 동일한 결과가 발생하므로 이 예제에서는 Return과 그 기댓값이 같습니다.

$$
\begin{aligned}
V_\pi(A)&=2+0.9\times4+0.9^2\times10\\
&=2+3.6+8.1=13.7
\end{aligned}
$$

이번에는 B에서 출발해 보겠습니다. B에 도착하기 전에 받았던 2는 포함되지 않습니다. 따라서 $$V_\pi(B)=4+0.9\times10=13$$입니다.

두 식을 비교하기 위해 첫 번째 식에서 0.9를 묶어 보겠습니다.

$$
\begin{aligned}
V_\pi(A)
&=2+0.9\times4+0.9^2\times10\\
&=2+0.9\underbrace{(4+0.9\times10)}_{V_\pi(B)}\\
&=2+0.9V_\pi(B)\\
&=2+0.9\times13=13.7
\end{aligned}
$$

여기서 한 가지 질문을 드리겠습니다.

> B에서 출발했을 때의 가치가 13이라는 사실을 정확히 알고 있다면, A의 가치를 계산하기 위해 4와 10을 다시 알아야 할까요?

이미 13에 두 보상이 반영되어 있으므로 다시 계산할 필요가 없습니다.

만약 B 이후에 1,000번의 Step이 남아 있더라도 마찬가지입니다. A에서 B로 이동하며 얻은 보상과 B의 가치만 알고 있으면 됩니다.

이렇게 <strong>현재 상태의 가치를 즉시 보상과 다음 상태의 가치로 표현하는 관계</strong>를 Bellman Equation이라고 합니다.

### 이해도 확인 ㉗

이번에는 할인율을 $$\gamma=0.5$$로 변경하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → +3 → B. B → −2 → C. C → +8 → D. D → +20 → 종료." width="686" height="88" viewBox="0 0 686 88" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>네 번의 상태 전이와 보상</title>
<desc>A → +3 → B. B → −2 → C. C → +8 → D. D → +20 → 종료.</desc>
<rect width="686" height="88" fill="#fff" rx="10"/>
<path d="M82 47 H154" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M150 43.8 L154 47 L150 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M226 47 H298" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M294 43.8 L298 47 L294 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M370 47 H442" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M438 43.8 L442 47 L438 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M514 47 H586" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M582 43.8 L586 47 L582 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="100" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="118" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+3</text>
<rect x="244" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="262" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">−2</text>
<rect x="388" y="33.5" width="36" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="406" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+8</text>
<rect x="529" y="33.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="550" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">+20</text>
<rect x="16" y="20" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="49" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="160" y="20" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="193" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<rect x="304" y="20" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="337" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<rect x="448" y="20" width="66" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="481" y="51.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">D</text>
<rect x="592" y="20" width="78" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="631" y="51.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

1. $$V_\pi(D)$$는 얼마인가요?
2. $$V_\pi(C)$$는 얼마인가요?
3. $$V_\pi(B)$$는 얼마인가요?
4. $$V_\pi(A)$$는 얼마인가요?
5. $$V_\pi(B)$$를 정확히 알고 있다면 A의 가치를 계산할 때 C와 D에서 받는 보상을 별도로 알아야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. D에서 마지막으로 +20을 받습니다. 종료 상태의 가치는 0이므로 \(V_{\pi}(D)\) = 20입니다.<br>2. \(V_{\pi}(C)\) = 8 + 0.5 × 20 = 18입니다.<br>3. \(V_{\pi}(B)\) = −2 + 0.5 × 18 = 7입니다.<br>4. \(V_{\pi}(A)\) = 3 + 0.5 × 7 = 6.5입니다.<br>5. 필요하지 않습니다. B에서 출발한 이후의 보상은 이미 \(V_{\pi}(B)\)에 반영되어 있습니다.</div>

앞의 예제에서 사용했던 0.9를 그대로 사용하면 $$V_\pi(C)=26$$이 나옵니다. 이번 문제에서는 할인율이 0.5이므로 18입니다.

A에서부터 모든 보상을 직접 더해도 $$3+0.5\times(-2)+0.5^2\times8+0.5^3\times20=6.5$$가 나옵니다.

---

## 6-2. 다음 상태가 여러 개라면?

앞에서는 A에서 출발하면 무조건 B로 이동했습니다.

그런데 Chapter 5의 모바일 로봇은 어땠나요? 3.0 m에서 1.0 m 전진을 선택해도 Slip이 얼마나 발생하느냐에 따라 세 곳 중 한 곳에 도착했습니다.

| 다음 위치 $$s'$$ | 전이 확률 | Reward | $$V_\pi(s')$$ |
|---|---:|---:|---:|
| 3.5 m | 0.05 | +1 | 0 |
| 3.8 m | 0.15 | +5 | 0 |
| 4.0 m | 0.8 | +10 | −20 |

여기서 4.0 m의 V값은 왜 −20일까요?

4.0 m에 도착하면서 받은 +10은 이미 현재 행동의 Reward에 포함되어 있습니다. 4.0 m에서 <strong>출발한 이후</strong>에는 장애물과 충돌하여 −20을 받고 Episode가 끝납니다.

이제 각 위치에 도착한 경우를 따로 계산한 다음 전이 확률을 곱해 보겠습니다. 이 예제의 할인율은 다시 0.9입니다.

$$
\begin{aligned}
Q_\pi(3.0,1.0)
&=0.05(1+0.9\times0)\\
&\quad+0.15(5+0.9\times0)\\
&\quad+0.8(10+0.9\times(-20))\\
&=0.05+0.75-6.4=\boxed{-5.6}
\end{aligned}
$$

Chapter 5에서 경로별 Return을 이용해 계산했던 결과와 정확히 같습니다.

현재 상태를 $$s$$, 현재 행동을 $$a$$, 다음 상태를 $$s'$$이라고 하겠습니다. $$R(s,a,s')$$은 그 전이가 일어났을 때 받는 보상의 기댓값입니다.

방금 세 줄에 걸쳐 계산한 내용을 하나의 식으로 표현하면 다음과 같습니다.

$$
\boxed{
Q_\pi(s,a)=\sum_{s'}P(s'\mid s,a)
\left[R(s,a,s')+\gamma V_\pi(s')\right]
}
$$

먼저 각 위치에 도착했을 때의 가치를 계산합니다. 여기에 그 위치에 도착할 확률을 곱한 뒤 모두 더하는 연산을 $$\sum_{s'}$$로 표현했습니다.

### 이해도 확인 ㉘

상태 A에서 특정 행동 $$a$$를 선택하면 다음과 같은 결과가 발생합니다. 할인율은 $$\gamma=0.5$$입니다.

| 다음 상태 | 전이 확률 | Reward | $$V_\pi(s')$$ |
|---|---:|---:|---:|
| B | 0.6 | +2 | 20 |
| C | 0.3 | +4 | 10 |
| D | 0.1 | −10 | −5 |

1. B로 이동했을 때 $$R+\gamma V_\pi(B)$$는 얼마인가요?
2. C로 이동한 경우에는 얼마인가요?
3. D로 이동한 경우에는 얼마인가요?
4. 최종적으로 $$Q_\pi(A,a)$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. B는 2 + 0.5 × 20 = 12입니다.<br>2. C는 4 + 0.5 × 10 = 9입니다.<br>3. D는 −10 + 0.5 × (−5) = −12.5입니다.<br>4. \(Q_{\pi}(A, a)\) = 0.6 × 12 + 0.3 × 9 + 0.1 × (−12.5) = 7.2 + 2.7 − 1.25 = 8.65입니다.</div>

D의 경우 부호를 한 번 더 살펴보겠습니다. 즉시 보상이 −10이고 이후에도 평균적으로 손해를 보게 됩니다. 따라서 −10에 −2.5를 더하게 됩니다.

### 이해도 확인 ㉙

이번에는 즉시 보상과 다음 상태 가치의 부호가 서로 다릅니다. 할인율은 $$\gamma=0.9$$입니다.

| 다음 상태 | 전이 확률 | Reward | $$V_\pi(s')$$ |
|---|---:|---:|---:|
| B | 0.7 | −3 | +20 |
| C | 0.3 | +5 | −10 |

1. B로 이동한 경우 $$R+\gamma V_\pi(B)$$는 얼마인가요?
2. C로 이동한 경우 $$R+\gamma V_\pi(C)$$는 얼마인가요?
3. 최종 Q값은 얼마인가요?
4. 즉시 보상은 C가 더 높습니다. 미래까지 고려하면 어느 쪽으로 이동한 결과가 더 유리할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. B는 −3 + 0.9 × 20 = 15입니다.<br>2. C는 5 + 0.9 × (−10) = −4입니다.<br>3. \(Q_{\pi}(A, a)\) = 0.7 × 15 + 0.3 × (−4) = 9.3입니다.<br>4. B에 도착한 경우입니다. 지금 3점을 잃더라도 이후에 기대할 수 있는 보상이 충분히 큽니다.</div>

---

## 6-3. Bellman Expectation Equation 도출

Chapter 5에서 V함수와 Q함수의 관계를 다음과 같이 표현했었습니다.

$$
V_\pi(s)=\sum_a\pi(a\mid s)Q_\pi(s,a)
$$

여기서 $$Q_\pi(s,a)$$ 자리에 조금 전에 구한 식을 그대로 대입해 보겠습니다.

$$
\boxed{
V_\pi(s)=\sum_a\pi(a\mid s)
\sum_{s'}P(s'\mid s,a)
\left[R(s,a,s')+\gamma V_\pi(s')\right]
}
$$

이것이 V함수의 <strong>Bellman Expectation Equation(벨만 기대 방정식)</strong>입니다.

시그마가 두 개 등장하니 복잡해 보이죠? 그림으로 살펴보겠습니다.

### 그림으로 살펴보기

할인율은 $$\gamma=0.5$$입니다. 왼쪽에서 첫 번째로 갈라지는 부분은 Agent가 행동을 선택할 확률이고, 그다음으로 갈라지는 부분은 Environment의 전이 확률입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → 0.7 → 전진. 상태 A → 0.3 → 회전. 전진 → 0.8 / 보상 +2 → B / V = 10. 전진 → 0.2 / 보상 −3 → C / V = 5. 회전 → 0.6 / 보상 +1 → D / V = 8. 회전 → 0.4 / 보상 −2 → E / V = 4." width="608" height="357" viewBox="0 0 608 357" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>행동 확률과 다음 상태의 가치</title>
<desc>상태 A → 0.7 → 전진. 상태 A → 0.3 → 회전. 전진 → 0.8 / 보상 +2 → B / V = 10. 전진 → 0.2 / 보상 −3 → C / V = 5. 회전 → 0.6 / 보상 +1 → D / V = 8. 회전 → 0.4 / 보상 −2 → E / V = 4.</desc>
<rect width="608" height="357" fill="#fff" rx="10"/>
<path d="M114 172.5 H127 Q135 172.5 135 164.5 V99 Q135 91 143 91 H219" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M215 87.8 L219 91 L215 94.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M114 185.5 H127 Q135 185.5 135 193.5 V259 Q135 267 143 267 H219" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M215 263.8 L219 267 L215 270.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 84.5 H333 Q341 84.5 341 76.5 V55 Q341 47 349 47 H477" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M473 43.8 L477 47 L473 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 97.5 H333 Q341 97.5 341 105.5 V127 Q341 135 349 135 H477" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M473 131.8 L477 135 L473 138.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 260.5 H333 Q341 260.5 341 252.5 V231 Q341 223 349 223 H477" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M473 219.8 L477 223 L473 226.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M320 273.5 H333 Q341 273.5 341 281.5 V303 Q341 311 349 311 H477" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M473 307.8 L477 311 L473 314.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="159" y="77.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="180" y="95.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0.7</text>
<rect x="159" y="253.5" width="42" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="180" y="271.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">0.3</text>
<rect x="361" y="33.5" width="102" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="412" y="51.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.8 / 보상 +2</text>
<rect x="361" y="121.5" width="102" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="412" y="139.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.2 / 보상 −3</text>
<rect x="361" y="209.5" width="102" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="412" y="227.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.6 / 보상 +1</text>
<rect x="361" y="297.5" width="102" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="412" y="315.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">0.4 / 보상 −2</text>
<rect x="16" y="152" width="98" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="65" y="183.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="225" y="64" width="95" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="272.5" y="95.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">전진</text>
<rect x="225" y="240" width="95" height="54" rx="16" fill="#d1e2f2" stroke="#5889ba" stroke-width="1"/>
<text x="272.5" y="271.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">회전</text>
<rect x="483" y="15" width="109" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="537.5" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<text x="537.5" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 10</text>
<rect x="483" y="103" width="109" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="537.5" y="131.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<text x="537.5" y="148.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 5</text>
<rect x="483" y="191" width="109" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="537.5" y="219.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">D</text>
<text x="537.5" y="236.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 8</text>
<rect x="483" y="279" width="109" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="537.5" y="307.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">E</text>
<text x="537.5" y="324.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V = 4</text>
</svg>
</div>

### STEP 1. 안쪽 시그마 계산

먼저 전진을 선택했다고 가정하겠습니다.

어떤 행동을 할지 이미 결정했으므로 전진을 선택할 확률 0.7은 아직 사용하지 않습니다. B와 C로 갈라지는 두 경로만 보면 됩니다.

$$
Q_\pi(A,\text{전진})=0.8(2+0.5\times10)+0.2(-3+0.5\times5)
$$

회전 역시 마찬가지입니다. 이번에는 D와 E로 갈라지는 두 경로만 사용합니다.

$$
Q_\pi(A,\text{회전})=0.6(1+0.5\times8)+0.4(-2+0.5\times4)
$$

### STEP 2. 바깥쪽 시그마 계산

이제 현재 위치가 A라는 사실만 알고 있다고 생각해 보겠습니다. 첫 행동을 정하지 않았으므로 전진과 회전을 모두 고려해야 합니다.

$$
V_\pi(A)=0.7Q_\pi(A,\text{전진})+0.3Q_\pi(A,\text{회전})
$$

### 이해도 확인 ㉚

1. 전진을 선택한 경우의 Q값은 얼마인가요?
2. 회전을 선택한 경우의 Q값은 얼마인가요?
3. 현재 Policy에서 $$V_\pi(A)$$는 얼마인가요?
4. 두 행동 중 Q값이 가장 큰 행동은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 전진은 0.8 × 7 + 0.2 × (−0.5) = 5.5입니다.<br>2. 회전은 0.6 × 5 + 0.4 × 0 = 3입니다.<br>3. \(V_{\pi}(A)\) = 0.7 × 5.5 + 0.3 × 3 = 3.85 + 0.9 = 4.75입니다.<br>4. 전진입니다. 전진의 Q값은 5.5로 회전의 Q값 3보다 큽니다.</div>

방금 계산한 결과를 다시 살펴보겠습니다.

| 계산 대상 | 어떤 확률을 사용했나요? | 결과 |
|---|---|---:|
| 전진의 Q값 | B, C로 이동할 확률 | 5.5 |
| 회전의 Q값 | D, E로 이동할 확률 | 3 |
| A의 V값 | 전진, 회전을 선택할 확률 | 4.75 |

여기서 한 가지 의문이 생깁니다. 전진의 Q값이 더 큰 것을 이미 알고 있는데, 굳이 30%의 확률로 회전해야 할까요?

---

## 6-4. Policy Improvement (정책 개선)

현재 Policy로 A에서 전진할 확률은 70%입니다. 이번에는 A에서 항상 전진하도록 변경해 보겠습니다. 이후 상태에서의 행동은 그대로 유지합니다.

| Policy | 전진 | 회전 | A에서의 기대 Return |
|---|---:|---:|---:|
| 기존 | 0.7 | 0.3 | $$0.7\times5.5+0.3\times3=4.75$$ |
| 변경 후 | 1.0 | 0 | $$1.0\times5.5+0\times3=5.5$$ |

현재 Policy가 얼마나 좋은지 계산하는 과정을 <strong>Policy Evaluation</strong>, 평가 결과를 바탕으로 더 좋은 행동을 선택하도록 Policy를 변경하는 과정을 <strong>Policy Improvement</strong>라고 합니다.

### max와 argmax의 차이

위 예제에서 $$\max_a Q_\pi(A,a)$$는 5.5이고, $$\arg\max_a Q_\pi(A,a)$$는 전진입니다.

- $$\max$$는 가장 큰 <strong>값</strong>을 구합니다.
- $$\arg\max$$는 그 값을 만들어 내는 <strong>행동</strong>을 구합니다.

### 이해도 확인 ㉛

| Action | $$\pi(a\mid s)$$ | $$Q_\pi(s,a)$$ |
|---|---:|---:|
| 좌회전 | 0.2 | 30 |
| 직진 | 0.5 | 15 |
| 우회전 | 0.3 | 20 |

1. 현재 Policy에서 $$V_\pi(s)$$는 얼마인가요?
2. $$\max_a Q_\pi(s,a)$$는 얼마인가요?
3. $$\arg\max_a Q_\pi(s,a)$$는 무엇인가요?
4. 아직 학습 중인데 항상 현재 추정한 Q값이 가장 높은 행동만 선택한다면 어떤 문제가 생길까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V_{\pi}(s)\) = 0.2 × 30 + 0.5 × 15 + 0.3 × 20 = 19.5입니다.<br>2. 가장 큰 Q값은 30입니다.<br>3. 그 값을 갖는 행동은 좌회전입니다.<br>4. 학습 초기에 다른 행동의 가치가 과소평가되었다면 그 행동을 시험할 기회가 사라질 수 있습니다. 더 유리한 행동이 있어도 발견하기 어렵습니다.</div>

가장 좋은 행동을 선택하려면 우선 각 행동이 얼마나 좋은지 알아야 합니다. 실제 로봇은 여러 행동을 시도하면서 그 값을 추정합니다. 이 때문에 학습 과정에서는 <strong>Exploration(탐험)</strong>도 중요합니다.

---

## 6-5. 현재 정책의 Q값과 최적 Q값

앞에서는 현재 Policy의 Q값이 가장 큰 행동을 선택했습니다.

그렇다면 지금 가장 큰 Q값을 갖는 행동이 앞으로도 계속 최적의 행동일까요?

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="상태 A → 좌회전 / +10 → 종료. 상태 A → 우회전 / 0 → 상태 C. 상태 C → 전진 / +100 → 종료. 상태 C → 후진 / −10 → 종료." width="615" height="269" viewBox="0 0 615 269" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>첫 행동에 따른 다음 선택</title>
<desc>상태 A → 좌회전 / +10 → 종료. 상태 A → 우회전 / 0 → 상태 C. 상태 C → 전진 / +100 → 종료. 상태 C → 후진 / −10 → 종료.</desc>
<rect width="615" height="269" fill="#fff" rx="10"/>
<path d="M114 107.5 H127 Q135 107.5 135 99.5 V51 Q135 43 143 43 H256" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M252 39.8 L256 43 L252 46.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M114 120.5 H127 Q135 120.5 135 128.5 V177 Q135 185 143 185 H256" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M252 181.8 L256 185 L252 188.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M357 178.5 H370 Q378 178.5 378 170.5 V150 Q378 142 386 142 H505" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M501 138.8 L505 142 L501 145.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M357 191.5 H370 Q378 191.5 378 199.5 V220 Q378 228 386 228 H505" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M501 224.8 L505 228 L501 231.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="151" y="29.5" width="95" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="198.5" y="47.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">좌회전 / +10</text>
<rect x="158.5" y="171.5" width="80" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="198.5" y="189.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">우회전 / 0</text>
<rect x="399.5" y="128.5" width="90" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="444.5" y="146.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">전진 / +100</text>
<rect x="403" y="214.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="444.5" y="232.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">후진 / −10</text>
<rect x="16" y="87" width="98" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="65" y="118.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 A</text>
<rect x="262" y="16" width="95" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="309.5" y="47.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<rect x="262" y="158" width="95" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="309.5" y="189.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">상태 C</text>
<rect x="511" y="115" width="88" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="555" y="146.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<rect x="511" y="201" width="88" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="555" y="232.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

할인율은 $$\gamma=0.9$$입니다. 현재 로봇은 C에 도착하면 무조건 후진한다고 가정하겠습니다.

좌회전을 하면 즉시 +10을 받고 종료됩니다. 우회전을 하면 0을 받고 C로 이동한 다음 후진하여 −10을 받습니다.

$$
\begin{aligned}
Q_{\pi_{\mathrm{old}}}(A,\text{좌회전})&=10\\
Q_{\pi_{\mathrm{old}}}(A,\text{우회전})&=0+0.9\times(-10)=-9
\end{aligned}
$$

현재 Policy를 기준으로 판단하면 A에서는 좌회전이 유리합니다.

그런데 그림을 보시면 우회전 후 전진하면 +100을 받을 수 있습니다. 로봇이 C에서 전진하는 법을 배운다면 어떻게 될까요?

### 이해도 확인 ㉜

| C에서의 행동 | 기존 Policy | 개선된 Policy |
|---|---:|---:|
| 전진 | 0% | 100% |
| 후진 | 100% | 0% |

1. 개선된 Policy에서 $$V_{\pi_{\mathrm{new}}}(C)$$는 얼마인가요?
2. A에서 좌회전하는 행동의 Q값은 얼마인가요?
3. A에서 우회전하는 행동의 Q값은 얼마인가요?
4. 이제 A에서 어떤 행동을 선택하는 것이 좋을까요?
5. A에서 우회전했을 때 받는 보상은 여전히 0입니다. 그런데 왜 우회전의 가치가 달라졌을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. C에서 항상 전진하므로 V(C) = 100입니다.<br>2. 좌회전하면 바로 종료되므로 Q값은 10입니다.<br>3. 우회전은 0 + 0.9 × 100 = 90입니다.<br>4. 우회전입니다. 90이 10보다 큽니다.<br>5. 우회전한 이후 C에서 선택하는 행동이 바뀌었습니다. C의 가치가 −10에서 100으로 증가하면서 A의 우회전 가치도 −9에서 90으로 증가했습니다.</div>

Chapter 5에서 장애물 회피를 학습했더니 그 전에 선택한 전진 행동의 가치까지 변했던 것과 동일한 원리입니다.

따라서 기존 Policy의 Q값 중 최댓값은 10이지만, 이후의 행동까지 가장 유리하게 선택한다면 A에서 얻을 수 있는 최대 기대 Return은 90입니다.

---

## 6-6. Optimal Value Function (최적 가치 함수)

이번에는 특정 Policy 하나를 정해 두지 않고 가능한 Policy 중에서 가장 높은 가치를 구해 보겠습니다.

$$
\begin{aligned}
V^*(s)&=\max_\pi V_\pi(s)\\
Q^*(s,a)&=\max_\pi Q_\pi(s,a)
\end{aligned}
$$

두 식에서 최적의 행동을 선택하기 시작하는 시점에 주의해야 합니다.

| 구분 | 현재 행동 | 그 이후의 행동 |
|---|---|---|
| $$V_\pi(s)$$ | 현재 Policy에 따라 선택 | 현재 Policy에 따라 선택 |
| $$Q_\pi(s,a)$$ | $$a$$로 고정 | 현재 Policy에 따라 선택 |
| $$V^*(s)$$ | 최적 행동 선택 | 최적 행동 선택 |
| $$Q^*(s,a)$$ | $$a$$로 고정 | 최적 행동 선택 |

따라서 $$V^*(s)=\max_a Q^*(s,a)$$입니다. 최댓값을 만드는 행동이 하나라면 최적 Policy는 그 행동을 100% 선택합니다.

### 이해도 확인 ㉝

다음 그림에서 각 행동의 결과는 확정되어 있고 할인율은 $$\gamma=0.5$$입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → 좌회전 / +5 → B. A → 우회전 / +2 → C. B → 전진 / +10 → 종료. B → 후진 / +20 → 종료. C → 전진 / +40 → 종료. C → 후진 / −10 → 종료." width="555" height="334" viewBox="0 0 555 334" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>좌회전과 우회전 이후의 행동별 보상</title>
<desc>A → 좌회전 / +5 → B. A → 우회전 / +2 → C. B → 전진 / +10 → 종료. B → 후진 / +20 → 종료. C → 전진 / +40 → 종료. C → 후진 / −10 → 종료.</desc>
<rect width="555" height="334" fill="#fff" rx="10"/>
<path d="M90 160.5 H103 Q111 160.5 111 152.5 V91 Q111 83 119 83 H226" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M222 79.8 L226 83 L222 86.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M90 173.5 H103 Q111 173.5 111 181.5 V243 Q111 251 119 251 H226" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M222 247.8 L226 251 L222 254.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M306 76.5 H319 Q327 76.5 327 68.5 V49 Q327 41 335 41 H446" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M442 37.8 L446 41 L442 44.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M306 89.5 H319 Q327 89.5 327 97.5 V117 Q327 125 335 125 H446" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M442 121.8 L446 125 L442 128.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M306 244.5 H319 Q327 244.5 327 236.5 V217 Q327 209 335 209 H446" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M442 205.8 L446 209 L442 212.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M306 257.5 H319 Q327 257.5 327 265.5 V285 Q327 293 335 293 H446" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M442 289.8 L446 293 L442 296.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="127.5" y="69.5" width="88" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="171.5" y="87.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">좌회전 / +5</text>
<rect x="127.5" y="237.5" width="88" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="171.5" y="255.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">우회전 / +2</text>
<rect x="348" y="27.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="389.5" y="45.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">전진 / +10</text>
<rect x="348" y="111.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="389.5" y="129.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">후진 / +20</text>
<rect x="348" y="195.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="389.5" y="213.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">전진 / +40</text>
<rect x="348" y="279.5" width="83" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="389.5" y="297.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">후진 / −10</text>
<rect x="16" y="140" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="53" y="171.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="232" y="56" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="269" y="87.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<rect x="232" y="224" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="269" y="255.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<rect x="452" y="14" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="495.5" y="45.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<rect x="452" y="98" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="495.5" y="129.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<rect x="452" y="182" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="495.5" y="213.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
<rect x="452" y="266" width="87" height="54" rx="16" fill="#dfead8" stroke="#618349" stroke-width="1"/>
<text x="495.5" y="297.69" text-anchor="middle" fill="#101820" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">종료</text>
</svg>
</div>

1. $$V^*(B)$$는 얼마인가요?
2. $$V^*(C)$$는 얼마인가요?
3. $$Q^*(A,\text{좌회전})$$은 얼마인가요?
4. $$Q^*(A,\text{우회전})$$은 얼마인가요?
5. $$V^*(A)$$는 얼마인가요?
6. A에서의 최적 Policy는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. B에서는 후진하면 +20을 받으므로 \(V^{*}(B)\) = 20입니다.<br>2. C에서는 전진하면 +40을 받으므로 \(V^{*}(C)\) = 40입니다.<br>3. 좌회전의 \(Q^{*}\)는 5 + 0.5 × 20 = 15입니다.<br>4. 우회전의 \(Q^{*}\)는 2 + 0.5 × 40 = 22입니다.<br>5. \(V^{*}(A)\) = max(15, 22) = 22입니다.<br>6. A에서 우회전을 100% 선택하고 C에서 전진합니다.</div>

그런데 이번 문제에서는 좌회전과 우회전을 선택할 확률을 알려 드리지 않았습니다. 어떻게 V값을 계산할 수 있었을까요?

현재 Policy를 평가할 때는 행동별 선택 확률이 필요했습니다. 최적 가치를 구할 때는 각 행동의 결과를 비교하고 가장 큰 값을 선택할 수 있기 때문입니다.

---

## 6-7. Bellman Optimality Equation

방금 계산한 내용을 식으로 표현해 보겠습니다.

$$
\begin{aligned}
V_\pi(s)
&=\sum_a\pi(a\mid s)\sum_{s'}P(s'\mid s,a)
[R(s,a,s')+\gamma V_\pi(s')]\\
V^*(s)
&=\max_a\sum_{s'}P(s'\mid s,a)
[R(s,a,s')+\gamma V^*(s')]
\end{aligned}
$$

두 번째 식이 <strong>Bellman Optimality Equation(벨만 최적 방정식)</strong>입니다.

행동을 선택하는 부분은 $$\max_a$$로 바뀌었고, 다음 상태의 가치도 $$V^*(s')$$로 바뀌었습니다. 그런데 다음 상태에 대한 $$\sum_{s'}$$는 그대로 남아 있습니다.

> 가장 좋은 결과를 얻는 것이 목적이라면 다음 상태도 가장 좋은 상태 하나만 선택하면 되지 않을까요?

### 이해도 확인 ㉞

앞선 문제에서 우회전의 결과만 변경하겠습니다. 이제 우회전을 하더라도 C에 도착한다는 보장이 없습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → 좌회전. A → 우회전. 좌회전 → 100% / +5 → B / V* = 20. 우회전 → 80% / +2 → B / V* = 20. 우회전 → 20% / +2 → C / V* = 40." width="543" height="262" viewBox="0 0 543 262" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>보상과 최적 상태 가치</title>
<desc>A → 좌회전. A → 우회전. 좌회전 → 100% / +5 → B / V* = 20. 우회전 → 80% / +2 → B / V* = 20. 우회전 → 20% / +2 → C / V* = 40.</desc>
<rect width="543" height="262" fill="#fff" rx="10"/>
<path d="M94 139.5 H117.5 Q125.5 139.5 125.5 131.5 V56 Q125.5 48 133.5 48 H157" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M153 44.8 L157 48 L153 51.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M94 152.5 H117.5 Q125.5 152.5 125.5 160.5 V201 Q125.5 209 133.5 209 H157" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M153 205.8 L157 209 L153 212.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M265 48 H407" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M403 44.8 L407 48 L403 51.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M265 202.5 H278 Q286 202.5 286 194.5 V92 Q286 84 294 84 H407" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M403 80.8 L407 84 L403 87.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M265 216 H407" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M403 212.8 L407 216 L403 219.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="294" y="34.5" width="84" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="336" y="52.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">100% / +5</text>
<rect x="311.5" y="70.5" width="76" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="349.5" y="88.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">80% / +2</text>
<rect x="298" y="202.5" width="76" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="336" y="220.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:500;letter-spacing:0">20% / +2</text>
<rect x="16" y="119" width="78" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="55" y="150.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="163" y="21" width="102" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="214" y="52.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">좌회전</text>
<rect x="163" y="182" width="102" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="214" y="213.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">우회전</text>
<rect x="413" y="34" width="114" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="470" y="62.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<text x="470" y="79.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V* = 20</text>
<rect x="413" y="184" width="114" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="470" y="212.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<text x="470" y="229.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">V* = 40</text>
</svg>
</div>

할인율은 이전과 동일하게 $$\gamma=0.5$$입니다.

1. 좌회전의 $$Q^*$$는 얼마인가요?
2. 우회전의 $$Q^*$$는 얼마인가요?
3. $$V^*(A)$$는 얼마인가요?
4. 최적 Policy는 어떤 행동을 선택할까요?
5. 다음 상태에 대한 합을 $$\max_{s'}$$로 바꿀 수 없는 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 좌회전은 5 + 0.5 × 20 = 15입니다.<br>2. 우회전은 0.8 × (2 + 0.5 × 20) + 0.2 × (2 + 0.5 × 40) = 9.6 + 4.4 = 14입니다.<br>3. \(V^{*}(A)\) = max(15, 14) = 15입니다.<br>4. 좌회전을 100% 선택합니다.<br>5. Agent는 어떤 행동을 할지 선택할 수 있습니다. 그 행동을 실행했을 때 어느 상태로 이동하는지는 Environment의 전이 확률에 따라 결정됩니다.</div>

### 우회전의 Q값이 왜 22가 아닐까요?

우회전해서 C에 도착하면 $$2+0.5\times40=22$$가 맞습니다. 그런데 이 결과는 20%의 확률로 발생합니다. 나머지 80%의 경우에는 B에 도착합니다.

| 우회전 결과 | 발생 확률 | $$R+\gamma V^*(s')$$ | 확률을 곱한 값 |
|---|---:|---:|---:|
| B 도착 | 0.8 | 12 | 9.6 |
| C 도착 | 0.2 | 22 | 4.4 |

따라서 우회전의 Q값은 $$9.6+4.4=14$$입니다. 이제 이 값과 좌회전의 Q값 15를 비교합니다.

<strong>행동별로 가능한 결과를 먼저 평균하고, 그렇게 구한 행동 가치 중 가장 큰 값을 선택합니다.</strong>

### 이해도 확인 ㉟

우회전했을 때 B에 도착할 확률을 30%, C에 도착할 확률을 70%로 변경하겠습니다. 나머지 조건은 모두 동일합니다.

1. 변경된 환경에서 우회전의 $$Q^*$$는 얼마인가요?
2. 최적 행동은 무엇인가요?
3. 이번에 변경한 확률은 Policy일까요, Transition Probability일까요? 이 변화로 최적 행동까지 달라진 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. 우회전의 \(Q^{*}\)는 2 + 0.5 × (0.3 × 20 + 0.7 × 40) = 2 + 17 = 19입니다.<br>2. 좌회전은 15, 우회전은 19이므로 우회전입니다.<br>3. 변경한 값은 우회전을 이미 선택한 뒤 B 또는 C에 도착할 확률입니다. 가치가 높은 C에 도착할 가능성이 커지면서 우회전의 기대 Return이 좌회전보다 커졌습니다.</div>

혹시 1번에서 36이 나왔다면 $$2+0.3\times20+0.7\times40$$으로 계산했는지 확인해 보세요. 다음 상태 가치의 기댓값 34에 할인율 0.5를 곱해야 합니다. 현재 받는 2에는 할인율을 곱하지 않습니다.

---

## 6-8. Q함수의 Bellman Optimality Equation

V함수의 최적 방정식을 구했으니 이번에는 Q함수의 최적 방정식을 구해 보겠습니다.

현재 행동이 $$a$$로 정해져 있을 때, 다음 상태에서부터 최적으로 행동하면 다음과 같습니다.

$$
Q^*(s,a)=\sum_{s'}P(s'\mid s,a)
\left[R(s,a,s')+\gamma V^*(s')\right]
$$

여기서 $$V^*(s')=\max_{a'}Q^*(s',a')$$라는 관계를 대입하겠습니다.

$$
\boxed{
Q^*(s,a)=\sum_{s'}P(s'\mid s,a)
\left[R(s,a,s')+\gamma\max_{a'}Q^*(s',a')\right]
}
$$

왜 현재 행동 $$a$$에는 $$\max$$가 없고 다음 행동 $$a'$$에만 $$\max$$가 들어갈까요?

### 이해도 확인 ㊱

A에서 전진하면 +3을 받고 100% 확률로 B에 도착합니다. 할인율은 $$\gamma=0.9$$입니다.

| 상태 B에서의 Action | $$Q^*(B,a')$$ |
|---|---:|
| 좌회전 | 10 |
| 직진 | 20 |
| 우회전 | 5 |

1. $$V^*(B)$$는 얼마인가요?
2. $$Q^*(A,\text{전진})$$은 얼마인가요?
3. 이 계산에서 현재 행동에 대해서는 왜 최댓값을 구하지 않을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. B에서 선택할 수 있는 행동 중 가장 큰 \(Q^{*}\)는 20입니다. 따라서 \(V^{*}(B)\) = 20입니다.<br>2. A에서 전진하는 가치는 3 + 0.9 × 20 = 21입니다.<br>3. 지금 계산하는 대상이 A에서 전진했을 때의 가치이므로 첫 행동은 이미 정해져 있습니다. B에서 선택할 다음 행동부터 최댓값을 구합니다.</div>

여기서 20과 21을 구분해야 합니다. B에 서 있는 로봇의 입장에서 +3은 이미 받은 보상입니다. A에서 전진할지를 판단하는 시점에는 아직 받지 않은 보상이므로 계산에 포함합니다.

### 이해도 확인 ㊲

이번에는 A에서도 두 가지 행동을 선택할 수 있습니다. 할인율은 $$\gamma=0.9$$이고, 각 행동을 실행하면 그림에 표시된 상태로 반드시 이동합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="A → 좌회전 / +4 → B. A → 우회전 / +10 → C. B → 행동 1 / Q* = 30. B → 행동 2 / Q* = 10. C → 행동 1 / Q* = 12. C → 행동 2 / Q* = 8." width="518" height="357" viewBox="0 0 518 357" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>다음 상태의 최적 행동 가치</title>
<desc>A → 좌회전 / +4 → B. A → 우회전 / +10 → C. B → 행동 1 / Q* = 30. B → 행동 2 / Q* = 10. C → 행동 1 / Q* = 12. C → 행동 2 / Q* = 8.</desc>
<rect width="518" height="357" fill="#fff" rx="10"/>
<path d="M90 172.5 H103 Q111 172.5 111 164.5 V99 Q111 91 119 91 H234" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M230 87.8 L234 91 L230 94.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M90 185.5 H103 Q111 185.5 111 193.5 V259 Q111 267 119 267 H234" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M230 263.8 L234 267 L230 270.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M314 84.5 H336 Q344 84.5 344 76.5 V55 Q344 47 352 47 H374" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M370 43.8 L374 47 L370 50.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M314 97.5 H336 Q344 97.5 344 105.5 V127 Q344 135 352 135 H374" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M370 131.8 L374 135 L370 138.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M314 260.5 H336 Q344 260.5 344 252.5 V231 Q344 223 352 223 H374" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M370 219.8 L374 223 L370 226.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<path d="M314 273.5 H336 Q344 273.5 344 281.5 V303 Q344 311 352 311 H374" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linejoin="round" stroke-linecap="round" />
<path d="M370 307.8 L374 311 L370 314.2" fill="none" stroke="#8d9296" stroke-width="1.05" stroke-linecap="round" stroke-linejoin="round"/>
<rect x="131.5" y="77.5" width="88" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="175.5" y="95.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">좌회전 / +4</text>
<rect x="128" y="253.5" width="95" height="27" rx="13.5" fill="#f5f8fc" stroke="#d6dee3" stroke-width="1"/>
<text x="175.5" y="271.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:12.5px;font-weight:400;letter-spacing:0">우회전 / +10</text>
<rect x="16" y="152" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="53" y="183.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">A</text>
<rect x="240" y="64" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="277" y="95.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">B</text>
<rect x="240" y="240" width="74" height="54" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="277" y="271.69" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">C</text>
<rect x="380" y="15" width="122" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="441" y="43.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 1</text>
<text x="441" y="60.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q* = 30</text>
<rect x="380" y="103" width="122" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="441" y="131.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 2</text>
<text x="441" y="148.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q* = 10</text>
<rect x="380" y="191" width="122" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="441" y="219.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 1</text>
<text x="441" y="236.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q* = 12</text>
<rect x="380" y="279" width="122" height="64" rx="16" fill="#e6f2fc" stroke="#d6dde3" stroke-width="1"/>
<text x="441" y="307.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:400;letter-spacing:0">행동 2</text>
<text x="441" y="324.19" text-anchor="middle" fill="#1b4c82" style="font-family:'Lato', 'Noto Sans CJK KR', 'Noto Sans KR', 'Apple SD Gothic Neo', 'Malgun Gothic', sans-serif;font-size:14px;font-weight:600;letter-spacing:0">Q* = 8</text>
</svg>
</div>

1. $$V^*(B)$$와 $$V^*(C)$$는 각각 얼마인가요?
2. A에서 좌회전하는 행동의 $$Q^*$$는 얼마인가요?
3. A에서 우회전하는 행동의 $$Q^*$$는 얼마인가요?
4. $$V^*(A)$$는 얼마인가요?
5. A에서 어떤 행동을 선택해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer">1. \(V^{*}(B)\) = max(30, 10) = 30이고 \(V^{*}(C)\) = max(12, 8) = 12입니다.<br>2. 좌회전의 \(Q^{*}\)는 4 + 0.9 × 30 = 31입니다.<br>3. 우회전의 \(Q^{*}\)는 10 + 0.9 × 12 = 20.8입니다.<br>4. \(V^{*}(A)\) = max(31, 20.8) = 31입니다.<br>5. 좌회전입니다. 우회전하면 당장 6점을 더 받지만, 이후에 B에서 얻을 수 있는 기대 Return이 더 큽니다.</div>

마지막으로 지금까지 계산한 네 가지 경우를 비교해 보겠습니다.

| 구하려는 값 | 현재 행동 | 다음 상태에 도착한 후 |
|---|---|---|
| $$V_\pi(s)$$ | Policy에 따라 평균 | $$V_\pi(s')$$ 사용 |
| $$Q_\pi(s,a)$$ | 행동 $$a$$로 고정 | $$V_\pi(s')$$ 사용 |
| $$V^*(s)$$ | 행동별 기댓값 중 최댓값 | $$V^*(s')$$ 사용 |
| $$Q^*(s,a)$$ | 행동 $$a$$로 고정 | $$\max_{a'}Q^*(s',a')$$ 사용 |

그런데 지금까지 풀었던 문제에는 한 가지 공통점이 있습니다. 가능한 다음 상태와 전이 확률, 보상 또는 다음 상태의 가치가 주어져 있었습니다.

실제 로봇에 1.0 m 전진을 명령하기 전에 바퀴가 미끄러질 확률과 각 위치에서 받게 될 보상을 모두 알 수 있을까요?

다음 <strong>Chapter 7. Monte Carlo</strong>에서는 로봇이 실제로 주행해서 얻은 경험만으로 가치를 추정해 보겠습니다.
