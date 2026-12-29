---
title: "Chapter 14. PyTorch 기초"
date: 2026-12-29 09:01:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: 로봇의 관측값과 행동을 Tensor로 표현하고, 병렬 환경에서 모은 주행 기록으로 PPO의 Mini-batch를 만듭니다. 같은 Shape을 가진 두 Tensor가 서로 다른 경험을 가리키는 경우도 직접 확인합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 14-1. PyTorch란?

Chapter 13의 마지막 예제에서는 로봇의 상태 가치 $$V(s)$$를 추정하는 신경망을 사용했습니다. 관측 성분 60개를 한 행에 놓고, 그런 행을 64개 쌓아 입력했습니다.

순전파 순서는 $$Z_1=XW_1+b_1$$, $$H_1=\operatorname{ReLU}(Z_1)$$, $$Y=H_1W_2+b_2$$입니다. 이 식을 PyTorch로 옮기면 어떻게 될까요?

```python
import torch

X = torch.zeros(64, 60)
W1 = torch.randn(60, 256)
b1 = torch.zeros(1, 256)
W2 = torch.randn(256, 1)
b2 = torch.zeros(1, 1)

Z1 = X @ W1 + b1
H1 = torch.relu(Z1)
Y = H1 @ W2 + b2

print(X.shape, H1.shape, Y.shape)
```

```text
torch.Size([64, 60]) torch.Size([64, 256]) torch.Size([64, 1])
```

여기서 `@`는 행렬곱입니다. 지금은 Shape을 확인하기 위해 입력을 0으로 채웠습니다. 실제 주행에서는 $$X$$의 각 행에 서로 다른 시점의 Observation이 들어갑니다.

PyTorch는 신경망을 만들고 학습시킬 때 사용하는 딥러닝 프레임워크입니다. 지금까지 손으로 계산했던 내용을 어떤 기능이 담당하는지 살펴보겠습니다.

| 지금까지 공부한 내용 | PyTorch에서 사용하는 기능 |
|---|---|
| State, Action, Reward, Weight 저장 | `torch.Tensor` |
| 행렬곱과 활성화 함수 | `@`, `torch.relu`, `torch.tanh` |
| 신경망 구성 | `torch.nn` |
| 예측값과 목표값의 차이 계산 | `torch.nn.MSELoss` 등 |
| Chain Rule을 이용한 역전파 | Autograd, `loss.backward()` |
| Gradient를 이용한 파라미터 업데이트 | `optimizer.step()` |
| 연산할 장치 선택 | `tensor.to(device)` |

우선 데이터를 어떻게 담는지부터 보겠습니다. 같은 숫자 60이라도 로봇 한 대의 관측 성분 60개일 수도 있고, 서로 다른 로봇 60대의 속도 한 개씩일 수도 있습니다. 코드에서는 둘을 어떻게 구분할까요?

## 14-2. Tensor란?

로봇의 현재 선속도가 0.5 m/s라고 하겠습니다. 숫자 하나로 표현할 수 있으므로 Scalar입니다. 여기에 경로 오차와 방향 오차를 함께 기록하면 Vector가 됩니다. 두 시점의 Vector를 쌓으면 Matrix가 됩니다.

```python
speed = torch.tensor(0.5)
obs = torch.tensor([0.1, -0.2, 0.5])
batch = torch.tensor([
    [0.1, -0.2, 0.5],
    [0.2, -0.1, 0.6],
])
```

| 구분 | Shape | 차원 수 | 원소 수 |
|---|---|---:|---:|
| Scalar | $$()$$ | 0 | 1 |
| Vector | $$(3,)$$ | 1 | 3 |
| Matrix | $$(2,3)$$ | 2 | 6 |

PyTorch에서는 이 셋을 모두 Tensor로 표현합니다. 병렬 Environment에서 시간 순서대로 수집한 데이터처럼 축이 세 개 이상인 경우에도 같은 Tensor를 사용합니다.

<strong>Shape은 각 축의 크기를 순서대로 적은 것</strong>입니다. 이 글에서는 `torch.Size([2, 3])`을 간단하게 $$(2,3)$$으로 쓰겠습니다.

## 14-3. 주의해야 하는 Shape의 차이

```python
a = torch.tensor(3.0)
b = torch.tensor([3.0])
c = torch.tensor([[3.0]])
```

세 변수 모두 3.0 하나를 저장합니다. 그렇다면 `a[0]`, `b[0]`, `c[0]`도 모두 같은 결과를 반환할까요?

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="원소는 한 개지만 Scalar, Vector, Matrix의 축 개수는 다릅니다." width="660" height="141" viewBox="0 0 660 141" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>원소는 한 개지만 Scalar, Vector, Matrix의 축 개수는 다릅니다.</title>
<rect width="660" height="141" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="112" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Scalar</text>
<rect x="14" y="45" width="196" height="46" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="112.0" y="73.8" fill="#1b4c82" font-size="17" font-weight="600">3.0</text>
<text x="112" y="122.1" fill="#294663" font-size="15" font-weight="500">Shape   ()</text>
<text x="330" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Vector</text>
<rect x="232" y="45" width="196" height="46" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="330.0" y="73.8" fill="#152b40" font-size="17" font-weight="600">[3.0]</text>
<text x="330" y="122.1" fill="#294663" font-size="15" font-weight="500">Shape   (1,)</text>
<text x="548" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Matrix</text>
<rect x="450" y="45" width="196" height="46" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="548.0" y="73.8" fill="#152b40" font-size="17" font-weight="600">[[3.0]]</text>
<text x="548" y="122.1" fill="#294663" font-size="15" font-weight="500">Shape   (1, 1)</text>
</g>
</svg>
</div>

`a`에는 인덱스로 선택할 축이 없습니다. `b[0]`은 숫자 하나가 담긴 0차원 Tensor이고, `c[0]`은 한 행을 선택한 결과이므로 Shape이 $$(1,)$$입니다.

Python에서 `(3)`은 숫자 3을 괄호로 감싼 표현입니다. 원소가 하나인 튜플은 `(3,)`로 씁니다. Shape $$(3,)$$에서 쉼표 뒤에 두 번째 축이 생략되어 있는 것은 아닙니다.

### 이해도 확인 152

```python
a = torch.tensor(5.0)
b = torch.tensor([1, 2, 3])
c = torch.tensor([[1, 2, 3]])
d = torch.tensor([[1], [2], [3]])
e = torch.tensor([[1, 2], [3, 4], [5, 6]])
```

1. `a`의 Shape과 차원 수는 얼마인가요?
2. `b`는 어떻게 되나요?
3. `c`는 어떻게 되나요?
4. `d`는 어떻게 되나요?
5. `e`는 어떻게 되나요?
6. `b`, `c`, `d`의 원소 개수와 Shape이 모두 같은가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(()\)인 0차원 Tensor입니다. 원소는 한 개입니다.</span><br><span>2. \((3,)\)인 1차원 Tensor입니다.</span><br><span>3. \((1,3)\)인 2차원 Tensor입니다. 한 행에 값 세 개가 있습니다.</span><br><span>4. \((3,1)\)인 2차원 Tensor입니다. 세 행에 값이 하나씩 있습니다.</span><br><span>5. \((3,2)\)인 2차원 Tensor입니다.</span><br><span>6. 원소는 각각 세 개입니다. Shape은 세 경우 모두 다릅니다.</span></div>

## 14-4. Tensor의 기본 정보

로봇의 Observation 60개를 한 행에 기록하고, Sample을 256개 모으겠습니다. `torch.zeros`는 지정한 Shape을 만들고 모든 원소를 0으로 채웁니다.

```python
obs = torch.zeros(256, 60)

print(obs.shape)       # torch.Size([256, 60])
print(obs.ndim)        # 2
print(obs.numel())     # 15360
print(obs.shape[0])    # 256
print(obs.shape[1])    # 60
print(obs.shape[-1])   # 60
```

`ndim`은 축의 수를, `numel()`은 원소의 총개수를 알려 줍니다. `shape[-1]`은 마지막 축의 크기입니다. 여기서는 한 Sample을 표현하는 데 사용하는 Feature 수입니다.

### 이해도 확인 153

```python
obs = torch.zeros(256, 60)
action = torch.zeros(256, 6)
reward = torch.zeros(256, 1)
```

1. `obs.ndim`은 얼마인가요?
2. `obs.numel()`은 얼마인가요?
3. `action.shape[0]`은 얼마인가요?
4. `action.shape[-1]`은 얼마인가요?
5. `reward.ndim`은 얼마인가요?
6. `reward.numel()`은 얼마인가요?
7. `reward = torch.zeros(256)`으로 변경하면 Shape과 차원 수는 어떻게 되나요?
8. 변경 전과 후의 원소 개수는 같은가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 2입니다.</span><br><span>2. \(256\times60=15{,}360\)입니다.</span><br><span>3. 256입니다. 수집한 행동의 개수입니다.</span><br><span>4. 6입니다. 행동 하나의 성분 수입니다.</span><br><span>5. 2입니다. 두 번째 축의 크기가 1이어도 축은 존재합니다.</span><br><span>6. \(256\times1=256\)입니다.</span><br><span>7. \((256,)\)인 1차원 Tensor가 됩니다.</span><br><span>8. 네. 두 경우 모두 256개입니다.</span></div>

