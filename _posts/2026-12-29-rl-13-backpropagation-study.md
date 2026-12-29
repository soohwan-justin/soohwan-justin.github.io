---
title: "Chapter 13. Backpropagation (역전파)"
date: 2026-12-29 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 마지막 층에서 계산한 Loss가 첫 번째 층의 Weight와 어떻게 연결되는지 직접 계산합니다. 활성화 함수와 초기화가 Gradient에 미치는 영향을 살펴보고, 로봇의 60차원 관측값을 받는 Critic까지 역전파를 확장합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 13-1. Chain Rule (연쇄법칙)

Chapter 12에서 신경망의 예측값이 $$\hat y=wx$$일 때는 Loss에 $$wx$$를 대입하고 $$w$$에 대해 미분했습니다.

이번에는 층을 하나만 더 추가해 보겠습니다. 입력 $$x$$에 첫 번째 Weight $$w_1$$을 곱해서 $$h$$를 구하고, 여기에 두 번째 Weight $$w_2$$를 곱해서 예측값 $$\hat y$$를 구합니다.

$$
h=w_1x,\qquad \hat y=w_2h,\qquad L=\frac12(y-\hat y)^2
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="계산은 입력에서 손실로, 역전파는 반대 방향으로 진행합니다." width="660" height="149" viewBox="0 0 660 149" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>계산은 입력에서 손실로, 역전파는 반대 방향으로 진행합니다.</title>
<rect width="660" height="149" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<path d="M113 50L154 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M149 46L154 50L149 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M291 50L337 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M332 46L337 50L332 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M474 50L517 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M512 46L517 50L512 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="15" y="22" width="98" height="56" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="64" y="55.10" fill="#152b40" font-size="15" font-weight="600">입력 x</text>
<rect x="157" y="22" width="134" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="224" y="45.10" fill="#1b4c82" font-size="15" font-weight="600">은닉층</text>
<text x="224" y="65.10" fill="#1b4c82" font-size="15" font-weight="450">h = w₁x</text>
<rect x="340" y="22" width="134" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="407" y="45.10" fill="#1b4c82" font-size="15" font-weight="600">출력층</text>
<text x="407" y="65.10" fill="#1b4c82" font-size="15" font-weight="450">ŷ = w₂h</text>
<rect x="520" y="22" width="124" height="56" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="582" y="55.10" fill="#152b40" font-size="15" font-weight="600">손실 L</text>
<path d="M582 84L582 107" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M578 102L582 107L586 102" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M582 107L64 107" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M69 103L64 107L69 111" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="323" y="131.76" fill="#487833" font-size="14" font-weight="500">역전파   ·   출력에서 입력 쪽으로</text>
</g>
</svg>
</div>

마지막 식에 $$w_1$$이 보이지 않습니다. 그렇다면 $$w_1$$을 변경해도 Loss는 그대로일까요?

### 이해도 확인 115

$$x=2$$, $$w_1=3$$, $$w_2=4$$, 목표값 $$y=30$$입니다.

1. 첫 번째 층의 출력 $$h$$는 얼마인가요?
2. 예측값 $$\hat y$$는 얼마인가요?
3. Loss는 얼마인가요?
4. $$w_1$$을 조금 증가시키면 $$h$$가 바뀌나요?
5. 그러면 $$\hat y$$도 달라지나요?
6. 이번 예제에서는 $$L$$도 달라지나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(3\times2=6\)입니다.</span><br><span>2. \(4\times6=24\)입니다.</span><br><span>3. \(\frac12(30-24)^2=18\)입니다.</span><br><span>4. 네. \(w_1\)이 0.01 증가하면 \(h\)는 0.02 증가합니다.</span><br><span>5. 네. \(h\)의 변화량에 4를 곱한 0.08만큼 증가합니다.</span><br><span>6. 네. 예측값이 24.08이 되어 목표값 30에 가까워집니다.</span></div>

$$w_1$$을 3에서 3.01로 바꿔 보겠습니다. 나머지 조건은 모두 그대로 두겠습니다.

| 구분 | $$w_1$$ | $$h$$ | $$\hat y$$ | $$L$$ |
|---|---:|---:|---:|---:|
| 변경 전 | 3 | 6 | 24 | 18 |
| 변경 후 | 3.01 | 6.02 | 24.08 | 17.5232 |

$$w_1$$이 0.01만큼 증가했더니 Loss가 0.4768만큼 감소했습니다. 두 변화량의 비율은 $$-0.4768/0.01=-47.68$$입니다. $$w_1$$의 변화량을 0에 가깝게 줄이면 이 비율은 어떤 값에 가까워질까요?

## 13-2. Chain Rule을 이용한 Gradient 계산

방금 계산한 과정을 거꾸로 따라가 보겠습니다.

<strong>먼저 예측값이 바뀌면 Loss가 얼마나 달라질까요?</strong>

$$
\frac{\partial L}{\partial\hat y}
=\frac12\times2(y-\hat y)\times(-1)
=\hat y-y=24-30=-6
$$

Chapter 12에서 오차는 $$y-\hat y$$로 정의했습니다. 예측값에 대한 Loss의 미분에는 부호가 한 번 더 바뀝니다.

<strong>그렇다면 $$\boldsymbol{h}$$가 바뀌면 예측값이 얼마나 달라질까요?</strong>

$$\hat y=w_2h$$이므로 $$\partial\hat y/\partial h=w_2=4$$입니다. 따라서 $$h$$에 대한 Loss의 기울기는 $$-6\times4=-24$$입니다.

<strong>마지막으로 $$\boldsymbol{w_1}$$이 바뀌면 $$\boldsymbol{h}$$가 얼마나 달라질까요?</strong>

$$h=w_1x$$이므로 $$\partial h/\partial w_1=x=2$$입니다. 세 구간의 미분을 차례로 곱하면 됩니다.

$$
\begin{aligned}
\frac{\partial L}{\partial w_1}
&=\frac{\partial L}{\partial\hat y}
  \frac{\partial\hat y}{\partial h}
  \frac{\partial h}{\partial w_1}\\
&=(-6)\times4\times2=-48
\end{aligned}
$$

앞에서 직접 구한 $$-47.68$$과 비슷합니다. 실제로 $$w_1$$을 0.001만큼만 증가시키면 변화량의 비율은 $$-47.968$$이 됩니다.

이처럼 합성함수의 미분을 각 구간의 미분으로 나누어 계산하는 규칙을 <strong>Chain Rule</strong>이라고 합니다. 신경망에서는 출력에서 입력 쪽으로 이동하면서 이미 계산한 미분값을 재사용합니다. 이 과정이 <strong>Backpropagation</strong>입니다.

### 이해도 확인 116

이번에는 $$x=3$$, $$w_1=2$$, $$w_2=5$$, $$y=40$$입니다. 앞의 식을 그대로 사용합니다.

1. $$h$$는 얼마인가요?
2. $$\hat y$$는 얼마인가요?
3. $$L$$은 얼마인가요?
4. $$\partial L/\partial\hat y$$는 얼마인가요?
5. $$\partial\hat y/\partial h$$는 얼마인가요?
6. $$\partial h/\partial w_1$$은 얼마인가요?
7. $$\partial L/\partial h$$는 얼마인가요?
8. $$\partial L/\partial w_1$$은 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times3=6\)입니다.</span><br><span>2. \(5\times6=30\)입니다.</span><br><span>3. \(\frac12(40-30)^2=50\)입니다.</span><br><span>4. \(30-40=-10\)입니다.</span><br><span>5. \(w_2=5\)입니다.</span><br><span>6. \(x=3\)입니다.</span><br><span>7. \(-10\times5=-50\)입니다.</span><br><span>8. \(-50\times3=-150\)입니다.</span></div>

## 13-3. 모든 Weight의 Gradient 계산

첫 번째 Weight의 기울기를 구하는 동안 두 번째 Weight의 값 5를 사용했습니다. 그러면 $$w_2$$에 대한 Gradient도 이미 구한 것일까요?

$$\hat y=w_2h$$를 무엇에 대해 미분하는지 구분해 보겠습니다.

| 미분 대상 | 고정하는 값 | 미분 결과 | 사용 목적 |
|---|---|---|---|
| $$h$$ | $$w_2$$ | $$\partial\hat y/\partial h=w_2$$ | 이전 층으로 전달 |
| $$w_2$$ | $$h$$ | $$\partial\hat y/\partial w_2=h$$ | 현재 층의 Weight 업데이트 |

두 계산 모두 $$\partial L/\partial\hat y$$에서 출발합니다. 한쪽은 $$w_2$$를 곱하고, 다른 쪽은 $$h$$를 곱합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="같은 기울기에 h를 곱하면 Weight 기울기, w₂를 곱하면 이전 층으로 보낼 기울기가 됩니다." width="660" height="177" viewBox="0 0 660 177" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>같은 기울기에 h를 곱하면 Weight 기울기, w₂를 곱하면 이전 층으로 보낼 기울기가 됩니다.</title>
<rect width="660" height="177" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="16" y="57" width="154" height="62" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="93" y="83.10" fill="#152b40" font-size="15" font-weight="600">전달받은 값</text>
<text x="93" y="103.10" fill="#152b40" font-size="15" font-weight="450">∂L / ∂ŷ</text>
<path d="M170 80H192Q199 80 199 73V49Q199 42 206 42L228 42" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M223 38L228 42L223 46" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="231" y="19" width="132" height="46" rx="15" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="297" y="47.10" fill="#1b4c82" font-size="15" font-weight="600">× h</text>
<path d="M363 42L424 42" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M419 38L424 42L419 46" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="427" y="11" width="218" height="62" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="536" y="37.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂w₂</text>
<text x="536" y="57.10" fill="#1b4c82" font-size="15" font-weight="450">현재 Weight에 사용</text>
<path d="M170 96H192Q199 96 199 103V127Q199 134 206 134L228 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M223 130L228 134L223 138" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="231" y="111" width="132" height="46" rx="15" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="297" y="139.10" fill="#1b4c82" font-size="15" font-weight="600">× w₂</text>
<path d="M363 134L424 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M419 130L424 134L419 138" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="427" y="103" width="218" height="62" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="536" y="129.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂h</text>
<text x="536" y="149.10" fill="#152b40" font-size="15" font-weight="450">이전 층에 전달</text>
</g>
</svg>
</div>

### 이해도 확인 117

116번에서 구한 $$h=6$$, $$\hat y=30$$, $$\partial L/\partial\hat y=-10$$, $$\partial L/\partial w_1=-150$$을 사용합니다. 학습률은 $$\alpha=0.001$$입니다.

1. $$\partial\hat y/\partial w_2$$는 얼마인가요?
2. $$\partial L/\partial w_2$$는 얼마인가요?
3. 업데이트한 $$w_1$$은 얼마인가요?
4. 업데이트한 $$w_2$$는 얼마인가요?
5. 같은 입력으로 다시 순전파하면 예측값은 얼마인가요?
6. 새로운 Loss는 얼마인가요?
7. $$w_2$$부터 바꾼 다음 새 $$w_2$$로 $$w_1$$의 Gradient를 계산해도 같은 결과가 나올까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(h=6\)입니다.</span><br><span>2. \(-10\times6=-60\)입니다.</span><br><span>3. \(2-0.001(-150)=2.15\)입니다.</span><br><span>4. \(5-0.001(-60)=5.06\)입니다.</span><br><span>5. \(h'=2.15\times3=6.45\)이므로 \(\hat y'=5.06\times6.45=32.637\)입니다.</span><br><span>6. \(\frac12(40-32.637)^2=27.1068845\)입니다.</span><br><span>7. 아니요. 기존 순전파에 사용한 \(w_2=5\)가 필요합니다.</span></div>

예측값을 다시 계산할 때는 첫 번째 층부터 다시 통과해야 합니다. $$w_2$$만 새 값으로 바꾸고 $$h=6$$을 그대로 사용하면 첫 번째 층의 학습 결과가 빠집니다.

## 13-4. Gradient 계산과 Weight 업데이트의 분리

방금 예제에서 $$w_2$$를 먼저 5.06으로 바꾸고, 이전에 구한 $$\partial L/\partial\hat y=-10$$을 재사용한다고 가정하겠습니다.

| 계산에 사용한 $$w_2$$ | $$\partial L/\partial h$$ | $$\partial L/\partial w_1$$ |
|---|---:|---:|
| 순전파 당시의 5 | $$-10\times5=-50$$ | $$-150$$ |
| 업데이트 이후의 5.06 | $$-10\times5.06=-50.6$$ | $$-151.8$$ |

두 번째 행은 예측 오차와 Weight를 서로 다른 시점에서 가져왔습니다. 두 파라미터를 한 번의 경사하강법으로 업데이트하려면 같은 지점에서 계산한 Gradient가 필요합니다.

### 이해도 확인 118

이번에는 $$h_1=w_1x$$, $$h_2=w_2h_1$$, $$\hat y=w_3h_2$$인 세 층을 사용합니다. Loss는 $$L=\frac12(y-\hat y)^2$$입니다.

1. $$w_3$$의 Gradient를 구하자마자 원래 값을 덮어쓰고 이후 계산에 새 값을 사용해도 될까요?
2. $$w_1$$의 Gradient를 계산할 때 어떤 Weight의 기존 값이 필요한가요?
3. 모든 Gradient를 저장한 뒤 $$w_3,w_2,w_1$$ 순서로 갱신해도 될까요?
4. 반대로 $$w_1,w_2,w_3$$ 순서로 갱신해도 될까요?
5. 일반적인 경사하강법에서 두 순서의 최종 결과는 같을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 안 됩니다. 이전 층으로 전달할 Gradient에 기존 \(w_3\)이 필요합니다.</span><br><span>2. \(\partial L/\partial w_1=(\hat y-y)w_3w_2x\)이므로 기존 \(w_3,w_2\)가 필요합니다. \(\hat y\) 역시 업데이트 전의 예측값입니다.</span><br><span>3. 네. 같은 시점의 Gradient가 모두 저장되어 있습니다.</span><br><span>4. 네. 각 Weight에 저장한 기울기를 사용하면 됩니다.</span><br><span>5. 같습니다. 각 갱신에 사용하는 값이 같습니다.</span></div>

## 13-5. Weight의 역전파

층이 늘어날 때마다 맨 처음 식부터 전개해야 할까요? $$h_2=w_2h_1$$인 층에서 $$\partial L/\partial h_2$$를 이미 받았다고 가정하겠습니다. 이 층에서는 두 값만 계산하면 됩니다.

$$
\frac{\partial L}{\partial w_2}=\frac{\partial L}{\partial h_2}h_1,\qquad
\frac{\partial L}{\partial h_1}=\frac{\partial L}{\partial h_2}w_2
$$

앞으로 수식을 짧게 쓰기 위해 $$g_u=\partial L/\partial u$$로 표기하겠습니다. 예를 들어 $$g_{h_2}$$는 $$h_2$$를 조금 바꿀 때 Loss가 얼마나 달라지는지 나타냅니다.

### 이해도 확인 119

118번의 세 층에 $$x=2$$, $$w_1=3$$, $$w_2=4$$, $$w_3=2$$, $$y=50$$을 대입했습니다. 순전파 결과는 $$h_1=6$$, $$h_2=24$$, $$\hat y=48$$, $$L=2$$입니다.

