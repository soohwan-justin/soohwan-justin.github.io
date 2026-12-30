---
title: "Chapter 16. PyTorch 신경망 구현"
date: 2026-12-30 09:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: nn.Linear의 가중치를 직접 곱해 보고, 경로의 횡방향 Offset 다섯 개와 목표 선속도를 출력하는 Actor를 만듭니다. 학습 때의 관측 통계와 행동 범위를 저장하고 다시 불러오는 과정도 확인합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 16-1. nn.Linear

Chapter 15에서는 로봇에서 수집한 관측값을 정규화하고, Actor가 출력한 값에 Scale과 Bias를 적용했습니다. 그 사이에서 관측값 60개가 어떻게 행동 6개로 바뀔까요?

우선 신경망의 첫 번째 층부터 만들어 보겠습니다. 이번 장의 코드는 앞에서부터 순서대로 실행하면 됩니다.

```python
import torch
from torch import nn

layer = nn.Linear(3, 2)
x = torch.tensor([[1., 2., 3.]])
y = layer(x)

print(layer.weight.shape)  # torch.Size([2, 3])
print(layer.bias.shape)    # torch.Size([2])
print(y.shape)             # torch.Size([1, 2])
```

`nn.Linear(3, 2)`는 입력 성분 세 개를 받아 출력 두 개를 만드는 층입니다. 첫 번째 출력 뉴런은 입력 세 개에 각각 곱할 Weight 세 개와 Bias 한 개가 필요합니다. 두 번째 뉴런도 자기만의 Weight 세 개와 Bias 한 개를 가집니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="입력 세 개를 두 뉴런이 공유하지만 각 뉴런은 별도의 가중치와 편향을 사용합니다." width="660" height="176" viewBox="0 0 660 176" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>입력 세 개를 두 뉴런이 공유하지만 각 뉴런은 별도의 가중치와 편향을 사용합니다.</title>
<rect width="660" height="176" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="54" width="148" height="66" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="88.0" y="81.1" fill="#152b40" font-size="15" font-weight="600">입력 한 행</text>
<text x="88.0" y="103.1" fill="#152b40" font-size="15" font-weight="450">[x₁, x₂, x₃]</text>
<path d="M162 87 H189 Q195 87 195 81 V50 Q195 44 201 44 H229" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M224 40 L229 44 L224 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="232" y="14" width="206" height="60" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="335.0" y="38.1" fill="#1b4c82" font-size="15" font-weight="600">출력 뉴런 1</text>
<text x="335.0" y="60.1" fill="#1b4c82" font-size="15" font-weight="450">Weight 3개 + Bias 1개</text>
<path d="M438 44 H506" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M501 40 L506 44 L501 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="509" y="22" width="135" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="576.5" y="49.1" fill="#152b40" font-size="15" font-weight="600">출력 y₁</text>
<path d="M162 87 H189 Q195 87 195 93 V124 Q195 130 201 130 H229" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M224 126 L229 130 L224 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="232" y="100" width="206" height="60" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="335.0" y="124.1" fill="#1b4c82" font-size="15" font-weight="600">출력 뉴런 2</text>
<text x="335.0" y="146.1" fill="#1b4c82" font-size="15" font-weight="450">Weight 3개 + Bias 1개</text>
<path d="M438 130 H506" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M501 126 L506 130 L501 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="509" y="108" width="135" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="576.5" y="135.1" fill="#152b40" font-size="15" font-weight="600">출력 y₂</text>
</g>
</svg>
</div>

두 뉴런이 같은 입력을 받더라도 각자 사용하는 Weight와 Bias가 다르므로 출력값이 달라질 수 있습니다. 입력 성분이 $$I$$개, 출력 뉴런이 $$O$$개라면 학습할 원소는 $$OI+O=O(I+1)$$개입니다. `bias=False`를 지정하면 이 중 Bias가 빠집니다.

### 이해도 확인 180

```python
layer = nn.Linear(60, 256)
obs = torch.zeros(64, 60)
output = layer(obs)
```

1. 입력 Feature는 몇 개인가요?
2. 출력 뉴런은 몇 개인가요?
3. Batch Size는 얼마인가요?
4. Weight의 Shape과 원소 수는 얼마인가요?
5. Bias는 몇 개인가요?
6. 학습 가능한 전체 파라미터 원소 수는 얼마인가요?
7. `output`의 Shape은 무엇인가요?
8. Batch Size를 128로 변경하면 파라미터 수도 달라지나요?
9. `obs`가 모두 0이므로 `output`도 반드시 0일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 한 Sample에 60개입니다.</span><br><span>2. 256개입니다.</span><br><span>3. 64입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">obs</code>의 행 개수입니다.</span><br><span>4. \((256,60)\)이고 \(256\times60=15{,}360\)개입니다.</span><br><span>5. 출력 뉴런마다 한 개씩 256개입니다.</span><br><span>6. \(15{,}360+256=15{,}616\)개입니다.</span><br><span>7. \((64,256)\)입니다.</span><br><span>8. 아니요. 128개 Sample 모두 같은 Weight와 Bias를 사용합니다.</span><br><span>9. 아닙니다. 곱셈 결과가 0이어도 각 행에 Bias가 더해집니다. Bias의 초기값이 0이라는 보장은 없습니다.</span></div>

## 16-2. Forward 연산

이번에는 Weight와 Bias를 직접 지정하겠습니다. 그래야 손으로 계산한 결과와 PyTorch의 출력을 비교할 수 있습니다.

```python
layer = nn.Linear(3, 2)
with torch.no_grad():
    layer.weight.copy_(torch.tensor([[1., 2., 3.],
                                     [4., 5., 6.]]))
    layer.bias.copy_(torch.tensor([10., 20.]))

x = torch.tensor([[1., 2., 3.]])
print(layer(x))  # 첫 번째 행의 두 값은 24, 52
```

`copy_`는 기존 Tensor에 값을 복사합니다. 여기서는 직접 정한 초기값을 넣는 작업이므로 `torch.no_grad()` 안에서 복사했습니다. 이 범위를 벗어나면 해당 층을 다시 학습할 수 있습니다.