## 14-5. Indexing과 Slicing

Chapter 11에서 한 행에는 하나의 Sample을, 한 열에는 하나의 Feature를 넣었습니다. 이제 특정 Sample 또는 특정 Feature만 가져오겠습니다.

```python
x = torch.tensor([
    [ 10,  20,  30],
    [ 40,  50,  60],
    [ 70,  80,  90],
    [100, 110, 120],
])
```

두 번째 행을 선택하려면 `x[1]`을 사용합니다. 그런데 `x[1:2]`를 사용해도 두 번째 행의 값이 나옵니다. 두 표현의 차이는 무엇일까요?

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="둘째 행을 선택할 때 정수 인덱스는 행 축을 제거하고 슬라이스는 유지합니다." width="660" height="180" viewBox="0 0 660 180" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>둘째 행을 선택할 때 정수 인덱스는 행 축을 제거하고 슬라이스는 유지합니다.</title>
<rect width="660" height="180" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="19" y="12" width="186" height="34" rx="11" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="112.0" y="34.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<text x="56" y="34.1" fill="#1b4c82" font-size="15" font-weight="600">10</text>
<text x="112" y="34.1" fill="#1b4c82" font-size="15" font-weight="600">20</text>
<text x="168" y="34.1" fill="#1b4c82" font-size="15" font-weight="600">30</text>
<rect x="19" y="52" width="186" height="34" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="112.0" y="74.1" fill="#152b40" font-size="15" font-weight="600"></text>
<text x="56" y="74.1" fill="#152b40" font-size="15" font-weight="600">40</text>
<text x="112" y="74.1" fill="#152b40" font-size="15" font-weight="600">50</text>
<text x="168" y="74.1" fill="#152b40" font-size="15" font-weight="600">60</text>
<rect x="19" y="92" width="186" height="34" rx="11" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="112.0" y="114.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<text x="56" y="114.1" fill="#1b4c82" font-size="15" font-weight="600">70</text>
<text x="112" y="114.1" fill="#1b4c82" font-size="15" font-weight="600">80</text>
<text x="168" y="114.1" fill="#1b4c82" font-size="15" font-weight="600">90</text>
<rect x="19" y="132" width="186" height="34" rx="11" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="112.0" y="154.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<text x="56" y="154.1" fill="#1b4c82" font-size="15" font-weight="600">100</text>
<text x="112" y="154.1" fill="#1b4c82" font-size="15" font-weight="600">110</text>
<text x="168" y="154.1" fill="#1b4c82" font-size="15" font-weight="600">120</text>
<path d="M205 69 H233 Q239 69 239 63 V50 Q239 44 245 44 H274" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M269 40 L274 44 L269 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="277" y="22" width="105" height="44" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="329.5" y="49.1" fill="#1b4c82" font-size="15" font-weight="600">x[1]</text>
<path d="M382 44 H428" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M423 40 L428 44 L423 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="431" y="12" width="209" height="64" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="535.5" y="38.1" fill="#152b40" font-size="15" font-weight="600">[40, 50, 60]</text>
<text x="535.5" y="60.1" fill="#152b40" font-size="15" font-weight="450">Shape   (3,)</text>
<path d="M205 69 H233 Q239 69 239 75 V129 Q239 135 245 135 H274" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M269 131 L274 135 L269 139" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="277" y="113" width="105" height="44" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="329.5" y="140.1" fill="#1b4c82" font-size="15" font-weight="600">x[1:2]</text>
<path d="M382 135 H428" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M423 131 L428 135 L423 139" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="431" y="103" width="209" height="64" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="535.5" y="129.1" fill="#152b40" font-size="15" font-weight="600">[[40, 50, 60]]</text>
<text x="535.5" y="151.1" fill="#152b40" font-size="15" font-weight="450">Shape   (1, 3)</text>
</g>
</svg>
</div>

정수 인덱스는 그 축에서 한 위치를 선택하고 해당 축을 없앱니다. 슬라이스 `start:stop`은 시작 위치부터 끝 위치 <strong>직전</strong>까지 가져오며 축을 유지합니다. 선택한 행이 하나여도 이 규칙은 같습니다.

### 이해도 확인 154

위의 $$4\times3$$ Tensor를 사용합니다. 다음 문제부터 연속해서 대입하는 코드가 주어지지 않으면 <strong>각 문항은 처음 주어진 Tensor를 기준으로 독립적으로 계산</strong>합니다.

1. `x[1]`의 값과 Shape은 무엇인가요?
2. `x[1:2]`는 어떻게 되나요?
3. `x[:, 2]`는 어떻게 되나요?
4. `x[:, 2:3]`은 어떻게 되나요?
5. `x[2, 1]`은 어떻게 되나요?
6. `x[1:3, :]`은 어떻게 되나요?
7. `x[1:3, 0:2]`는 어떻게 되나요?
8. `obs = torch.zeros(256, 60)`에서 Batch 축을 유지하면서 첫 번째 Observation만 선택하려면 어떻게 해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[40, 50, 60]</code>이고 \((3,)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[40, 50, 60]]</code>이고 \((1,3)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[30, 60, 90, 120]</code>이고 \((4,)\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[30], [60], [90], [120]]</code>이고 \((4,1)\)입니다.</span><br><span>5. 값은 80이며 두 축을 모두 정수로 선택했으므로 Shape은 \(()\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[40, 50, 60], [70, 80, 90]]</code>이고 \((2,3)\)입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[40, 50], [70, 80]]</code>이고 \((2,2)\)입니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">obs[0:1]</code> 또는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">obs[:1]</code>입니다. 결과는 \((1,60)\)입니다.</span></div>

### 이해도 확인 155

이번에는 강화학습이 MPPI에 전달할 행동 $$a=[P_1,P_2,P_3,P_4,P_5,v_{\mathrm{ref}}]$$를 가져오겠습니다. 앞의 다섯 값은 경로의 횡방향 Offset이고 마지막 값은 기준 선속도입니다.

```python
action = torch.tensor([
    [0.1, 0.2, 0.3, 0.2, 0.1, 1.0],
    [0.2, 0.3, 0.4, 0.3, 0.2, 0.8],
    [0.0, 0.1, 0.2, 0.1, 0.0, 0.5],
    [0.1, 0.1, 0.1, 0.1, 0.1, 1.2],
])
```