1. $$g_{\hat y}$$는 얼마인가요?
2. $$g_{w_3}$$은 얼마인가요?
3. $$g_{h_2}$$는 얼마인가요?
4. $$g_{w_2}$$는 얼마인가요?
5. $$g_{h_1}$$은 얼마인가요?
6. $$g_{w_1}$$은 얼마인가요?
7. 이전 층으로 이동할 때마다 마지막 Loss부터 다시 미분해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(48-50=-2\)입니다.</span><br><span>2. \(-2\times24=-48\)입니다.</span><br><span>3. \(-2\times2=-4\)입니다.</span><br><span>4. \(-4\times6=-24\)입니다.</span><br><span>5. \(-4\times4=-16\)입니다.</span><br><span>6. \(-16\times2=-32\)입니다.</span><br><span>7. 아니요. 바로 앞에서 구한 출력에 대한 Gradient를 재사용하면 됩니다.</span></div>

### 이해도 확인 120

가운데 층만 떼어 보겠습니다. $$h_2=w_2h_1$$이고 $$h_1=5$$, $$w_2=3$$, $$g_{h_2}=-10$$입니다.

1. $$g_{w_2}$$는 얼마인가요?
2. $$g_{h_1}$$은 얼마인가요?
3. $$w_2$$를 업데이트할 때 사용하는 것은 몇 번인가요?
4. 이전 층에 전달하는 것은 몇 번인가요?
5. 2번을 구하려면 1번의 계산 결과가 먼저 필요한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(-10\times5=-50\)입니다.</span><br><span>2. \(-10\times3=-30\)입니다.</span><br><span>3. 1번입니다.</span><br><span>4. 2번입니다.</span><br><span>5. 아니요. 두 계산은 \(g_{h_2}\)를 공유합니다.</span></div>

### 이해도 확인 121

이번에는 기호를 바꾸겠습니다. $$z=wx$$이고 $$x=4$$, $$w=7$$, $$g_z=3$$입니다.

1. $$g_w$$는 얼마인가요?
2. $$g_x$$는 얼마인가요?
3. 현재 Weight를 업데이트할 때 어느 값을 사용하나요?
4. 입력을 만든 이전 층에는 어느 값을 전달하나요?
5. 이전 층의 Weight에 대한 Gradient를 계산하려면 12와 21 중 어느 값이 필요한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(3\times4=12\)입니다.</span><br><span>2. \(3\times7=21\)입니다.</span><br><span>3. \(g_w=12\)입니다.</span><br><span>4. \(g_x=21\)입니다.</span><br><span>5. 21입니다. 이전 층에서는 \(x\)가 출력이기 때문입니다.</span></div>

### 이해도 확인 122

앞의 $$x=4$$가 사실은 앞쪽 뉴런이 만든 값이라면 어떨까요? $$x=w_1u$$, $$z=w_2x$$, $$u=2$$, $$w_1=2$$, $$w_2=7$$, $$g_z=3$$입니다.

1. $$g_{w_2}$$는 얼마인가요?
2. $$g_x$$는 얼마인가요?
3. $$g_{w_1}$$을 구할 때 1번과 2번 중 무엇을 사용하나요?
4. $$g_{w_1}$$은 얼마인가요?
5. $$g_u$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(3\times4=12\)입니다.</span><br><span>2. \(3\times7=21\)입니다.</span><br><span>3. 2번입니다.</span><br><span>4. \(21\times2=42\)입니다.</span><br><span>5. \(21\times2=42\)입니다.</span></div>

마지막 두 결과가 42로 같은 이유는 $$u$$와 $$w_1$$이 우연히 모두 2이기 때문입니다. 다음 문제에서는 두 숫자를 다르게 설정해 보겠습니다.

## 13-6. Bias의 역전파

$$z=wx+b$$에서 $$b$$를 0.01 증가시키면 $$z$$도 0.01 증가합니다. 따라서 $$\partial z/\partial b=1$$이고, Bias에 대한 Gradient는 전달받은 값과 같습니다.

| 계산 대상 | 해당 구간의 미분 | Loss의 Gradient |
|---|---|---|
| Weight $$w$$ | $$x$$ | $$g_w=g_zx$$ |
| Bias $$b$$ | $$1$$ | $$g_b=g_z$$ |
| 입력 $$x$$ | $$w$$ | $$g_x=g_zw$$ |

### 이해도 확인 123

$$x=w_1u+b_1$$, $$z=w_2x+b_2$$입니다. $$u=3$$, $$w_1=2$$, $$b_1=-2$$, $$w_2=7$$, $$b_2=5$$이고 $$g_z=3$$을 전달받았습니다.

1. $$x$$는 얼마인가요?
2. $$z$$는 얼마인가요?
3. $$g_{w_2}$$는 얼마인가요?
4. $$g_{b_2}$$는 얼마인가요?
5. $$g_x$$는 얼마인가요?
6. $$g_{w_1}$$은 얼마인가요?
7. $$g_{b_1}$$은 얼마인가요?
8. $$g_u$$는 얼마인가요?
9. 이 신경망에서 학습하는 파라미터는 몇 개인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times3-2=4\)입니다.</span><br><span>2. \(7\times4+5=33\)입니다.</span><br><span>3. \(3\times4=12\)입니다.</span><br><span>4. \(3\)입니다.</span><br><span>5. \(3\times7=21\)입니다.</span><br><span>6. \(21\times3=63\)입니다.</span><br><span>7. \(21\)입니다.</span><br><span>8. \(21\times2=42\)입니다.</span><br><span>9. \(w_1,w_2,b_1,b_2\)로 총 4개입니다.</span></div>

$$u$$가 센서에서 읽어 온 관측값이라면 $$g_u$$를 계산할 수 있어도 센서 측정값 자체를 경사하강법으로 갱신하지는 않습니다. 반대로 $$u$$가 다른 신경망의 출력이라면 이 기울기를 그 신경망으로 전달할 수 있습니다.

## 13-7. Activation Function의 역전파

Chapter 11에서는 $$z=wx+b$$를 계산한 다음 ReLU를 적용했습니다. 이때 다음 층으로 전달한 값은 $$h=\max(0,z)$$입니다.

역전파에서는 다음 층에서 $$g_h$$를 받습니다. 이 값을 그대로 $$g_z$$로 사용해도 될까요?

$$
g_z=g_h\frac{\partial h}{\partial z}
=\begin{cases}
g_h & z>0\\
0 & z\leq0
\end{cases}
$$

$$z=0$$에서 ReLU는 미분할 수 없습니다. 여기서는 역전파에 사용할 값을 0으로 정하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="ReLU 출력과 역전파에 사용하는 미분값을 비교합니다." width="660" height="261" viewBox="0 0 660 261" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>ReLU 출력과 역전파에 사용하는 미분값을 비교합니다.</title>
<rect width="660" height="261" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="168" y="27.44" fill="#1b4c82" font-size="16" font-weight="600">순전파   ReLU(z)</text>
<path d="M82 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="82" y="248.42" fill="#152b40" font-size="13" font-weight="500">-2</text>
<path d="M125 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="125" y="248.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M168 42V227" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="168" y="248.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M211 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="211" y="248.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M254 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="254" y="248.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<path d="M47 143h242" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="147.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M47 107h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="111.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M47 71h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="75.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<text x="301" y="156.42" fill="#152b40" font-size="13" font-weight="500">z</text>
<path d="M47.6 143.00L49.8 143.00L51.9 143.00L54.0 143.00L56.2 143.00L58.4 143.00L60.5 143.00L62.6 143.00L64.8 143.00L67.0 143.00L69.1 143.00L71.3 143.00L73.4 143.00L75.5 143.00L77.7 143.00L79.9 143.00L82.0 143.00L84.2 143.00L86.3 143.00L88.5 143.00L90.6 143.00L92.8 143.00L94.9 143.00L97.0 143.00L99.2 143.00L101.3 143.00L103.5 143.00L105.7 143.00L107.8 143.00L109.9 143.00L112.1 143.00L114.3 143.00L116.4 143.00L118.6 143.00L120.7 143.00L122.8 143.00L125.0 143.00L127.2 143.00L129.3 143.00L131.4 143.00L133.6 143.00L135.8 143.00L137.9 143.00L140.1 143.00L142.2 143.00L144.3 143.00L146.5 143.00L148.7 143.00L150.8 143.00L152.9 143.00L155.1 143.00L157.3 143.00L159.4 143.00L161.6 143.00L163.7 143.00L165.8 143.00L168.0 143.00L170.2 141.20L172.3 139.40L174.4 137.60L176.6 135.80L178.8 134.00L180.9 132.20L183.1 130.40L185.2 128.60L187.3 126.80L189.5 125.00L191.7 123.20L193.8 121.40L195.9 119.60L198.1 117.80L200.3 116.00L202.4 114.20L204.6 112.40L206.7 110.60L208.8 108.80L211.0 107.00L213.2 105.20L215.3 103.40L217.4 101.60L219.6 99.80L221.8 98.00L223.9 96.20L226.1 94.40L228.2 92.60L230.3 90.80L232.5 89.00L234.7 87.20L236.8 85.40L238.9 83.60L241.1 81.80L243.3 80.00L245.4 78.20L247.6 76.40L249.7 74.60L251.8 72.80L254.0 71.00L256.1 69.20L258.3 67.40L260.4 65.60L262.6 63.80L264.8 62.00L266.9 60.20L269.1 58.40L271.2 56.60L273.4 54.80L275.5 53.00L277.6 51.20L279.8 49.40L281.9 47.60L284.1 45.80L286.3 44.00L288.4 42.20" fill="none" stroke="#2769aa" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.9"/>
<text x="493" y="27.44" fill="#487833" font-size="16" font-weight="600">역전파   ReLU′(z)</text>
<path d="M407 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="407" y="248.42" fill="#152b40" font-size="13" font-weight="500">-2</text>
<path d="M450 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="450" y="248.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M493 42V227" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="493" y="248.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M536 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="536" y="248.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M579 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="579" y="248.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<path d="M372 143h242" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="147.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M372 107h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="111.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M372 71h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="75.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<text x="626" y="156.42" fill="#152b40" font-size="13" font-weight="500">z</text>
<path d="M372.6 143.00L374.8 143.00L376.9 143.00L379.1 143.00L381.2 143.00L383.4 143.00L385.5 143.00L387.6 143.00L389.8 143.00L391.9 143.00L394.1 143.00L396.3 143.00L398.4 143.00L400.6 143.00L402.7 143.00L404.9 143.00L407.0 143.00L409.1 143.00L411.3 143.00L413.4 143.00L415.6 143.00L417.8 143.00L419.9 143.00L422.1 143.00L424.2 143.00L426.4 143.00L428.5 143.00L430.6 143.00L432.8 143.00L434.9 143.00L437.1 143.00L439.3 143.00L441.4 143.00L443.6 143.00L445.7 143.00L447.9 143.00L450.0 143.00L452.1 143.00L454.3 143.00L456.4 143.00L458.6 143.00L460.8 143.00L462.9 143.00L465.1 143.00L467.2 143.00L469.4 143.00L471.5 143.00L473.6 143.00L475.8 143.00L477.9 143.00L480.1 143.00L482.3 143.00L484.4 143.00L486.6 143.00L488.7 143.00L490.9 143.00L493.0 143.00M495.1 107.00L497.3 107.00L499.4 107.00L501.6 107.00L503.8 107.00L505.9 107.00L508.1 107.00L510.2 107.00L512.4 107.00L514.5 107.00L516.6 107.00L518.8 107.00L521.0 107.00L523.1 107.00L525.3 107.00L527.4 107.00L529.5 107.00L531.7 107.00L533.9 107.00L536.0 107.00L538.1 107.00L540.3 107.00L542.5 107.00L544.6 107.00L546.8 107.00L548.9 107.00L551.0 107.00L553.2 107.00L555.4 107.00L557.5 107.00L559.6 107.00L561.8 107.00L564.0 107.00L566.1 107.00L568.3 107.00L570.4 107.00L572.5 107.00L574.7 107.00L576.9 107.00L579.0 107.00L581.1 107.00L583.3 107.00L585.5 107.00L587.6 107.00L589.8 107.00L591.9 107.00L594.0 107.00L596.2 107.00L598.4 107.00L600.5 107.00L602.6 107.00L604.8 107.00L607.0 107.00L609.1 107.00L611.3 107.00L613.4 107.00" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.9"/>
<circle cx="493" cy="143" r="4" stroke="#487833" fill="#487833" stroke-width="1.6"/>
<circle cx="493" cy="107" r="4" stroke="#487833" fill="#fff" stroke-width="1.6"/>
</g>
</svg>
</div>

$$z$$가 양수일 때는 $$z$$를 조금 움직인 만큼 $$h$$도 움직입니다. $$z$$가 음수일 때는 0을 넘기 전까지 $$h$$가 계속 0입니다. 이 차이가 이전 층에 전달할 기울기를 결정합니다.

### 이해도 확인 124

$$w=2$$, $$b=-5$$이고 두 경우 모두 $$g_h=4$$입니다. A에는 $$x=3$$, B에는 $$x=1$$을 입력합니다.

1. A의 $$z$$와 $$h$$를 구해 보세요.
2. A의 $$g_z$$, $$g_w$$, $$g_b$$는 각각 얼마인가요?
3. B의 $$z$$와 $$h$$를 구해 보세요.
4. B의 $$g_z$$, $$g_w$$, $$g_b$$는 각각 얼마인가요?
5. B 한 건만 사용해서 일반적인 경사하강법을 적용하면 이 뉴런의 Weight나 Bias가 바뀌나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(z=2\times3-5=1\), \(h=1\)입니다.</span><br><span>2. 순서대로 \(4\), \(4\times3=12\), \(4\)입니다.</span><br><span>3. \(z=2\times1-5=-3\), \(h=0\)입니다.</span><br><span>4. \(g_z=4\times0=0\)이므로 세 값 모두 0입니다.</span><br><span>5. 아니요. 두 파라미터의 Gradient가 모두 0입니다.</span></div>

## 13-8. Dying ReLU

B에서 Gradient가 0이었으므로 이 뉴런은 더 이상 학습할 수 없을까요? A에서는 여전히 Gradient가 전달됩니다. 문제는 학습 데이터의 모든 입력에서 이 뉴런의 $$z$$가 계속 음수인 경우입니다. 이처럼 뉴런이 계속 0을 출력하고 학습 신호도 받지 못하는 현상을 Dying ReLU라고 합니다.

음수 구간에도 작은 기울기 $$a$$를 남겨 두면 어떨까요?

$$
h=\operatorname{LeakyReLU}(z)=
\begin{cases}z&z>0\\az&z\leq0\end{cases}
$$

예를 들어 $$a=0.1$$이면 $$z=-3$$일 때 $$h=-0.3$$입니다. 여기서 $$z$$가 $$-2.9$$로 증가하면 $$h$$도 $$-0.29$$로 증가합니다. <strong>출력은 음수이고 기울기는 양수</strong>입니다.

### 이해도 확인 125

$$x=2$$, $$w=1$$, $$b=-5$$입니다. Leaky ReLU의 음수 구간 기울기는 $$a=0.1$$, 학습률은 $$\alpha=0.1$$, 전달받은 Gradient는 $$g_h=4$$입니다.