| 출력 뉴런 | Weight | 입력과의 내적 | Bias | 최종 출력 |
|---|---|---|---:|---:|
| 첫 번째 | `[1, 2, 3]` | $$1\times1+2\times2+3\times3=14$$ | 10 | 24 |
| 두 번째 | `[4, 5, 6]` | $$1\times4+2\times5+3\times6=32$$ | 20 | 52 |

두 뉴런의 출력을 한 행으로 묶으면 `[[24., 52.]]`가 됩니다. 그런데 이전 장에서 배운 행렬곱을 떠올려 보면 한 가지 의문이 생깁니다.

> 입력의 Shape은 $$(1,3)$$이고 Weight는 $$(2,3)$$입니다. 두 행렬을 그대로 곱할 수 없는데 `layer(x)`는 어떻게 계산했을까요?

## 16-3. PyTorch의 Weight 저장 방식

`nn.Linear`는 <strong>출력 뉴런 하나가 사용하는 Weight를 한 행에 저장</strong>합니다. 첫 번째 출력 뉴런에 연결된 세 Weight는 `layer.weight[0]`에 들어 있습니다.

행렬곱에서는 입력의 한 행과 오른쪽 행렬의 한 열을 곱합니다. 그래서 PyTorch에 저장된 Weight를 $$W$$라고 두면 순전파 식은 $$Y=XW^\top+b$$입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="가중치의 각 행이 전치행렬에서 같은 색의 열로 바뀝니다." width="660" height="195" viewBox="0 0 660 195" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>가중치의 각 행이 전치행렬에서 같은 색의 열로 바뀝니다.</title>
<rect width="660" height="195" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="135" y="29.1" fill="#1b4c82" font-size="15" font-weight="600">저장된 W  (2, 3)</text>
<text x="506" y="29.1" fill="#1b4c82" font-size="15" font-weight="600">행렬곱에 쓰는 Wᵀ  (3, 2)</text>
<rect x="26" y="68" width="66" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="59.0" y="93.8" fill="#152b40" font-size="17" font-weight="600">1</text>
<rect x="433" y="44" width="68" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="467.0" y="69.8" fill="#152b40" font-size="17" font-weight="600">1</text>
<rect x="102" y="68" width="66" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="135.0" y="93.8" fill="#152b40" font-size="17" font-weight="600">2</text>
<rect x="433" y="92" width="68" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="467.0" y="117.8" fill="#152b40" font-size="17" font-weight="600">2</text>
<rect x="178" y="68" width="66" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="211.0" y="93.8" fill="#152b40" font-size="17" font-weight="600">3</text>
<rect x="433" y="140" width="68" height="40" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="467.0" y="165.8" fill="#152b40" font-size="17" font-weight="600">3</text>
<rect x="26" y="116" width="66" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="59.0" y="141.8" fill="#152b40" font-size="17" font-weight="600">4</text>
<rect x="510" y="44" width="68" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="544.0" y="69.8" fill="#152b40" font-size="17" font-weight="600">4</text>
<rect x="102" y="116" width="66" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="135.0" y="141.8" fill="#152b40" font-size="17" font-weight="600">5</text>
<rect x="510" y="92" width="68" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="544.0" y="117.8" fill="#152b40" font-size="17" font-weight="600">5</text>
<rect x="178" y="116" width="66" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="211.0" y="141.8" fill="#152b40" font-size="17" font-weight="600">6</text>
<rect x="510" y="140" width="68" height="40" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="544.0" y="165.8" fill="#152b40" font-size="17" font-weight="600">6</text>
<path d="M267 112 H402" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M397 108 L402 112 L397 116" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<text x="332" y="94.8" fill="#1b4c82" font-size="14" font-weight="600">전치</text>
</g>
</svg>
</div>

이전 장에서 $$Y=XW+b$$라고 쓸 때는 입력 성분을 행에, 출력 뉴런을 열에 배치했습니다. 이번에는 저장한 행렬의 방향이 바뀌었습니다. 한 뉴런의 출력을 구할 때 곱하고 더하는 값은 같습니다.

### 이해도 확인 181

```python
x = torch.tensor([[1., 2., 3.],
                  [4., 5., 6.]])
weight = torch.tensor([[1., 2., 3.],
                       [4., 5., 6.]])
bias = torch.tensor([10., 20.])
```

위에서 만든 `layer`에는 이 Weight와 Bias가 들어 있습니다.

1. `layer.weight.shape`은 무엇인가요?
2. `layer.bias.shape`은 무엇인가요?
3. `layer.weight.T.shape`은 무엇인가요?
4. `x @ weight`는 가능한가요?
5. `x @ weight.T`의 값을 구해 보세요.
6. `layer(x)`의 최종 출력은 무엇인가요?
7. `layer.weight[0]`은 무엇을 의미하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((2,3)\)입니다.</span><br><span>2. \((2,)\)입니다. 두 Sample에 같은 Bias가 사용됩니다.</span><br><span>3. \((3,2)\)입니다.</span><br><span>4. 불가능합니다. 왼쪽의 열 개수 3과 오른쪽의 행 개수 2가 다릅니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[14., 32.], [32., 77.]]</code>입니다.</span><br><span>6. 두 행에 각각 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[10., 20.]</code>을 더해 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[24., 52.], [42., 97.]]</code>이 됩니다.</span><br><span>7. 첫 번째 출력 뉴런이 입력 세 개에 곱하는 Weight입니다. 첫 번째 Sample에만 사용하는 값은 아닙니다.</span></div>

```python
torch.testing.assert_close(layer(x), x @ weight.T + bias)
```

## 16-4. Activation Function

두 개의 Linear 층을 순서대로 연결한다고 가정하겠습니다. 첫 번째 층의 출력이 $$h=2x+1$$이고 두 번째 층의 출력이 $$y=3h-4$$라면 대입한 결과는 $$y=6x-1$$입니다. 같은 계산을 한 층으로도 표현할 수 있습니다.

두 층 사이에 ReLU를 넣으면 $$y=3\max(0,2x+1)-4$$가 됩니다. $$x$$가 $$-0.5$$보다 작으면 출력은 $$-4$$로 일정하고, 그보다 크면 입력에 따라 증가합니다. 이렇게 입력 구간에 따라 기울기를 다르게 만들 수 있습니다.

### 이해도 확인 182

