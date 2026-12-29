---
title: "Chapter 15. Tensor 연산과 Broadcasting"
date: 2026-12-29 09:02:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: Critic의 예측값과 Target이 정확히 일치해도 Loss가 발생하는 이유를 살펴봅니다. PyTorch의 Broadcasting 규칙을 TD Target, 종료 처리, 행동 범위 변환과 실제 로봇의 관측값 정규화에 적용합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 15-1. Broadcasting이란?

Chapter 14의 마지막 질문부터 다시 살펴보겠습니다.

> Critic의 출력은 $$(256,1)$$이고 Target은 $$(256,)$$입니다. 각각 256개의 값이 있으니 두 Tensor를 빼면 오차도 256개가 나올까요?

실제로는 오차가 $$256\times256=65{,}536$$개 생깁니다. 각 상태의 예측값을 Batch에 들어 있는 <strong>모든 Target과 한 번씩 비교</strong>하기 때문입니다.

이런 계산이 왜 가능한지 신경망의 Bias부터 살펴보겠습니다. 두 개의 Sample을 입력했더니 $$XW$$가 다음과 같이 계산되었습니다. 출력 뉴런 세 개에 각각 10, 20, 30의 Bias를 더해 보겠습니다.

```python
import torch

xw = torch.tensor([[1., 2., 3.],
                   [4., 5., 6.]])
bias = torch.tensor([[10., 20., 30.]])

print(xw.shape, bias.shape)
print(xw + bias)
```

```text
torch.Size([2, 3]) torch.Size([1, 3])
tensor([[11., 22., 33.],
        [14., 25., 36.]])
```

첫 번째 Sample에 10, 20, 30을 더했고, 두 번째 Sample에도 똑같이 10, 20, 30을 더했습니다. Bias는 한 행만 준비했는데 어떻게 두 행에 모두 더할 수 있었을까요?

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Bias의 첫째 값 10, 둘째 값 20, 셋째 값 30을 각각 같은 열에 더합니다." width="660" height="191" viewBox="0 0 660 191" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Bias의 첫째 값 10, 둘째 값 20, 셋째 값 30을 각각 같은 열에 더합니다.</title>
<rect width="660" height="191" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="90" y="27.1" fill="#1b4c82" font-size="15" font-weight="600">XW  (2, 3)</text>
<text x="326" y="27.1" fill="#1b4c82" font-size="15" font-weight="600">Bias  (1, 3)</text>
<text x="564" y="27.1" fill="#1b4c82" font-size="15" font-weight="600">결과  (2, 3)</text>
<rect x="12" y="45" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="36.5" y="71.4" fill="#1b4c82" font-size="16" font-weight="600">1</text>
<rect x="66" y="45" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="90.5" y="71.4" fill="#1b4c82" font-size="16" font-weight="600">2</text>
<rect x="120" y="45" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="144.5" y="71.4" fill="#1b4c82" font-size="16" font-weight="600">3</text>
<rect x="248" y="45" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="272.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">10</text>
<rect x="302" y="45" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="326.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">20</text>
<rect x="356" y="45" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="380.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">30</text>
<rect x="486" y="45" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="510.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">11</text>
<rect x="540" y="45" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="564.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">22</text>
<rect x="594" y="45" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="618.5" y="71.4" fill="#152b40" font-size="16" font-weight="600">33</text>
<text x="207" y="73.1" fill="#1b4c82" font-size="21" font-weight="600">+</text>
<text x="445" y="73.1" fill="#1b4c82" font-size="21" font-weight="600">=</text>
<rect x="12" y="101" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="36.5" y="127.4" fill="#1b4c82" font-size="16" font-weight="600">4</text>
<rect x="66" y="101" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="90.5" y="127.4" fill="#1b4c82" font-size="16" font-weight="600">5</text>
<rect x="120" y="101" width="49" height="42" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="144.5" y="127.4" fill="#1b4c82" font-size="16" font-weight="600">6</text>
<rect x="248" y="101" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="272.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">10</text>
<rect x="302" y="101" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="326.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">20</text>
<rect x="356" y="101" width="49" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="380.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">30</text>
<rect x="486" y="101" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="510.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">14</text>
<rect x="540" y="101" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="564.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">25</text>
<rect x="594" y="101" width="49" height="42" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="618.5" y="127.4" fill="#152b40" font-size="16" font-weight="600">36</text>
<text x="207" y="129.1" fill="#1b4c82" font-size="21" font-weight="600">+</text>
<text x="445" y="129.1" fill="#1b4c82" font-size="21" font-weight="600">=</text>
<text x="326" y="172.8" fill="#294663" font-size="14" font-weight="500">한 행에 있는 Bias를 두 Sample에 공통으로 사용합니다.</text>
</g>
</svg>
</div>

PyTorch는 이 연산에서 `bias`의 한 행이 두 행에 반복된 것처럼 계산합니다. 이렇게 Shape이 서로 다른 Tensor를 일정한 규칙에 따라 맞춰 연산하는 기능을 <strong>Broadcasting</strong>이라고 합니다.

그림에서 Bias를 두 줄로 그린 것은 어떤 원소끼리 더해지는지 보여 주기 위해서입니다. 덧셈이 끝난 뒤에도 `bias.shape`은 $$(1,3)$$입니다. 같은 행을 여러 개 복사해 둘 필요도 없습니다.

## 15-2. Broadcasting 규칙

이번에는 Bias를 `torch.tensor([10., 20., 30.])`으로 정의하겠습니다. 대괄호를 한 겹 줄였으므로 Shape은 $$(3,)$$입니다. 이 경우에도 같은 결과가 나올까요?

두 Tensor의 Shape을 <strong>오른쪽 끝부터</strong> 비교합니다.

- 축의 수가 다르면 짧은 Shape의 왼쪽에 크기 1인 축이 있다고 생각합니다.
- 대응하는 두 축의 크기가 같으면 그 크기를 사용합니다.
- 한쪽 크기가 1이면 다른 쪽 크기에 맞춰 계산합니다.
- 크기가 서로 다른데 어느 쪽도 1이 아니면 연산할 수 없습니다.

| 연산에 사용하는 값 | 행 | 열 |
|---|---:|---:|
| `xw` | 2 | 3 |
| `bias`를 오른쪽에 맞춘 모습 | 1 | 3 |
| 덧셈 결과 | 2 | 3 |

그렇다면 두 Sample에 각각 10과 20을 더하고 싶을 때 `torch.tensor([10., 20.])`을 사용하면 될까요?

`(2,)`는 마지막 축에 맞춰지므로 열의 크기 3과 2를 비교하게 됩니다. 이 경우에는 `torch.tensor([[10.], [20.]])`처럼 값 두 개를 한 열에 배치해야 합니다.

```python
per_feature = torch.tensor([10., 20., 30.])
per_sample = torch.tensor([10., 20.]).unsqueeze(1)

print(xw + per_feature)
print(xw + per_sample)
```

```text
tensor([[11., 22., 33.],
        [14., 25., 36.]])
tensor([[11., 12., 13.],
        [24., 25., 26.]])
```

| A의 Shape | B의 Shape | 덧셈 결과 | 같은 값이 사용되는 방향 |
|---|---|---|---|
| $$(3,4)$$ | $$(3,4)$$ | $$(3,4)$$ | 같은 위치끼리 연산 |
| $$(3,4)$$ | $$(1,4)$$ | $$(3,4)$$ | 모든 행에 같은 네 값 적용 |
| $$(3,4)$$ | $$(3,1)$$ | $$(3,4)$$ | 각 행의 한 값을 네 열에 적용 |
| $$(3,4)$$ | $$(4,)$$ | $$(3,4)$$ | 모든 행에 같은 네 값 적용 |
| $$(3,4)$$ | $$(3,)$$ | 불가능 | 마지막 축의 4와 3이 충돌 |