1. `action.shape`은 무엇인가요?
2. `action[:, 5]`의 값과 Shape은 무엇인가요?
3. `action[:, 5:6]`은 어떻게 되나요?
4. `action[:, 0:5]`가 가리키는 값과 Shape은 무엇인가요?
5. `action[0:1, 0:5]`의 값과 Shape은 무엇인가요?
6. 전체 Sample의 기준 선속도를 $$(4,1)$$로 추출하는 코드를 작성해 보세요.
7. 세 번째 Sample의 기준 선속도만 0차원 Tensor로 가져오려면 어떻게 해야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((4,6)\)입니다. 네 개의 Sample에 각각 행동 성분이 여섯 개 있습니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[1.0, 0.8, 0.5, 1.2]</code>이고 \((4,)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[1.0], [0.8], [0.5], [1.2]]</code>이고 \((4,1)\)입니다.</span><br><span>4. 네 Sample의 다섯 Offset을 담은 \((4,5)\) Tensor입니다. 선속도 열만 제외합니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.1, 0.2, 0.3, 0.2, 0.1]]</code>입니다. 두 축을 모두 유지하므로 \((1,5)\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action[:, 5:6]</code> 또는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action[:, -1:]</code>입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action[2, -1]</code>입니다. 값은 0.5입니다.</span></div>

열이 6개이므로 여섯 번째 열을 `action[:, 6:7]`로 가져온다면 어떻게 될까요?

| 성분 | $$P_1$$ | $$P_2$$ | $$P_3$$ | $$P_4$$ | $$P_5$$ | $$v_{\mathrm{ref}}$$ |
|---|---:|---:|---:|---:|---:|---:|
| 앞에서부터 | 0 | 1 | 2 | 3 | 4 | 5 |
| 뒤에서부터 | -6 | -5 | -4 | -3 | -2 | -1 |

정수 인덱스 `action[:, 6]`은 범위를 벗어나 오류가 발생합니다. 반면 `action[:, 6:7]`은 예외 없이 $$(4,0)$$인 빈 Tensor를 돌려줍니다. 슬라이스의 시작 위치부터 이미 마지막 열을 지나쳤기 때문입니다.

## 14-6. Unsqueeze와 Squeeze

실제 로봇에서 관측값을 한 번 수집했습니다. `obs.shape`이 $$(60,)$$입니다. 학습 때처럼 첫 번째 축을 Batch로 쓰려면 어떻게 해야 할까요?

```python
obs = torch.zeros(60)
obs_batch = obs.unsqueeze(0)
obs_column = obs.unsqueeze(1)
```

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="축을 추가하는 위치에 따라 한 행 또는 한 열로 바뀝니다." width="660" height="168" viewBox="0 0 660 168" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>축을 추가하는 위치에 따라 한 행 또는 한 열로 바뀝니다.</title>
<rect width="660" height="168" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="18" y="52" width="145" height="64" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="90.5" y="78.1" fill="#1b4c82" font-size="15" font-weight="600">Observation</text>
<text x="90.5" y="100.1" fill="#1b4c82" font-size="15" font-weight="450">(60,)</text>
<path d="M163 84 H190 Q196 84 196 78 V50 Q196 44 202 44 H230" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M225 40 L230 44 L225 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="233" y="22" width="167" height="44" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="316.5" y="49.1" fill="#1b4c82" font-size="15" font-weight="600">unsqueeze(0)</text>
<path d="M400 44 H456" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M451 40 L456 44 L451 48" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="459" y="12" width="183" height="64" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="550.5" y="38.1" fill="#152b40" font-size="15" font-weight="600">(1, 60)</text>
<text x="550.5" y="60.1" fill="#152b40" font-size="15" font-weight="450">한 행에 60개</text>
<path d="M163 84 H190 Q196 84 196 90 V118 Q196 124 202 124 H230" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M225 120 L230 124 L225 128" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="233" y="102" width="167" height="44" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="316.5" y="129.1" fill="#1b4c82" font-size="15" font-weight="600">unsqueeze(1)</text>
<path d="M400 124 H456" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M451 120 L456 124 L451 128" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="459" y="92" width="183" height="64" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="550.5" y="118.1" fill="#152b40" font-size="15" font-weight="600">(60, 1)</text>
<text x="550.5" y="140.1" fill="#152b40" font-size="15" font-weight="450">한 열에 60개</text>
</g>
</svg>
</div>

`unsqueeze(dim)`은 지정한 위치에 크기 1인 축을 추가합니다. 같은 값이 60개 들어 있더라도 $$(1,60)$$은 한 Sample에 Feature 60개, $$(60,1)$$은 60개 행에 Feature 한 개씩으로 해석됩니다.

`squeeze(dim)`은 지정한 축의 크기가 1이면 그 축을 없앱니다. 크기가 1이 아니면 그 축이 유지됩니다.

### 이해도 확인 156

```python
obs = torch.zeros(60)
action = torch.zeros(256, 6)
reward = torch.zeros(256, 1)
```

1. `obs.unsqueeze(0)`의 Shape은 무엇인가요?
2. `obs.unsqueeze(1)`은 어떻게 되나요?
3. `action.unsqueeze(0)`은 어떻게 되나요?
4. `action.unsqueeze(1)`은 어떻게 되나요?
5. `action.unsqueeze(2)`는 어떻게 되나요?
6. `reward.squeeze(1)`은 어떻게 되나요?
7. `reward.squeeze(0)`은 어떻게 되나요?
8. 한 번 수집한 관측값을 Batch Size 1로 표현하려면 어떤 연산을 사용하나요?
9. 이 연산들 때문에 원소 수가 달라지나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((1,60)\)입니다.</span><br><span>2. \((60,1)\)입니다.</span><br><span>3. \((1,256,6)\)입니다.</span><br><span>4. \((256,1,6)\)입니다.</span><br><span>5. \((256,6,1)\)입니다.</span><br><span>6. \((256,)\)입니다.</span><br><span>7. \((256,1)\)입니다. 0번 축의 크기가 256입니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">obs.unsqueeze(0)</code>입니다.</span><br><span>9. 아니요. 크기 1인 축만 추가하거나 제거합니다.</span></div>

## 14-7. Squeeze를 사용할 때 주의할 점

Critic이 Sample마다 Value 한 개를 출력한다고 하겠습니다. 학습할 때는 Batch Size가 256이고, 실제 로봇에서 추론할 때는 1입니다.

| 입력 Shape | `value.squeeze()` | `value.squeeze(-1)` |
|---|---|---|
| $$(256,1)$$ | $$(256,)$$ | $$(256,)$$ |
| $$(1,1)$$ | $$()$$ | $$(1,)$$ |

`squeeze()`처럼 축을 생략하면 크기가 1인 축을 <strong>전부</strong> 제거합니다. 학습 데이터로 테스트했을 때 두 코드가 같아 보여도, 로봇 한 대의 관측을 넣는 순간 결과가 달라집니다.

### 이해도 확인 157

```python
a = torch.zeros(1, 1)
b = torch.zeros(1, 6)
c = torch.zeros(1, 256, 1)
```

1. `a.squeeze()`의 Shape은 무엇인가요?
2. `a.squeeze(1)`은 어떻게 되나요?
3. `b.squeeze()`는 어떻게 되나요?
4. `b.squeeze(1)`은 어떻게 되나요?
5. `c.squeeze()`는 어떻게 되나요?
6. `c.squeeze(2)`는 어떻게 되나요?
7. `c.squeeze(0)`은 어떻게 되나요?
8. 로봇 한 대의 Actor 출력 $$(1,6)$$을 MPPI에 전달할 $$(6,)$$으로 바꾸려면 어떻게 해야 할까요?
9. 같은 코드를 $$(256,6)$$에 적용하면 어떻게 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(()\)입니다.</span><br><span>2. \((1,)\)입니다.</span><br><span>3. \((6,)\)입니다.</span><br><span>4. \((1,6)\)입니다.</span><br><span>5. \((256,)\)입니다.</span><br><span>6. \((1,256)\)입니다.</span><br><span>7. \((256,1)\)입니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">action.squeeze(0)</code>으로 Batch 축만 제거합니다.</span><br><span>9. 0번 축의 크기가 256이므로 \((256,6)\) 그대로입니다.</span></div>

어떤 축을 없앨지는 다음 코드가 요구하는 입력 형태에 따라 결정합니다. MPPI에 한 번의 명령을 넘기는 경우와 여러 Sample을 묶어서 Critic에 넣는 경우에는 필요한 Shape이 다릅니다.

## 14-8. Reshape

로봇 2대가 각각 3 Step을 주행했고, 매 Step마다 관측값을 4개씩 기록했습니다. `obs[e, t, f]`는 $$e$$번 로봇이 시점 $$t$$에 관측한 $$f$$번째 성분입니다.

```python
obs = torch.arange(24).reshape(2, 3, 4)
print(obs)
```

```text
tensor([[[ 0,  1,  2,  3],
         [ 4,  5,  6,  7],
         [ 8,  9, 10, 11]],

        [[12, 13, 14, 15],
         [16, 17, 18, 19],
         [20, 21, 22, 23]]])
```

한 시점의 관측값 네 개를 신경망에 함께 입력하려고 합니다. 로봇 번호와 시점은 각각의 축으로 남겨 두지 않아도 되므로 앞의 두 축을 합쳐 보겠습니다.

```python
batch = obs.reshape(-1, 4)
print(batch)
```

```text
tensor([[ 0,  1,  2,  3],
        [ 4,  5,  6,  7],
        [ 8,  9, 10, 11],
        [12, 13, 14, 15],
        [16, 17, 18, 19],
        [20, 21, 22, 23]])
```

`reshape` 전후의 원소 개수는 같습니다. `-1`은 나머지 축의 크기와 전체 원소 개수로부터 이 축의 크기를 계산하라는 의미입니다. 여기서는 $$24\div4=6$$이므로 결과가 $$(6,4)$$입니다. `batch[3]`에는 두 번째 로봇의 첫 번째 관측값인 `obs[1, 0]`이 들어 있습니다.

### 이해도 확인 158

```python
x = torch.zeros(8, 256, 60)
```

각 축의 의미는 순서대로 Environment, Step, Feature입니다.

1. `x.numel()`은 얼마인가요?
2. `x.reshape(-1, 60)`의 Shape은 무엇인가요?
3. `x.reshape(8, -1)`은 어떻게 되나요?
4. `x.reshape(-1)`은 어떻게 되나요?
5. `x.reshape(256, 8, 60)`은 실행 가능한가요?
6. `x.reshape(100, -1)`은 실행 가능한가요?
7. `x.reshape(-1, -1)`은 실행 가능한가요?
8. 5번의 결과에서 첫 번째 축을 시간, 두 번째 축을 환경으로 해석해도 될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(8\times256\times60=122{,}880\)입니다.</span><br><span>2. \((2048,60)\)입니다. 한 행에 한 시점의 관측값이 들어갑니다.</span><br><span>3. \((8,15360)\)입니다. 한 행에 한 환경의 관측 기록 전체가 들어갑니다.</span><br><span>4. \((122880,)\)입니다.</span><br><span>5. 네. 전체 원소 개수가 같습니다.</span><br><span>6. 불가능합니다. \(122{,}880\)이 100으로 나누어떨어지지 않습니다.</span><br><span>7. 불가능합니다. 크기를 자동으로 계산할 축은 하나만 지정할 수 있습니다.</span><br><span>8. 안 됩니다. 원소를 읽는 순서를 유지한 채 다시 묶었으므로 같은 시점의 환경들이 나란히 놓인다는 보장이 없습니다.</span></div>

## 14-9. Transpose와 Permute

앞의 예제는 모든 원소가 0이어서 순서가 달라져도 눈으로 확인하기 어렵습니다. 이번에는 두 로봇이 3 Step 동안 받은 Reward에 서로 다른 값을 넣겠습니다.

| 환경 | $$t=0$$ | $$t=1$$ | $$t=2$$ |
|---|---:|---:|---:|
| 로봇 A | 10 | 11 | 12 |
| 로봇 B | 20 | 21 | 22 |

첫 번째 시점에 두 로봇이 받은 Reward를 한 행에서 읽고 싶습니다. 첫 행에는 10과 20이 있어야 합니다.

```python
x = torch.tensor([[10, 11, 12],
                  [20, 21, 22]])

a = x.reshape(3, 2)
b = x.transpose(0, 1)
```

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="원소를 순서대로 두 개씩 묶는 경우와 두 로봇의 같은 시점을 묶는 경우의 차이입니다." width="660" height="217" viewBox="0 0 660 217" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>원소를 순서대로 두 개씩 묶는 경우와 두 로봇의 같은 시점을 묶는 경우의 차이입니다.</title>
<rect width="660" height="217" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="102" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">원본  (2, 3)</text>
<rect x="18" y="64" width="52" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="44.0" y="88.9" fill="#152b40" font-size="16" font-weight="600">10</text>
<rect x="76" y="64" width="52" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="102.0" y="88.9" fill="#152b40" font-size="16" font-weight="600">11</text>
<rect x="134" y="64" width="52" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="160.0" y="88.9" fill="#152b40" font-size="16" font-weight="600">12</text>
<rect x="18" y="109" width="52" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="44.0" y="133.9" fill="#152b40" font-size="16" font-weight="600">20</text>
<rect x="76" y="109" width="52" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="102.0" y="133.9" fill="#152b40" font-size="16" font-weight="600">21</text>
<rect x="134" y="109" width="52" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="160.0" y="133.9" fill="#152b40" font-size="16" font-weight="600">22</text>
<text x="343" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">reshape(3, 2)</text>
<rect x="272" y="42" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="305.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">10</text>
<rect x="346" y="42" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="379.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">11</text>
<rect x="272" y="87" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="305.0" y="111.9" fill="#152b40" font-size="16" font-weight="600">12</text>
<rect x="346" y="87" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="379.0" y="111.9" fill="#152b40" font-size="16" font-weight="600">20</text>
<rect x="272" y="132" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="305.0" y="156.9" fill="#152b40" font-size="16" font-weight="600">21</text>
<rect x="346" y="132" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="379.0" y="156.9" fill="#152b40" font-size="16" font-weight="600">22</text>
<text x="343" y="201.8" fill="#28465b" font-size="14" font-weight="500">순서대로 두 개씩</text>
<text x="549" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">transpose(0, 1)</text>
<rect x="478" y="42" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="511.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">10</text>
<rect x="552" y="42" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="585.0" y="66.9" fill="#152b40" font-size="16" font-weight="600">20</text>
<rect x="478" y="87" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="511.0" y="111.9" fill="#152b40" font-size="16" font-weight="600">11</text>
<rect x="552" y="87" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="585.0" y="111.9" fill="#152b40" font-size="16" font-weight="600">21</text>
<rect x="478" y="132" width="66" height="39" rx="13" fill="#d1e2f2" stroke="#5889ba"/>
<text x="511.0" y="156.9" fill="#152b40" font-size="16" font-weight="600">12</text>
<rect x="552" y="132" width="66" height="39" rx="13" fill="#dfead8" stroke="#618349"/>
<text x="585.0" y="156.9" fill="#152b40" font-size="16" font-weight="600">22</text>
<text x="549" y="201.8" fill="#28465b" font-size="14" font-weight="500">같은 시점끼리</text>
<path d="M198 106 H256" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M251 102 L256 106 L251 110" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="102" y="201.8" fill="#28465b" font-size="14" font-weight="500">행마다 로봇 한 대</text>
</g>
</svg>
</div>

두 결과 모두 Shape이 $$(3,2)$$입니다. 그런데 `a[0]`에는 로봇 A가 연속해서 받은 두 보상이 들어 있습니다. `b[0]`에는 같은 시점에 두 로봇이 각각 받은 보상이 들어 있습니다.

`transpose(i, j)`는 두 축의 위치를 맞바꿉니다. `permute`는 결과의 각 자리에 원래 몇 번째 축을 가져올지 순서대로 지정합니다.

```python
obs = torch.arange(2 * 3 * 4).reshape(2, 3, 4)
y = obs.permute(1, 0, 2)

assert torch.equal(y, obs.transpose(0, 1))
assert torch.equal(y[2, 1], obs[1, 2])
```

원래 환경, 시간, 관측 성분 순서였다면 이제 시간, 환경, 관측 성분 순서입니다. 임의의 위치에서 $$y[t,e,f]=\mathrm{obs}[e,t,f]$$가 성립합니다.

### 이해도 확인 159

```python
x = torch.zeros(4, 128, 60)
```

1. `x.transpose(0, 1)`의 Shape은 무엇인가요?
2. `x.transpose(1, 2)`는 어떻게 되나요?
3. `x.transpose(0, 2)`는 어떻게 되나요?
4. `x.permute(1, 2, 0)`는 어떻게 되나요?
5. `x.permute(2, 0, 1)`은 어떻게 되나요?
6. `x.transpose(0, 1)`과 같은 결과를 `permute`로 만들어 보세요.
7. 환경, 시간, 관측 성분 순서를 시간, 환경, 관측 성분 순서로 바꾸려면 어떻게 해야 하나요?
8. `x.reshape(128, 4, 60)`으로도 같은 축 교환을 할 수 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((128,4,60)\)입니다.</span><br><span>2. \((4,60,128)\)입니다.</span><br><span>3. \((60,128,4)\)입니다.</span><br><span>4. \((128,60,4)\)입니다.</span><br><span>5. \((60,4,128)\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x.permute(1, 0, 2)</code>입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x.transpose(0, 1)</code> 또는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x.permute(1, 0, 2)</code>를 사용합니다.</span><br><span>8. Shape은 같아집니다. 하지만 환경과 시간에 해당하는 원소의 위치를 교환하지 않았으므로 실제 주행 데이터에서는 다른 결과가 나올 수 있습니다.</span></div>

## 14-10. Flatten

어떤 축을 합칠지 알고 있다면 `flatten`을 사용하면 편리합니다. 시작 축부터 마지막으로 지정한 축까지 <strong>양 끝을 포함해서</strong> 하나의 축으로 합칩니다.

```python
x = torch.zeros(4, 128, 60)
```

| 코드 | 합치는 축 | 결과 Shape |
|---|---|---|
| `x.flatten()` | 전체 | $$(30720,)$$ |
| `x.flatten(0, 1)` | 환경과 시간 | $$(512,60)$$ |
| `x.flatten(1, 2)` | 시간과 관측 성분 | $$(4,7680)$$ |
| `x.flatten(1)` | 1번 축부터 마지막 축까지 | $$(4,7680)$$ |

여기에서 `x.flatten(0, 1)`과 `x.reshape(-1, 60)`의 결과는 같습니다. 그러면 Observation, Action, Reward의 Shape을 각각 맞추기만 하면 학습할 준비가 끝날까요?

### 이해도 확인 160

```python
x = torch.zeros(8, 256, 60)
obs = torch.zeros(8, 256, 60)
action = torch.zeros(8, 256, 6)
reward = torch.zeros(8, 256, 1)
```

1. `x.flatten()`의 Shape은 무엇인가요?
2. `x.flatten(0, 1)`은 어떻게 되나요?
3. `x.flatten(1, 2)`는 어떻게 되나요?
4. `x.flatten(1)`은 어떻게 되나요?
5. `obs.flatten(0, 1)`은 어떻게 되나요?
6. `action.flatten(0, 1)`은 어떻게 되나요?
7. `reward.flatten(0, 1)`은 어떻게 되나요?
8. Reward에만 `reward.transpose(0, 1).flatten(0, 1)`을 사용하면 Shape과 학습 데이터에 어떤 변화가 생기나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((122880,)\)입니다.</span><br><span>2. \((2048,60)\)입니다.</span><br><span>3. \((8,15360)\)입니다.</span><br><span>4. \((8,15360)\)입니다. 끝 축은 기본적으로 마지막 축입니다.</span><br><span>5. \((2048,60)\)입니다.</span><br><span>6. \((2048,6)\)입니다.</span><br><span>7. \((2048,1)\)입니다.</span><br><span>8. Shape은 \((2048,1)\)로 같습니다. 하지만 행을 나열하는 순서가 바뀌어 다른 환경이나 시점의 Reward가 연결될 수 있습니다.</span></div>

실제 값 대신 경험마다 고유한 번호를 하나씩 부여해 확인해 보겠습니다.

```python
ids = torch.arange(6).reshape(2, 3)
print(ids.flatten().tolist())
print(ids.transpose(0, 1).flatten().tolist())
```

```text
[0, 1, 2, 3, 4, 5]
[0, 3, 1, 4, 2, 5]
```

첫 번째 출력 순서로 Observation을, 두 번째 출력 순서로 Reward를 준비했다고 가정하겠습니다. 행 번호 1에서는 경험 1의 Observation과 경험 3의 Reward가 짝을 이룹니다. 두 배열의 길이는 모두 6이므로 길이를 확인하는 코드로는 이 오류를 발견하기 어렵습니다.

환경 수가 $$E$$, 환경당 Step 수가 $$T$$일 때 환경을 먼저 나열하면 행 번호는 $$i=eT+t$$입니다. 시간을 먼저 나열하면 $$i=tE+e$$입니다. <strong>어느 방식을 사용하든 같은 경험에 속하는 모든 값에 같은 규칙을 적용해야 합니다.</strong> PPO에서 GAE처럼 시간 순서가 필요한 계산은 환경별로 처리한 후 학습용 행을 섞습니다.

## 14-11. torch.cat

SAC의 Critic은 현재 상태 $$s$$와 행동 $$a$$를 함께 받아 $$Q(s,a)$$를 추정합니다. 두 Tensor에서 같은 행이 같은 경험을 가리킨다면 상태 옆에 행동을 붙일 수 있습니다.

```python
a = torch.tensor([[1, 2], [3, 4]])
b = torch.tensor([[5, 6], [7, 8]])

print(torch.cat([a, b], dim=0))
print(torch.cat([a, b], dim=1))
```

```text
tensor([[1, 2],
        [3, 4],
        [5, 6],
        [7, 8]])

tensor([[1, 2, 5, 6],
        [3, 4, 7, 8]])
```

`dim=0`이면 행을 추가하고, `dim=1`이면 열을 추가합니다. 이처럼 행렬을 이어 붙일 때는 합치는 축을 제외한 나머지 축의 크기가 같아야 합니다.

### 이해도 확인 161

```python
a = torch.zeros(64, 10)
b = torch.zeros(64, 20)
c = torch.zeros(32, 10)
d = torch.zeros(64, 10)
```

1. `torch.cat([a, b], dim=1)`의 Shape은 무엇인가요?
2. `torch.cat([a, b], dim=0)`은 가능한가요?
3. `torch.cat([a, c], dim=0)`은 어떻게 되나요?
4. `torch.cat([a, c], dim=1)`은 가능한가요?
5. `torch.cat([a, d], dim=0)`은 어떻게 되나요?
6. `torch.cat([a, d], dim=1)`은 어떻게 되나요?
7. SAC에서 State의 Shape이 $$(256,60)$$, Action의 Shape이 $$(256,6)$$입니다. Critic의 입력을 만드는 코드와 Shape은 무엇인가요?
8. Action의 행 순서만 무작위로 섞어도 위 코드는 실행되나요?
9. 그 입력으로 기존 경험의 Target을 학습하면 어떤 문제가 생길까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((64,30)\)입니다.</span><br><span>2. 불가능합니다. 열의 수가 10과 20으로 다릅니다.</span><br><span>3. \((96,10)\)입니다.</span><br><span>4. 불가능합니다. 행의 수가 64와 32로 다릅니다.</span><br><span>5. \((128,10)\)입니다.</span><br><span>6. \((64,20)\)입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.cat([state, action], dim=1)</code>을 사용하면 \((256,66)\)이 됩니다.</span><br><span>8. 네. 행의 개수는 여전히 256입니다.</span><br><span>9. 실제로 그 상태에서 수행한 행동과 다른 행동을 같은 Target에 연결해 학습할 수 있습니다.</span></div>

## 14-12. torch.stack

매 Step마다 두 로봇의 관측값을 수집합니다. 한 번 수집한 Tensor의 Shape은 $$(2,3)$$입니다. 두 번 수집한 결과를 하나로 묶으면서 몇 번째 Step의 관측인지 구분하고 싶습니다.

```python
t0 = torch.tensor([[10, 11, 12], [20, 21, 22]])
t1 = torch.tensor([[13, 14, 15], [23, 24, 25]])

joined = torch.cat([t0, t1], dim=0)
by_time = torch.stack([t0, t1], dim=0)
by_env = torch.stack([t0, t1], dim=1)
```

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="두 로봇의 관측을 이어 붙이거나 시점별 또는 로봇별로 묶습니다. 아래 첨자는 시점입니다." width="660" height="296" viewBox="0 0 660 296" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>두 로봇의 관측을 이어 붙이거나 시점별 또는 로봇별로 묶습니다. 아래 첨자는 시점입니다.</title>
<rect width="660" height="296" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="114" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">cat · dim=0</text>
<rect x="24" y="44" width="180" height="182" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="114.0" y="140.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<rect x="32" y="51" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="114.0" y="73.3" fill="#152b40" font-size="14" font-weight="600">A₀     [10, 11, 12]</text>
<rect x="32" y="95" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="114.0" y="117.3" fill="#152b40" font-size="14" font-weight="600">B₀     [20, 21, 22]</text>
<rect x="32" y="139" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="114.0" y="161.3" fill="#152b40" font-size="14" font-weight="600">A₁     [13, 14, 15]</text>
<rect x="32" y="183" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="114.0" y="205.3" fill="#152b40" font-size="14" font-weight="600">B₁     [23, 24, 25]</text>
<text x="114" y="254.1" fill="#1b4c82" font-size="15" font-weight="600">(4, 3)</text>
<text x="114" y="279.8" fill="#28465b" font-size="14" font-weight="500">네 행을 이어 붙임</text>
<text x="330" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">stack · dim=0</text>
<rect x="240" y="44" width="180" height="86" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="330.0" y="92.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<rect x="240" y="140" width="180" height="86" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="330.0" y="188.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<rect x="248" y="51" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="330.0" y="73.3" fill="#152b40" font-size="14" font-weight="600">A₀     [10, 11, 12]</text>
<rect x="248" y="95" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="330.0" y="117.3" fill="#152b40" font-size="14" font-weight="600">B₀     [20, 21, 22]</text>
<rect x="248" y="147" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="330.0" y="169.3" fill="#152b40" font-size="14" font-weight="600">A₁     [13, 14, 15]</text>
<rect x="248" y="191" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="330.0" y="213.3" fill="#152b40" font-size="14" font-weight="600">B₁     [23, 24, 25]</text>
<text x="330" y="254.1" fill="#1b4c82" font-size="15" font-weight="600">(2, 2, 3)</text>
<text x="330" y="279.8" fill="#28465b" font-size="14" font-weight="500">시점별로 묶음</text>
<text x="546" y="26.1" fill="#1b4c82" font-size="15" font-weight="600">stack · dim=1</text>
<rect x="456" y="44" width="180" height="86" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="546.0" y="92.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<rect x="456" y="140" width="180" height="86" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="546.0" y="188.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<rect x="464" y="51" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="546.0" y="73.3" fill="#152b40" font-size="14" font-weight="600">A₀     [10, 11, 12]</text>
<rect x="464" y="95" width="164" height="35" rx="11" fill="#d1e2f2" stroke="#5889ba"/>
<text x="546.0" y="117.3" fill="#152b40" font-size="14" font-weight="600">A₁     [13, 14, 15]</text>
<rect x="464" y="147" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="546.0" y="169.3" fill="#152b40" font-size="14" font-weight="600">B₀     [20, 21, 22]</text>
<rect x="464" y="191" width="164" height="35" rx="11" fill="#dfead8" stroke="#618349"/>
<text x="546.0" y="213.3" fill="#152b40" font-size="14" font-weight="600">B₁     [23, 24, 25]</text>
<text x="546" y="254.1" fill="#1b4c82" font-size="15" font-weight="600">(2, 2, 3)</text>
<text x="546" y="279.8" fill="#28465b" font-size="14" font-weight="500">로봇별로 묶음</text>
</g>
</svg>
</div>

그림에서 A와 B는 로봇을, 아래 첨자는 시점을 나타냅니다. `cat`은 기존 축을 따라 이어 붙이고, `stack`은 새 축을 만들어 쌓습니다. 따라서 `stack`에 전달하는 Tensor들은 Shape이 모두 같아야 합니다.

여기서는 로봇도 2대, Step도 2개입니다. `by_time`과 `by_env`의 Shape이 모두 $$(2,2,3)$$이므로 한 위치의 값을 직접 확인해 보겠습니다.

| 코드 | 값 | 의미 |
|---|---|---|
| `by_time[0, 1]` | `[20, 21, 22]` | 첫 시점의 두 번째 로봇 |
| `by_env[0, 1]` | `[13, 14, 15]` | 첫 번째 로봇의 두 번째 시점 |

### 이해도 확인 162

```python
a, b, c = [torch.zeros(8, 60) for _ in range(3)]
obs_list = [torch.zeros(8, 60) for _ in range(256)]
```

1. `torch.cat([a, b, c], dim=0)`의 Shape은 무엇인가요?
2. `torch.cat([a, b, c], dim=1)`은 어떻게 되나요?
3. `torch.stack([a, b, c], dim=0)`은 어떻게 되나요?
4. `torch.stack([a, b, c], dim=1)`은 어떻게 되나요?
5. `torch.stack([a, b, c], dim=2)`는 어떻게 되나요?
6. `torch.stack(obs_list, dim=0)`은 어떻게 되나요?
7. `torch.stack(obs_list, dim=1)`은 어떻게 되나요?
8. `torch.cat(obs_list, dim=0)`은 어떻게 되나요?
9. 시간과 환경을 각각 독립된 축으로 유지하려면 어떤 연산을 사용해야 하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((24,60)\)입니다.</span><br><span>2. \((8,180)\)입니다.</span><br><span>3. \((3,8,60)\)입니다.</span><br><span>4. \((8,3,60)\)입니다.</span><br><span>5. \((8,60,3)\)입니다.</span><br><span>6. \((256,8,60)\)입니다. 시간, 환경, 관측 성분 순서입니다.</span><br><span>7. \((8,256,60)\)입니다. 환경, 시간, 관측 성분 순서입니다.</span><br><span>8. \((2048,60)\)입니다.</span><br><span>9. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.stack</code>으로 시간 축을 추가합니다. 환경별로 모아 두려면 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">dim=1</code>을 사용합니다.</span></div>

## 14-13. Advanced Indexing

경험을 다섯 개 수집했습니다. 이 중에서 마지막 경험, 두 번째 경험, 네 번째 경험을 순서대로 꺼내 Mini-batch를 만들고 싶습니다.

```python
state = torch.tensor([[1, 2], [3, 4], [5, 6], [7, 8], [9, 10]])
action = torch.tensor([[0.1], [0.2], [0.3], [0.4], [0.5]])
reward = torch.tensor([[10], [20], [30], [40], [50]])
```

`state[1:4]`처럼 연속된 구간을 지정하는 방법으로는 원하는 순서대로 가져오기 어렵습니다. 이럴 때는 가져올 행 번호들을 별도의 Tensor에 담아 인덱스로 사용할 수 있습니다.

```python
indices = torch.tensor([4, 1, 3])

state_batch = state[indices]
action_batch = action[indices]
reward_batch = reward[indices]
```

### 이해도 확인 163

1. `state_batch`의 값과 Shape은 무엇인가요?
2. `action_batch`의 값과 Shape은 무엇인가요?
3. `reward_batch`의 값과 Shape은 무엇인가요?
4. Mini-batch Size는 얼마인가요?
5. `indices = torch.tensor([2, 2, 2])`를 사용하면 `state[indices]`는 어떻게 되나요?
6. `state[2]`와 `state[torch.tensor([2])]`의 Shape은 어떻게 다른가요?
7. Mini-batch를 만들기 위해 원본 Tensor의 행 순서를 직접 바꿔야 할까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[9, 10], [3, 4], [7, 8]]</code>이고 \((3,2)\)입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[0.5], [0.2], [0.4]]</code>이고 \((3,1)\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[50], [20], [40]]</code>이고 \((3,1)\)입니다.</span><br><span>4. 선택한 행은 세 개이므로 3입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[[5, 6], [5, 6], [5, 6]]</code>입니다. 같은 행을 세 번 선택할 수 있습니다.</span><br><span>6. 각각 \((2,)\)와 \((1,2)\)입니다. 길이가 1인 인덱스 벡터로 선택하면 행 축이 남습니다.</span><br><span>7. 아니요. 원하는 순서로 인덱스를 만들고 모든 Tensor에 똑같이 적용하면 됩니다.</span></div>