```python
layer1 = nn.Linear(3, 2)
relu = nn.ReLU()
with torch.no_grad():
    layer1.weight.copy_(torch.tensor([[ 1., -1.,  2.],
                                      [-2.,  1., -1.]]))
    layer1.bias.copy_(torch.tensor([-1., 2.]))

x = torch.tensor([[1., 2., 3.],
                  [2., 1., 0.]])
z1 = layer1(x)
h1 = relu(z1)
```

1. `layer1.weight.T`의 값과 Shape은 무엇인가요?
2. `x @ layer1.weight.T`의 값은 무엇인가요?
3. Bias를 더한 `z1`은 얼마인가요?
4. ReLU를 통과한 `h1`은 얼마인가요?
5. `h1`의 Shape은 무엇인가요?
6. 이 층과 ReLU의 학습 파라미터 원소는 총 몇 개인가요?
7. `nn.Linear(3, 2, bias=False)`를 사용하면 몇 개인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1., -2.], [-1., 1.], [2., -1.]]</code>이고 \((3,2)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[5., -3.], [1., -3.]]</code>입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[4., -1.], [0., -1.]]</code>입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[4., 0.], [0., 0.]]</code>입니다.</span><br><span>5. \((2,2)\)입니다. ReLU는 각 원소에 적용되며 Shape을 유지합니다.</span><br><span>6. \(2\times3+2=8\)개입니다. ReLU에는 학습할 파라미터가 없습니다.</span><br><span>7. Weight 여섯 개만 남습니다.</span></div>

## 16-5. 여러 개의 Layer 연결하기

이제 `h1`을 입력으로 받아 각 상태의 가치 $$V(s)$$를 하나씩 출력하는 작은 Critic을 만들겠습니다. 앞의 층이 출력한 Feature가 두 개이므로 두 번째 층의 `in_features`는 2입니다.

### 이해도 확인 183

```python
layer2 = nn.Linear(2, 1)
with torch.no_grad():
    layer2.weight.copy_(torch.tensor([[-2., 3.]]))
    layer2.bias.copy_(torch.tensor([1.]))

h1 = relu(layer1(x))
value = layer2(h1)
```

1. `layer2.weight`의 Shape은 무엇인가요?
2. `layer2.weight.T`는 어떻게 되나요?
3. `h1 @ layer2.weight.T`의 값은 무엇인가요?
4. `layer2(h1)`의 값은 무엇인가요?
5. 최종 출력의 Shape은 무엇인가요?
6. 두 Linear 층의 전체 파라미터 원소 수는 얼마인가요?
7. 출력에 ReLU를 한 번 더 적용하면 어떻게 되나요?
8. 음수인 Return도 가능한 환경에서 이 출력 방식은 어떤 문제가 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((1,2)\)입니다.</span><br><span>2. \((2,1)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[-8.], [0.]]</code>입니다. 첫 번째 Sample은 \(4\times(-2)+0\times3=-8\)입니다.</span><br><span>4. Bias 1을 더해 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[-7.], [1.]]</code>이 됩니다.</span><br><span>5. \((2,1)\)입니다. 두 상태에 가치가 하나씩 있습니다.</span><br><span>6. 첫 번째 층 8개와 두 번째 층 3개를 합쳐 11개입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.], [1.]]</code>이 됩니다.</span><br><span>8. 실제 가치가 음수인 상태도 0 이상으로만 예측할 수 있습니다. 이런 Critic은 마지막 Linear의 출력을 그대로 사용할 수 있습니다.</span></div>

## 16-6. nn.Sequential

앞에서 만든 세 모듈은 첫 번째 층의 출력이 그대로 다음 층의 입력이 됩니다. 이런 구조는 `nn.Sequential`로 묶어도 같은 계산을 수행합니다.

```python
critic = nn.Sequential(layer1, relu, layer2)
torch.testing.assert_close(critic(x), value)
```

이미 만든 모듈을 전달했으므로 앞에서 지정한 Weight와 Bias를 그대로 사용합니다. 반대로 `nn.Linear(3, 2)`를 새로 생성해 넣으면 크기가 같아도 새 초기값을 갖습니다.

이번에는 관측값 60개에서 행동 6개를 계산하는 Actor를 구성하겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="관측 60개가 은닉층 256개와 128개를 지나 행동 6개로 바뀝니다." width="660" height="102" viewBox="0 0 660 102" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>관측 60개가 은닉층 256개와 128개를 지나 행동 6개로 바뀝니다.</title>
<rect width="660" height="102" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="20" width="97" height="62" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="62.5" y="45.3" fill="#152b40" font-size="14" font-weight="600">관측값</text>
<text x="62.5" y="66.3" fill="#152b40" font-size="14" font-weight="450">60개</text>
<path d="M111 51 H148.33333333333334" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M143.33333333333334 47 L148.33333333333334 51 L143.33333333333334 55" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="151.33333333333334" y="20" width="138" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="220.33333333333334" y="45.3" fill="#1b4c82" font-size="14" font-weight="600">Linear + ReLU</text>
<text x="220.33333333333334" y="66.3" fill="#1b4c82" font-size="14" font-weight="450">256개</text>
<path d="M289.33333333333337 51 H326.6666666666667" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M321.6666666666667 47 L326.6666666666667 51 L321.6666666666667 55" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="329.6666666666667" y="20" width="138" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="398.6666666666667" y="45.3" fill="#1b4c82" font-size="14" font-weight="600">Linear + ReLU</text>
<text x="398.6666666666667" y="66.3" fill="#1b4c82" font-size="14" font-weight="450">128개</text>
<path d="M467.6666666666667 51 H505.0" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M500.0 47 L505.0 51 L500.0 55" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="508.0" y="20" width="138" height="62" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="577.0" y="45.3" fill="#152b40" font-size="14" font-weight="600">Linear + Tanh</text>
<text x="577.0" y="66.3" fill="#152b40" font-size="14" font-weight="450">행동 6개</text>
</g>
</svg>
</div>

### 이해도 확인 184

```python
actor = nn.Sequential(
    nn.Linear(60, 256),
    nn.ReLU(),
    nn.Linear(256, 128),
    nn.ReLU(),
    nn.Linear(128, 6),
    nn.Tanh(),
)
obs = torch.zeros(64, 60)
action = actor(obs)
```