### 이해도 확인 170

각 문항에서 두 Tensor를 더했을 때의 Shape을 구해 보세요. 연산할 수 없다면 어느 축에서 문제가 생기는지도 생각해 보세요.

1. $$(64,60)+(1,60)$$
2. $$(64,60)+(60,)$$
3. $$(64,60)+(64,)$$
4. $$(64,60)+(64,1)$$
5. $$(64,1)+(1,60)$$
6. $$(8,256,60)+(60,)$$
7. $$(8,256,60)+(256,1)$$
8. $$(256,1)+(256,)$$

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((64,60)\)입니다. 두 번째 Tensor의 한 행을 64개 Sample에 적용합니다.</span><br><span>2. \((64,60)\)입니다. \((60,)\)을 \((1,60)\)으로 맞춰 봅니다.</span><br><span>3. 불가능합니다. 마지막 축의 60과 64가 다르고 어느 쪽도 1이 아닙니다.</span><br><span>4. \((64,60)\)입니다. 각 Sample의 값 하나가 60개 Feature에 적용됩니다.</span><br><span>5. \((64,60)\)입니다. 첫 번째 Tensor는 열 방향으로, 두 번째 Tensor는 행 방향으로 확장됩니다.</span><br><span>6. \((8,256,60)\)입니다. \((1,1,60)\)으로 맞춰 봅니다.</span><br><span>7. \((8,256,60)\)입니다. \((1,256,1)\)로 맞춰 봅니다.</span><br><span>8. \((256,256)\)입니다. \((256,1)\)과 \((1,256)\)을 더하게 됩니다.</span></div>

## 15-3. Broadcasting에 의한 Critic Loss 계산 오류

Critic이 세 상태의 가치를 각각 10, 20, 30으로 예측했습니다. 마침 세 상태에 대한 Target도 정확히 10, 20, 30입니다.

| 상태 | Critic의 예측값 | Target | 기대하는 오차 |
|---|---:|---:|---:|
| A | 10 | 10 | 0 |
| B | 20 | 20 | 0 |
| C | 30 | 30 | 0 |

모든 예측이 정확하므로 MSE는 0이어야 합니다. 다음 코드를 실행해 보겠습니다.

```python
value = torch.tensor([[10.], [20.], [30.]])
target = torch.tensor([10., 20., 30.])

error = value - target
loss = error.square().mean()

print(error)
print(loss)
```

```text
tensor([[  0., -10., -20.],
        [ 10.,   0., -10.],
        [ 20.,  10.,   0.]])
tensor(133.3333)
```

왜 정확하게 예측했는데도 Loss가 발생했을까요? 첫 번째 행에서 어떤 뺄셈을 했는지 살펴보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="대각선의 세 값만 같은 상태의 오차입니다. 나머지 여섯 값은 서로 다른 상태를 비교했습니다." width="660" height="254" viewBox="0 0 660 254" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>대각선의 세 값만 같은 상태의 오차입니다. 나머지 여섯 값은 서로 다른 상태를 비교했습니다.</title>
<rect width="660" height="254" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="213" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Target A = 10</text>
<text x="387" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Target B = 20</text>
<text x="561" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Target C = 30</text>
<text x="63" y="69.1" fill="#1b4c82" font-size="15" font-weight="600">V(A) = 10</text>
<rect x="134" y="42" width="158" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="213.0" y="69.4" fill="#152b40" font-size="16" font-weight="600">10 − 10 = 0</text>
<rect x="308" y="42" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="387.0" y="69.4" fill="#9a391e" font-size="16" font-weight="600">10 − 20 = −10</text>
<rect x="482" y="42" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="561.0" y="69.4" fill="#9a391e" font-size="16" font-weight="600">10 − 30 = −20</text>
<text x="63" y="122.1" fill="#1b4c82" font-size="15" font-weight="600">V(B) = 20</text>
<rect x="134" y="95" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="213.0" y="122.4" fill="#9a391e" font-size="16" font-weight="600">20 − 10 = 10</text>
<rect x="308" y="95" width="158" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="387.0" y="122.4" fill="#152b40" font-size="16" font-weight="600">20 − 20 = 0</text>
<rect x="482" y="95" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="561.0" y="122.4" fill="#9a391e" font-size="16" font-weight="600">20 − 30 = −10</text>
<text x="63" y="175.1" fill="#1b4c82" font-size="15" font-weight="600">V(C) = 30</text>
<rect x="134" y="148" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="213.0" y="175.4" fill="#9a391e" font-size="16" font-weight="600">30 − 10 = 20</text>
<rect x="308" y="148" width="158" height="44" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="387.0" y="175.4" fill="#9a391e" font-size="16" font-weight="600">30 − 20 = 10</text>
<rect x="482" y="148" width="158" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="561.0" y="175.4" fill="#152b40" font-size="16" font-weight="600">30 − 30 = 0</text>
<rect x="122" y="208" width="185" height="32" rx="10" fill="#dfead8" stroke="#618349"/>
<text x="214.5" y="228.8" fill="#152b40" font-size="14" font-weight="600">같은 상태끼리 비교</text>
<rect x="331" y="208" width="213" height="32" rx="10" fill="#fce9df" stroke="#dba38c"/>
<text x="437.5" y="228.8" fill="#9a391e" font-size="14" font-weight="600">다른 상태의 Target과 비교</text>
</g>
</svg>
</div>

상태 A의 예측값 10에서 상태 A의 Target 10을 빼면 0입니다. 그런데 같은 행에서 상태 B의 Target 20과 상태 C의 Target 30도 뺐습니다. 그 결과가 $$-10$$과 $$-20$$입니다.

우리가 원했던 오차는 대각선에 있는 세 개입니다. `mean()`은 행렬 전체에 있는 아홉 개의 제곱 오차를 평균하므로 Loss는 $$1{,}200/9\approx133.33$$이 됩니다.

### Shape을 맞추는 두 가지 방법

```python
# 방법 1. 두 Tensor를 모두 (3, 1)로 맞춥니다.
target_col = target.unsqueeze(-1)
loss_col = (value - target_col).square().mean()

# 방법 2. 두 Tensor를 모두 (3,)으로 맞춥니다.
value_vec = value.squeeze(-1)
loss_vec = (value_vec - target).square().mean()

print(loss_col.item(), loss_vec.item())  # 0.0 0.0
```

두 방법 모두 각 상태의 예측값을 그 상태의 Target과 한 번만 비교합니다. Batch Size가 1일 때도 Batch 축을 유지하려면 `squeeze(-1)`처럼 제거할 축을 지정하는 것이 좋습니다.

### 이해도 확인 171

이번에는 Sample을 두 개만 사용하겠습니다.

```python
value = torch.tensor([[2.], [8.]])
target = torch.tensor([2., 8.])

error = value - target
loss = error.square().mean()
```

1. `error`의 Shape은 무엇인가요?
2. `error`의 원소를 모두 적어 보세요.
3. `loss`는 얼마인가요?
4. `target.unsqueeze(-1)`의 Shape은 무엇인가요?
5. `value - target.unsqueeze(-1)`의 결과는 무엇인가요?
6. 수정 후 MSE는 얼마인가요?
7. 처음의 잘못된 식으로 이 고정 Batch를 반복해서 학습한다면 각 예측값은 어디에 가까워지도록 학습할까요?
8. 그 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((2,2)\)입니다. 두 번째 Tensor를 \((1,2)\)로 맞춰 계산합니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0., -6.], [6., 0.]]</code>입니다.</span><br><span>3. \((0+36+36+0)/4=18\)입니다.</span><br><span>4. \((2,1)\)입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.], [0.]]</code>입니다.</span><br><span>6. 0입니다.</span><br><span>7. 두 예측값 모두 Target의 평균인 \((2+8)/2=5\)에 가까워지는 방향입니다.</span><br><span>8. 각 예측값이 두 Target과 모두 비교됩니다. 두 값에 대한 제곱 오차의 합은 두 Target의 평균인 5에서 최소입니다.</span></div>