1. $$z$$와 $$h$$는 각각 얼마인가요?
2. $$g_z$$는 얼마인가요?
3. $$g_w$$와 $$g_b$$는 각각 얼마인가요?
4. 업데이트한 $$w$$와 $$b$$는 얼마인가요?
5. 일반 ReLU를 사용했다면 두 파라미터가 바뀌었을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(z=2-5=-3\), \(h=0.1(-3)=-0.3\)입니다.</span><br><span>2. \(4\times0.1=0.4\)입니다.</span><br><span>3. \(g_w=0.4\times2=0.8\), \(g_b=0.4\)입니다.</span><br><span>4. \(w'=1-0.1\times0.8=0.92\), \(b'=-5-0.1\times0.4=-5.04\)입니다.</span><br><span>5. 아니요. 이번 입력은 \(z&lt;0\)이므로 두 Gradient가 모두 0입니다.</span></div>

### 이해도 확인 126

125번의 <strong>업데이트 전</strong> 상태로 돌아가겠습니다. 이번에는 $$g_h$$의 부호만 바꿔서 $$-4$$를 전달합니다.

1. $$g_z$$는 얼마인가요?
2. $$g_w$$는 얼마인가요?
3. $$g_b$$는 얼마인가요?
4. 업데이트한 $$w$$와 $$b$$는 각각 얼마인가요?
5. 같은 $$x=2$$를 넣으면 새로운 $$z$$는 얼마인가요?
6. $$z$$가 양수 구간에 더 가까워졌나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(-4\times0.1=-0.4\)입니다.</span><br><span>2. \(-0.4\times2=-0.8\)입니다.</span><br><span>3. \(-0.4\)입니다.</span><br><span>4. \(w'=1.08\), \(b'=-4.96\)입니다.</span><br><span>5. \(1.08\times2-4.96=-2.8\)입니다.</span><br><span>6. 네. \(-3\)에서 \(-2.8\)이 되었습니다. 아직 음수이므로 출력은 \(-0.28\)입니다.</span></div>

두 문제에서 $$z$$와 $$h$$의 부호는 같았습니다. 업데이트 방향을 바꾼 것은 다음 층에서 전달받은 $$g_h$$의 부호입니다.

## 13-9. Tanh의 역전파

로봇의 선속도와 각속도를 제한할 때 사용했던 Tanh를 다시 보겠습니다. $$h=\tanh(z)$$이면 미분값은 다음과 같습니다.

$$
\frac{\partial h}{\partial z}=1-\tanh^2(z)=1-h^2,\qquad g_z=g_h(1-h^2)
$$

이미 순전파에서 구한 $$h$$를 저장했다면 역전파를 위해 Tanh를 다시 계산할 필요가 없습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Tanh 출력이 1이나 −1에 가까울수록 기울기는 0에 가까워집니다." width="660" height="261" viewBox="0 0 660 261" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Tanh 출력이 1이나 −1에 가까울수록 기울기는 0에 가까워집니다.</title>
<rect width="660" height="261" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="168" y="27.44" fill="#1b4c82" font-size="16" font-weight="600">순전파   h = tanh(z)</text>
<path d="M82 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="82" y="248.42" fill="#152b40" font-size="13" font-weight="500">-2</text>
<path d="M125 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="125" y="248.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M168 42V227" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="168" y="248.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M211 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="211" y="248.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M254 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="254" y="248.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<path d="M47 217h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="221.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M47 143h242" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="147.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M47 69h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="32" y="73.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<text x="301" y="156.42" fill="#152b40" font-size="13" font-weight="500">z</text>
<path d="M47.6 216.45L49.8 216.40L51.9 216.33L54.0 216.26L56.2 216.19L58.4 216.10L60.5 216.01L62.6 215.91L64.8 215.79L67.0 215.67L69.1 215.53L71.3 215.37L73.4 215.20L75.5 215.02L77.7 214.81L79.9 214.59L82.0 214.34L84.2 214.06L86.3 213.76L88.5 213.43L90.6 213.06L92.8 212.66L94.9 212.22L97.0 211.74L99.2 211.20L101.3 210.62L103.5 209.98L105.7 209.28L107.8 208.52L109.9 207.68L112.1 206.77L114.3 205.77L116.4 204.69L118.6 203.51L120.7 202.24L122.8 200.85L125.0 199.36L127.2 197.74L129.3 196.01L131.4 194.14L133.6 192.14L135.8 190.00L137.9 187.72L140.1 185.30L142.2 182.74L144.3 180.04L146.5 177.20L148.7 174.22L150.8 171.12L152.9 167.89L155.1 164.56L157.3 161.12L159.4 157.61L161.6 154.02L163.7 150.38L165.8 146.70L168.0 143.00L170.2 139.30L172.3 135.62L174.4 131.98L176.6 128.39L178.8 124.88L180.9 121.44L183.1 118.11L185.2 114.88L187.3 111.78L189.5 108.80L191.7 105.96L193.8 103.26L195.9 100.70L198.1 98.28L200.3 96.00L202.4 93.86L204.6 91.86L206.7 89.99L208.8 88.26L211.0 86.64L213.2 85.15L215.3 83.76L217.4 82.49L219.6 81.31L221.8 80.23L223.9 79.23L226.1 78.32L228.2 77.48L230.3 76.72L232.5 76.02L234.7 75.38L236.8 74.80L238.9 74.26L241.1 73.78L243.3 73.34L245.4 72.94L247.6 72.57L249.7 72.24L251.8 71.94L254.0 71.66L256.1 71.41L258.3 71.19L260.4 70.98L262.6 70.80L264.8 70.63L266.9 70.47L269.1 70.33L271.2 70.21L273.4 70.09L275.5 69.99L277.6 69.90L279.8 69.81L281.9 69.74L284.1 69.67L286.3 69.60L288.4 69.55" fill="none" stroke="#2769aa" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.9"/>
<text x="493" y="27.44" fill="#487833" font-size="16" font-weight="600">역전파   1 − h²</text>
<path d="M407 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="407" y="248.42" fill="#152b40" font-size="13" font-weight="500">-2</text>
<path d="M450 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="450" y="248.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M493 42V227" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="493" y="248.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M536 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="536" y="248.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<path d="M579 42V227" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="579" y="248.42" fill="#152b40" font-size="13" font-weight="500">2</text>
<path d="M372 217h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="221.42" fill="#152b40" font-size="13" font-weight="500">-1</text>
<path d="M372 143h242" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="147.42" fill="#152b40" font-size="13" font-weight="500">0</text>
<path d="M372 69h242" fill="none" stroke="#dce6ed" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="357" y="73.42" fill="#152b40" font-size="13" font-weight="500">1</text>
<text x="626" y="156.42" fill="#152b40" font-size="13" font-weight="500">z</text>
<path d="M372.6 141.91L374.8 141.80L376.9 141.68L379.1 141.54L381.2 141.38L383.4 141.22L385.5 141.03L387.6 140.83L389.8 140.60L391.9 140.36L394.1 140.08L396.3 139.78L398.4 139.45L400.6 139.09L402.7 138.69L404.9 138.25L407.0 137.77L409.1 137.24L411.3 136.66L413.4 136.03L415.6 135.34L417.8 134.58L419.9 133.75L422.1 132.85L424.2 131.86L426.4 130.79L428.5 129.63L430.6 128.37L432.8 127.00L434.9 125.53L437.1 123.95L439.3 122.25L441.4 120.43L443.6 118.49L445.7 116.42L447.9 114.23L450.0 111.92L452.1 109.50L454.3 106.97L456.4 104.34L458.6 101.63L460.8 98.85L462.9 96.03L465.1 93.18L467.2 90.34L469.4 87.54L471.5 84.80L473.6 82.17L475.8 79.68L477.9 77.37L480.1 75.28L482.3 73.44L484.4 71.88L486.6 70.64L488.7 69.74L490.9 69.18L493.0 69.00L495.1 69.18L497.3 69.74L499.4 70.64L501.6 71.88L503.8 73.44L505.9 75.28L508.1 77.37L510.2 79.68L512.4 82.17L514.5 84.80L516.6 87.54L518.8 90.34L521.0 93.18L523.1 96.03L525.3 98.85L527.4 101.63L529.5 104.34L531.7 106.97L533.9 109.50L536.0 111.92L538.1 114.23L540.3 116.42L542.5 118.49L544.6 120.43L546.8 122.25L548.9 123.95L551.0 125.53L553.2 127.00L555.4 128.37L557.5 129.63L559.6 130.79L561.8 131.86L564.0 132.85L566.1 133.75L568.3 134.58L570.4 135.34L572.5 136.03L574.7 136.66L576.9 137.24L579.0 137.77L581.1 138.25L583.3 138.69L585.5 139.09L587.6 139.45L589.8 139.78L591.9 140.08L594.0 140.36L596.2 140.60L598.4 140.83L600.5 141.03L602.6 141.22L604.8 141.38L607.0 141.54L609.1 141.68L611.3 141.80L613.4 141.91" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.9"/>
</g>
</svg>
</div>

로봇의 선속도가 $$v=1.5\tanh(z)$$라면 $$g_z=g_v\cdot1.5(1-h^2)$$입니다. 속도 변환 과정에서 곱한 1.5도 역전파에 포함됩니다.

### 이해도 확인 127

$$z=wx+b$$, $$h=\tanh(z)$$입니다. 두 경우 모두 $$x=2$$, $$g_h=10$$입니다. A의 출력은 $$h=0.6$$, B의 출력은 $$h=0.99$$입니다.

1. A의 Tanh 미분값은 얼마인가요?
2. A의 $$g_z$$, $$g_w$$, $$g_b$$는 각각 얼마인가요?
3. B의 Tanh 미분값은 얼마인가요?
4. B의 $$g_z$$와 $$g_w$$는 각각 얼마인가요?
5. 학습률이 같다면 어느 쪽의 Weight가 더 크게 변하나요?
6. B와 같은 구간이 여러 층 이어지면 어떤 일이 발생할 수 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(1-0.6^2=0.64\)입니다.</span><br><span>2. \(6.4\), \(12.8\), \(6.4\)입니다.</span><br><span>3. \(1-0.99^2=0.0199\)입니다.</span><br><span>4. \(0.199\)와 \(0.398\)입니다.</span><br><span>5. A입니다. 일반 경사하강법에서 변화량의 크기는 \(|g_w|\)에 비례합니다.</span><br><span>6. 작은 미분값이 반복해서 곱해져 첫 층까지 전달되는 Gradient가 매우 작아질 수 있습니다.</span></div>

## 13-10. Vanishing Gradient (기울기 소실)

5개 층이 직렬로 연결되어 있고 모든 Weight가 1이라고 가정하겠습니다. 계산을 단순하게 하기 위해 각 층의 Bias를 조정하여 이번 입력에 대한 Tanh 출력이 모두 0.99가 되었다고 하겠습니다.

출력 쪽에서 처음 전달받은 Gradient는 10입니다. 한 층을 지날 때마다 $$1\times0.0199$$를 곱합니다.

| 역전파 위치 | 계산 | 입력 쪽으로 전달되는 Gradient |
|---|---|---:|
| 시작 | $$10$$ | 10 |
| Layer 5 통과 | $$10(0.0199)$$ | 0.199 |
| Layer 4 통과 | $$10(0.0199)^2$$ | 0.0039601 |
| Layer 3 통과 | $$10(0.0199)^3$$ | 0.000078806 |
| Layer 2 통과 | $$10(0.0199)^4$$ | 0.0000015682 |
| Layer 1 통과 | $$10(0.0199)^5$$ | 0.0000000312 |

출력에 가까운 층에서는 학습이 진행되는데 입력에 가까운 층에서는 Weight가 거의 바뀌지 않을 수 있습니다.

그렇다면 양수 구간의 기울기가 1인 ReLU를 사용하면 이 문제가 완전히 해결될까요?

### 이해도 확인 128

같은 5개 층에서 모든 ReLU의 입력이 양수입니다. 처음 전달받은 Gradient는 10입니다.

1. 모든 Weight가 1일 때 Layer 5, 4, 1을 각각 통과한 직후의 Gradient는 얼마인가요?
2. 모든 Weight가 0.1이면 다섯 층을 통과한 결과는 얼마인가요?
3. 모든 Weight가 10이면 얼마인가요?
4. ReLU가 활성화되어 있다는 것만으로 Gradient 크기가 유지될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(10,10,10\)입니다.</span><br><span>2. \(10\times0.1^5=0.0001\)입니다.</span><br><span>3. \(10\times10^5=1{,}000{,}000\)입니다.</span><br><span>4. 아니요. 각 층에서 Weight도 곱합니다.</span></div>

## 13-11. Exploding Gradient (기울기 폭주)

각 층의 입력을 $$h_{i-1}$$, 가중합을 $$z_i=w_i h_{i-1}+b_i$$, 출력을 $$h_i=f(z_i)$$로 두겠습니다. 이때 $$g_{h_{i-1}}=g_{h_i}f'(z_i)w_i$$입니다.

값이 커지는 곱셈이 반복되면 입력 쪽으로 갈수록 Gradient가 매우 커집니다. 이 경우 경사하강법을 한 번 적용하는 것만으로도 Weight가 크게 바뀔 수 있습니다.

### 이해도 확인 129

세 층의 Weight는 입력 쪽부터 순서대로 $$w_1=0.5$$, $$w_2=4$$, $$w_3=2$$입니다. 모든 ReLU의 입력이 양수이고 $$g_{h_3}=10$$입니다.

1. $$g_{h_2}$$는 얼마인가요?
2. $$g_{h_1}$$은 얼마인가요?
3. $$g_x$$는 얼마인가요?
4. 두 번째 층만 $$z_2<0$$이고 나머지 조건은 같다면 $$g_{h_1}$$과 $$g_x$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(10\times2=20\)입니다.</span><br><span>2. \(20\times4=80\)입니다.</span><br><span>3. \(80\times0.5=40\)입니다.</span><br><span>4. 두 번째 ReLU에서 \(g_{z_2}=0\)이 되므로 둘 다 0입니다.</span></div>

## 13-12. Gradient Clipping

두 Weight에 대한 Gradient가 $$[3,40]$$입니다. 각각의 성분을 $$[-10,10]$$으로 제한해 보겠습니다. 이 방식을 Gradient Value Clipping이라고 합니다.

### 이해도 확인 130

1. Clipping 이후 Gradient는 어떻게 되나요?
2. 두 번째 성분은 첫 번째 성분의 몇 배였나요?
3. Clipping 이후에는 몇 배인가요?
4. 두 벡터가 같은 방향을 가리키나요?
5. 왜 이 차이가 중요할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \([3,10]\)입니다.</span><br><span>2. \(40/3\)배였습니다.</span><br><span>3. \(10/3\)배입니다.</span><br><span>4. 아니요. 두 성분의 비율이 달라졌습니다.</span><br><span>5. 실제로 이동하는 방향이 원래의 음의 Gradient 방향에서 벗어날 수 있습니다.</span></div>

## 13-13. Gradient Norm Clipping

이번에는 두 성분을 <strong>같은 비율로</strong> 줄여 보겠습니다. Gradient 벡터 $$g$$의 길이를 $$\lVert g\rVert_2=\sqrt{\sum_i g_i^2}$$로 구하고, 허용할 최대 길이를 $$c>0$$으로 정합니다.