이번에는 `indices = torch.tensor([0, 2, 1])`로 바꾸고 세 Tensor에서 행을 다시 골라 보겠습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="같은 인덱스에서 State, Action, Reward를 한 묶음으로 가져옵니다." width="660" height="211" viewBox="0 0 660 211" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>같은 인덱스에서 State, Action, Reward를 한 묶음으로 가져옵니다.</title>
<rect width="660" height="211" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="74" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">indices</text>
<text x="264" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">State</text>
<text x="422" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Action</text>
<text x="569" y="28.1" fill="#1b4c82" font-size="15" font-weight="600">Reward</text>
<rect x="20" y="44" width="108" height="44" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="74.0" y="71.1" fill="#152b40" font-size="15" font-weight="600">0</text>
<path d="M128 66 H176" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M171 62 L176 66 L171 70" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="179" y="44" width="443" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="400.5" y="71.1" fill="#152b40" font-size="15" font-weight="600"></text>
<text x="264" y="71.1" fill="#152b40" font-size="15" font-weight="500">[1, 2]</text>
<text x="422" y="71.1" fill="#152b40" font-size="15" font-weight="500">[0.1]</text>
<text x="569" y="71.1" fill="#152b40" font-size="15" font-weight="500">[10]</text>
<rect x="20" y="98" width="108" height="44" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="74.0" y="125.1" fill="#152b40" font-size="15" font-weight="600">2</text>
<path d="M128 120 H176" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M171 116 L176 120 L171 124" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="179" y="98" width="443" height="44" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="400.5" y="125.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<text x="264" y="125.1" fill="#152b40" font-size="15" font-weight="500">[5, 6]</text>
<text x="422" y="125.1" fill="#152b40" font-size="15" font-weight="500">[0.3]</text>
<text x="569" y="125.1" fill="#152b40" font-size="15" font-weight="500">[30]</text>
<rect x="20" y="152" width="108" height="44" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="74.0" y="179.1" fill="#152b40" font-size="15" font-weight="600">1</text>
<path d="M128 174 H176" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M171 170 L176 174 L171 178" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="179" y="152" width="443" height="44" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="400.5" y="179.1" fill="#1b4c82" font-size="15" font-weight="600"></text>
<text x="264" y="179.1" fill="#152b40" font-size="15" font-weight="500">[3, 4]</text>
<text x="422" y="179.1" fill="#152b40" font-size="15" font-weight="500">[0.2]</text>
<text x="569" y="179.1" fill="#152b40" font-size="15" font-weight="500">[20]</text>
</g>
</svg>
</div>