### Loss가 줄어들면 학습이 잘되고 있는 걸까?

한 상태의 예측값을 $$v$$라고 하고, 고정된 Batch의 Target을 $$y_1,\ldots,y_B$$라고 하겠습니다. 잘못된 식에서 이 상태가 담당하는 한 행의 평균 제곱 오차는 $$L_i(v)=\frac{1}{B}\sum_{j=1}^{B}(v-y_j)^2$$입니다.

이를 $$v$$에 대해 미분하면 $$\frac{\partial L_i}{\partial v}=2(v-\bar y)$$입니다. 여기서 $$\bar y$$는 그 Batch 전체의 Target 평균입니다. 예측값이 이 평균보다 작으면 경사하강법은 값을 올리고, 크면 내리는 방향으로 작용합니다.

예를 들어 Target이 0과 10인 두 상태에서 예측값을 바꾸어 보겠습니다.

| 두 상태의 예측값 | 상태별로 비교한 MSE | 모든 조합을 비교한 MSE |
|---|---:|---:|
| 0, 10 | 0 | 50 |
| 2, 8 | 4 | 34 |
| 5, 5 | 25 | 25 |

오른쪽 열의 Loss는 계속 줄어들지만 실제로 구하려던 왼쪽 열의 오차는 커집니다. 이 예제에서는 Batch와 Target을 고정했습니다. 실제 학습에서는 Batch가 바뀌고 여러 상태가 신경망의 파라미터를 공유하므로 모든 출력이 항상 한 값에 수렴한다고 단정할 수는 없습니다.

## 15-4. TD Target 계산에서의 Broadcasting

이번에는 Loss를 계산하기 전으로 돌아가 보겠습니다. 세 개의 경험을 수집했고, 모두 종료되지 않은 상태입니다. TD Target은 $$y_i=r_i+\gamma V(s'_i)$$입니다.

각 경험에서 받은 보상은 Python 리스트에 하나씩 추가했고, 다음 상태의 가치는 Critic에서 한꺼번에 출력했습니다. 이때 두 값의 Shape이 다를 수 있습니다.

### 이해도 확인 172

```python
reward = torch.tensor([1., 2., 3.])
next_value = torch.tensor([[10.], [20.], [30.]])
gamma = 0.9

target = reward + gamma * next_value
```

1. `reward`의 Shape은 무엇인가요?
2. `next_value`의 Shape은 무엇인가요?
3. `target`의 Shape은 무엇인가요?
4. 위 코드로 계산한 `target`의 값을 모두 적어 보세요.
5. 실제로 의도한 세 경험의 TD Target은 각각 얼마인가요?
6. `next_value`의 Shape을 유지하면서 `reward`를 어떻게 변경해야 하나요?
7. 처음 계산한 `target`과 Shape이 $$(3,1)$$인 `value`로 `(value - target).square().mean()`을 계산할 수 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((3,)\)입니다.</span><br><span>2. \((3,1)\)입니다.</span><br><span>3. \((3,3)\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10., 11., 12.], [19., 20., 21.], [28., 29., 30.]]</code>입니다. 첫 번째 행에는 9에 보상 세 개를 각각 더한 값이 들어갑니다.</span><br><span>5. \(1+0.9\times10=10\), \(2+0.9\times20=20\), \(3+0.9\times30=30\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">reward = reward.unsqueeze(-1)</code>을 적용해 \((3,1)\)로 맞춥니다.</span><br><span>7. 네. 이번에는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">value</code>가 세 열로 확장됩니다. 최종 Loss는 Scalar이므로 출력값의 Shape만 보고는 문제를 알 수 없습니다.</span></div>

잘못 만들어진 Target에 `mean()`을 적용해 숫자 하나가 정상적으로 출력되더라도, 그 숫자를 만드는 과정에서 어떤 경험들이 서로 연결되었는지 확인해야 합니다.

## 15-5. 종료 상태 처리와 Masking

Chapter 8에서 로봇이 충돌하면서 보상 $$-100$$을 받았습니다. 그 순간 Episode가 종료되었으므로 더 받을 미래 보상은 0입니다. 충돌할 때 받은 $$-100$$은 그대로 남아야 합니다.

한 Batch에 종료된 경험과 계속 주행하는 경험이 섞여 있다면 어떻게 구분할까요? 실제로 종료된 경우 $$d_i=1$$, 계속 진행하는 경우 $$d_i=0$$으로 두면 $$y_i=r_i+\gamma(1-d_i)V(s'_i)$$로 한 번에 계산할 수 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="계속 진행하면 다음 상태의 할인 가치를 더하고 실제로 종료되면 즉시 보상만 남깁니다." width="660" height="188" viewBox="0 0 660 188" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>계속 진행하면 다음 상태의 할인 가치를 더하고 실제로 종료되면 즉시 보상만 남깁니다.</title>
<rect width="660" height="188" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="64" width="125" height="60" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="76.5" y="88.1" fill="#1b4c82" font-size="15" font-weight="600">경험 한 건</text>
<text x="76.5" y="110.1" fill="#1b4c82" font-size="15" font-weight="450">보상 r</text>
<path d="M139 94 H160 Q166 94 166 88 V51 Q166 45 172 45 H193" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M188 41 L193 45 L188 49" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="196" y="14" width="125" height="62" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="258.5" y="39.1" fill="#152b40" font-size="15" font-weight="600">계속 주행</text>
<text x="258.5" y="61.1" fill="#152b40" font-size="15" font-weight="450">done = 0</text>
<path d="M321 45 H357" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M352 41 L357 45 L352 49" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="360" y="24" width="99" height="42" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="409.5" y="50.1" fill="#1b4c82" font-size="15" font-weight="600">Mask = 1</text>
<path d="M459 45 H495" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M490 41 L495 45 L490 49" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="498" y="14" width="148" height="62" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="572.0" y="39.1" fill="#152b40" font-size="15" font-weight="600">TD Target</text>
<text x="572.0" y="61.1" fill="#152b40" font-size="15" font-weight="450">r + γ V(s′)</text>
<path d="M139 94 H160 Q166 94 166 100 V137 Q166 143 172 143 H193" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M188 139 L193 143 L188 147" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="196" y="112" width="125" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="258.5" y="137.1" fill="#1b4c82" font-size="15" font-weight="600">실제 종료</text>
<text x="258.5" y="159.1" fill="#1b4c82" font-size="15" font-weight="450">done = 1</text>
<path d="M321 143 H357" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M352 139 L357 143 L352 147" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="360" y="122" width="99" height="42" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="409.5" y="148.1" fill="#1b4c82" font-size="15" font-weight="600">Mask = 0</text>
<path d="M459 143 H495" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M490 139 L495 143 L490 147" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="498" y="112" width="148" height="62" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="572.0" y="137.1" fill="#152b40" font-size="15" font-weight="600">TD Target</text>
<text x="572.0" y="159.1" fill="#152b40" font-size="15" font-weight="450">r</text>
</g>
</svg>
</div>

이 예제에서 `done`은 0과 1로 표현한 실수 Tensor이며, 환경에서 실제로 종료되었는지를 뜻합니다. 시간 제한으로 수집만 중단한 경우에는 환경의 종료 조건과 구분해서 다음 상태의 가치를 반영할지 결정합니다.

### 이해도 확인 173

```python
reward = torch.tensor([[1.], [2.], [3.]])
next_value = torch.tensor([[10.], [20.], [30.]])
done = torch.tensor([[0.], [1.], [0.]])
gamma = 0.9

mask = 1 - done
target = reward + gamma * mask * next_value
```

1. `mask`의 값은 무엇인가요?
2. `mask * next_value`의 값은 무엇인가요?
3. `target`은 어떻게 되나요?
4. 두 번째 경험에서도 다음 상태의 추정값 20이 Target에 반영되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1.], [0.], [1.]]</code>입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10.], [0.], [30.]]</code>입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10.], [2.], [30.]]</code>입니다.</span><br><span>4. 아니요. 두 번째 경험은 종료되었으므로 즉시 보상 2만 남습니다.</span></div>