$$
g_{\mathrm{clip}}=
\begin{cases}
g & \lVert g\rVert_2\leq c\\
\dfrac{c}{\lVert g\rVert_2}g & \lVert g\rVert_2>c
\end{cases}
$$

두 방식을 같은 벡터 $$[6,8]$$로 비교해 보겠습니다. 왼쪽은 각 성분의 절댓값을 5로, 오른쪽은 벡터의 길이를 5로 제한했습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="동일한 벡터 (6, 8)을 성분별로 제한하면 (5, 5), 길이로 제한하면 (3, 4)가 됩니다." width="660" height="290" viewBox="0 0 660 290" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>동일한 벡터 (6, 8)을 성분별로 제한하면 (5, 5), 길이로 제한하면 (3, 4)가 됩니다.</title>
<rect width="660" height="290" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="165" y="25.44" fill="#1b4c82" font-size="16" font-weight="600">Value Clipping</text>
<path d="M44 44V241h246" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="44" y="38.42" fill="#152b40" font-size="13" font-weight="500">g₂</text>
<text x="301" y="246.42" fill="#152b40" font-size="13" font-weight="500">g₁</text>
<path d="M44 241L179 61M177.36 69.85L179 61L170.96 65.05" fill="none" stroke="#2769aa" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.8"/>
<text x="219" y="62.10" fill="#2769aa" font-size="15" font-weight="500">(6, 8)</text>
<path d="M44 128.5h112.5V241" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2" stroke-dasharray="4 4"/>
<path d="M44 241L156.5 128.5M153.62 137.03L156.5 128.5L147.97 131.38" fill="none" stroke="#b84f32" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.8"/>
<text x="205" y="134.10" fill="#b84f32" font-size="15" font-weight="500">(5, 5)</text>
<text x="164" y="272.76" fill="#152b40" font-size="14" font-weight="500">성분별 상한 5</text>
<text x="494" y="25.44" fill="#1b4c82" font-size="16" font-weight="600">Norm Clipping</text>
<path d="M373 44V241h246" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<text x="373" y="38.42" fill="#152b40" font-size="13" font-weight="500">g₂</text>
<text x="630" y="246.42" fill="#152b40" font-size="13" font-weight="500">g₁</text>
<path d="M373 241L508 61M506.36 69.85L508 61L499.96 65.05" fill="none" stroke="#2769aa" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.8"/>
<text x="548" y="62.10" fill="#2769aa" font-size="15" font-weight="500">(6, 8)</text>
<path d="M373 128.5A112.5 112.5 0 0 1 485.5 241" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2" stroke-dasharray="4 4"/>
<path d="M373 241L440.5 151M438.86 159.85L440.5 151L432.46 155.05" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="2.8"/>
<text x="489" y="162.10" fill="#487833" font-size="15" font-weight="500">(3, 4)</text>
<text x="493" y="272.76" fill="#152b40" font-size="14" font-weight="500">최대 길이 5</text>
</g>
</svg>
</div>

그림의 왼쪽에서는 성분별로 제한해서 방향이 달라집니다. 오른쪽에서는 원래 벡터와 같은 직선 위에서 길이만 줄어듭니다.

### 이해도 확인 131

$$g=[-6,8]$$, 최대 Norm은 5, 현재 Weight는 $$[2,3]$$, $$\alpha=0.1$$입니다.

1. 원래 Norm은 얼마인가요?
2. 어떤 비율을 곱해야 하나요?
3. Clipping 결과는 무엇인가요?
4. 새로운 Norm은 얼마인가요?
5. 업데이트 이후 Weight는 얼마인가요?
6. 최대 Norm이 20이라면 어떻게 될까요?
7. 이 방식으로 기울기 소실도 해결할 수 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(\sqrt{36+64}=10\)입니다.</span><br><span>2. \(5/10=0.5\)입니다.</span><br><span>3. \([-3,4]\)입니다.</span><br><span>4. \(\sqrt{9+16}=5\)입니다.</span><br><span>5. \([2,3]-0.1[-3,4]=[2.3,2.6]\)입니다.</span><br><span>6. 기존 Norm이 10이므로 그대로 둡니다.</span><br><span>7. 아니요. 작은 기울기를 키우는 연산은 없습니다.</span></div>

## 13-14. Global Gradient Norm Clipping

실제 신경망에는 여러 개의 Weight 행렬과 Bias 벡터가 존재합니다. 층마다 같은 한도를 적용하면 모든 층의 Gradient가 같은 비율로 줄어들까요?

전체 파라미터의 Gradient를 한 벡터로 이어 붙였다고 생각해 보겠습니다. 각 층의 Norm이 $$n_1,n_2$$이면 전체 Norm은 $$\sqrt{n_1^2+n_2^2}$$입니다.

### 이해도 확인 132

| Layer | Weight의 Gradient | Bias의 Gradient |
|---|---|---|
| 1 | $$[6,8]$$ | $$[0]$$ |
| 2 | $$[0,24]$$ | $$[0]$$ |

최대 Norm은 13입니다.

1. Layer 1의 Norm은 얼마인가요?
2. Layer 2의 Norm은 얼마인가요?
3. Global Norm은 얼마인가요?
4. 모든 Gradient에 곱할 값은 얼마인가요?
5. 두 Weight의 Gradient는 각각 어떻게 되나요?
6. 각 층을 따로 제한했다면 결과는 어떻게 되나요?
7. 모든 파라미터를 합친 Gradient의 방향을 유지하는 방법은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(10\)입니다.</span><br><span>2. \(24\)입니다.</span><br><span>3. \(\sqrt{10^2+24^2}=26\)입니다.</span><br><span>4. \(13/26=0.5\)입니다.</span><br><span>5. \([3,4]\)와 \([0,12]\)입니다. Bias의 Gradient는 둘 다 0입니다.</span><br><span>6. 첫 층은 \([6,8]\) 그대로이고 두 번째 층은 \([0,13]\)입니다.</span><br><span>7. Global Gradient Norm Clipping입니다.</span></div>

두 층을 각각 제한한 경우 전체 Norm은 $$\sqrt{10^2+13^2}\approx16.4$$입니다. 각 층이 기준을 만족해도 전체 Norm은 13을 넘을 수 있습니다.

## 13-15. Weight Initialization

Gradient가 지나치게 크면 Clipping으로 제한할 수 있습니다. 그렇다면 처음부터 모든 Weight를 아주 작게 설정하거나, 아예 0으로 두면 어떨까요?

하나의 입력을 두 뉴런이 같은 방식으로 처리하는 신경망을 생각해 보겠습니다. 이번에는 활성화 함수와 Bias를 생략하겠습니다.

$$
h_1=w_1x,\qquad h_2=w_2x,\qquad
\hat y=v_1h_1+v_2h_2,\qquad L=\frac12(y-\hat y)^2
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 은닉 뉴런이 같은 입력을 받고 출력에 각자 기여합니다." width="660" height="194" viewBox="0 0 660 194" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 은닉 뉴런이 같은 입력을 받고 출력에 각자 기여합니다.</title>
<rect width="660" height="194" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="18" y="67" width="106" height="58" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="71" y="101.10" fill="#152b40" font-size="15" font-weight="600">입력 x</text>
<path d="M124 86H152Q159 86 159 79V50Q159 43 166 43L194 43" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M189 39L194 43L189 47" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="197" y="16" width="134" height="54" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="264" y="48.10" fill="#1b4c82" font-size="15" font-weight="600">h₁ = w₁x</text>
<path d="M331 43H400Q407 43 407 50V78Q407 85 414 85L483 85" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M478 81L483 85L478 89" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="389" y="32.76" fill="#1b4c82" font-size="14" font-weight="500">× v₁</text>
<path d="M124 106H152Q159 106 159 113V142Q159 149 166 149L194 149" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M189 145L194 149L189 153" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="197" y="122" width="134" height="54" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="264" y="154.10" fill="#1b4c82" font-size="15" font-weight="600">h₂ = w₂x</text>
<path d="M331 149H400Q407 149 407 142V114Q407 107 414 107L483 107" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M478 103L483 107L478 111" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="389" y="138.76" fill="#1b4c82" font-size="14" font-weight="500">× v₂</text>
<rect x="486" y="64" width="154" height="64" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="563" y="91.10" fill="#152b40" font-size="15" font-weight="600">합산</text>
<text x="563" y="111.10" fill="#152b40" font-size="15" font-weight="450">ŷ = v₁h₁ + v₂h₂</text>
</g>
</svg>
</div>

두 뉴런의 역할을 구분하기 위해 $$w_1,w_2$$는 입력 쪽, $$v_1,v_2$$는 출력 쪽의 Weight로 두었습니다.

### 이해도 확인 133

$$x=2$$, $$y=10$$이고 $$w_1=w_2=v_1=v_2=1$$입니다. 학습률은 0.01입니다. 순전파하면 $$h_1=h_2=2$$, $$\hat y=4$$입니다.

1. $$g_{\hat y}$$는 얼마인가요?
2. $$g_{v_1}$$과 $$g_{v_2}$$는 각각 얼마인가요?
3. $$g_{h_1}$$과 $$g_{h_2}$$는 각각 얼마인가요?
4. $$g_{w_1}$$과 $$g_{w_2}$$는 각각 얼마인가요?
5. $$w_1$$과 $$w_2$$의 새로운 값은 얼마인가요?
6. 두 뉴런의 출력은 다음 순전파에서 서로 달라질까요?
7. 같은 조건에서 이 계산을 반복하면 두 뉴런이 서로 다른 특징을 학습할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(4-10=-6\)입니다.</span><br><span>2. 둘 다 \(-6\times2=-12\)입니다.</span><br><span>3. 둘 다 \(-6\times1=-6\)입니다.</span><br><span>4. 둘 다 \(-6\times2=-12\)입니다.</span><br><span>5. 둘 다 \(1-0.01(-12)=1.12\)입니다.</span><br><span>6. 아니요. 같은 입력에 같은 Weight를 곱합니다.</span><br><span>7. 아니요. 두 경로의 대칭이 유지됩니다.</span></div>

모든 Weight를 0으로 두면 상황이 더 분명해집니다. 처음부터 $$h_1=h_2=0$$이므로 출력 쪽 Weight에 대한 Gradient가 0입니다. $$v_1=v_2=0$$이므로 입력 쪽으로 전달되는 Gradient도 0입니다. 목표값이 10인데도 이 구조에서는 학습이 시작되지 않습니다.

## 13-16. Symmetry Breaking (대칭성 깨기)

두 뉴런의 입력 쪽 Weight가 같더라도 출력 쪽 Weight가 다르면 어떻게 될까요? 순전파에서 $$h_1=h_2$$인 상태에서도 역전파 결과가 달라지는지 확인해 보겠습니다.

### 이해도 확인 134

$$x=2$$, $$w_1=w_2=1$$, $$v_1=1$$, $$v_2=2$$, $$y=10$$, $$\alpha=0.01$$입니다.

1. 예측값은 얼마인가요?
2. $$g_{\hat y}$$는 얼마인가요?
3. $$g_{h_1}$$과 $$g_{h_2}$$는 각각 얼마인가요?
4. $$g_{w_1}$$과 $$g_{w_2}$$는 각각 얼마인가요?
5. 새로운 $$w_1,w_2$$는 얼마인가요?
6. 두 뉴런은 같은 입력에 대해 이제 같은 값을 출력하나요?
7. 모든 파라미터의 초기값이 서로 달라야만 대칭성이 깨질까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(1\times2+2\times2=6\)입니다.</span><br><span>2. \(6-10=-4\)입니다.</span><br><span>3. \(-4\times1=-4\)와 \(-4\times2=-8\)입니다.</span><br><span>4. \(-8\)과 \(-16\)입니다.</span><br><span>5. \(1.08\)과 \(1.16\)입니다.</span><br><span>6. 아니요. \(x=2\)이면 각각 2.16과 2.32입니다.</span><br><span>7. 아닙니다. 이 예제에서는 서로 다른 출력 쪽 Weight만으로도 두 뉴런에 다른 Gradient가 전달됐습니다.</span></div>

그래서 Weight는 무작위로 초기화하면서 Bias는 모두 0으로 두는 구성도 가능합니다. 이제 무작위로 뽑는 값의 크기를 결정해 보겠습니다.

## 13-17. Weight 초기값의 크기

입력이 $$n$$개인 뉴런의 가중합은 $$z=w_1x_1+\cdots+w_nx_n$$입니다. 각 항의 평균이 0이라고 해서 합의 크기도 항상 작을까요?

예를 들어 동전을 던져 $$+1$$ 또는 $$-1$$을 더한다고 생각해 보겠습니다. 네 번 더한 경우와 256번 더한 경우 모두 평균은 0이지만, 256번 더한 결과가 더 넓게 퍼집니다.

계산을 위해 각 Weight가 서로 독립이고 평균이 0이며 입력과도 독립이라고 가정하겠습니다. 각 입력 성분은 평균이 0, 분산이 1이고 Bias는 0입니다.

$$
\begin{aligned}
\operatorname{Var}(w_ix_i)&=\mathbb E[w_i^2]\mathbb E[x_i^2]=\operatorname{Var}(w_i)\\
\operatorname{Var}(z)&=\sum_{i=1}^n\operatorname{Var}(w_ix_i)
=n\operatorname{Var}(w)
\end{aligned}
$$

입력 성분이 256개일 때 각 Weight의 분산까지 1이면 출력 분산은 256입니다. 표준편차는 $$\sqrt{256}=16$$입니다.

### 이해도 확인 135

출력 분산을 1로 유지하고 싶습니다.

1. 입력이 $$n$$개라면 각 Weight의 분산을 얼마로 정해야 할까요?
2. 표준편차는 얼마인가요?
3. 입력이 4개라면 분산과 표준편차는 각각 얼마인가요?
4. 입력이 256개라면 각각 얼마인가요?
5. 정규분포에서 값을 뽑는 함수가 표준편차를 받는다면 256개 입력에서 어떤 숫자를 전달해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(n\operatorname{Var}(w)=1\)이므로 \(1/n\)입니다.</span><br><span>2. \(1/\sqrt n\)입니다.</span><br><span>3. \(1/4\)과 \(1/2\)입니다.</span><br><span>4. \(1/256\)과 \(1/16\)입니다.</span><br><span>5. \(1/16=0.0625\)를 전달합니다. \(1/256\)은 분산입니다.</span></div>

## 13-18. Fan-in과 Fan-out