1. `action`의 Shape은 무엇인가요?
2. `actor[0].weight`의 Shape은 무엇인가요?
3. `actor[2].weight`는 어떻게 되나요?
4. `actor[4].bias`의 Shape은 무엇인가요?
5. `actor[5]`는 어떤 모듈인가요?
6. 학습할 파라미터가 있는 층은 몇 개인가요?
7. 전체 학습 파라미터 원소 수는 몇 개인가요?
8. Actor의 마지막 층에 Tanh를 사용한 이유는 무엇인가요?
9. 이 출력을 MPPI에 전달하기 전에 어떤 과정이 필요한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((64,6)\)입니다.</span><br><span>2. \((256,60)\)입니다.</span><br><span>3. \((128,256)\)입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">actor[1]</code>은 ReLU입니다.</span><br><span>4. \((6,)\)입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">nn.Tanh()</code>입니다.</span><br><span>6. Linear 층 세 개입니다.</span><br><span>7. \(256(60+1)+128(256+1)+6(128+1)=49{,}286\)개입니다.</span><br><span>8. 각 출력을 \(-1\)에서 \(1\) 사이로 제한해 정해 둔 물리량 범위에 대응시키기 위해서입니다.</span><br><span>9. 각 성분을 경로의 횡방향 Offset과 목표 선속도의 단위 및 범위에 맞춰 변환해야 합니다.</span></div>

한 번은 직접 계산하고 다음 코드로 확인해 보세요. `len(list(actor.parameters()))`는 Parameter Tensor의 개수를 세고, `numel()`은 Tensor 안의 원소 수를 셉니다.

```python
for name, p in actor.named_parameters():
    print(name, tuple(p.shape), p.numel())

print(sum(p.numel() for p in actor.parameters() if p.requires_grad))
```

## 16-7. Actor Network와 Action Scaling 결합

Actor가 내놓은 $$u$$의 마지막 값이 $$-0.5$$라고 하겠습니다. 목표 선속도 범위가 0 ~ 2 m/s라면 로봇에 전달할 값은 몇 m/s일까요?

Chapter 15에서 구한 식을 다시 사용하겠습니다. 최솟값을 $$l$$, 최댓값을 $$h$$라고 하면 $$\mathrm{scale}=(h-l)/2$$, $$\mathrm{bias}=(h+l)/2$$이고 최종 행동은 $$a=u\odot\mathrm{scale}+\mathrm{bias}$$입니다. 여기서 $$\odot$$는 같은 위치의 성분끼리 곱하는 연산입니다.

### 이해도 확인 185

```python
action_min = torch.tensor([-0.5, -0.5, -1., -1., -1.5, 0.])
action_max = torch.tensor([ 0.5,  0.5,  1.,  1.,  1.5, 2.])
raw_action = torch.tensor([[0.4, -0.2, 0.8, -0.6, 0.4, -0.5]])

action_scale = (action_max - action_min) / 2
action_bias = (action_max + action_min) / 2

action = raw_action * action_scale + action_bias
path_offsets = action[:, :5]
v_ref = action[:, 5:6]
```

1. `action_scale`의 값과 Shape은 무엇인가요?
2. `action_bias`의 값과 Shape은 무엇인가요?
3. 최종 `action`의 값과 Shape은 무엇인가요?
4. `path_offsets`의 값과 Shape은 무엇인가요?
5. `v_ref`의 값과 Shape은 무엇인가요?
6. 최대 선속도를 1 m/s로 바꾸려면 어떤 값을 수정해야 하나요?
7. 이렇게 변경해도 기존 정책의 주행 성능이 유지될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[0.5, 0.5, 1., 1., 1.5, 1.]</code>이고 \((6,)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[0., 0., 0., 0., 0., 1.]</code>이고 \((6,)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.2, -0.1, 0.8, -0.6, 0.6, 0.5]]</code>이고 \((1,6)\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.2, -0.1, 0.8, -0.6, 0.6]]</code>이고 \((1,5)\)입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.5]]</code>이고 \((1,1)\)입니다. 마지막 열을 슬라이스로 선택했습니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action_max[-1]</code>을 1로 설정하고 Scale과 Bias를 다시 계산합니다. 둘의 마지막 값이 각각 0.5가 됩니다.</span><br><span>7. 보장할 수 없습니다. 같은 출력으로 다른 속도를 명령하면 이후에 관측하는 상태와 보상이 달라질 수 있습니다.</span></div>

## 16-8. Action Scaling 변경과 Clipping의 차이

최대 선속도를 2 m/s에서 1 m/s로 낮추고 싶습니다. 두 가지 방법을 비교해 보겠습니다.