### 이해도 확인 173-1

이번에는 `done`의 대괄호를 한 겹 줄여 보겠습니다. 종료 여부가 두 개이고 경험도 두 개이므로 각 행에 하나씩 적용될 것처럼 보입니다.

```python
reward = torch.tensor([[2.], [5.]])
next_value = torch.tensor([[10.], [20.]])
done = torch.tensor([1., 0.])
gamma = 0.5

mask = 1 - done
target = reward + gamma * mask * next_value
```

1. `mask`의 실제 값과 Shape은 무엇인가요?
2. `mask * next_value`의 값과 Shape은 무엇인가요?
3. 현재 코드에서 `target`은 어떻게 계산되나요?
4. `done.unsqueeze(0)`의 Shape은 무엇인가요?
5. `done.unsqueeze(1)`의 Shape은 무엇인가요?
6. 두 방법 중 어느 것을 사용해야 경험별로 종료 여부가 적용되나요?
7. Shape을 수정하고 Mask부터 다시 계산하면 올바른 TD Target은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[0., 1.]</code>이고 \((2,)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0., 10.], [0., 20.]]</code>이고 \((2,2)\)입니다. 첫 번째 열이 0이 됩니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[2., 7.], [5., 15.]]</code>입니다.</span><br><span>4. \((1,2)\)입니다.</span><br><span>5. \((2,1)\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">done.unsqueeze(1)</code>을 사용합니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">done.unsqueeze(-1)</code>도 같습니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[2.], [15.]]</code>입니다. 첫 번째 경험에는 즉시 보상만 남습니다.</span></div>

### 왜 첫 번째 행 대신 첫 번째 열이 0이 될까?

여기에서 가장 헷갈리기 쉬운 부분은 <strong>축의 수를 맞추는 과정과 원소를 확장하는 과정</strong>입니다. 길이가 3인 벡터와 두 행짜리 열벡터를 곱해 보겠습니다. 행과 열의 크기를 다르게 두면 어느 방향으로 확장되는지 더 쉽게 확인할 수 있습니다.

### 이해도 확인 173-2

```python
a = torch.tensor([1, 2, 3])
b = torch.tensor([[10], [20]])
```

1. `a`의 실제 Shape은 무엇인가요?
2. `b`의 실제 Shape은 무엇인가요?
3. `b`와 축의 수만 맞춘 단계에서 `a`는 어떤 Shape으로 해석되나요?
4. 곱셈에서 사용하는 `a`의 값을 확장해서 적어 보세요.
5. `b`의 값은 어떻게 확장되나요?
6. `a * b`의 최종 결과는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((3,)\)입니다.</span><br><span>2. \((2,1)\)입니다.</span><br><span>3. \((1,3)\)입니다. 부족한 축 하나를 왼쪽에 둡니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1, 2, 3], [1, 2, 3]]</code>입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10, 10, 10], [20, 20, 20]]</code>입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10, 20, 30], [20, 40, 60]]</code>입니다. Shape은 \((2,3)\)입니다.</span></div>

`a * b`를 계산한 뒤 `a.shape`을 출력해도 여전히 $$(3,)$$입니다. 연산 규칙을 설명하는 과정에서 $$(1,3)$$으로 맞춰 본 것입니다. 직접 열벡터를 만들고 싶다면 `a.unsqueeze(-1)`처럼 축을 추가해야 합니다.

### 이해도 확인 173-3

이번에는 경험 세 개 중 마지막 경험에서만 Episode가 종료되었습니다.

```python
reward = torch.tensor([[1.], [2.], [3.]])
next_value = torch.tensor([[10.], [20.], [30.]])
done = torch.tensor([0., 0., 1.])
gamma = 0.5

target = reward + gamma * (1 - done) * next_value
```

1. `1 - done`을 `next_value`와 축의 수만 맞추면 어떤 Shape으로 해석하나요?
2. `1 - done`이 곱셈에서 어떻게 확장되나요?
3. `next_value`는 어떻게 확장되나요?
4. `(1 - done) * next_value`의 값은 무엇인가요?
5. 위 코드에서 계산한 `target`은 무엇인가요?
6. `done`을 열벡터로 수정한 뒤 계산한 `target`은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 실제 Shape은 \((3,)\)이고 비교할 때는 \((1,3)\)으로 봅니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1., 1., 0.], [1., 1., 0.], [1., 1., 0.]]</code>입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10., 10., 10.], [20., 20., 20.], [30., 30., 30.]]</code>입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10., 10., 0.], [20., 20., 0.], [30., 30., 0.]]</code>입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[6., 6., 1.], [12., 12., 2.], [18., 18., 3.]]</code>입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[6.], [12.], [3.]]</code>입니다. 마지막 경험에서만 미래 가치가 제외됩니다.</span></div>

### 학습 코드에서 확인할 부분

이제 각 경험에 값이 한 개씩 들어오는 네 Tensor를 모두 $$(B,1)$$로 통일해 보겠습니다. 이미 열벡터인 값에 `unsqueeze`를 다시 적용하면 $$(B,1,1)$$이 되므로 입력의 차원 수를 먼저 확인합니다.

```python
def as_column(x):
    if x.ndim == 1:
        x = x.unsqueeze(-1)
    if x.ndim != 2 or x.shape[1] != 1:
        raise ValueError(f"Expected (B,) or (B, 1), got {x.shape}")
    return x

def critic_loss(value, reward, next_value, terminated, gamma):
    value, reward, next_value, terminated = [
        as_column(x) for x in (value, reward, next_value, terminated)
    ]
    assert value.shape == reward.shape == next_value.shape == terminated.shape

    with torch.no_grad():
        mask = 1.0 - terminated.to(dtype=next_value.dtype)
        target = reward + gamma * mask * next_value

    assert value.shape == target.shape
    return (value - target).square().mean()
```

이 코드는 한 Step의 TD Target을 고정하고 현재 예측값 쪽으로만 Gradient를 전달하는 예제입니다. `terminated`가 Boolean Tensor인 경우에도 뺄셈을 할 수 있도록 실수 자료형으로 변환했습니다. 이미 $$(B,B)$$로 잘못 만들어진 Tensor가 들어오면 어느 단계에서 문제가 생겼는지 찾을 수 있도록 계산을 멈춥니다.

## 15-6. Broadcasting의 실전 활용

앞에서는 Broadcasting 때문에 원하지 않는 계산이 발생했습니다. 이번에는 의도적으로 Broadcasting을 활용해 보겠습니다.

로봇의 Actor가 MPPI에 전달할 행동은 $$a=[P_1,P_2,P_3,P_4,P_5,v_{\mathrm{ref}}]$$입니다. 앞의 다섯 값은 기준 경로에서 각 점을 횡방향으로 얼마나 이동할지 나타냅니다. 마지막 값은 목표 선속도입니다.

Actor의 마지막 층에 Tanh를 사용하면 각 출력은 $$-1$$에서 $$1$$ 사이의 값이 됩니다. 로봇에 전달할 때는 각 성분의 물리적인 범위에 맞춰 변환해야 합니다.

| 성분 | 이 예제에서 설정한 범위 | Scale | Bias |
|---|---|---:|---:|
| $$P_1$$, $$P_2$$ | $$-0.5$$ ~ $$0.5$$ m | 0.5 | 0 |
| $$P_3$$, $$P_4$$ | $$-1$$ ~ $$1$$ m | 1 | 0 |
| $$P_5$$ | $$-1.5$$ ~ $$1.5$$ m | 1.5 | 0 |
| $$v_{\mathrm{ref}}$$ | $$0$$ ~ $$2$$ m/s | 1 | 1 |