한 뉴런에 들어오는 연결 수를 <strong>Fan-in</strong>, 한 뉴런에서 다음 층으로 나가는 연결 수를 <strong>Fan-out</strong>이라고 합니다. Chapter 11처럼 $$Y=XW$$로 쓰면 $$W$$의 행 수가 Fan-in이고 열 수가 Fan-out입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="완전연결층의 각 출력은 입력 4개를 받고 각 입력은 출력 3개로 연결됩니다." width="660" height="246" viewBox="0 0 660 246" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>완전연결층의 각 출력은 입력 4개를 받고 각 입력은 출력 3개로 연결됩니다.</title>
<rect width="660" height="246" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<path d="M171 32L468 49.5H480M475 46.5L480 49.5L475 52.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 38L468 99.5H480M475 96.5L480 99.5L475 102.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 44L468 149.5H480M475 146.5L480 149.5L475 152.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 80L468 56.5H480M475 53.5L480 56.5L475 59.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 86L468 106.5H480M475 103.5L480 106.5L475 109.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 92L468 156.5H480M475 153.5L480 156.5L475 159.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 128L468 63.5H480M475 60.5L480 63.5L475 66.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 134L468 113.5H480M475 110.5L480 113.5L475 116.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 140L468 163.5H480M475 160.5L480 163.5L475 166.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 176L468 70.5H480M475 67.5L480 70.5L475 73.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 182L468 120.5H480M475 117.5L480 120.5L475 123.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<path d="M171 188L468 170.5H480M475 167.5L480 170.5L475 173.5" fill="none" stroke="#94acc1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.15"/>
<rect x="103" y="20" width="68" height="36" rx="12.6" fill="#d1e2f2" stroke="#5889ba"/>
<text x="137" y="43.10" fill="#152b40" font-size="15" font-weight="600">x₁</text>
<rect x="103" y="68" width="68" height="36" rx="12.6" fill="#d1e2f2" stroke="#5889ba"/>
<text x="137" y="91.10" fill="#152b40" font-size="15" font-weight="600">x₂</text>
<rect x="103" y="116" width="68" height="36" rx="12.6" fill="#d1e2f2" stroke="#5889ba"/>
<text x="137" y="139.10" fill="#152b40" font-size="15" font-weight="600">x₃</text>
<rect x="103" y="164" width="68" height="36" rx="12.6" fill="#d1e2f2" stroke="#5889ba"/>
<text x="137" y="187.10" fill="#152b40" font-size="15" font-weight="600">x₄</text>
<rect x="483" y="41" width="74" height="38" rx="13.299999999999999" fill="#dfead8" stroke="#618349"/>
<text x="520" y="65.10" fill="#152b40" font-size="15" font-weight="600">y₁</text>
<rect x="483" y="91" width="74" height="38" rx="13.299999999999999" fill="#dfead8" stroke="#618349"/>
<text x="520" y="115.10" fill="#152b40" font-size="15" font-weight="600">y₂</text>
<rect x="483" y="141" width="74" height="38" rx="13.299999999999999" fill="#dfead8" stroke="#618349"/>
<text x="520" y="165.10" fill="#152b40" font-size="15" font-weight="600">y₃</text>
<text x="152" y="229.44" fill="#2769aa" font-size="16" font-weight="600">Fan-in = 4</text>
<text x="501" y="229.44" fill="#487833" font-size="16" font-weight="600">Fan-out = 3</text>
<text x="330" y="229.10" fill="#152b40" font-size="15" font-weight="500">W (4 × 3)</text>
</g>
</svg>
</div>

순전파에서는 출력 한 개를 계산할 때 입력 성분을 모두 더합니다. 역전파에서는 입력 한 개에 대한 Gradient를 계산할 때 그 입력이 연결된 출력들의 기여를 모두 더합니다. 따라서 두 방향에서 더하는 항의 개수는 서로 다를 수 있습니다.

### 이해도 확인 136

로봇의 관측값 60개를 받아 두 은닉층을 거친 뒤 MPPI에 전달할 행동 6개를 출력합니다. 은닉층의 뉴런 수는 각각 256개와 128개입니다.

1. 첫 번째 층의 Fan-in과 Fan-out은 각각 얼마인가요?
2. 두 번째 층은 어떻게 되나요?
3. 출력층은 어떻게 되나요?
4. $$1/\mathrm{Fan\text{-}in}$$으로 초기화한 각 Weight의 분산은 얼마인가요?
5. 어느 층의 초기 분산이 가장 큰가요?
6. 선형층에서 역전파되는 Gradient의 분산을 유지하려면 어느 쪽 연결 수를 고려해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 60과 256입니다.</span><br><span>2. 256과 128입니다.</span><br><span>3. 128과 6입니다.</span><br><span>4. \(1/60\), \(1/256\), \(1/128\)입니다.</span><br><span>5. Fan-in이 가장 작은 첫 번째 층입니다.</span><br><span>6. Fan-out입니다. 입력 하나로 되돌아오는 경로의 수입니다.</span></div>

## 13-19. Xavier Initialization

입력이 64개이고 출력이 192개인 선형층을 생각해 보겠습니다. 단순화한 독립성 가정에서 순전파 쪽은 분산 $$1/64$$를, 역전파 쪽은 $$1/192$$를 원합니다.

Xavier 초기화에서는 두 연결 수의 평균을 구한 뒤 그 역수를 사용합니다. 여기서는 Gain을 1로 두겠습니다.

$$
\operatorname{Var}(w)=\frac{1}{(n_{\mathrm{in}}+n_{\mathrm{out}})/2}
=\frac{2}{n_{\mathrm{in}}+n_{\mathrm{out}}}
$$

두 분산을 구한 뒤 평균하는 것과는 계산 순서가 다릅니다.

### 이해도 확인 137

1. $$64\rightarrow192$$ 층의 Xavier 분산은 얼마인가요?
2. 표준편차는 얼마인가요?
3. $$192\rightarrow64$$로 뒤집으면 분산이 바뀌나요?
4. $$128\rightarrow128$$에서는 Fan-in만 고려한 방식과 어떤 차이가 있나요?
5. 이 공식을 그대로 ReLU에 적용하면 무엇이 빠지나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2/(64+192)=1/128\)입니다.</span><br><span>2. \(1/\sqrt{128}\approx0.0884\)입니다.</span><br><span>3. 아니요. 분모의 합이 같습니다.</span><br><span>4. 두 방식 모두 분산이 \(1/128\)입니다.</span><br><span>5. 음수 구간의 출력이 0이 되면서 신호의 제곱 평균이 줄어드는 효과를 보정하지 않습니다.</span></div>

## 13-20. He Initialization

ReLU에 들어갈 값이 $$[-2,-1,1,2]$$라면 통과한 결과는 $$[0,0,1,2]$$입니다.

| 구분 | 평균 | 제곱의 평균 | 분산 |
|---|---:|---:|---:|
| ReLU 적용 전 | 0 | 2.5 | 2.5 |
| ReLU 적용 후 | 0.75 | 1.25 | 0.6875 |

정확히 절반이 된 것은 <strong>제곱의 평균</strong>입니다. ReLU 출력은 평균이 0이 아니므로 분산과 제곱의 평균을 구분해야 합니다.

ReLU에 들어가는 값의 분포가 0을 중심으로 대칭이라면 $$\mathbb E[\operatorname{ReLU}(z)^2]=\frac12\mathbb E[z^2]$$입니다. 이 효과를 보정하기 위해 순전파 기준의 He 초기화에서는 Weight 분산을 $$2/n_{\mathrm{in}}$$으로 정합니다.

### 이해도 확인 138

| Layer | 입력 → 출력 | 활성화 함수 | 초기화 |
|---|---|---|---|
| 1 | 60 → 256 | ReLU | He |
| 2 | 256 → 128 | ReLU | He |
| 3 | 128 → 6 | Tanh | Xavier, Gain 1 |

1. 첫 번째 층의 분산은 얼마인가요?
2. 두 번째 층의 분산은 얼마인가요?
3. 두 번째 층의 표준편차는 얼마인가요?
4. 출력층의 분산은 얼마인가요?
5. He의 표준편차는 $$1/\sqrt{n_{\mathrm{in}}}$$의 몇 배인가요?
6. 같은 폭의 ReLU 층에서 분산 $$1/n_{\mathrm{in}}$$을 계속 사용하면 앞의 가정에서 제곱 평균은 어떻게 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2/60=1/30\)입니다.</span><br><span>2. \(2/256=1/128\)입니다.</span><br><span>3. \(1/\sqrt{128}\)입니다.</span><br><span>4. \(2/(128+6)=1/67\)입니다.</span><br><span>5. \(\sqrt2\)배입니다.</span><br><span>6. 한 층을 통과할 때마다 대략 절반으로 줄어듭니다.</span></div>

## 13-21. Leaky ReLU의 He Initialization

Leaky ReLU는 음수 입력에 $$a$$를 곱합니다. 출력의 제곱을 계산하면 음수 쪽에 $$a^2$$이 곱해집니다. 양수와 음수의 기여를 더하면 다음과 같습니다.

$$
\begin{aligned}
\mathbb E[h^2]&=\frac{1+a^2}{2}\mathbb E[z^2]\\
\operatorname{Var}(w)&=\frac{2}{(1+a^2)n_{\mathrm{in}}}
\end{aligned}
$$

예를 들어 $$a=0.1$$이면 음수 쪽에서 원래 제곱 크기의 1%가 남습니다. 이때 Weight의 분산은 $$2/(1.01n_{\mathrm{in}})$$입니다.

### 이해도 확인 139

1. $$a=0$$이면 어떤 함수인가요?
2. 이때 초기화 분산은 어떻게 되나요?
3. $$a=1$$이면 출력은 입력과 어떤 관계인가요?
4. 이때 초기화 분산은 얼마인가요?
5. $$a$$가 0에서 1로 증가하면 초기화 분산은 어떻게 변하나요?
6. 왜 그런가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 일반 ReLU입니다.</span><br><span>2. \(2/n_{\mathrm{in}}\)입니다.</span><br><span>3. 부호에 관계없이 입력이 그대로 출력됩니다.</span><br><span>4. \(1/n_{\mathrm{in}}\)입니다.</span><br><span>5. 감소합니다.</span><br><span>6. 음수 영역에서 보존하는 제곱 크기가 늘어나므로 Weight로 보정할 양이 줄어듭니다.</span></div>

초기화 공식은 무작위로 뽑는 Weight의 분포를 정합니다. 학습이 진행되는 동안 각 층의 출력 분산이나 Gradient가 일정하게 유지된다는 보장은 없습니다.

## 13-22. 여러 경로에서 전달되는 Gradient

지금까지는 주로 한 뉴런의 출력이 다음 뉴런 하나로 전달되었습니다. 이번에는 하나의 은닉값 $$h$$를 두 출력이 함께 사용합니다.

$$
h=wx,\qquad y_1=v_1h,\qquad y_2=v_2h
$$

$$h$$를 조금 변경하면 $$y_1$$과 $$y_2$$가 동시에 바뀝니다. 한쪽 경로만 따라가면 다른 출력이 Loss에 미친 영향을 놓치게 됩니다.

$$
\frac{\partial L}{\partial h}
=\frac{\partial L}{\partial y_1}\frac{\partial y_1}{\partial h}
+\frac{\partial L}{\partial y_2}\frac{\partial y_2}{\partial h}
=g_{y_1}v_1+g_{y_2}v_2
$$

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 출력에서 h로 돌아오는 경로마다 기울기와 가중치를 곱해 합산합니다." width="660" height="222" viewBox="0 0 660 222" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 출력에서 h로 돌아오는 경로마다 기울기와 가중치를 곱해 합산합니다.</title>
<rect width="660" height="222" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="18" y="67" width="106" height="58" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="71" y="101.10" fill="#152b40" font-size="15" font-weight="600">은닉값 h</text>
<path d="M197 43H169Q162 43 162 50V79Q162 86 155 86L127 86" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M132 82L127 86L132 90" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="197" y="16" width="134" height="54" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="264" y="48.10" fill="#1b4c82" font-size="15" font-weight="600">y₁ = v₁h</text>
<path d="M472 43L334 43" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M339 39L334 43L339 47" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="472" y="16" width="168" height="54" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="556" y="38.10" fill="#152b40" font-size="15" font-weight="600">첫 번째 경로</text>
<text x="556" y="58.10" fill="#152b40" font-size="15" font-weight="450">∂L / ∂y₁</text>
<path d="M197 149H169Q162 149 162 142V113Q162 106 155 106L127 106" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M132 102L127 106L132 110" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="197" y="122" width="134" height="54" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="264" y="154.10" fill="#1b4c82" font-size="15" font-weight="600">y₂ = v₂h</text>
<path d="M472 149L334 149" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M339 145L334 149L339 153" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="472" y="122" width="168" height="54" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="556" y="144.10" fill="#152b40" font-size="15" font-weight="600">두 번째 경로</text>
<text x="556" y="164.10" fill="#152b40" font-size="15" font-weight="450">∂L / ∂y₂</text>
<text x="401" y="31.10" fill="#487833" font-size="15" font-weight="500">× v₁</text>
<text x="401" y="137.10" fill="#487833" font-size="15" font-weight="500">× v₂</text>
<text x="326" y="209.10" fill="#487833" font-size="15" font-weight="500">역전파   ·   h에 도착하는 두 기여를 더합니다.</text>
<path d="M550 188L102 188" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M107 184L102 188L107 192" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
</g>
</svg>
</div>

<strong>한 경로를 따라가면서 미분값을 곱하고, 같은 변수로 돌아오는 여러 경로의 기여를 더합니다.</strong>

### 이해도 확인 140

$$x=5$$, $$w=2$$, $$v_1=3$$, $$v_2=4$$입니다. 두 출력에서 각각 $$g_{y_1}=2$$, $$g_{y_2}=-1$$을 받았습니다.

1. $$h$$는 얼마인가요?
2. $$y_1,y_2$$는 얼마인가요?
3. 첫 번째 경로에서 $$h$$로 전달되는 값은 얼마인가요?
4. 두 번째 경로는 얼마인가요?
5. $$g_h$$는 얼마인가요?
6. $$g_w$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times5=10\)입니다.</span><br><span>2. \(30,40\)입니다.</span><br><span>3. \(2\times3=6\)입니다.</span><br><span>4. \(-1\times4=-4\)입니다.</span><br><span>5. \(6+(-4)=2\)입니다.</span><br><span>6. \(2\times5=10\)입니다.</span></div>

### 이해도 확인 141

$$x=3$$, $$w=2$$, $$v_1=4$$, $$v_2=5$$로 변경하겠습니다. $$g_{y_1}=3$$, $$g_{y_2}=-2$$입니다.

1. $$\partial y_1/\partial h$$는 얼마인가요?
2. $$\partial y_2/\partial h$$는 얼마인가요?
3. 첫 번째 경로의 기여는 얼마인가요?
4. 두 번째 경로의 기여는 얼마인가요?
5. $$g_h$$는 얼마인가요?
6. $$g_w$$는 얼마인가요?
7. $$g_x$$는 얼마인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(v_1=4\)입니다.</span><br><span>2. \(v_2=5\)입니다.</span><br><span>3. \(3\times4=12\)입니다.</span><br><span>4. \(-2\times5=-10\)입니다.</span><br><span>5. \(12-10=2\)입니다.</span><br><span>6. \(2\times3=6\)입니다.</span><br><span>7. \(2\times2=4\)입니다.</span></div>

두 출력의 Gradient부터 더하면 $$3-2=1$$입니다. 그런데 실제로 $$h$$에 전달되는 Gradient는 2입니다. 두 출력이 $$h$$의 변화에 반응하는 정도가 다르므로 각 경로의 Weight를 먼저 곱해야 합니다.

## 13-23. 행렬 형태의 역전파

입력 뉴런이 2개이고 출력 뉴런이 3개라면 여섯 개의 연결이 있습니다. 이해하기 쉽도록 Sample은 한 개만 사용하겠습니다.