- <strong>방법 A</strong>는 처음부터 0 ~ 1 m/s 범위로 변환합니다. $$v_A=0.5u+0.5$$입니다.
- <strong>방법 B</strong>는 기존 범위로 변환한 다음 1 m/s를 초과한 부분만 제한합니다. $$v_B=\min(u+1,1)$$입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="범위를 바꾸면 전체 구간의 기울기가 바뀌고 상한을 적용하면 상한 위에서 속도가 일정해집니다." width="660" height="282" viewBox="0 0 660 282" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>범위를 바꾸면 전체 구간의 기울기가 바뀌고 상한을 적용하면 상한 위에서 속도가 일정해집니다.</title>
<rect width="660" height="282" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="173" y="27.1" fill="#1b4c82" font-size="15" font-weight="600">A   범위 변경</text>
<path d="M55 49 V189 H290" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<text x="55" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">−1</text>
<text x="172" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">0</text>
<text x="289" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">1</text>
<text x="37" y="193.4" fill="#1b4c82" font-size="13" font-weight="600">0</text>
<text x="37" y="53.4" fill="#1b4c82" font-size="13" font-weight="600">1</text>
<path d="M55 49 H290" fill="none" stroke="#d6dfe8" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<path d="M172 49 V189" fill="none" stroke="#d6dfe8" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<polyline points="55,189 172,119 289,49" stroke="#447bbb" stroke-width="3" fill="none"/>
<circle cx="55" cy="189" r="4" fill="#447bbb"/>
<circle cx="172" cy="119" r="4" fill="#447bbb"/>
<circle cx="289" cy="49" r="4" fill="#447bbb"/>
<text x="172" y="237.1" fill="#447bbb" font-size="15" font-weight="600">v = 0.5u + 0.5</text>
<text x="502" y="27.1" fill="#1b4c82" font-size="15" font-weight="600">B   상한 적용</text>
<path d="M384 49 V189 H619" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<text x="384" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">−1</text>
<text x="501" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">0</text>
<text x="618" y="210.4" fill="#1b4c82" font-size="13" font-weight="600">1</text>
<text x="366" y="193.4" fill="#1b4c82" font-size="13" font-weight="600">0</text>
<text x="366" y="53.4" fill="#1b4c82" font-size="13" font-weight="600">1</text>
<path d="M384 49 H619" fill="none" stroke="#d6dfe8" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<path d="M501 49 V189" fill="none" stroke="#d6dfe8" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<polyline points="384,189 501,49 618,49" stroke="#608545" stroke-width="3" fill="none"/>
<circle cx="384" cy="189" r="4" fill="#608545"/>
<circle cx="501" cy="49" r="4" fill="#608545"/>
<circle cx="618" cy="49" r="4" fill="#608545"/>
<text x="501" y="237.1" fill="#608545" font-size="15" font-weight="600">v = min(u + 1, 1)</text>
<text x="330" y="265.8" fill="#294663" font-size="14" font-weight="500">가로축  Tanh 출력 u     ·     세로축  목표 선속도 v (m/s)</text>
</g>
</svg>
</div>

예를 들어 $$u=-0.4$$이면 기존 명령은 0.6 m/s입니다. 방법 A에서는 0.3 m/s로 바뀌고 방법 B에서는 0.6 m/s로 유지됩니다. 상한을 넘지 않은 명령에도 차이가 생깁니다.

### 이해도 확인 186

```python
u = torch.tensor([0.1, 0.9])
v_a = 0.5 * u + 0.5
v_b = torch.clamp(u + 1.0, max=1.0)
```

1. 기존 속도 명령에서 상한을 초과하는 값만 제한하는 방식은 무엇인가요?
2. 방법 B에서 $$u=0.1$$과 $$u=0.9$$는 각각 몇 m/s가 되나요?
3. 서로 다른 Actor 출력이 같은 선속도 명령이 될 수 있나요?
4. 두 출력의 차이가 선속도에도 남는 방식은 무엇인가요?
5. 기존 정책을 유지하며 일시적으로 상한만 적용하려면 어느 방식이 목적에 맞나요?
6. 처음부터 0 ~ 1 m/s를 전체 행동 범위로 사용할 정책을 학습한다면 어느 방식을 선택할 수 있을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 방법 B인 Clipping입니다.</span><br><span>2. 변환 후 1.1과 1.9이므로 제한을 적용하면 둘 다 1.0 m/s입니다.</span><br><span>3. 네. 방법 B에서 상한 이상인 명령은 모두 1.0 m/s가 됩니다.</span><br><span>4. 방법 A입니다. 각각 0.55와 0.95 m/s입니다.</span><br><span>5. 방법 B입니다. 상한 이하의 기존 명령이 유지됩니다. 달라진 조건에서의 성능은 별도로 확인해야 합니다.</span><br><span>6. 방법 A입니다. 학습과 배포에 같은 변환을 사용합니다.</span></div>

## 16-9. nn.Module로 Actor 만들기

이제 신경망의 출력에 별도로 수행했던 연산을 하나씩 Actor 안으로 옮기겠습니다. 먼저 각 층에 이름을 붙이고 직접 호출해 보겠습니다.

```python
class Actor(nn.Module):
    def __init__(self):
        super().__init__()
        self.fc1 = nn.Linear(60, 256)
        self.fc2 = nn.Linear(256, 128)
        self.fc3 = nn.Linear(128, 6)

    def forward(self, obs):
        h1 = torch.relu(self.fc1(obs))
        h2 = torch.relu(self.fc2(h1))
        raw_action = torch.tanh(self.fc3(h2))
        return raw_action

actor = Actor()
obs = torch.zeros(64, 60)
raw_action = actor(obs)
```

`actor = Actor()`를 실행할 때 모듈이 생성됩니다. 그 뒤 로봇이 새 관측값을 받을 때마다 `actor(obs)`를 호출하면 PyTorch가 `forward`를 실행합니다. 같은 객체를 반복해서 사용하면 앞에서 학습한 층을 계속 사용할 수 있습니다.

### 이해도 확인 187

1. 세 개의 Linear 층이 생성되는 함수는 무엇인가요?
2. `actor(obs)`를 호출하면 입력을 계산하는 함수는 무엇인가요?
3. `h1`의 Shape은 무엇인가요?
4. `h2`의 Shape은 무엇인가요?
5. `raw_action`의 Shape은 무엇인가요?
6. 같은 `actor`를 다시 호출하면 Weight가 다시 초기화되나요?
7. `actor(obs)` 호출로 물리 단위의 행동까지 얻으려면 어느 함수에서 Scaling을 적용해야 하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">__init__()</code>입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">forward()</code>입니다.</span><br><span>3. \((64,256)\)입니다.</span><br><span>4. \((64,128)\)입니다.</span><br><span>5. \((64,6)\)입니다.</span><br><span>6. 아니요. 이미 생성한 Linear 층을 사용합니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">forward</code>에서 Tanh 출력에 Scale과 Bias를 적용해 반환합니다. 변환에 쓰는 상수는 생성할 때 준비합니다.</span></div>



## 16-10. register_buffer()

`action_scale`과 `action_bias`는 로봇의 행동 범위로부터 계산했습니다. 신경망을 저장하고 불러올 때 이 값들도 함께 관리하고 싶습니다. 그런데 Linear 층의 Bias처럼 학습할 때마다 바뀌어도 될까요?

같은 Bias라는 이름을 쓰지만 두 값의 역할은 다릅니다. `nn.Linear`의 Bias는 학습을 통해 결정됩니다. 선속도 변환에 사용하는 Bias는 허용 범위의 중앙값입니다. 이 값을 모델에 등록하는 방법이 `register_buffer`입니다.