예를 들어 `state_batch[0]`에 해당하는 원래 행 번호는 `indices[0]`입니다. Action과 Reward에도 같은 인덱스를 적용했으므로 세 값 모두 같은 주행 기록에서 가져왔습니다.

## 14-14. torch.randperm과 torch.randint

이번에는 수집한 경험 여섯 개를 두 개씩 묶어 학습하겠습니다. 다음 두 경우를 비교해 보겠습니다.

| 방법 | 첫 번째 묶음 | 두 번째 묶음 | 세 번째 묶음 |
|---|---|---|---|
| A | `[4, 1]` | `[3, 0]` | `[5, 2]` |
| B | `[4, 1]` | `[4, 0]` | `[1, 2]` |

방법 A는 행 번호 여섯 개의 순서를 섞은 뒤 두 개씩 나누었습니다. 방법 B는 매번 행 번호를 독립적으로 뽑았습니다. 총 여섯 개를 뽑았지만 방법 B에서는 4와 1이 두 번씩 등장했고, 3과 5는 한 번도 등장하지 않았습니다.

```python
order = torch.randperm(6)
draws = torch.randint(0, 6, (6,))
```

`torch.randperm(n)`은 0부터 $$n-1$$까지 정수를 한 번씩 사용해 무작위 순열을 만듭니다. `torch.randint(low, high, size)`는 `low`를 포함하고 `high`를 제외한 범위에서 정수를 뽑습니다. 같은 숫자가 여러 번 나올 수 있습니다.