출력 $$u$$를 원하는 범위 $$[l,h]$$에 대응시키려면 $$a=u\times\mathrm{scale}+\mathrm{bias}$$로 계산합니다. 이때 $$\mathrm{scale}=(h-l)/2$$이고 $$\mathrm{bias}=(h+l)/2$$입니다.

목표 선속도를 예로 들어 보겠습니다. 출력이 0이면 범위의 가운데인 1 m/s가 됩니다. 같은 출력 0을 횡방향 Offset에 적용하면 기준 경로 위에 그대로 머물게 됩니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Tanh가 음의 끝값, 0, 양의 끝값을 출력할 때 각 목표 범위의 최솟값, 중앙값, 최댓값에 대응합니다." width="660" height="191" viewBox="0 0 660 191" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Tanh가 음의 끝값, 0, 양의 끝값을 출력할 때 각 목표 범위의 최솟값, 중앙값, 최댓값에 대응합니다.</title>
<rect width="660" height="191" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="73" y="25.8" fill="#1b4c82" font-size="14" font-weight="600">Tanh 출력</text>
<rect x="14" y="42" width="118" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="73.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">−1</text>
<rect x="14" y="89" width="118" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="73.0" y="113.9" fill="#152b40" font-size="16" font-weight="600">0</text>
<rect x="14" y="136" width="118" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="73.0" y="160.9" fill="#152b40" font-size="16" font-weight="600">1</text>
<text x="202" y="25.8" fill="#1b4c82" font-size="14" font-weight="600">P₁, P₂   (m)</text>
<rect x="143" y="42" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="202.0" y="66.9" fill="#1b4c82" font-size="16" font-weight="600">−0.5</text>
<rect x="143" y="89" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="202.0" y="113.9" fill="#1b4c82" font-size="16" font-weight="600">0</text>
<rect x="143" y="136" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="202.0" y="160.9" fill="#1b4c82" font-size="16" font-weight="600">0.5</text>
<text x="331" y="25.8" fill="#1b4c82" font-size="14" font-weight="600">P₃, P₄   (m)</text>
<rect x="272" y="42" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="331.0" y="66.9" fill="#1b4c82" font-size="16" font-weight="600">−1</text>
<rect x="272" y="89" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="331.0" y="113.9" fill="#1b4c82" font-size="16" font-weight="600">0</text>
<rect x="272" y="136" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="331.0" y="160.9" fill="#1b4c82" font-size="16" font-weight="600">1</text>
<text x="460" y="25.8" fill="#1b4c82" font-size="14" font-weight="600">P₅   (m)</text>
<rect x="401" y="42" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="460.0" y="66.9" fill="#1b4c82" font-size="16" font-weight="600">−1.5</text>
<rect x="401" y="89" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="460.0" y="113.9" fill="#1b4c82" font-size="16" font-weight="600">0</text>
<rect x="401" y="136" width="118" height="39" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="460.0" y="160.9" fill="#1b4c82" font-size="16" font-weight="600">1.5</text>
<text x="589" y="25.8" fill="#1b4c82" font-size="14" font-weight="600">목표 속도 (m/s)</text>
<rect x="530" y="42" width="118" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="589.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">0</text>
<rect x="530" y="89" width="118" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="589.0" y="113.9" fill="#152b40" font-size="16" font-weight="600">1</text>
<rect x="530" y="136" width="118" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="589.0" y="160.9" fill="#152b40" font-size="16" font-weight="600">2</text>
</g>
</svg>
</div>

이 변환은 Batch의 모든 Sample에서 동일합니다. 각 행동 성분에 적용할 Scale과 Bias를 한 번씩만 정의해 두면 됩니다.

### 이해도 확인 174

```python
raw_action = torch.tensor([
    [ 0.2, -0.4, 0.5, -0.6, 0.8,  0.5],
    [-0.4,  0.6, 0.3,  0.2, 0.4, -0.5],
])
scale = torch.tensor([0.5, 0.5, 1.0, 1.0, 1.5, 1.0])
bias = torch.tensor([0., 0., 0., 0., 0., 1.])

action = raw_action * scale + bias
```

1. `raw_action`의 Shape은 무엇인가요?
2. `scale`과 `bias`의 실제 Shape은 각각 무엇인가요?
3. `raw_action`과 축의 수를 맞추면 `scale`은 어떤 Shape으로 해석되나요?
4. `action`의 Shape은 무엇인가요?
5. 첫 번째 Sample에서 변환한 행동 여섯 개를 모두 적어 보세요.
6. 두 번째 Sample의 행동 여섯 개는 무엇인가요?
7. 목표 선속도 범위만 0 ~ 1.5 m/s로 변경하려면 마지막 Scale과 Bias를 각각 얼마로 설정해야 하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 두 Sample에 행동 성분이 여섯 개씩 있으므로 \((2,6)\)입니다.</span><br><span>2. 두 Tensor 모두 \((6,)\)입니다.</span><br><span>3. \((1,6)\)입니다. 여섯 값을 두 행에 공통으로 적용합니다.</span><br><span>4. \((2,6)\)입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[0.1, -0.2, 0.5, -0.6, 1.2, 1.5]</code>입니다. 다섯 번째 Offset은 \(0.8\times1.5=1.2\) m입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[-0.2, 0.3, 0.3, 0.2, 0.6, 0.5]</code>입니다. 목표 선속도는 \(-0.5+1=0.5\) m/s입니다.</span><br><span>7. 두 값 모두 0.75입니다. \(-1\)을 넣으면 0, \(1\)을 넣으면 1.5가 됩니다.</span></div>

## 15-7. 원소별 곱셈과 행렬 곱셈

방금 `raw_action * scale`에서 곱셈을 했습니다. 그런데 신경망의 순전파에서는 `X @ W`를 사용했습니다. 두 연산은 어떤 차이가 있을까요?

```python
x = torch.tensor([[1., 2.],
                  [3., 4.]])
w = torch.tensor([[5., 6.],
                  [7., 8.]])

print(x * w)
print(x @ w)
```

```text
tensor([[ 5., 12.],
        [21., 32.]])
tensor([[19., 22.],
        [43., 50.]])
```

두 결과의 Shape은 모두 $$(2,2)$$입니다. 첫 번째 행, 첫 번째 열의 값이 어떻게 계산되었는지 비교해 보겠습니다.

| 연산 | 첫 번째 원소 | 나머지 원소를 구하는 방법 |
|---|---|---|
| `x * w` | $$1\times5=5$$ | 같은 위치의 값끼리 곱합니다. |
| `x @ w` | $$1\times5+2\times7=19$$ | 왼쪽 행과 오른쪽 열의 내적을 구합니다. |

두 행렬의 Shape이 $$(m,n)$$과 $$(n,p)$$이면 행렬 곱의 결과는 $$(m,p)$$입니다. `*`는 앞에서 살펴본 Broadcasting 규칙을 따릅니다. `@`에 Batch 축이 있는 경우에는 마지막 두 축으로 행렬 곱을 하고 그 앞의 Batch 축에 Broadcasting을 적용할 수 있습니다.

### 이해도 확인 175

```python
a = torch.tensor([[1, 2, 3],
                  [4, 5, 6]])
b = torch.tensor([[1, 2],
                  [3, 4],
                  [5, 6]])
c = torch.tensor([10, 20, 30])
```