```python
def make_network():
    return nn.Sequential(
        nn.Linear(60, 256), nn.ReLU(),
        nn.Linear(256, 128), nn.ReLU(),
        nn.Linear(128, 6), nn.Tanh(),
    )

class ScaledActor(nn.Module):
    def __init__(self, low, high):
        super().__init__()
        self.network = make_network()
        self.register_buffer("action_scale", (high - low) / 2)
        self.register_buffer("action_bias", (high + low) / 2)

    def forward(self, obs):
        raw_action = self.network(obs)
        return raw_action * self.action_scale + self.action_bias

actor = ScaledActor(action_min, action_max)
action = actor(torch.zeros(64, 60))
```

| 모듈에 보관하는 방법 | `parameters()` | `state_dict()` | `model.to(device)`를 따라 이동 |
|---|---|---|---|
| `nn.Parameter` | 포함 | 포함 | O |
| 기본 설정으로 등록한 Buffer | 제외 | 포함 | O |
| `self.x = torch.tensor(...)`로 넣은 일반 속성 | 제외 | 제외 | X |

위 표에서 Buffer는 기본 설정인 `persistent=True`를 사용했습니다. `persistent=False`로 등록하면 기기 이동은 함께 이루어지지만 `state_dict()`에는 저장되지 않습니다.

### 이해도 확인 188

1. `action_scale`과 `action_bias`의 Shape은 각각 무엇인가요?
2. `self.network(obs)`가 출력한 `raw_action`의 Shape은 무엇인가요?
3. Scale과 Bias를 적용한 최종 `action`의 Shape은 무엇인가요?
4. `actor.parameters()`를 전달받은 Optimizer가 이 두 Buffer를 업데이트하나요?
5. 두 Buffer를 추가했으므로 학습 파라미터가 12개 증가했나요?
6. 두 값을 학습 가능한 Parameter로 등록하고 함께 최적화하면 어떤 일이 생길 수 있나요?
7. Chapter 15에서 사용한 Running Mean과 Running Variance도 Buffer로 관리할 수 있나요?
8. Buffer로 등록한 뒤에는 값이 영구히 고정되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 둘 다 \((6,)\)입니다.</span><br><span>2. \((64,6)\)입니다.</span><br><span>3. \((64,6)\)입니다. 같은 변환을 64개 Sample에 적용합니다.</span><br><span>4. 아니요. 두 Buffer는 해당 파라미터 목록에 들어 있지 않습니다.</span><br><span>5. 아니요. 저장되는 원소는 12개 늘었지만 학습 파라미터 수는 49,286개로 같습니다.</span><br><span>6. Scale과 Bias가 바뀌면서 의도했던 물리적 행동 범위도 달라질 수 있습니다.</span><br><span>7. 네. 통계를 계산하는 코드에서 값을 갱신하고 모델과 함께 저장할 수 있습니다.</span><br><span>8. 아니요. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">copy_()</code>나 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">add_()</code>로 수정하거나 저장한 값을 불러올 수 있습니다.</span></div>

## 16-11. Buffer 업데이트

관측값의 평균과 분산을 Buffer로 등록했다면 로봇이 매번 새로운 관측값을 넣을 때마다 평균도 자동으로 갱신될까요?

```python
class Normalizer(nn.Module):
    def __init__(self, n):
        super().__init__()
        self.register_buffer("obs_mean", torch.zeros(n))
        self.register_buffer("obs_var", torch.ones(n))

    @torch.no_grad()
    def update_stats(self, mean, var):
        self.obs_mean.copy_(mean)
        self.obs_var.copy_(var)

    def forward(self, obs):
        return (obs - self.obs_mean) / torch.sqrt(self.obs_var + 1e-8)
```

이 예제는 다른 곳에서 계산한 누적 평균과 분산을 전달받습니다. `update_stats()`는 그 값으로 Buffer를 갱신하고, `forward()`는 현재 저장된 통계를 읽습니다. 두 메서드를 따로 호출하므로 어느 시점에 어떤 통계가 사용되는지 구분할 수 있습니다.

### 이해도 확인 189

```python
class Test(nn.Module):
    def __init__(self):
        super().__init__()
        self.register_buffer("value", torch.tensor([10.]))

    def update(self):
        self.value.add_(5.)

    def forward(self, x):
        return x * self.value

model = Test()
x = torch.tensor([2.])
y1 = model(x)
model.update()
y2 = model(x)
model.update()
y3 = model(x)
```

1. `y1`은 얼마인가요?
2. `y2`는 얼마인가요?
3. `y3`는 얼마인가요?
4. 마지막 `model.value`는 얼마인가요?
5. 생성자는 몇 번 실행되었나요?
6. Optimizer 없이도 값이 바뀐 이유는 무엇인가요?
7. 위의 Normalizer에서 저장한 통계를 불러온 후 `update_stats()`를 호출하지 않으면 어떻게 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[20.]</code>입니다. 처음 저장된 값은 10입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[30.]</code>입니다. 첫 번째 호출로 Buffer가 15가 됩니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[40.]</code>입니다. 두 번째 호출로 Buffer가 20이 됩니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">tensor([20.])</code>입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">Test()</code>를 실행한 한 번입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">update()</code>가 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">add_()</code>를 사용해 Buffer 자체에 5를 더했습니다.</span><br><span>7. 이 구현의 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">forward()</code>는 통계를 읽기만 하므로 불러온 평균과 분산이 유지됩니다.</span></div>

## 16-12. train()과 eval()

이번에는 같은 모듈에서 학습 중에만 Buffer가 갱신되도록 만들겠습니다.

`model.train()`은 `model.training`을 `True`로 바꾸고 `model.eval()`은 `False`로 바꿉니다. 이 상태는 하위 모듈에도 전달됩니다. 예를 들어 Dropout은 평가 모드에서 입력을 그대로 통과시킵니다. 직접 만든 메서드도 `self.training`을 확인하도록 작성할 수 있습니다.

### 이해도 확인 190

```python
class ModeTest(Test):
    def update(self):
        if self.training:
            self.value.add_(5.)

model = ModeTest()
x = torch.tensor([2.])

model.update()
y1 = model(x)

model.eval()
model.update()
y2 = model(x)
model.update()
y3 = model(x)

model.train()
model.update()
y4 = model(x)
```