$$
H=\begin{bmatrix}h_1&h_2\end{bmatrix},\qquad
W=\begin{bmatrix}1&2&3\\4&5&6\end{bmatrix},\qquad Y=HW
$$

$$W$$의 첫 번째 행은 $$h_1$$에서 출발한 세 연결이고, 두 번째 행은 $$h_2$$에서 출발한 세 연결입니다.

| 입력 | $$y_1$$로 | $$y_2$$로 | $$y_3$$로 |
|---|---:|---:|---:|
| $$h_1$$ | 1 | 2 | 3 |
| $$h_2$$ | 4 | 5 | 6 |

출력에 대한 Gradient를 $$G_Y=\partial L/\partial Y=[g_1,g_2,g_3]$$라고 하겠습니다. 앞으로 행렬의 Gradient는 원래 행렬과 같은 Shape으로 표시합니다.

$$
\begin{aligned}
g_{h_1}&=g_1\times1+g_2\times2+g_3\times3\\
g_{h_2}&=g_1\times4+g_2\times5+g_3\times6
\end{aligned}
$$

첫 번째 식은 $$G_Y$$와 $$W$$의 첫 번째 <strong>행</strong>을 곱해서 더했습니다. 그런데 행렬곱에서는 왼쪽의 행과 오른쪽의 <strong>열</strong>을 사용합니다. 그래서 $$W$$의 각 행을 열로 바꿔서 오른쪽에 놓습니다.

$$
G_H=G_YW^\top=
\begin{bmatrix}g_1&g_2&g_3\end{bmatrix}
\begin{bmatrix}1&4\\2&5\\3&6\end{bmatrix}
$$

### 이해도 확인 142

$$H=[1,2]$$이고 위의 $$W$$를 사용합니다. $$G_Y=[2,-1,3]$$입니다.

1. $$H$$와 $$W$$의 Shape은 무엇인가요?
2. $$Y$$의 Shape은 무엇인가요?
3. $$Y$$를 계산해 보세요.
4. $$W^\top$$의 Shape은 무엇인가요?
5. $$G_H$$의 Shape은 무엇인가요?
6. $$G_H$$를 계산해 보세요.
7. 출력이 3개이므로 이전 층으로 보내는 값도 Sample당 3개일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((1,2)\)와 \((2,3)\)입니다.</span><br><span>2. \((1,3)\)입니다.</span><br><span>3. \([1+8,2+10,3+12]=[9,12,15]\)입니다.</span><br><span>4. \((3,2)\)입니다.</span><br><span>5. \((1,3)\)과 \((3,2)\)를 곱하면 \((1,2)\)입니다.</span><br><span>6. \([2-2+9,8-5+18]=[9,21]\)입니다.</span><br><span>7. 아니요. 이전 층에서 받은 입력이 2개이므로 2개입니다.</span></div>

### 이해도 확인 143

Chapter 11의 첫 번째 층으로 돌아가 보겠습니다. $$Y=XW+b$$이고 $$X$$는 $$(64,60)$$, $$W$$는 $$(60,256)$$, $$b$$는 $$(1,256)$$입니다. 목표 행렬은 $$T$$이고 Batch Size는 $$N=64$$입니다.

$$
L=\frac1{2N}\sum_{i=1}^{N}\sum_{j=1}^{256}(Y_{ij}-T_{ij})^2
$$

Loss는 숫자 하나입니다. 그렇다면 $$G_Y$$도 숫자 하나일까요?

1. $$Y$$와 $$G_Y$$의 Shape은 각각 무엇인가요?
2. $$W^\top$$의 Shape은 무엇인가요?
3. $$G_X=G_YW^\top$$의 Shape은 무엇인가요?
4. $$G_W$$의 Shape은 무엇인가요?
5. $$G_b$$의 Shape은 무엇인가요?
6. 이전 층으로 Sample당 몇 개, Batch 전체에서 몇 개의 값을 전달하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 둘 다 \((64,256)\)입니다. 출력의 각 원소에 대한 편미분이 하나씩 존재합니다.</span><br><span>2. \((256,60)\)입니다.</span><br><span>3. \((64,60)\)입니다.</span><br><span>4. \(W\)와 같은 \((60,256)\)입니다.</span><br><span>5. \(b\)와 같은 \((1,256)\)입니다.</span><br><span>6. 한 행에 60개이며 전체로는 \(64\times60=3{,}840\)개입니다.</span></div>

여기서는 Sample 수로만 나누었으므로 $$G_Y=(Y-T)/N$$입니다. 모든 출력 원소에 대해 평균하는 Loss를 사용한다면 출력 성분 수로도 나누어야 합니다.

## 13-24. Weight 행렬의 Gradient

입력 쪽으로 전달할 값은 $$G_YW^\top$$로 구했습니다. 그렇다면 Weight를 업데이트할 때는 어떤 행렬을 사용해야 할까요?

$$Y=XW+b$$에서 $$w_{12}$$ 하나만 보겠습니다. 첫 번째 입력 성분이 두 번째 출력으로 가는 연결입니다. 이 Weight는 Batch의 모든 행에 공통으로 사용됩니다.

$$
\frac{\partial L}{\partial w_{12}}
=\sum_{i=1}^N X_{i1}\frac{\partial L}{\partial Y_{i2}}
$$

$$X$$의 첫 번째 열과 $$G_Y$$의 두 번째 열을 같은 Sample끼리 곱해서 더했습니다. 이번에는 왼쪽의 $$X$$를 전치해야 원하는 열이 행으로 바뀝니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Weight의 기울기는 Sample을 합산하고 입력 기울기는 출력 성분을 합산합니다." width="660" height="181" viewBox="0 0 660 181" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Weight의 기울기는 Sample을 합산하고 입력 기울기는 출력 성분을 합산합니다.</title>
<rect width="660" height="181" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="23" y="11.5" width="174" height="67" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="110" y="40.10" fill="#152b40" font-size="15" font-weight="600">Xᵀ</text>
<text x="110" y="60.10" fill="#152b40" font-size="15" font-weight="450">입력 수 × N</text>
<rect x="243" y="11.5" width="174" height="67" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="330" y="40.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂Y</text>
<text x="330" y="60.10" fill="#1b4c82" font-size="15" font-weight="450">N × 출력 수</text>
<rect x="463" y="11.5" width="174" height="67" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="550" y="40.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂W</text>
<text x="550" y="60.10" fill="#152b40" font-size="15" font-weight="450">입력 수 × 출력 수</text>
<text x="220" y="51.80" fill="#1b4c82" font-size="20" font-weight="500">×</text>
<text x="440" y="51.80" fill="#1b4c82" font-size="20" font-weight="500">=</text>
<rect x="23" y="101.5" width="174" height="67" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="110" y="130.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂Y</text>
<text x="110" y="150.10" fill="#1b4c82" font-size="15" font-weight="450">N × 출력 수</text>
<rect x="243" y="101.5" width="174" height="67" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="330" y="130.10" fill="#152b40" font-size="15" font-weight="600">Wᵀ</text>
<text x="330" y="150.10" fill="#152b40" font-size="15" font-weight="450">출력 수 × 입력 수</text>
<rect x="463" y="101.5" width="174" height="67" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="550" y="130.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂X</text>
<text x="550" y="150.10" fill="#152b40" font-size="15" font-weight="450">N × 입력 수</text>
<text x="220" y="141.80" fill="#1b4c82" font-size="20" font-weight="500">×</text>
<text x="440" y="141.80" fill="#1b4c82" font-size="20" font-weight="500">=</text>
</g>
</svg>
</div>

$$
G_W=X^\top G_Y,\qquad G_X=G_YW^\top
$$

| 구하려는 값 | 합산하는 대상 | 남는 두 축 |
|---|---|---|
| $$G_W$$ | 같은 Weight를 사용한 Sample | 입력 Feature, 출력 Feature |
| $$G_X$$ | 같은 입력에서 갈라진 출력 경로 | Sample, 입력 Feature |

### 이해도 확인 144

다음 행렬과 $$\alpha=0.01$$을 사용합니다. $$G_Y$$에는 Loss의 평균 처리가 이미 반영되어 있습니다.

$$
X=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix},\qquad
W=\begin{bmatrix}2&1\\3&4\end{bmatrix},\qquad
G_Y=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix}
$$

1. $$X^\top$$과 그 Shape을 구해 보세요.
2. $$G_W$$의 Shape은 무엇인가요?
3. $$G_W$$의 네 원소를 계산해 보세요.
4. $$W_{\mathrm{new}}$$는 얼마인가요?
5. Batch Size를 128로 바꾸면 $$G_W$$의 Shape도 달라지나요?
6. $$X$$와 $$G_Y$$를 알고 있을 때 $$G_W$$를 구하는 행렬곱에 기존 $$W$$가 직접 들어가나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(\begin{bmatrix}1&amp;3&amp;5\\2&amp;4&amp;6\end{bmatrix}\)이고 \((2,3)\)입니다.</span><br><span>2. \((2,3)\)과 \((3,2)\)를 곱해서 \((2,2)\)가 됩니다.</span><br><span>3. \(\begin{bmatrix}35&amp;44\\44&amp;56\end{bmatrix}\)입니다. 예를 들어 첫 행의 두 번째 값은 \(1\times2+3\times4+5\times6=44\)입니다.</span><br><span>4. \(W-0.01G_W=\begin{bmatrix}1.65&amp;0.56\\2.56&amp;3.44\end{bmatrix}\)입니다.</span><br><span>5. 아니요. \((2,128)\)과 \((128,2)\)를 곱해도 \((2,2)\)입니다.</span><br><span>6. 들어가지 않습니다. 다만 \(G_Y\)를 구하기 위한 순전파와 \(G_X\) 계산에는 기존 \(W\)가 사용됩니다.</span></div>

### 이해도 확인 145

이번에는 $$X$$가 $$(32,10)$$, $$W$$가 $$(10,128)$$, $$b$$가 $$(1,128)$$입니다.

1. $$Y=XW+b$$의 Shape은 무엇인가요?
2. $$X^\top$$의 Shape은 무엇인가요?
3. $$W^\top$$의 Shape은 무엇인가요?
4. $$G_Y$$의 Shape은 무엇인가요?
5. $$G_W$$를 구하는 두 행렬의 Shape과 결과는 무엇인가요?
6. $$G_X$$의 경우는 어떻게 되나요?
7. $$G_b$$는 어떤 Shape이어야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((32,128)\)입니다.</span><br><span>2. \((10,32)\)입니다.</span><br><span>3. \((128,10)\)입니다.</span><br><span>4. \((32,128)\)입니다.</span><br><span>5. \((10,32)\times(32,128)\rightarrow(10,128)\)입니다.</span><br><span>6. \((32,128)\times(128,10)\rightarrow(32,10)\)입니다.</span><br><span>7. \((1,128)\)입니다. Batch의 32개 행에 같은 Bias를 사용했습니다.</span></div>

## 13-25. Bias 행렬의 Gradient

뉴런 하나에 Sample 하나만 넣었을 때는 $$g_b=g_z$$였습니다. 그런데 145번에서 전달받은 $$G_Y$$에는 32개 행이 있고 Bias에는 한 행만 있습니다. 어느 행을 사용해야 할까요?

첫 번째 출력의 Bias $$b_1$$을 조금 증가시키면 모든 Sample의 첫 번째 출력이 똑같이 증가합니다. 32개 행에서 되돌아오는 기여를 모두 더해야 합니다.

$$
(G_b)_{1j}=\sum_{i=1}^{N}(G_Y)_{ij}
$$

### 이해도 확인 146

$$b=[1,2,3]$$, $$\alpha=0.1$$입니다. 아래의 $$G_Y$$를 전달받았습니다.

$$
G_Y=\begin{bmatrix}
1&2&3\\4&5&6\\-2&3&-4\\1&-2&5
\end{bmatrix}
$$

1. Batch Size와 출력 Feature 수는 얼마인가요?
2. $$G_b$$의 Shape은 무엇인가요?
3. $$G_b$$의 각 원소를 구해 보세요.
4. $$b_{\mathrm{new}}$$는 얼마인가요?
5. 첫 번째 행만 가져오면 무엇이 빠지나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. Sample 4개, 출력 Feature 3개입니다.</span><br><span>2. \((1,3)\)입니다.</span><br><span>3. \([1+4-2+1,\ 2+5+3-2,\ 3+6-4+5]=[4,8,10]\)입니다.</span><br><span>4. \([1,2,3]-0.1[4,8,10]=[0.6,1.2,2.0]\)입니다.</span><br><span>5. 나머지 세 Sample이 같은 Bias를 사용하면서 생긴 기여가 빠집니다.</span></div>

<strong>Batch의 평균 Loss를 사용했는데 왜 여기에서는 합을 구할까요?</strong> 평균을 미분하는 과정에서 이미 $$G_Y$$에 $$1/N$$이 들어갔기 때문입니다. 그 값을 다시 평균하면 $$1/N$$을 두 번 적용하게 됩니다.

## 13-26. 행렬 형태의 ReLU 역전파

앞에서는 $$Y=XW+b$$로 계산을 마쳤습니다. 이번에는 $$Z=XW+b$$ 다음에 $$H=\operatorname{ReLU}(Z)$$가 붙습니다.

다음 층에서 받는 값은 $$G_H$$입니다. $$G_W$$와 $$G_b$$를 구하기 전에 먼저 $$G_Z$$를 계산해야 합니다.

$$
G_Z=G_H\odot\mathbf{1}_{Z>0}
$$

$$\odot$$는 같은 위치에 있는 원소끼리 곱하는 연산입니다. $$Z$$가 양수인 위치에는 1, 나머지 위치에는 0을 놓습니다. 이처럼 어떤 위치를 통과시킬지 표시한 행렬을 Mask라고 합니다.

### 이해도 확인 147

$$
Z=\begin{bmatrix}3&-2&1\\-4&5&0\\2&-1&-3\end{bmatrix},\qquad
G_H=\begin{bmatrix}-2&3&4\\5&-6&7\\8&9&-1\end{bmatrix}
$$