1. `a @ b`의 Shape과 값은 무엇인가요?
2. `a * b`는 가능한가요?
3. `a * c`의 Shape과 값은 무엇인가요?
4. `a.T`의 Shape과 값은 무엇인가요?
5. `a * b.T`는 가능한가요? 가능하다면 결과를 적어 보세요.
6. `a @ b.T`는 가능한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((2,2)\)이고 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[22, 28], [49, 64]]</code>입니다. 첫 번째 원소는 \(1\times1+2\times3+3\times5=22\)입니다.</span><br><span>2. 불가능합니다. \((2,3)\)과 \((3,2)\)의 마지막 축부터 크기가 맞지 않습니다.</span><br><span>3. \((2,3)\)이고 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[10, 40, 90], [40, 100, 180]]</code>입니다.</span><br><span>4. \((3,2)\)이고 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1, 4], [2, 5], [3, 6]]</code>입니다.</span><br><span>5. 가능합니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b.T</code>의 Shape은 \((2,3)\)이고 곱한 결과는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1, 6, 15], [8, 20, 36]]</code>입니다.</span><br><span>6. 불가능합니다. 왼쪽 행렬의 열은 3개이고 오른쪽 행렬의 행은 2개입니다.</span></div>

## 15-8. Sum과 Mean

로봇이 두 시점에 관측한 값 세 개씩을 다음과 같이 저장했습니다.

```python
x = torch.tensor([[1., 2., 3.],
                  [4., 5., 6.]])
```

`x.sum(dim=0)`은 어느 방향으로 더할까요? `dim`에 지정한 축을 따라 여러 값을 하나로 합친다고 생각하면 됩니다. 0번 축을 따라 더하면 두 행이 한 행 분량으로 합쳐지고, 1번 축을 따라 더하면 각 행의 세 값이 하나씩 남습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 행 세 열에서 0번 축을 합치면 세 값이 남고 1번 축을 합치면 두 값이 남습니다." width="660" height="200" viewBox="0 0 660 200" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 행 세 열에서 0번 축을 합치면 세 값이 남고 1번 축을 합치면 두 값이 남습니다.</title>
<rect width="660" height="200" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="16" y="56" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="42.0" y="81.9" fill="#1b4c82" font-size="16" font-weight="600">1</text>
<rect x="75" y="56" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="101.0" y="81.9" fill="#1b4c82" font-size="16" font-weight="600">2</text>
<rect x="134" y="56" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="160.0" y="81.9" fill="#1b4c82" font-size="16" font-weight="600">3</text>
<rect x="16" y="104" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="42.0" y="129.9" fill="#1b4c82" font-size="16" font-weight="600">4</text>
<rect x="75" y="104" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="101.0" y="129.9" fill="#1b4c82" font-size="16" font-weight="600">5</text>
<rect x="134" y="104" width="52" height="41" rx="13" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="160.0" y="129.9" fill="#1b4c82" font-size="16" font-weight="600">6</text>
<path d="M187 100 H206 Q212 100 212 94 V54 Q212 48 218 48 H238" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M233 44 L238 48 L233 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="241" y="18" width="158" height="60" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="320.0" y="42.1" fill="#152b40" font-size="15" font-weight="600">sum(dim=0)</text>
<text x="320.0" y="64.1" fill="#152b40" font-size="15" font-weight="450">열마다 합계</text>
<path d="M399 48 H451" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M446 44 L451 48 L446 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="454" y="18" width="189" height="60" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="548.5" y="42.1" fill="#152b40" font-size="15" font-weight="600">[5, 7, 9]</text>
<text x="548.5" y="64.1" fill="#152b40" font-size="15" font-weight="450">Shape  (3,)</text>
<path d="M187 100 H206 Q212 100 212 106 V146 Q212 152 218 152 H238" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M233 148 L238 152 L233 156" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="241" y="122" width="158" height="60" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="320.0" y="146.1" fill="#152b40" font-size="15" font-weight="600">sum(dim=1)</text>
<text x="320.0" y="168.1" fill="#152b40" font-size="15" font-weight="450">행마다 합계</text>
<path d="M399 152 H451" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M446 148 L451 152 L446 156" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="454" y="122" width="189" height="60" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="548.5" y="146.1" fill="#152b40" font-size="15" font-weight="600">[6, 15]</text>
<text x="548.5" y="168.1" fill="#152b40" font-size="15" font-weight="450">Shape  (2,)</text>
</g>
</svg>
</div>

| 코드 | 결과 | Shape |
|---|---|---|
| `x.sum()` | `21.` | $$()$$ |
| `x.sum(dim=0)` | `[5., 7., 9.]` | $$(3,)$$ |
| `x.sum(dim=1)` | `[6., 15.]` | $$(2,)$$ |
| `x.mean(dim=0)` | `[2.5, 3.5, 4.5]` | $$(3,)$$ |
| `x.mean(dim=1)` | `[2., 5.]` | $$(2,)$$ |
| `x.mean(dim=1, keepdim=True)` | `[[2.], [5.]]` | $$(2,1)$$ |

`keepdim=True`는 계산한 축의 크기를 1로 남겨 둡니다. 합을 구할지 평균을 구할지는 각각 `sum`과 `mean`이 결정합니다.

### 이해도 확인 176

```python
x = torch.tensor([[1., 2.],
                  [3., 4.],
                  [5., 6.]])
action = torch.zeros(256, 6)
```

1. `x.sum()`의 값과 Shape은 무엇인가요?
2. `x.sum(dim=0)`은 어떻게 되나요?
3. `x.sum(dim=1)`은 어떻게 되나요?
4. `x.mean(dim=0, keepdim=True)`은 어떻게 되나요?
5. `x.mean(dim=1, keepdim=True)`은 어떻게 되나요?
6. `action.sum(dim=1)`의 Shape은 무엇인가요?
7. `action.sum(dim=1, keepdim=True)`의 Shape은 무엇인가요?
8. 각 행동 성분의 평균을 256개 Sample에 걸쳐 구하려면 어떤 `dim`을 사용하나요?
9. 각 Sample에서 여섯 성분을 합산하고 결과를 $$(256,1)$$로 유지하는 코드를 작성해 보세요.

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 21이고 Shape은 \(()\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[9., 12.]</code>이고 \((2,)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[3., 7., 11.]</code>이고 \((3,)\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[3., 4.]]</code>이고 \((1,2)\)입니다. 열별 합을 행의 개수 3으로 나눕니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1.5], [3.5], [5.5]]</code>이고 \((3,1)\)입니다. 행별 합을 열의 개수 2로 나눕니다.</span><br><span>6. \((256,)\)입니다.</span><br><span>7. \((256,1)\)입니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">dim=0</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action.mean(dim=0)</code>으로 성분별 평균 여섯 개를 구합니다.</span><br><span>9. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action.sum(dim=1, keepdim=True)</code>입니다.</span></div>

위 문제에서는 축을 확인하려고 행동 성분의 합을 구했습니다. 실제 MPPI 입력에서 경로의 Offset과 선속도는 단위가 다릅니다. 각 성분의 평균이나 표준편차가 필요하면 같은 성분끼리 모아서 계산합니다.

## 15-9. Mean과 Broadcasting의 조합

이번에는 한 Batch에서 Feature별 평균을 빼 보겠습니다. 세 시점에 측정한 관측값이 각각 한 행에 들어 있고, 열마다 나타내는 물리량이 다릅니다.

| Sample | Feature 1 | Feature 2 | Feature 3 |
|---|---:|---:|---:|
| 1 | 1 | 10 | 100 |
| 2 | 3 | 20 | 200 |
| 3 | 5 | 30 | 300 |

첫 번째 열의 평균은 $$(1+3+5)/3=3$$입니다. 이 3을 첫 번째 열의 모든 원소에서 빼고, 나머지 두 열에서도 각각 해당 열의 평균을 빼겠습니다. 평균을 뺀 뒤 각 Feature의 표준편차로 나누면 정규화된 관측값 $$z_{ij}=(x_{ij}-\mu_j)/\sigma_j$$를 구할 수 있습니다.