1. `y1`은 얼마인가요?
2. `y2`는 얼마인가요?
3. `y3`는 얼마인가요?
4. `y4`는 얼마인가요?
5. 마지막 `model.value`의 값은 무엇인가요?
6. `eval()` 상태에서도 `forward`를 실행할 수 있나요?
7. `if self.training` 조건을 제거하면 평가 모드에서도 `update()`가 Buffer를 변경하나요?
8. `model.eval()`만 호출하면 Gradient 계산을 위한 기록도 중단되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[30.]</code>입니다. 생성 직후에는 학습 모드이므로 10에 5가 더해집니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[30.]</code>입니다. 평가 모드에서 조건문을 통과하지 않습니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[30.]</code>입니다. Buffer가 15로 유지됩니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[40.]</code>입니다. 학습 모드에서 다시 5가 더해집니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">tensor([20.])</code>입니다.</span><br><span>6. 네. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y2</code>와 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y3</code>를 계산할 때도 실행했습니다.</span><br><span>7. 네. 평가 모드가 사용자 코드의 쓰기 연산을 막지는 않습니다.</span><br><span>8. 아니요. 추론에서 연산 기록을 끄려면 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.no_grad()</code> 등을 함께 사용합니다.</span></div>

같은 `model.eval()`이라도 Linear, ReLU, Tanh만 있는 앞의 Actor는 학습 모드와 평가 모드의 계산식이 같습니다. 이 모델의 입력이 같고 파라미터와 Buffer가 같다면 두 모드의 출력도 같습니다.

## 16-13. state_dict()로 모델 저장하고 불러오기

`ScaledActor`의 신경망과 행동 범위를 저장해 보겠습니다. 먼저 이름과 Shape을 출력하면 어떤 값을 복원할 수 있는지 확인할 수 있습니다.

```python
state = actor.state_dict()
for name, tensor in state.items():
    print(name, tuple(tensor.shape))

torch.save(state, "scaled_actor.pt")
```

```text
action_scale (6,)
action_bias (6,)
network.0.weight (256, 60)
network.0.bias (256,)
network.2.weight (128, 256)
network.2.bias (128,)
network.4.weight (6, 128)
network.4.bias (6,)
```

이제 최대 선속도를 1 m/s로 설정해 새 Actor를 생성하고, 최대 선속도 2 m/s로 저장했던 파일을 불러오겠습니다.

```python
new_max = action_max.clone()
new_max[-1] = 1.0
restored = ScaledActor(action_min, new_max)
before = restored.action_scale.clone()

saved = torch.load("scaled_actor.pt", map_location="cpu", weights_only=True)
restored.load_state_dict(saved)
after = restored.action_scale.clone()
```

### 이해도 확인 191

1. 저장한 `state_dict`에는 Key가 몇 개 있나요?
2. 그중 Parameter에 해당하는 Key는 몇 개인가요?
3. Buffer에 해당하는 Key는 몇 개인가요?
4. 저장한 Tensor의 전체 원소 수는 몇 개인가요?
5. ReLU와 Tanh에 해당하는 Key가 없는 이유는 무엇인가요?
6. 첫 번째 층을 `nn.Linear(60, 128)`로 변경해 기존 Weight를 그대로 불러올 수 있나요?
7. `before[-1]`과 `after[-1]`은 각각 얼마인가요?
8. `load_state_dict`가 자동으로 평가 모드까지 설정하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 8개입니다.</span><br><span>2. Linear 세 층의 Weight와 Bias이므로 6개입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action_scale</code>과 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action_bias</code> 두 개입니다.</span><br><span>4. \(49{,}286+6+6=49{,}298\)개입니다.</span><br><span>5. 이 두 모듈에는 저장할 Parameter나 Buffer가 없습니다.</span><br><span>6. 아니요. 저장된 \((256,60)\)과 새 층의 \((128,60)\)이 다릅니다. 같은 Key의 크기 불일치는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">strict=False</code>만으로 해결되지 않습니다.</span><br><span>7. 0.5와 1입니다. 저장된 Scale이 생성자의 초기값을 덮어씁니다. Bias도 복원됩니다.</span><br><span>8. 아니요. 추론 전에 별도로 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">restored.eval()</code>을 호출합니다.</span></div>

`state_dict()`는 모델을 구성하는 Python 코드나 관측 성분의 의미까지 저장하지 않습니다. 배포 시에는 네트워크 구조와 Feature 순서, 단위도 함께 맞춰야 합니다. 메모리에 현재 상태를 복사해 보관하려면 Tensor를 복제하거나 `copy.deepcopy`를 사용합니다. 반환된 사전은 원본 Tensor의 저장 공간을 공유할 수 있기 때문입니다.

## 16-14. 실제 배포를 위한 Actor 구성

지금까지 따로 구현했던 관측값 정규화, 신경망, Action Scaling을 한 모듈로 묶겠습니다. 이 모듈의 입력은 정규화하기 전의 관측값이고 출력은 물리 단위로 변환한 명령입니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="배포 Actor가 정규화와 행동 범위 변환을 모두 수행하고 경로와 속도 명령을 출력합니다." width="660" height="184" viewBox="0 0 660 184" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>배포 Actor가 정규화와 행동 범위 변환을 모두 수행하고 경로와 속도 명령을 출력합니다.</title>
<rect width="660" height="184" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="22" width="108" height="62" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="68.0" y="47.3" fill="#152b40" font-size="14" font-weight="600">원본 관측값</text>
<text x="68.0" y="68.3" fill="#152b40" font-size="14" font-weight="450">(B, 60)</text>
<path d="M122 53 H157.0" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M152.0 49 L157.0 53 L152.0 57" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="160.0" y="22" width="151" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="235.5" y="47.3" fill="#1b4c82" font-size="14" font-weight="600">정규화와 제한</text>
<text x="235.5" y="68.3" fill="#1b4c82" font-size="14" font-weight="450">평균 · 분산</text>
<path d="M311.0 53 H346.0" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M341.0 49 L346.0 53 L341.0 57" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="349.0" y="22" width="113" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="405.5" y="47.3" fill="#1b4c82" font-size="14" font-weight="600">신경망</text>
<text x="405.5" y="68.3" fill="#1b4c82" font-size="14" font-weight="450">Tanh 출력</text>
<path d="M462.0 53 H497.0" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M492.0 49 L497.0 53 L492.0 57" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="500.0" y="22" width="146" height="62" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="573.0" y="47.3" fill="#152b40" font-size="14" font-weight="600">행동 범위 변환</text>
<text x="573.0" y="68.3" fill="#152b40" font-size="14" font-weight="450">Scale · Bias</text>
<rect x="32" y="124" width="185" height="44" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="124.5" y="151.1" fill="#152b40" font-size="15" font-weight="600">경로 Offset  (B, 5)</text>
<rect x="262" y="124" width="170" height="44" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="347.0" y="151.1" fill="#152b40" font-size="15" font-weight="600">목표 속도  (B, 1)</text>
<path d="M573 84 V103 H125 V120 M121 115 L125 120 L129 115 M347 103 V120 M343 115 L347 120 L351 115" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
</g>
</svg>
</div>