1. 순전파 결과 $$H$$를 구해 보세요.
2. ReLU의 Mask는 어떻게 되나요?
3. $$G_Z$$를 계산해 보세요.
4. $$G_b$$는 얼마인가요?
5. 첫 번째 위치에서 음수인 $$-2$$는 왜 그대로 남았을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(\begin{bmatrix}3&amp;0&amp;1\\0&amp;5&amp;0\\2&amp;0&amp;0\end{bmatrix}\)입니다.</span><br><span>2. \(\begin{bmatrix}1&amp;0&amp;1\\0&amp;1&amp;0\\1&amp;0&amp;0\end{bmatrix}\)입니다. 이 예제에서 0의 미분값은 0으로 둡니다.</span><br><span>3. \(\begin{bmatrix}-2&amp;0&amp;4\\0&amp;-6&amp;0\\8&amp;0&amp;0\end{bmatrix}\)입니다.</span><br><span>4. \([6,-6,4]\)입니다.</span><br><span>5. 순전파에서 \(Z_{11}=3\)이었으므로 Mask가 1입니다. 통과 여부는 \(Z\)의 부호로 결정합니다.</span></div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="순전파 값이 양수인 네 위치의 기울기만 남습니다. 음의 기울기도 통과할 수 있습니다." width="660" height="188" viewBox="0 0 660 188" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>순전파 값이 양수인 네 위치의 기울기만 남습니다. 음의 기울기도 통과할 수 있습니다.</title>
<rect width="660" height="188" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="110" y="28.10" fill="#1b4c82" font-size="15" font-weight="600">전달받은 기울기</text>
<rect x="28.5" y="43.5" width="51" height="37" rx="12.95" fill="#d1e2f2" stroke="#5889ba"/>
<text x="54" y="67.10" fill="#152b40" font-size="15" font-weight="600">-2</text>
<rect x="84.5" y="43.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="110" y="67.10" fill="#1b4c82" font-size="15" font-weight="600">3</text>
<rect x="140.5" y="43.5" width="51" height="37" rx="12.95" fill="#d1e2f2" stroke="#5889ba"/>
<text x="166" y="67.10" fill="#152b40" font-size="15" font-weight="600">4</text>
<rect x="28.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="54" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">5</text>
<rect x="84.5" y="86.5" width="51" height="37" rx="12.95" fill="#d1e2f2" stroke="#5889ba"/>
<text x="110" y="110.10" fill="#152b40" font-size="15" font-weight="600">-6</text>
<rect x="140.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="166" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">7</text>
<rect x="28.5" y="129.5" width="51" height="37" rx="12.95" fill="#d1e2f2" stroke="#5889ba"/>
<text x="54" y="153.10" fill="#152b40" font-size="15" font-weight="600">8</text>
<rect x="84.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="110" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">9</text>
<rect x="140.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="166" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">-1</text>
<text x="220" y="111.80" fill="#1b4c82" font-size="20" font-weight="500">⊙</text>
<text x="330" y="28.10" fill="#1b4c82" font-size="15" font-weight="600">ReLU Mask</text>
<rect x="248.5" y="43.5" width="51" height="37" rx="12.95" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="274" y="67.10" fill="#1b4c82" font-size="15" font-weight="600">1</text>
<rect x="304.5" y="43.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="330" y="67.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="360.5" y="43.5" width="51" height="37" rx="12.95" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="386" y="67.10" fill="#1b4c82" font-size="15" font-weight="600">1</text>
<rect x="248.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="274" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="304.5" y="86.5" width="51" height="37" rx="12.95" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="330" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">1</text>
<rect x="360.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="386" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="248.5" y="129.5" width="51" height="37" rx="12.95" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="274" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">1</text>
<rect x="304.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="330" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="360.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="386" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<text x="440" y="111.80" fill="#1b4c82" font-size="20" font-weight="500">=</text>
<text x="550" y="28.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂Z</text>
<rect x="468.5" y="43.5" width="51" height="37" rx="12.95" fill="#dfead8" stroke="#618349"/>
<text x="494" y="67.10" fill="#152b40" font-size="15" font-weight="600">-2</text>
<rect x="524.5" y="43.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="550" y="67.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="580.5" y="43.5" width="51" height="37" rx="12.95" fill="#dfead8" stroke="#618349"/>
<text x="606" y="67.10" fill="#152b40" font-size="15" font-weight="600">4</text>
<rect x="468.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="494" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="524.5" y="86.5" width="51" height="37" rx="12.95" fill="#dfead8" stroke="#618349"/>
<text x="550" y="110.10" fill="#152b40" font-size="15" font-weight="600">-6</text>
<rect x="580.5" y="86.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="606" y="110.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="468.5" y="129.5" width="51" height="37" rx="12.95" fill="#dfead8" stroke="#618349"/>
<text x="494" y="153.10" fill="#152b40" font-size="15" font-weight="600">8</text>
<rect x="524.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="550" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
<rect x="580.5" y="129.5" width="51" height="37" rx="12.95" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="606" y="153.10" fill="#1b4c82" font-size="15" font-weight="600">0</text>
</g>
</svg>
</div>

$$G_H$$에 ReLU를 한 번 더 적용하면 $$-2$$와 $$-6$$이 사라집니다. 그러면 활성화된 뉴런에서 Weight를 증가시켜야 한다는 신호까지 잃을 수 있습니다.

### 이해도 확인 148

$$
Z=\begin{bmatrix}-2&3&4\\1&-5&2\end{bmatrix},\qquad
G_H=\begin{bmatrix}10&20&30\\40&50&60\end{bmatrix}
$$

1. Mask를 구해 보세요.
2. $$G_Z$$는 얼마인가요?
3. $$G_b$$는 얼마인가요?
4. $$G_W$$를 구할 때 $$X^\top$$에 곱하는 값은 무엇인가요?
5. ReLU의 역전파를 생략하면 어떤 문제가 생길까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(\begin{bmatrix}0&amp;1&amp;1\\1&amp;0&amp;1\end{bmatrix}\)입니다.</span><br><span>2. \(\begin{bmatrix}0&amp;20&amp;30\\40&amp;0&amp;60\end{bmatrix}\)입니다.</span><br><span>3. \([40,20,90]\)입니다.</span><br><span>4. \(G_Z\)입니다.</span><br><span>5. 차단되어야 할 10과 50이 더해져 \(G_b=[50,70,90]\)이 됩니다.</span></div>

### 이해도 확인 149

이번에는 Bias 한 개를 두 Sample이 공유합니다. $$Z=[-2,3]^\top$$, $$G_H=[10,-2]^\top$$, $$b=1$$, $$\alpha=0.1$$입니다.

1. $$G_Z$$는 무엇인가요?
2. Bias의 Gradient는 얼마인가요?
3. 올바르게 업데이트한 $$b$$는 얼마인가요?
4. Mask를 생략하면 Bias의 Gradient는 얼마가 되나요?
5. 그때 업데이트한 $$b$$는 얼마인가요?
6. 두 경우 모두 같은 방향으로 이동했나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \([0,-2]^\top\)입니다.</span><br><span>2. \(0+(-2)=-2\)입니다.</span><br><span>3. \(1-0.1(-2)=1.2\)입니다.</span><br><span>4. \(10-2=8\)입니다.</span><br><span>5. \(1-0.1\times8=0.2\)입니다.</span><br><span>6. 아니요. 정상적으로는 1에서 1.2로 증가하고, 생략하면 0.2로 감소합니다.</span></div>

## 13-27. 단일 Layer 역전파 종합 실습

이제 한 층에서 일어나는 연산을 처음부터 끝까지 계산해 보겠습니다. 순전파에서 $$X$$, $$W$$, $$Z$$를 기억해 두면 역전파에서 각각 언제 필요한지 확인할 수 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="ReLU를 거친 Gradient를 사용해 입력, Weight, Bias의 기울기를 각각 구합니다." width="660" height="288" viewBox="0 0 660 288" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>ReLU를 거친 Gradient를 사용해 입력, Weight, Bias의 기울기를 각각 구합니다.</title>
<rect width="660" height="288" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<path d="M169 42L247 42" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M242 38L247 42L242 46" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M410 42L488 42" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M483 38L488 42L483 46" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="19" y="14" width="150" height="56" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="94" y="47.10" fill="#152b40" font-size="15" font-weight="600">입력 X</text>
<rect x="250" y="14" width="160" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="330" y="47.10" fill="#1b4c82" font-size="15" font-weight="600">Z = XW + b</text>
<rect x="491" y="14" width="150" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="566" y="47.10" fill="#1b4c82" font-size="15" font-weight="600">H = ReLU(Z)</text>
<path d="M250 145L172 145" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M177 141L172 145L177 149" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M491 145L413 145" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M418 141L413 145L418 149" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="19" y="119" width="150" height="52" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="94" y="150.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂X</text>
<rect x="250" y="119" width="160" height="52" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="330" y="150.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂Z</text>
<rect x="491" y="119" width="150" height="52" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="566" y="150.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂H</text>
<path d="M566 70L566 116" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M562 111L566 116L570 111" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="449" y="132.42" fill="#487833" font-size="13" font-weight="500">Mask 적용</text>
<text x="215" y="132.42" fill="#487833" font-size="13" font-weight="500">× Wᵀ</text>
<path d="M315 171H263.5Q256.5 171 256.5 178V210Q256.5 217 249.5 217L198 217" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M203 213L198 217L203 221" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M345 171H396.5Q403.5 171 403.5 178V210Q403.5 217 410.5 217L462 217" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M457 213L462 217L457 221" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="102" y="220" width="192" height="54" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="198" y="242.26" fill="#152b40" font-size="14" font-weight="600">∂L / ∂W</text>
<text x="198" y="261.26" fill="#152b40" font-size="14" font-weight="450">왼쪽에 Xᵀ 곱하기</text>
<rect x="366" y="220" width="192" height="54" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="462" y="242.26" fill="#152b40" font-size="14" font-weight="600">∂L / ∂b</text>
<text x="462" y="261.26" fill="#152b40" font-size="14" font-weight="450">열별 합산</text>
</g>
</svg>
</div>

### 이해도 확인 150

$$
X=\begin{bmatrix}1&2\\3&1\end{bmatrix},\quad
W=\begin{bmatrix}2&-1\\-3&2\end{bmatrix},\quad b=\begin{bmatrix}1&0\end{bmatrix}
$$

$$Z=XW+b$$, $$H=\operatorname{ReLU}(Z)$$입니다. 다음 층에서 $$G_H=\begin{bmatrix}2&3\\4&-5\end{bmatrix}$$를 받았습니다. 학습률은 $$\alpha=0.1$$입니다.

1. $$Z$$를 계산해 보세요.
2. $$H$$는 무엇인가요?
3. ReLU의 Mask는 무엇인가요?
4. $$G_Z$$는 무엇인가요?
5. $$G_W$$는 무엇인가요?
6. $$G_b$$는 무엇인가요?
7. $$G_X$$는 무엇인가요?
8. 업데이트한 $$W$$는 무엇인가요?
9. 업데이트한 $$b$$는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(XW=\begin{bmatrix}-4&amp;3\\3&amp;-1\end{bmatrix}\)이므로 \(Z=\begin{bmatrix}-3&amp;3\\4&amp;-1\end{bmatrix}\)입니다.</span><br><span>2. \(\begin{bmatrix}0&amp;3\\4&amp;0\end{bmatrix}\)입니다.</span><br><span>3. \(\begin{bmatrix}0&amp;1\\1&amp;0\end{bmatrix}\)입니다.</span><br><span>4. \(\begin{bmatrix}0&amp;3\\4&amp;0\end{bmatrix}\)입니다.</span><br><span>5. \(X^\top G_Z=\begin{bmatrix}12&amp;3\\4&amp;6\end{bmatrix}\)입니다.</span><br><span>6. 열별로 더하면 \([4,3]\)입니다.</span><br><span>7. \(G_ZW^\top=\begin{bmatrix}-3&amp;6\\8&amp;-12\end{bmatrix}\)입니다.</span><br><span>8. \(\begin{bmatrix}0.8&amp;-1.3\\-3.4&amp;1.4\end{bmatrix}\)입니다.</span><br><span>9. \([0.6,-0.3]\)입니다.</span></div>

이 문제에서는 $$H$$와 $$G_Z$$가 우연히 같았습니다. 다음 층에서 전달한 값만 2배로 바꾸면 $$H$$는 그대로이고 $$G_Z$$만 2배로 바뀝니다. 순전파에서 저장할 값과 역전파에서 전달받을 값을 구분해야 하는 이유입니다.

## 13-28. 다층 신경망의 역전파

이제 모바일 로봇의 State Value Network로 돌아가겠습니다. 60차원 Observation을 64개 모아서 한 번에 입력합니다. 은닉층에는 뉴런 256개가 있고, 각 Sample에 대해 상태 가치 한 개를 출력합니다.

$$
\begin{aligned}
Z_1&=XW_1+b_1\\
H_1&=\operatorname{ReLU}(Z_1)\\
Y&=H_1W_2+b_2\\
L&=\frac{1}{2N}\sum_{i=1}^{N}(Y_{i1}-T_{i1})^2
\end{aligned}
$$

$$T$$는 이번 업데이트 동안 고정한 목표값입니다. 먼저 $$G_Y=(Y-T)/N$$을 구합니다. 그다음 출력층에서 $$W_2$$와 $$b_2$$를 위한 기울기, 은닉층으로 넘길 기울기를 각각 계산합니다.

$$
G_{W_2}=H_1^\top G_Y,\qquad G_{b_2}=\sum_i(G_Y)_{i,:},\qquad G_{H_1}=G_YW_2^\top
$$

이전 층에 도착했으므로 ReLU를 거쳐야 합니다. $$G_{Z_1}=G_{H_1}\odot\mathbf 1_{Z_1>0}$$을 구하고 나면 첫 번째 층에도 같은 식을 사용할 수 있습니다.

$$
G_{W_1}=X^\top G_{Z_1},\qquad G_{b_1}=\sum_i(G_{Z_1})_{i,:},\qquad G_X=G_{Z_1}W_1^\top
$$

Bias의 합은 한 행을 유지해서 표현하겠습니다.

### 이해도 확인 151

| 항목 | Shape |
|---|---|
| $$X$$ | $$(64,60)$$ |
| $$W_1$$ | $$(60,256)$$ |
| $$b_1$$ | $$(1,256)$$ |
| $$W_2$$ | $$(256,1)$$ |
| $$b_2$$ | $$(1,1)$$ |