### 이해도 확인 177

표준편차는 미리 계산해 두었다고 가정하겠습니다.

```python
obs = torch.tensor([[1., 10., 100.],
                    [3., 20., 200.],
                    [5., 30., 300.]])
mu = obs.mean(dim=0, keepdim=True)
sigma = torch.tensor([[2., 10., 100.]])

normalized_obs = (obs - mu) / sigma
```

1. `mu`의 값과 Shape은 무엇인가요?
2. `obs - mu`의 값을 모두 적어 보세요.
3. 나눗셈에서 `sigma`는 어떤 Shape으로 확장되나요?
4. `normalized_obs`의 값은 무엇인가요?
5. `normalized_obs.mean(dim=0)`은 얼마인가요?
6. 이번 예제에서 `mu`를 구할 때 `keepdim=False`로 변경해도 같은 결과가 나오나요?
7. 그 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[3., 20., 200.]]</code>이고 \((1,3)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[-2., -10., -100.], [0., 0., 0.], [2., 10., 100.]]</code>입니다. 가운데 행의 첫 번째 값은 \(3-3=0\)입니다.</span><br><span>3. 계산 시 \((3,3)\)으로 확장됩니다. 저장된 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">sigma</code>는 \((1,3)\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[-1., -1., -1.], [0., 0., 0.], [1., 1., 1.]]</code>입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[0., 0., 0.]</code>입니다. 각 열에서 같은 Batch의 평균을 뺐기 때문입니다.</span><br><span>6. 네. 이 예제의 정규화 결과는 같습니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">mu</code>의 Shape이 \((3,)\)이 되어도 마지막 축에 맞춰 \((1,3)\)으로 해석되기 때문입니다.</span></div>

### 그렇다면 keepdim은 언제 필요할까?

두 행, 세 열짜리 Tensor에서 각 행의 평균을 빼 보겠습니다.

```python
x = torch.tensor([[1., 2., 3.],
                  [4., 5., 6.]])
row_mean = x.mean(dim=1, keepdim=True)
print(row_mean)
print(x - row_mean)
```

```text
tensor([[2.],
        [5.]])
tensor([[-1.,  0.,  1.],
        [-1.,  0.,  1.]])
```

여기서 `keepdim=False`를 사용하면 평균의 Shape이 $$(2,)$$가 됩니다. 이 값은 $$(1,2)$$로 해석되므로 $$(2,3)$$과 뺄셈이 불가능합니다.

더 주의할 경우는 행과 열이 우연히 같은 경우입니다. $$(3,3)$$에서 행 평균을 $$(3,)$$으로 구해 빼면 오류 없이 실행되지만 첫 번째 행의 평균을 <strong>첫 번째 열 전체</strong>에서 빼게 됩니다. 어느 축의 평균을 뺐는지 확인하려면 계산 후 그 축을 따라 다시 평균을 구해 0에 가까운지 살펴보면 됩니다.

## 15-10. 표준편차 계산과 std()

앞 문제에서는 표준편차를 미리 제공했습니다. 직접 계산할 때는 `torch.std`의 `correction` 값에 따라 결과가 달라집니다.

예를 들어 $$[2,4,6]$$의 평균은 4입니다. 평균에서 얼마나 떨어져 있는지 계산하면 $$[-2,0,2]$$이고, 편차의 제곱을 모두 더하면 $$4+0+4=8$$입니다.

| 설정 | 분산을 구할 때의 분모 | 표준편차 |
|---|---|---|
| `correction=0` | $$N$$ | $$\sqrt{8/3}\approx1.633$$ |
| `correction=1` | $$N-1$$ | $$\sqrt{8/2}=2$$ |

`correction=0`은 현재 데이터 자체의 분산을 구할 때 사용합니다. `correction=1`은 표본 평균을 사용해 모집단의 분산을 추정할 때 분모를 보정합니다. PyTorch의 `std()` 기본 설정은 `correction=1`입니다.

```python
x = torch.tensor([2., 4., 6.])
print(x.std(correction=0))  # tensor(1.6330)
print(x.std(correction=1))  # tensor(2.)
```

### 이해도 확인 178

```python
x = torch.tensor([[1., 10.],
                  [3., 20.],
                  [5., 30.]])

mu = x.mean(dim=0, keepdim=True)
s1 = x.std(dim=0, keepdim=True, correction=1)
s0 = x.std(dim=0, keepdim=True, correction=0)
```

1. `mu`의 값과 Shape은 무엇인가요?
2. `s1`의 값과 Shape은 무엇인가요?
3. `s0`의 값과 Shape은 무엇인가요?
4. Batch Size가 1일 때 `correction=1`이면 분모가 얼마인가요?
5. 이 상태에서 Feature별 표준편차를 정상적으로 구할 수 있을까요?
6. 실제 로봇에서 관측 한 건을 받을 때마다 그 한 건으로 평균과 표준편차를 다시 구해 정규화하면 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[3., 20.]]</code>이고 \((1,2)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[2., 10.]]</code>이고 \((1,2)\)입니다. 편차 제곱합 8과 200을 각각 2로 나눈 뒤 제곱근을 구합니다.</span><br><span>3. 각 열의 값은 \(\sqrt{8/3}\)과 \(\sqrt{200/3}\)이고 \((1,2)\)입니다. 근삿값은 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1.6330, 8.1650]]</code>입니다.</span><br><span>4. \(1-1=0\)입니다.</span><br><span>5. 아니요. 이 경우 표준편차를 정의할 수 없어 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">NaN</code>이 나옵니다.</span><br><span>6. 적절하지 않습니다. 한 건의 평균은 자기 자신이므로 편차가 모두 0이 됩니다. 학습 중 누적한 통계가 필요합니다.</span></div>

### Sample이 하나라면 평균을 구하는 것이 의미가 있을까?

숫자 하나의 평균은 정의할 수 있습니다. 문제는 그 평균을 기준으로 같은 숫자가 얼마나 큰지 판단하려고 할 때 생깁니다.

현재 로봇의 속도가 0.3 m/s라면 한 건의 평균도 0.3 m/s입니다. 다음 순간 속도가 1.2 m/s로 바뀌더라도 그때의 한 건만 사용하면 평균도 1.2 m/s가 됩니다. 두 경우 모두 평균을 뺀 결과는 0입니다.

`correction=0`을 지정하면 이때 표준편차는 0입니다. 분모에 작은 수 $$\epsilon$$을 넣어도 분자가 이미 0이므로 서로 다른 두 속도를 구분할 수 없습니다. `correction=1`로 계산한 `NaN` 역시 $$\epsilon$$을 더해서 해결할 수 없습니다.

## 15-11. 실제 로봇에서의 Observation Normalization

그렇다면 실제 로봇에서 한 번에 Observation을 한 개씩만 수집하는 경우에는 어떻게 정규화해야 할까요?