### 이해도 확인 164

```python
obs = torch.zeros(2048, 60)
action = torch.zeros(2048, 6)

indices_a = torch.randperm(2048)[:64]
indices_b = torch.randint(0, 2048, (64,))
```

1. `indices_a`의 Shape은 무엇인가요?
2. `indices_b`의 Shape은 무엇인가요?
3. A에서 같은 인덱스가 두 번 나올 수 있나요?
4. B에서는 같은 인덱스가 두 번 나올 수 있나요?
5. `obs[indices_a]`와 `action[indices_a]`의 Shape은 각각 무엇인가요?
6. 이때 Mini-batch Size는 얼마인가요?
7. PPO에서 한 Epoch 동안 모든 경험을 정확히 한 번씩 사용하려면 어떻게 뽑아야 할까요?
8. 다음 Epoch에서 이전 Epoch에 사용한 경험이 다시 나와도 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \((64,)\)입니다.</span><br><span>2. \((64,)\)입니다.</span><br><span>3. 아니요. 하나의 순열에서 앞의 64개만 가져왔습니다.</span><br><span>4. 네. 각 위치의 숫자를 독립적으로 뽑습니다.</span><br><span>5. \((64,60)\)과 \((64,6)\)입니다.</span><br><span>6. 64입니다.</span><br><span>7. Epoch 시작 시 전체 순열을 한 번 만들고, 그 순열을 겹치지 않게 64개씩 잘라 끝까지 사용합니다.</span><br><span>8. 네. 같은 데이터를 다시 한 번 순회합니다. 새 순열을 만들어 순서를 바꿀 수 있습니다.</span></div>