1. $$Z_1$$의 Shape은 무엇인가요?
2. $$H_1$$은 어떻게 되나요?
3. $$Y$$는 어떻게 되나요?
4. $$G_Y$$는 어떻게 되나요?
5. $$G_{W_2}$$는 어떻게 되나요?
6. $$G_{H_1}$$은 어떻게 되나요?
7. $$G_{Z_1}$$은 어떻게 되나요?
8. $$G_{W_1}$$은 어떻게 되나요?
9. $$G_X$$는 어떻게 되나요?
10. 왜 이 예제의 출력층에는 ReLU나 Tanh를 붙이지 않았을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((64,256)\)입니다.</span><br><span>2. ReLU가 원소마다 적용되므로 \((64,256)\)입니다.</span><br><span>3. \((64,1)\)입니다.</span><br><span>4. 출력 원소 하나마다 기울기가 있으므로 \((64,1)\)입니다.</span><br><span>5. \((256,64)\times(64,1)\rightarrow(256,1)\)입니다.</span><br><span>6. \((64,1)\times(1,256)\rightarrow(64,256)\)입니다.</span><br><span>7. 같은 위치의 원소끼리 곱하므로 \((64,256)\)입니다.</span><br><span>8. \((60,64)\times(64,256)\rightarrow(60,256)\)입니다.</span><br><span>9. \((64,256)\times(256,60)\rightarrow(64,60)\)입니다.</span><br><span>10. 상태 가치는 음수가 될 수도 있고 1보다 클 수도 있습니다. 별도의 범위 제한을 가정하지 않아 선형 출력을 사용합니다.</span></div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="64개 Sample은 계속 유지되며 각 Sample의 기울기는 1개에서 256개, 다시 60개로 바뀝니다." width="660" height="210" viewBox="0 0 660 210" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>64개 Sample은 계속 유지되며 각 Sample의 기울기는 1개에서 256개, 다시 60개로 바뀝니다.</title>
<rect width="660" height="210" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<path d="M142 50L179 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M174 46L179 50L174 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M310 50L347 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M342 46L347 50L342 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M478 50L515 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M510 46L515 50L510 54" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="14" y="22" width="128" height="56" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="78" y="45.10" fill="#152b40" font-size="15" font-weight="600">X</text>
<text x="78" y="65.10" fill="#152b40" font-size="15" font-weight="450">(64, 60)</text>
<rect x="182" y="22" width="128" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="246" y="45.10" fill="#1b4c82" font-size="15" font-weight="600">Z₁</text>
<text x="246" y="65.10" fill="#1b4c82" font-size="15" font-weight="450">(64, 256)</text>
<rect x="350" y="22" width="128" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="414" y="45.10" fill="#1b4c82" font-size="15" font-weight="600">H₁</text>
<text x="414" y="65.10" fill="#1b4c82" font-size="15" font-weight="450">(64, 256)</text>
<rect x="518" y="22" width="128" height="56" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="582" y="45.10" fill="#152b40" font-size="15" font-weight="600">Y</text>
<text x="582" y="65.10" fill="#152b40" font-size="15" font-weight="450">(64, 1)</text>
<path d="M182 162L145 162" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M150 158L145 162L150 166" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M350 162L313 162" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M318 158L313 162L318 166" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M518 162L481 162" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M486 158L481 162L486 166" fill="none" stroke="#487833" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="14" y="134" width="128" height="56" rx="15" fill="#d1e2f2" stroke="#5889ba"/>
<text x="78" y="157.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂X</text>
<text x="78" y="177.10" fill="#152b40" font-size="15" font-weight="450">(64, 60)</text>
<rect x="182" y="134" width="128" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="246" y="157.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂Z₁</text>
<text x="246" y="177.10" fill="#1b4c82" font-size="15" font-weight="450">(64, 256)</text>
<rect x="350" y="134" width="128" height="56" rx="15" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="414" y="157.10" fill="#1b4c82" font-size="15" font-weight="600">∂L / ∂H₁</text>
<text x="414" y="177.10" fill="#1b4c82" font-size="15" font-weight="450">(64, 256)</text>
<rect x="518" y="134" width="128" height="56" rx="15" fill="#dfead8" stroke="#618349"/>
<text x="582" y="157.10" fill="#152b40" font-size="15" font-weight="600">∂L / ∂Y</text>
<text x="582" y="177.10" fill="#152b40" font-size="15" font-weight="450">(64, 1)</text>
<path d="M582 78L582 131" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M578 126L582 131L586 126" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="162" y="111.10" fill="#487833" font-size="15" font-weight="500">× W₁ᵀ</text>
<text x="330" y="111.10" fill="#487833" font-size="15" font-weight="500">ReLU Mask</text>
<text x="498" y="111.10" fill="#487833" font-size="15" font-weight="500">× W₂ᵀ</text>
</g>
</svg>
</div>

실제로 이 Critic의 파라미터를 업데이트할 때는 $$G_{W_1},G_{b_1},G_{W_2},G_{b_2}$$ 네 묶음이 필요합니다. 관측값 자체를 최적화할 목적이 없다면 $$G_X$$에서 더 거슬러 올라갈 필요가 없습니다.

---

## 보충. 전치행렬은 왜 한쪽에서는 앞에, 다른 쪽에서는 뒤에 올까?

$$G_W=X^\top G_Y$$와 $$G_X=G_YW^\top$$에서 행렬 크기를 맞추면 식을 기억할 수 있습니다. 그런데 $$X$$와 $$W$$가 모두 정사각행렬이면 크기만으로는 순서를 결정할 수 없습니다.

이 부분은 151번의 출력층부터 다시 살펴보겠습니다. 행렬 미분의 일반적인 표기법은 별도로 공부해도 됩니다. 여기서는 한 원소를 움직였을 때 영향을 받는 출력만 추적하겠습니다.

### 이해도 확인 151-1

$$Y=H_1W_2+b_2$$입니다. 하나의 상태 가치를 출력했는데 역전파에서 어떻게 다시 256개의 값이 생길까요?

1. $$W_2^\top$$의 Shape은 무엇인가요?
2. $$G_Y$$의 Shape은 무엇인가요?
3. $$G_YW_2^\top$$의 Shape은 무엇인가요?
4. $$H_1$$의 Shape과 같은가요?
5. $$G_{b_2}$$의 Shape은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((1,256)\)입니다.</span><br><span>2. \((64,1)\)입니다.</span><br><span>3. \((64,256)\)입니다. 각 Sample의 기울기 하나에 서로 다른 Weight 256개를 곱합니다.</span><br><span>4. 네. 은닉층의 각 원소에 대응하는 기울기가 한 개씩 있습니다.</span><br><span>5. 64개 Sample이 하나의 Bias를 사용하므로 \((1,1)\)입니다.</span></div>

### 이해도 확인 151-2

Sample을 3개로, Feature를 2개로 줄이겠습니다.

$$
X=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix},\qquad
W=\begin{bmatrix}w_1\\w_2\end{bmatrix},\qquad Y=XW
$$

1. $$y_1,y_2,y_3$$을 각각 전개해 보세요.
2. 세 출력을 각각 $$w_1$$에 대해 미분하면 어떤 값이 나오나요?
3. $$w_2$$에 대해 미분하면 어떻게 되나요?
4. Weight 하나당 한 행씩 놓으면 어떤 행렬이 되나요?
5. 이 행렬은 $$X$$와 어떤 관계인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(y_1=w_1+2w_2\), \(y_2=3w_1+4w_2\), \(y_3=5w_1+6w_2\)입니다.</span><br><span>2. \(1,3,5\)입니다.</span><br><span>3. \(2,4,6\)입니다.</span><br><span>4. \(\begin{bmatrix}1&amp;3&amp;5\\2&amp;4&amp;6\end{bmatrix}\)입니다.</span><br><span>5. \(X^\top\)입니다. 같은 Weight가 사용된 Sample을 한 행에 모았습니다.</span></div>

### 이해도 확인 151-3

이번에는 여러 출력의 미분을 표로 정리하겠습니다. $$J_{Y,W}$$는 행에 출력, 열에 입력 변수를 놓은 Jacobian입니다. 즉 $$(J_{Y,W})_{ij}=\partial y_i/\partial w_j$$입니다.

$$
J_{L,Y}=\begin{bmatrix}2&3&4\end{bmatrix},\qquad
J_{Y,W}=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix}
$$

1. $$J_{L,W}=J_{L,Y}J_{Y,W}$$를 구해 보세요.
2. $$J_{L,W}$$의 Shape은 무엇인가요?
3. 실제 $$W$$의 Shape은 무엇인가요?
4. $$W$$와 같은 Shape으로 기울기를 나타내려면 어떻게 해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \([2+9+20,4+12+24]=[31,40]\)입니다.</span><br><span>2. \((1,2)\)입니다.</span><br><span>3. 두 Weight를 세로로 놓았으므로 \((2,1)\)입니다.</span><br><span>4. \(G_W=J_{L,W}^\top=[31,40]^\top\)로 둡니다.</span></div>

### 이해도 확인 151-4

151번으로 돌아가겠습니다. $$H_1$$은 $$(64,256)$$, $$W_2$$는 $$(256,1)$$, $$Y$$는 $$(64,1)$$이고 $$L$$은 스칼라입니다. 여기서 $$W_2$$의 각 원소는 64개 출력 모두에 영향을 줍니다.

1. $$J_{L,Y}$$의 Shape은 무엇인가요?
2. $$J_{Y,W_2}$$의 Shape은 무엇인가요?
3. 두 Jacobian의 곱인 $$J_{L,W_2}$$의 Shape은 무엇인가요?
4. $$W_2$$와 같은 형태로 나타낸 $$G_{W_2}$$의 Shape은 무엇인가요?
5. $$(J_{L,Y}J_{Y,W_2})^\top$$을 전개해 보세요.
6. 이를 순전파 값과 전달받은 Gradient로 표현하면 어떻게 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((1,64)\)입니다.</span><br><span>2. \((64,256)\)이고 그 값은 \(H_1\)입니다.</span><br><span>3. \((1,256)\)입니다.</span><br><span>4. \((256,1)\)입니다.</span><br><span>5. \(J_{Y,W_2}^\top J_{L,Y}^\top\)입니다. 행렬곱을 전치하면 순서가 뒤집힙니다.</span><br><span>6. \(G_{W_2}=H_1^\top G_Y\)입니다.</span></div>

### 이해도 확인 151-5

이번에는 입력이 행벡터입니다. $$X=[x_1,x_2]$$, $$Y=XW$$입니다.

$$
W=\begin{bmatrix}1&2&3\\4&5&6\end{bmatrix},\qquad
J_{L,Y}=\begin{bmatrix}2&3&4\end{bmatrix}
$$

1. $$J_{Y,X}$$의 Shape은 무엇인가요?
2. $$J_{L,X}$$를 구해 보세요.
3. 계산 결과의 Shape은 무엇인가요?
4. 원래 $$X$$의 Shape은 무엇인가요?
5. $$X$$와 모양을 맞추기 위해 마지막에 다시 전치해야 하나요?
6. 왜 $$W^\top$$가 오른쪽에 놓이나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 출력 3개를 행에, 입력 2개를 열에 놓으므로 \((3,2)\)입니다.</span><br><span>2. \([2,3,4]W^\top=[2+6+12,8+15+24]=[20,47]\)입니다.</span><br><span>3. \((1,2)\)입니다.</span><br><span>4. \((1,2)\)입니다.</span><br><span>5. 아니요. 여기서는 행벡터 그대로 사용합니다.</span><br><span>6. \(J_{Y,X}=W^\top\)이고 연쇄법칙을 적용하면 \(J_{L,X}=J_{L,Y}J_{Y,X}\)이기 때문입니다.</span></div>

### 이해도 확인 151-6

행벡터 입력과 열벡터 Weight의 차이를 정리해 보겠습니다. 이 문제에서는 앞에서 정한 Jacobian 표기법을 유지합니다.

1. 행벡터 $$X$$에 대해 $$Y=XW$$의 Jacobian은 무엇인가요?
2. $$J_{L,X}$$를 얻은 뒤 원래 행벡터와 맞추기 위한 전치가 필요한가요?
3. 이때 마지막 전치 때문에 행렬곱의 순서가 한 번 더 바뀌나요?
4. 열벡터 $$W$$의 경우에는 왜 $$J_{L,W}$$를 전치했나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(J_{Y,X}=W^\top\)입니다.</span><br><span>2. 아니요.</span><br><span>3. 아니요. \(G_YW^\top\)로 계산을 마칩니다.</span><br><span>4. 기울기를 업데이트할 대상인 \(W\)와 같은 형태로 놓기 위해서입니다.</span></div>

### 이해도 확인 151-7

Weight가 두 열을 가진 행렬이라면 출력의 첫 번째 열은 $$W$$의 첫 번째 열을, 두 번째 열은 $$W$$의 두 번째 열을 사용합니다. 두 열을 각각 계산해 보겠습니다.

$$
X=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix},\qquad
G_Y=\begin{bmatrix}1&2\\3&4\\5&6\end{bmatrix}
$$

1. $$G_Y$$의 첫 번째 열은 무엇인가요?
2. 두 번째 열은 무엇인가요?
3. 첫 번째 열에 왼쪽에서 $$X^\top$$을 곱하면 어떻게 되나요?
4. 두 번째 열에 같은 계산을 하면 어떻게 되나요?
5. 결과를 열 방향으로 이어 붙인 $$G_W$$는 무엇인가요?
6. $$X^\top G_Y$$를 한 번에 계산한 결과와 같나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \([1,3,5]^\top\)입니다.</span><br><span>2. \([2,4,6]^\top\)입니다.</span><br><span>3. \([35,44]^\top\)입니다.</span><br><span>4. \([44,56]^\top\)입니다.</span><br><span>5. \(\begin{bmatrix}35&amp;44\\44&amp;56\end{bmatrix}\)입니다.</span><br><span>6. 네. 144번과 같은 결과입니다.</span></div>

### 이해도 확인 151-8

마지막으로 입력에 Sample이 여러 개 들어오는 상황입니다.

$$
W=\begin{bmatrix}1&2&3\\4&5&6\end{bmatrix},\qquad
G_Y=\begin{bmatrix}2&3&4\\1&-2&0\end{bmatrix}
$$

1. Batch Size는 얼마인가요?
2. 입력과 출력의 Feature 수는 각각 얼마인가요?
3. $$W^\top$$를 적어 보세요.
4. 첫 번째 Sample의 입력 Gradient는 얼마인가요?
5. 두 번째 Sample은 얼마인가요?
6. 두 행을 쌓으면 어떤 행렬이 되나요?
7. $$G_YW^\top$$를 한 번에 계산한 결과와 같나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(G_Y\)에 두 행이 있으므로 2입니다.</span><br><span>2. 입력 2개, 출력 3개입니다.</span><br><span>3. \(\begin{bmatrix}1&amp;4\\2&amp;5\\3&amp;6\end{bmatrix}\)입니다.</span><br><span>4. \([2,3,4]W^\top=[20,47]\)입니다.</span><br><span>5. \([1,-2,0]W^\top=[1-4+0,4-10+0]=[-3,-6]\)입니다.</span><br><span>6. \(G_X=\begin{bmatrix}20&amp;47\\-3&amp;-6\end{bmatrix}\)입니다.</span><br><span>7. 네. \((2,3)\times(3,2)\rightarrow(2,2)\)입니다. 두 Sample 각각에 두 입력의 기울기가 남습니다.</span></div>

앞 문제에서는 Weight의 <strong>열</strong>마다 따로 계산했습니다. 이번에는 Sample의 <strong>행</strong>마다 따로 계산했습니다. 두 연산에서 전치행렬의 위치가 다른 이유를 확인할 수 있습니다.

---

## Chapter 13을 마치며

첫 번째 문제의 질문은 “마지막 Loss 식에 $$w_1$$이 보이지 않는데 어떻게 $$w_1$$을 업데이트할 수 있을까?”였습니다.

이제 한 층의 순전파 식 $$Z=XW+b$$, $$H=f(Z)$$만 보고도 다음 층에서 전달받은 $$G_H$$를 어디에 사용할지 정리할 수 있습니다.

| 순서 | 연산 | 의미 |
|---|---|---|
| 1 | $$G_Z=G_H\odot f'(Z)$$ | 활성화 함수의 기울기 반영 |
| 2 | $$G_W=X^\top G_Z$$ | 같은 Weight를 사용한 Sample들의 기여 합산 |
| 3 | $$G_b=\sum_i(G_Z)_{i,:}$$ | 같은 Bias를 사용한 행들의 기여 합산 |
| 4 | $$G_X=G_ZW^\top$$ | 이전 층으로 전달할 기울기 계산 |

마지막 행의 $$G_X$$가 이전 층에서 받을 $$G_H$$가 됩니다. 이 과정을 반복하면 첫 번째 층의 파라미터까지 도달합니다. 역전파로 기울기를 구한 뒤 Optimizer가 그 기울기를 이용해 파라미터를 갱신합니다.

다음 <strong>Chapter 14. PyTorch 기초</strong>에서는 지금까지 직접 곱했던 행렬을 Tensor로 만들고, 손으로 구한 기울기와 자동 미분으로 구한 기울기를 비교해 보겠습니다.