학습 중 여러 환경에서 관측값을 모을 때, 각 Feature의 평균과 분산을 계속 갱신해 둡니다. 이 값을 각각 <strong>Running Mean</strong>과 <strong>Running Variance</strong>라고 합니다. 정책을 저장할 때 이 통계도 같이 저장하고, 평가와 배포 시에는 저장한 통계를 불러와 같은 변환을 적용합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="학습에서 저장해 둔 통계를 로봇의 각 관측값에 적용해 Actor에 전달합니다." width="660" height="215" viewBox="0 0 660 215" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>학습에서 저장해 둔 통계를 로봇의 각 관측값에 적용해 Actor에 전달합니다.</title>
<rect width="660" height="215" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="12" y="16" width="160" height="64" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="92.0" y="42.1" fill="#1b4c82" font-size="15" font-weight="600">학습 중 관측값</text>
<text x="92.0" y="64.1" fill="#1b4c82" font-size="15" font-weight="450">여러 환경과 시점</text>
<path d="M172 48 H235" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M230 44 L235 48 L230 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="238" y="16" width="163" height="64" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="319.5" y="42.1" fill="#152b40" font-size="15" font-weight="600">Feature별 통계</text>
<text x="319.5" y="64.1" fill="#152b40" font-size="15" font-weight="450">평균 μ, 분산 σ²</text>
<path d="M401 48 H467" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M462 44 L467 48 L462 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="470" y="16" width="177" height="64" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="558.5" y="42.1" fill="#152b40" font-size="15" font-weight="600">정책과 함께 저장</text>
<text x="558.5" y="64.1" fill="#152b40" font-size="15" font-weight="450">입력 순서와 단위</text>
<path d="M559 80 V97 Q559 106 550 106 H329 Q320 106 320 115 V130 M316 125 L320 130 L324 125" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="12" y="134" width="160" height="64" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="92.0" y="160.3" fill="#1b4c82" font-size="14" font-weight="600">로봇의 현재 관측값</text>
<text x="92.0" y="181.3" fill="#1b4c82" font-size="14" font-weight="450">Shape  (1, F)</text>
<path d="M172 166 H235" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M230 162 L235 166 L230 170" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="238" y="134" width="163" height="64" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="319.5" y="160.1" fill="#152b40" font-size="15" font-weight="600">저장한 통계 적용</text>
<text x="319.5" y="182.1" fill="#152b40" font-size="15" font-weight="450">Feature별 정규화</text>
<path d="M401 166 H467" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M462 162 L467 166 L462 170" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="470" y="134" width="177" height="64" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="558.5" y="160.1" fill="#152b40" font-size="15" font-weight="600">Actor 입력</text>
<text x="558.5" y="182.1" fill="#152b40" font-size="15" font-weight="450">Shape  (1, F)</text>
</g>
</svg>
</div>

예를 들어 학습 중 선속도의 평균이 0.6 m/s이고 표준편차가 0.3 m/s였다고 하겠습니다. 앞서 살펴본 두 관측값에 이 기준을 적용하면 결과가 달라집니다.

| 현재 선속도 | 학습 때 구한 통계로 정규화 | 결과 |
|---|---|---:|
| 0.3 m/s | $$(0.3-0.6)/0.3$$ | $$-1$$ |
| 1.2 m/s | $$(1.2-0.6)/0.3$$ | $$2$$ |

이제 한 번에 하나만 관측해도 학습 때의 평균보다 속도가 얼마나 느리거나 빠른지 나타낼 수 있습니다.

### 이해도 확인 179

실제 로봇에서 한 번의 관측으로 Feature 세 개를 얻었습니다. 계산을 간단하게 하기 위해 이번 문제에서는 $$\epsilon$$을 생략합니다.

```python
obs = torch.tensor([[-0.4, 1.0, 80.0]])
running_mean = torch.tensor([[0.0, 0.5, 50.0]])
running_var = torch.tensor([[0.04, 0.25, 400.0]])

std = torch.sqrt(running_var)
normalized_obs = (obs - running_mean) / std
```

1. 각 Feature의 표준편차는 얼마인가요?
2. 정규화된 Observation은 무엇인가요?
3. `normalized_obs`의 Shape은 무엇인가요?
4. 학습할 때 정규화를 사용했는데 실제 로봇에서 그 통계를 불러오지 않고 원래 관측값을 그대로 입력하면 어떤 문제가 생길까요?
5. 학습 때 m 단위였던 항목을 실제 로봇에서 cm 단위로 받는 경우 기존 통계를 그대로 적용해도 될까요?
6. Feature의 순서도 학습할 때와 동일해야 하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.2, 0.5, 20.0]]</code>입니다. 저장된 분산의 제곱근을 계산합니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[-2.0, 1.0, 1.5]]</code>입니다. 순서대로 \(-0.4/0.2\), \((1-0.5)/0.5\), \((80-50)/20\)입니다.</span><br><span>3. \((1,3)\)입니다. Batch 축도 그대로 유지됩니다.</span><br><span>4. 같은 상황에서도 모델이 학습 때와 다른 크기와 기준의 값을 받습니다. 특히 큰 수치의 Feature가 신경망 출력에 과도한 영향을 주어 예상과 다른 행동이 나올 수 있습니다.</span><br><span>5. 그대로 적용할 수 없습니다. 먼저 관측값을 m로 환산합니다. 통계를 cm 기준으로 바꾸려면 평균은 100배, 분산은 \(100^2\)배가 됩니다.</span><br><span>6. 네. 열마다 적용할 평균과 분산이 정해져 있고 신경망 첫 층의 Weight도 그 입력 순서에 맞춰 학습되었습니다.</span></div>

### 실제 로봇에 적용하기 전에 확인할 코드

학습에서 $$z=(x-\mu)/\sqrt{\mathrm{var}+\epsilon}$$을 사용했다고 가정하겠습니다. 아래는 학습 때 저장한 통계로 현재 관측값을 변환하는 예제입니다.

```python
def normalize_obs(obs, running_mean, running_var, eps=1e-8):
    assert obs.ndim == 2
    assert running_mean.shape == running_var.shape == (1, obs.shape[-1])
    assert torch.all(running_var >= 0)

    z = (obs - running_mean) / torch.sqrt(running_var + eps)
    assert torch.isfinite(z).all()
    return z

z = normalize_obs(obs, running_mean, running_var)
print(z.shape)  # torch.Size([1, 3])
```

실제로는 학습에 사용한 정규화 코드와 $$\epsilon$$의 위치 및 크기, Clipping 범위도 맞춰야 합니다. 이미 모델 내부에서 정규화한다면 외부에서 한 번 더 적용하지 않도록 확인합니다.

가장 간단한 확인 방법은 학습 때 사용했던 원본 Observation 한 건과 당시 정규화된 결과를 함께 저장해 두는 것입니다. 같은 원본을 로봇의 입력 처리 코드에 넣고 `torch.testing.assert_close`로 두 결과를 비교하면 모델을 실행하기 전에 전처리 차이를 찾을 수 있습니다.

---

## Chapter 15를 마치며

처음의 질문으로 돌아가 보겠습니다. $$(256,1)$$인 예측값과 $$(256,)$$인 Target을 빼면 Target이 마지막 축에 맞춰지므로 한 행에 오차가 256개씩 생깁니다. 두 값을 모두 $$(256,1)$$로 맞추면 경험마다 오차가 하나씩 남습니다.

반대로 256개 Sample에 같은 여섯 개의 행동 범위를 적용할 때는 $$(256,6)$$과 $$(6,)$$의 조합이 정확히 원하는 계산입니다.

| 계산 | 입력 Shape | 결과 Shape | 확인할 내용 |
|---|---|---|---|
| Critic 오차 | $$(B,1)$$과 $$(B,1)$$ | $$(B,1)$$ | 같은 경험의 예측값과 Target을 비교하는가? |
| 종료 Mask 적용 | $$(B,1)$$과 $$(B,1)$$ | $$(B,1)$$ | 종료된 행에서 미래 가치만 빠지는가? |
| Action Scaling | $$(B,6)$$과 $$(6,)$$ | $$(B,6)$$ | 행동 성분별 변환이 모든 Sample에 적용되는가? |
| 관측값 정규화 | $$(B,F)$$와 $$(1,F)$$ | $$(B,F)$$ | 학습 때와 같은 Feature에 같은 통계를 적용하는가? |

Broadcasting을 사용할 때는 먼저 <strong>어떤 원소끼리 계산하고, 어떤 값을 여러 곳에서 함께 사용할지</strong> 정해 두면 됩니다. Shape만 보고 판단하기 어려울 때는 서로 다른 숫자가 들어 있는 작은 Tensor를 만들어 첫 번째 행과 첫 번째 열을 직접 계산해 보세요.