## 14-15. Epoch와 Mini-batch

매 Mini-batch마다 `torch.randperm(2048)[:64]`를 새로 실행하면 어떤 일이 생길까요? 한 묶음 안에는 중복이 없지만, 다음 묶음에서 앞서 사용한 경험을 다시 뽑을 수 있습니다.

전체를 한 번씩 사용하려면 <strong>Epoch가 시작될 때 순열을 한 번 만들고, Mini-batch를 만들 때는 그 순열의 다음 구간을 가져옵니다.</strong>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="여섯 경험을 한 Epoch에 한 번씩 사용하고 다음 Epoch에서 순서를 다시 섞습니다." width="660" height="179" viewBox="0 0 660 179" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>여섯 경험을 한 Epoch에 한 번씩 사용하고 다음 Epoch에서 순서를 다시 섞습니다.</title>
<rect width="660" height="179" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="15" y="49" width="119" height="45" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="74.5" y="76.6" fill="#1b4c82" font-size="15" font-weight="600">Epoch 1</text>
<path d="M134 71 H187" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M182 67 L187 71 L182 75" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<text x="259" y="27.8" fill="#1b4c82" font-size="14" font-weight="600">Mini-batch 1</text>
<rect x="191" y="49" width="136" height="45" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="259.0" y="76.9" fill="#152b40" font-size="16" font-weight="600">[ 4,  1 ]</text>
<text x="414" y="27.8" fill="#1b4c82" font-size="14" font-weight="600">Mini-batch 2</text>
<rect x="346" y="49" width="136" height="45" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="414.0" y="76.9" fill="#152b40" font-size="16" font-weight="600">[ 3,  0 ]</text>
<text x="569" y="27.8" fill="#1b4c82" font-size="14" font-weight="600">Mini-batch 3</text>
<rect x="501" y="49" width="136" height="45" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="569.0" y="76.9" fill="#152b40" font-size="16" font-weight="600">[ 5,  2 ]</text>
<rect x="15" y="119" width="119" height="45" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="74.5" y="146.6" fill="#1b4c82" font-size="15" font-weight="600">Epoch 2</text>
<path d="M134 141 H187" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<path d="M182 137 L187 141 L182 145" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.2"/>
<rect x="191" y="119" width="136" height="45" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="259.0" y="146.9" fill="#152b40" font-size="16" font-weight="600">[ 0,  2 ]</text>
<rect x="346" y="119" width="136" height="45" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="414.0" y="146.9" fill="#152b40" font-size="16" font-weight="600">[ 1,  5 ]</text>
<rect x="501" y="119" width="136" height="45" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="569.0" y="146.9" fill="#152b40" font-size="16" font-weight="600">[ 3,  4 ]</text>
</g>
</svg>
</div>

아래 코드는 한 Epoch 동안 어떤 경험이 몇 번 사용되는지 직접 세어 보는 예제입니다. 각 행에 고유 번호를 넣어 두고, Observation과 Action의 첫 번째 열에서 같은 번호가 나오는지도 확인합니다.

```python
import torch

n_envs, n_steps = 8, 256
batch_size, n_epochs = 64, 10
n = n_envs * n_steps

ids = torch.arange(n).reshape(n_envs, n_steps, 1)
obs = ids.repeat(1, 1, 60).flatten(0, 1)
action = ids.repeat(1, 1, 6).flatten(0, 1)

uses = torch.zeros(n, dtype=torch.long)
batches = 0

for epoch in range(n_epochs):
    order = torch.randperm(n)
    for start in range(0, n, batch_size):
        idx = order[start:start + batch_size]
        obs_batch = obs[idx]
        action_batch = action[idx]

        assert torch.equal(obs_batch[:, 0], action_batch[:, 0])
        uses[idx] += 1
        batches += 1

    assert torch.all(uses == epoch + 1)

print(batches, uses.min().item(), uses.max().item(), uses.sum().item())
```

여기서는 Mini-batch를 만든 횟수만 셌습니다. 실제 학습 코드에서 한 묶음마다 Loss를 계산하고 `optimizer.step()`을 한 번 호출한다면 묶음의 개수가 업데이트 횟수와 같아집니다.

이후 세 문제에서는 전체 경험 수 $$N$$이 Mini-batch Size $$B$$로 나누어떨어지고, 매 Epoch에 모든 경험을 한 번씩 사용하며 조기 종료가 없다고 가정합니다. Epoch 수를 $$K$$라고 하겠습니다.

| 구하려는 값 | 계산 방법 |
|---|---|
| 한 Epoch의 Mini-batch 수 | $$N/B$$ |
| 전체 업데이트 횟수 | $$(N/B)\times K$$ |
| 경험 한 개를 사용한 횟수 | $$K$$ |
| 중복 사용을 포함한 전체 처리 Sample 수 | $$N\times K$$ |

### 이해도 확인 165

| 항목 | 설정 |
|---|---:|
| 병렬 Environment 수 | 8 |
| 환경별 Step 수 | 256 |
| Observation 차원 | 60 |
| Action 차원 | 6 |
| Mini-batch Size | 64 |
| Epoch 수 | 10 |

1. 한 번의 Rollout에서 수집한 경험은 총 몇 개인가요?
2. 한 Epoch에 Mini-batch는 몇 개 만들어지나요?
3. 한 Epoch에서 파라미터는 몇 번 업데이트되나요?
4. 전체 업데이트 횟수는 얼마인가요?
5. 경험 한 개는 총 몇 번 사용되나요?
6. 위 코드에서 `torch.randperm`은 몇 번 호출되나요?
7. 중복 사용을 포함하면 총 몇 개의 Sample을 처리하나요?
8. PPO에서 이 Rollout의 학습을 마친 후에는 무엇을 하나요?
9. 같은 Rollout으로 Epoch 수를 늘리면 수집한 경험도 늘어나나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(8\times256=2{,}048\)개입니다. 관측 성분과 행동 성분의 개수는 곱하지 않습니다.</span><br><span>2. \(2{,}048\div64=32\)개입니다.</span><br><span>3. 한 묶음당 한 번이므로 32회입니다.</span><br><span>4. \(32\times10=320\)회입니다.</span><br><span>5. 각 Epoch에 한 번씩 총 10회입니다.</span><br><span>6. Epoch마다 한 번씩 10회입니다.</span><br><span>7. \(2{,}048\times10=20{,}480\)개입니다. \(320\times64\)로도 확인할 수 있습니다.</span><br><span>8. 업데이트된 정책으로 환경과 상호작용해 새 Rollout을 수집합니다.</span><br><span>9. 아니요. 이미 수집한 데이터를 사용하는 횟수가 늘어납니다.</span></div>

### 이해도 확인 166

두 Agent 모두 같은 2,048개의 경험을 사용합니다. Mini-batch Size만 바꾸어 보겠습니다.

| 설정 | Agent A | Agent B |
|---|---:|---:|
| 전체 경험 수 | 2,048 | 2,048 |
| Mini-batch Size | 64 | 256 |
| Epoch 수 | 10 | 10 |

1. 한 Epoch에 각각 몇 개의 Mini-batch가 만들어지나요?
2. 전체 업데이트 횟수는 각각 얼마인가요?
3. 경험 하나를 각각 몇 번 사용하나요?
4. 전체 처리 Sample 수는 각각 얼마인가요?
5. 다른 조건을 고정하고 Mini-batch Size를 키우면 업데이트 횟수는 어떻게 달라지나요?
6. 같은 경험을 같은 횟수만큼 사용하면 최종 파라미터도 반드시 같을까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. A는 32개, B는 8개입니다.</span><br><span>2. A는 \(32\times10=320\)회, B는 \(8\times10=80\)회입니다.</span><br><span>3. 둘 다 10회입니다.</span><br><span>4. 둘 다 \(2{,}048\times10=20{,}480\)개입니다.</span><br><span>5. 한 번에 더 많은 경험을 묶으므로 업데이트 횟수는 줄어듭니다.</span><br><span>6. 아니요. 한 번에 Gradient를 계산할 Sample의 조합과 파라미터를 갱신하는 횟수가 달라집니다.</span></div>

### 이해도 확인 167