```python
class DeploymentActor(ScaledActor):
    def __init__(self, low, high):
        super().__init__(low, high)
        self.register_buffer("obs_mean", torch.zeros(60))
        self.register_buffer("obs_var", torch.ones(60))

    @torch.no_grad()
    def update_stats(self, mean, var):
        self.obs_mean.copy_(mean)
        self.obs_var.copy_(var)

    def forward(self, obs):
        z = (obs - self.obs_mean) / torch.sqrt(self.obs_var + 1e-8)
        z = z.clamp(-10., 10.)
        return super().forward(z)

policy = DeploymentActor(action_min, action_max)
```

`super().forward(z)`는 위에서 정의한 `ScaledActor.forward`를 실행합니다. 정규화한 값이 신경망을 통과하고, 그 결과에 Scale과 Bias를 적용합니다. `clamp`의 범위도 학습에서 같은 설정을 사용했다는 가정입니다.

### 이해도 확인 192

모든 Parameter와 Buffer의 자료형이 `float32`라고 가정합니다. 위의 `policy`가 사용하는 Linear 층은 순서대로 `(60, 256)`, `(256, 128)`, `(128, 6)`입니다.

1. 학습 가능한 파라미터 원소 수는 얼마인가요?
2. 등록된 Buffer는 몇 개인가요?
3. Buffer의 전체 원소 수는 얼마인가요?
4. `policy.state_dict()`의 Key는 몇 개인가요?
5. `state_dict`에 들어 있는 전체 원소 수는 얼마인가요?
6. 원소 자체를 저장하는 데 몇 Byte가 필요한가요?
7. 외부 코드에서 이미 정규화한 Observation을 이 모델에 입력하면 어떻게 되나요?
8. 배포 시 생성자의 속도 범위만 바꾼 뒤 기존 `state_dict`를 불러오면 새 범위가 유지되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(256(60+1)+128(256+1)+6(128+1)=49{,}286\)개입니다. Bias는 출력 뉴런 수만큼 더합니다.</span><br><span>2. 관측 평균, 관측 분산, 행동 Scale, 행동 Bias로 4개입니다.</span><br><span>3. \(60+60+6+6=132\)개입니다.</span><br><span>4. Parameter 6개와 Buffer 4개를 합쳐 10개입니다.</span><br><span>5. \(49{,}286+132=49{,}418\)개입니다.</span><br><span>6. \(49{,}418\times4=197{,}672\) Byte입니다. 파일의 메타데이터는 제외한 값입니다.</span><br><span>7. 평균을 다시 빼고 표준편차로 다시 나누게 됩니다. 학습 때와 다른 값이 되며 반드시 0에 가까워지는 것은 아닙니다.</span><br><span>8. 아니요. 파일에 있던 두 행동 Buffer가 복원됩니다. 범위 변경이 필요하다면 불러온 후 값을 확인하고 의도에 맞게 별도로 적용해야 합니다.</span></div>

### 저장 전후의 결과 비교하기

다음 예제는 저장과 복원이 제대로 이루어지는지 확인하기 위한 테스트입니다. Weight는 무작위 초기값이고 관측 통계도 예시이므로 로봇 주행 성능을 평가하는 용도로 사용할 수는 없습니다.

```python
policy.update_stats(torch.linspace(-1., 1., 60), torch.full((60,), 4.))
policy.eval()
test_obs = torch.linspace(-2., 2., 60).reshape(1, 60)

with torch.no_grad():
    expected = policy(test_obs)

torch.save(policy.state_dict(), "deployment_actor.pt")

loaded = DeploymentActor(action_min, action_max)
loaded.load_state_dict(torch.load(
    "deployment_actor.pt", map_location="cpu", weights_only=True
))
loaded.eval()

with torch.no_grad():
    actual = loaded(test_obs)

torch.testing.assert_close(actual, expected)
assert actual.shape == (1, 6)
path_offsets = actual[:, :5]
v_ref = actual[:, 5:6]
```

---

## Chapter 16을 마치며

처음에는 `nn.Linear(3, 2)`의 출력 두 개를 손으로 계산했습니다. 이제는 실제 로봇에서 사용하는 `loaded(test_obs)` 한 줄에 어떤 계산이 들어 있는지 구분할 수 있습니다.

| 확인할 값 | 어디에서 결정되나요? |
|---|---|
| 관측값을 어떤 기준으로 변환하는가? | `obs_mean`, `obs_var`와 `forward`의 정규화 식 |
| 각 관측 성분이 행동에 어떻게 영향을 미치는가? | Linear 층의 Weight와 Bias, 활성화 함수 |
| 출력이 몇 m, 몇 m/s로 변환되는가? | `action_scale`과 `action_bias` |
| 추론할 때 어떤 값이 복원되는가? | `state_dict`에 저장한 Parameter와 Buffer |

저장 전후를 비교할 때 `eval()`을 호출한 뒤에도 `torch.no_grad()`를 사용했습니다. 두 코드의 역할은 어떻게 다를까요? 다음 <strong>Chapter 17. Autograd, detach, no_grad</strong>에서는 연산을 기록하는 과정부터 Gradient가 어느 경로로 전달되는지까지 직접 계산해 보겠습니다.