이번에는 Mini-batch Size와 Epoch 수를 동시에 변경하겠습니다.

| 설정 | A | B | C |
|---|---:|---:|---:|
| 전체 경험 수 | 1,024 | 1,024 | 1,024 |
| Mini-batch Size | 32 | 128 | 64 |
| Epoch 수 | 5 | 10 | 20 |

1. 한 Epoch의 Mini-batch 수를 각각 계산해 보세요.
2. 전체 업데이트 횟수는 각각 얼마인가요?
3. 개별 경험의 사용 횟수는 각각 얼마인가요?
4. 중복 사용을 포함한 전체 처리 Sample 수는 각각 얼마인가요?
5. 실제 환경에서 가장 많은 경험을 수집한 설정은 무엇인가요?
6. 업데이트가 가장 많은 설정이 반드시 가장 좋은 주행 성능을 보일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. A는 32개, B는 8개, C는 16개입니다.</span><br><span>2. A는 \(32\times5=160\)회, B는 \(8\times10=80\)회, C는 \(16\times20=320\)회입니다.</span><br><span>3. A는 5회, B는 10회, C는 20회입니다.</span><br><span>4. A는 5,120개, B는 10,240개, C는 20,480개입니다.</span><br><span>5. 세 설정 모두 환경에서 수집한 경험은 1,024개로 같습니다.</span><br><span>6. 아닙니다. 같은 데이터를 반복해서 학습하면 수집 당시의 정책과 현재 정책의 차이가 커질 수도 있습니다. 새 주행에서 성능을 평가해야 합니다.</span></div>

계산을 확인하려면 각 설정에서 <strong>전체 업데이트 횟수에 Mini-batch Size를 곱해 보세요.</strong> 이 문제의 조건에서는 그 값이 전체 처리 Sample 수와 일치해야 합니다.

## 14-16. Data Type

Shape이 같은 Tensor라도 저장하는 값의 종류에 따라 자료형과 메모리 사용량이 달라집니다.

```python
indices = torch.tensor([2, 0, 1], dtype=torch.long)
speed = torch.tensor([0.5, 0.3, 0.8], dtype=torch.float32)
done = torch.tensor([False, False, True], dtype=torch.bool)

print(speed[indices])
print(speed[done])
```

```text
tensor([0.8000, 0.5000, 0.3000])
tensor([0.8000])
```

`indices`는 가져올 행 번호를 지정합니다. `done`은 각 위치를 선택할지 결정하는 Boolean Mask입니다. 두 Tensor 모두 Shape은 $$(3,)$$이지만 인덱스로 사용했을 때 동작이 다릅니다.

| 자료형 | 원소당 크기 | 예시 |
|---|---:|---|
| `torch.float32` | 4 Byte | Observation, 연속 Action, Reward |
| `torch.float64` | 8 Byte | 배정밀도 실수 계산 |
| `torch.int64` 또는 `torch.long` | 8 Byte | 행 번호, 이산 Action의 인덱스 |
| `torch.bool` | 1 Byte | 종료 여부, 조건에 따른 선택 |

### 이해도 확인 168

PyTorch의 기본 부동소수점 자료형을 변경하지 않았다고 가정합니다.

```python
a = torch.tensor([1, 2, 3])
b = torch.tensor([1.0, 2.0, 3.0])
c = torch.tensor([True, False])
d = torch.zeros(256, 60)
e = a.float()
f = b.double()
```

1. `a.dtype`은 무엇인가요?
2. `b.dtype`은 무엇인가요?
3. `c.dtype`은 무엇인가요?
4. `d.dtype`은 무엇인가요?
5. `e.dtype`은 무엇인가요?
6. `f.dtype`은 무엇인가요?
7. `e = a.float()`을 실행하면 기존 `a`의 자료형도 바뀌나요?
8. `d`의 원소를 저장하는 데 필요한 메모리는 몇 Byte인가요?
9. 같은 Shape으로 `float64`를 사용하면 원소 저장 공간은 몇 배가 되나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.int64</code>입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.float32</code>입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.bool</code>입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.float32</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">zeros</code>는 기본 부동소수점 자료형을 사용합니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.float32</code>입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.float64</code>입니다.</span><br><span>7. 아니요. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">a</code>는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">torch.int64</code>로 유지되고 변환 결과가 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">e</code>에 저장됩니다.</span><br><span>8. \(256\times60\times4=61{,}440\) Byte, 즉 \(60\,\mathrm{KiB}\)입니다.</span><br><span>9. 원소당 크기가 4 Byte에서 8 Byte로 늘어 2배가 됩니다.</span></div>

새로 할당한 연속 Tensor에서 원소 데이터가 차지하는 크기는 `d.numel() * d.element_size()`로 확인할 수 있습니다. 이 계산에는 Tensor 자체의 관리 정보나 학습 중 저장하는 Gradient가 들어 있지 않습니다.

## 14-17. Python 참조와 In-place 연산 (보충)

주행 기록을 저장해 두고 현재 관측값을 수정했는데, 저장해 둔 값까지 바뀔 수 있을까요? 이 절은 Tensor를 복사하는 코드가 헷갈릴 때 확인할 수 있는 보충 내용입니다.

`b = a`를 실행하면 두 이름이 같은 Tensor를 가리킵니다. `b = a.clone()`을 실행하면 원소를 복사한 독립적인 저장 공간이 생깁니다. 연산 결과를 새로 대입하는 경우와 기존 Tensor의 원소를 직접 수정하는 경우를 비교해 보겠습니다.

### 이해도 확인 169

각 경우는 매번 처음부터 독립적으로 실행합니다.

```python
# A
a = torch.tensor([1, 2, 3])
b = a
b[0] = 100

# B
a = torch.tensor([1, 2, 3])
b = a.clone()
b[0] = 100

# C
a = torch.tensor([1, 2, 3])
b = a
b = b + 10

# D
a = torch.tensor([1, 2, 3])
b = a
b += 10
```

1. A에서 `a`의 값은 무엇인가요?
2. A에서 `b`의 값은 무엇인가요?
3. A에서 두 변수는 같은 Tensor를 가리키나요?
4. B에서 `a`의 값은 무엇인가요?
5. B에서 `b`의 값은 무엇인가요?
6. B에서 두 Tensor는 원소 저장 공간을 공유하나요?
7. C에서 `a`의 값은 무엇인가요?
8. C에서 `b`의 값은 무엇인가요?
9. D에서 `a`의 값은 무엇인가요?
10. D에서 `b`의 값은 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[100, 2, 3]</code>입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[100, 2, 3]</code>입니다.</span><br><span>3. 네. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b[0]</code>을 바꾸면 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">a[0]</code>도 같은 값을 가리킵니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[1, 2, 3]</code>입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[100, 2, 3]</code>입니다.</span><br><span>6. 아니요. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">clone()</code>으로 복사했습니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[1, 2, 3]</code>입니다. 덧셈으로 새 Tensor가 만들어졌습니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[11, 12, 13]</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>가 새 Tensor를 가리킵니다.</span><br><span>9. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[11, 12, 13]</code>입니다. 기존 Tensor의 원소를 직접 수정했습니다.</span><br><span>10. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">[11, 12, 13]</code>입니다. 두 이름은 여전히 같은 Tensor를 가리킵니다.</span></div>

---

## Chapter 14를 마치며

로봇 두 대가 각각 3 Step 동안 수집한 기록에서 한 행을 골랐다고 해 보겠습니다. 그 한 행이 어디서 왔는지 거꾸로 따라가 보면 이번 장의 연산을 정리할 수 있습니다.

| 알고 싶은 내용 | 확인할 코드 |
|---|---|
| 매 Step의 관측값을 어떤 순서로 쌓았는가? | `obs = torch.stack(obs_list, dim=1)` |
| 환경과 시간 중 어떤 축이 먼저 오는가? | `obs.shape`와 `obs[e, t]` |
| 한 행에 관측 성분이 모두 남아 있는가? | `flat_obs = obs.flatten(0, 1)` |
| Mini-batch의 첫 행은 어느 경험인가? | `idx[0]`과 `flat_obs[idx[0]]` |
| 그때의 행동과 보상을 가져왔는가? | `flat_action[idx[0]]`과 `flat_reward[idx[0]]` |

Shape이 맞아도 행의 순서를 잘못 바꾸면 다른 시점의 보상을 학습할 수 있습니다. 작은 예제에서 경험마다 번호를 붙이고, <strong>같은 행에 모인 값들이 실제로 같은 경험에서 왔는지</strong> 확인해 보는 이유입니다.

이제 Critic이 출력한 예측값의 Shape은 $$(256,1)$$이고, Target의 Shape은 $$(256,)$$이라고 가정해 보겠습니다. 각각 256개의 값이 있으니 그대로 빼면 오차도 256개가 나올까요?

다음 <strong>Chapter 15. Broadcasting</strong>에서는 이 두 Tensor의 뺄셈이 어떤 순서로 이루어지는지 살펴보겠습니다.
