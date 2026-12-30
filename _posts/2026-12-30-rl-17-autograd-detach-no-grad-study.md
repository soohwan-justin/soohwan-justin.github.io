---
title: "Chapter 17. Autograd, detach, no_grad"
date: 2026-12-30 10:00:00 +0900
categories: [Study, Reinforcement Learning]
tags: [강화학습, reinforcement learning]
description: PyTorch가 미분값을 계산하고 저장하는 과정을 손으로 확인합니다. 같은 순전파 결과에서도 detach와 no_grad가 Actor, Critic, TD Target의 역전파 경로를 어떻게 바꾸는지 비교합니다.
math: true
render_with_liquid: false
---

<script defer src="/assets/js/rl-study.js"></script>

## 17-1. Autograd란?

Chapter 13에서 $$y=wx+b$$의 예측값과 Target으로 Loss를 구하고, Chain Rule을 적용해 Weight와 Bias의 기울기를 계산했습니다. 그 계산을 PyTorch에 맡기면 어떤 일이 일어날까요?

우선 변수 하나로 시작해 보겠습니다. $$y=x^2$$에서 $$x=3$$이면 $$y=9$$이고, 이 지점에서 기울기는 $$2x=6$$입니다.

```python
import torch

x = torch.tensor(3.0, requires_grad=True)
y = x ** 2
y.backward()

print(y.item())  # 9.0
print(x.grad)    # tensor(6.)
print(x.item())  # 3.0
```

`requires_grad=True`로 만든 `x`를 이용해 `y`를 계산하면 PyTorch는 미분에 필요한 연산을 기록합니다. `y.backward()`는 그 기록을 역순으로 따라가며 미분값을 계산합니다. 여기서는 그 결과가 `x.grad`에 저장됩니다. 이러한 자동 미분 기능을 <strong>Autograd</strong>라고 합니다.

`x.grad`가 6이 되었습니다. 그런데 `x`를 다시 출력하면 여전히 3입니다. 미분값을 구하는 단계와 그 값으로 파라미터를 바꾸는 단계를 구분해 보겠습니다.

### 이해도 확인 193

```python
x = torch.tensor(2.0, requires_grad=True)
y = 3 * x**2 + 4 * x + 5
y.backward()
```

1. `y`는 얼마인가요?
2. $$y$$를 $$x$$에 대해 미분하면 어떤 식이 되나요?
3. `x.grad`는 얼마인가요?
4. `backward()` 직후 `x`의 값은 얼마인가요?
5. 학습률 $$\alpha=0.1$$로 경사하강법을 한 번 적용하면 얼마가 되나요?
6. `backward()`만 실행하면 5번의 업데이트까지 이루어질까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(3\times2^2+4\times2+5=25\)입니다.</span><br><span>2. \(\frac{dy}{dx}=6x+4\)입니다.</span><br><span>3. \(6\times2+4=16\)입니다.</span><br><span>4. 초기값 2가 그대로 남습니다.</span><br><span>5. \(2-0.1\times16=0.4\)입니다.</span><br><span>6. 아니요. 계산된 Gradient를 사용해 별도로 업데이트해야 합니다.</span></div>

## 17-2. requires_grad

로봇이 관측한 값을 $$x$$, Critic의 파라미터를 $$w$$와 $$b$$라고 가정하겠습니다. 학습할 때는 관측값을 그대로 두고 $$w$$와 $$b$$를 조절하고 싶습니다.

```python
x = torch.tensor(3.0)
w = torch.tensor(2.0, requires_grad=True)
b = torch.tensor(1.0, requires_grad=True)
y = w * x + b

print(x.requires_grad, w.requires_grad, b.requires_grad)
print(y.requires_grad)
```

```text
False True True
True
```

`x`의 Gradient를 요청하지 않아도 $$w$$의 미분값을 계산할 때 $$x$$의 값은 필요합니다. 예측값을 Weight에 대해 미분하면 $$\frac{\partial y}{\partial w}=x$$이기 때문입니다.

### 이해도 확인 194

```python
x = torch.tensor(4.)
w = torch.tensor(2., requires_grad=True)
b = torch.tensor(3., requires_grad=True)
target = torch.tensor(15.)

y = w * x + b
loss = 0.5 * (target - y) ** 2
loss.backward()
```

1. `y`는 얼마인가요?
2. `loss`는 얼마인가요?
3. $$\frac{\partial L}{\partial y}$$는 얼마인가요?
4. `w.grad`는 얼마인가요?
5. `b.grad`는 얼마인가요?
6. `x.grad`에는 어떤 값이 들어 있나요?
7. 처음부터 `x`에도 `requires_grad=True`를 설정해 다시 계산하면 `x.grad`는 얼마인가요?
8. 위 코드에서 `w`와 `b`의 값이 변경되었나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times4+3=11\)입니다.</span><br><span>2. \(\frac{1}{2}(15-11)^2=8\)입니다.</span><br><span>3. \(y-\mathrm{target}=11-15=-4\)입니다.</span><br><span>4. \(\frac{\partial L}{\partial y}\frac{\partial y}{\partial w}=(-4)\times4=-16\)입니다.</span><br><span>5. \((-4)\times1=-4\)입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x</code>를 미분 대상으로 지정하지 않았습니다.</span><br><span>7. \((-4)\times w=-8\)입니다.</span><br><span>8. 아니요. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">w</code>는 2, <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>는 3으로 유지됩니다.</span></div>

### y.backward()와 loss.backward()는 어떻게 다를까?

`backward()`를 어느 Tensor에서 시작하느냐에 따라 구하려는 미분값이 달라집니다. 여기서는 출력이 Scalar이므로 출발점의 자기 자신에 대한 미분값 1에서 시작할 수 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="예측값에서 시작할 때와 손실에서 시작할 때 가중치에 전달되는 기울기가 달라집니다." width="660" height="179" viewBox="0 0 660 179" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>예측값에서 시작할 때와 손실에서 시작할 때 가중치에 전달되는 기울기가 달라집니다.</title>
<rect width="660" height="179" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="13" y="26" width="151" height="42" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="88.5" y="51.8" fill="#1b4c82" font-size="14" font-weight="600">y.backward()</text>
<rect x="187" y="17" width="145" height="60" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="259.5" y="41.3" fill="#152b40" font-size="14" font-weight="600">예측값 y</text>
<text x="259.5" y="62.3" fill="#152b40" font-size="14" font-weight="450">시작 기울기 1</text>
<path d="M332 47 H371" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M366 43 L371 47 L366 51" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="374" y="17" width="118" height="60" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="433.0" y="41.3" fill="#1b4c82" font-size="14" font-weight="600">∂y / ∂w</text>
<text x="433.0" y="62.3" fill="#1b4c82" font-size="14" font-weight="450">x</text>
<path d="M492 47 H520" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M515 43 L520 47 L515 51" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="523" y="17" width="124" height="60" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="585.0" y="41.3" fill="#152b40" font-size="14" font-weight="600">w에 전달</text>
<text x="585.0" y="62.3" fill="#152b40" font-size="14" font-weight="450">1 × x</text>
<rect x="13" y="109" width="151" height="42" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="88.5" y="134.8" fill="#1b4c82" font-size="14" font-weight="600">loss.backward()</text>
<rect x="187" y="100" width="145" height="60" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="259.5" y="124.3" fill="#152b40" font-size="14" font-weight="600">손실 L</text>
<text x="259.5" y="145.3" fill="#152b40" font-size="14" font-weight="450">시작 기울기 1</text>
<path d="M332 130 H371" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M366 126 L371 130 L366 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="374" y="100" width="118" height="60" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="433.0" y="124.3" fill="#1b4c82" font-size="14" font-weight="600">∂L / ∂y</text>
<text x="433.0" y="145.3" fill="#1b4c82" font-size="14" font-weight="450">y − 목표값</text>
<path d="M492 130 H520" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M515 126 L520 130 L515 134" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="523" y="100" width="124" height="60" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="585.0" y="124.3" fill="#152b40" font-size="14" font-weight="600">w에 전달</text>
<text x="585.0" y="145.3" fill="#152b40" font-size="14" font-weight="450">(y − 목표값) × x</text>
</g>
</svg>
</div>

### 이해도 확인 194-1

같은 계산식을 사용하되 매번 새로운 `w`와 `b`를 만들어 두 경우의 Gradient가 섞이지 않도록 했습니다.

```python
def compare(use_loss):
    x = torch.tensor(3.)
    w = torch.tensor(2., requires_grad=True)
    b = torch.tensor(1., requires_grad=True)
    y = w * x + b
    loss = 0.5 * (10. - y) ** 2
    if use_loss:
        loss.backward()
    else:
        y.backward()
    return y.item(), loss.item(), w.grad, b.grad

a = compare(False)  # A
b = compare(True)   # B
```

1. 두 경우에서 `y`는 얼마인가요?
2. A에서 `w.grad`는 얼마인가요?
3. A에서 `b.grad`는 얼마인가요?
4. B에서 `loss`는 얼마인가요?
5. B에서 $$\partial L/\partial y$$는 얼마인가요?
6. B에서 `w.grad`는 얼마인가요?
7. B에서 `b.grad`는 얼마인가요?
8. 같은 식으로 `y`를 구했는데 두 경우의 Gradient가 다른 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. 둘 다 \(2\times3+1=7\)입니다.</span><br><span>2. \(\partial y/\partial w=x=3\)입니다.</span><br><span>3. \(\partial y/\partial b=1\)입니다.</span><br><span>4. \(0.5\times(10-7)^2=4.5\)입니다.</span><br><span>5. \(7-10=-3\)입니다.</span><br><span>6. \((-3)\times3=-9\)입니다.</span><br><span>7. \((-3)\times1=-3\)입니다.</span><br><span>8. A는 예측값의 기울기를 구했습니다. B는 Loss에서 출발하므로 예측값까지 전달된 기울기 \(-3\)도 곱해집니다.</span></div>

## 17-3. Computational Graph

이번에는 계산에 여러 변수가 사용됩니다. $$x=ab$$, $$y=bc$$, $$z=x+y$$, $$L=z^2$$입니다. 이 중에서 $$a$$에 대한 미분값만 필요합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="a에서 x와 z를 거쳐 Loss까지 미분 경로가 이어집니다." width="660" height="233" viewBox="0 0 660 233" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>a에서 x와 z를 거쳐 Loss까지 미분 경로가 이어집니다.</title>
<rect width="660" height="233" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="20" y="14" width="90" height="43" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="65.0" y="40.6" fill="#152b40" font-size="15" font-weight="600">a</text>
<rect x="20" y="77" width="90" height="43" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="65.0" y="103.6" fill="#1b4c82" font-size="15" font-weight="600">b</text>
<rect x="20" y="140" width="90" height="43" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="65.0" y="166.6" fill="#1b4c82" font-size="15" font-weight="600">c</text>
<path d="M110 35 H148 Q154 35 154 41 V55 Q154 61 160 61 H199" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M194 57 L199 61 L194 65" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M110 98 H148 Q154 98 154 92 V79 Q154 73 160 73 H199" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M194 69 L199 73 L194 77" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="202" y="37" width="115" height="48" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="259.5" y="66.1" fill="#152b40" font-size="15" font-weight="600">x = a × b</text>
<path d="M317 61 H347 Q353 61 353 67 V95 Q353 101 359 101 H389" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M384 97 L389 101 L384 105" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M110 161 H148 Q154 161 154 155 V147 Q154 141 160 141 H199" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M194 137 L199 141 L194 145" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M110 98 H148 Q154 98 154 104 V123 Q154 129 160 129 H199" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M194 125 L199 129 L194 133" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="202" y="117" width="115" height="48" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="259.5" y="146.1" fill="#1b4c82" font-size="15" font-weight="600">y = b × c</text>
<path d="M317 141 H347 Q353 141 353 135 V107 Q353 101 359 101 H389" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M384 97 L389 101 L384 105" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="392" y="77" width="111" height="48" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="447.5" y="106.1" fill="#152b40" font-size="15" font-weight="600">z = x + y</text>
<path d="M503 101 H539" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M534 97 L539 101 L534 105" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="542" y="77" width="102" height="48" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="593.0" y="106.1" fill="#152b40" font-size="15" font-weight="600">L = z²</text>
<text x="330" y="214.8" fill="#294663" font-size="14" font-weight="500">파란색은 a의 변화가 출력에 전달되는 경로입니다.</text>
</g>
</svg>
</div>

$$a$$가 바뀌면 $$x$$가 바뀌고, 이어서 $$z$$와 $$L$$이 바뀝니다. $$y$$를 계산하는 식에는 $$a$$가 없습니다. 그래도 $$z$$를 구하려면 $$y$$의 값이 필요합니다.

PyTorch는 미분이 필요한 연산 사이의 관계를 계산 그래프에 기록합니다. 이 예제에서는 `b * c`를 계산한 결과도 덧셈에 사용되지만, `b`와 `c` 둘 다 Gradient를 요청하지 않았으므로 그 곱셈을 따라 역전파할 필요는 없습니다.

### 이해도 확인 195

```python
a = torch.tensor(2., requires_grad=True)
b = torch.tensor(3.)
c = torch.tensor(4.)

x = a * b
y = b * c
z = x + y
loss = z ** 2
loss.backward()
```

1. `x`와 `y`는 각각 얼마인가요?
2. `z`와 `loss`는 각각 얼마인가요?
3. `x.requires_grad`는 무엇인가요?
4. `y.requires_grad`는 무엇인가요?
5. `z.requires_grad`는 무엇인가요?
6. `loss.requires_grad`는 무엇인가요?
7. $$\partial L/\partial z$$는 얼마인가요?
8. `a.grad`는 얼마인가요?
9. `b.grad`와 `c.grad`는 각각 무엇인가요?
10. `b.requires_grad=False`여도 `a.grad`를 계산하려면 `b`가 필요한가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(x=6\), \(y=12\)입니다.</span><br><span>2. \(z=18\), \(L=324\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다. 곱셈에 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">a</code>가 사용되었습니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>와 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">c</code> 모두 Gradient를 요청하지 않았습니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x</code>에서 연결되는 경로가 있습니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다.</span><br><span>7. \(2z=36\)입니다.</span><br><span>8. \(36\times1\times b=108\)입니다.</span><br><span>9. 둘 다 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. 수학적인 편미분값이 0이라는 뜻은 아닙니다.</span><br><span>10. 네. \(x=ab\)에서 \(\partial x/\partial a=b\)입니다.</span></div>

만약 `b`도 학습하는 파라미터였다면 어떨까요? `b`는 `x`와 `y` 두 곳에 쓰였습니다. $$x$$를 거친 기여는 $$36a$$, $$y$$를 거친 기여는 $$36c$$이므로 합은 $$36(a+c)=216$$입니다. 한 번의 역전파에서도 같은 변수에 도달하는 여러 경로의 기여가 더해집니다.

## 17-4. Leaf Tensor와 Non-leaf Tensor

앞에서 $$\partial L/\partial z$$를 손으로 계산했습니다. 그 값을 확인하려고 `z.grad`를 출력했는데 `None`이 나온다면 미분 과정이 잘못된 것일까요?

```python
w = torch.tensor(2., requires_grad=True)
h = w * 3
loss = h ** 2

print(w.is_leaf, w.requires_grad)
print(h.is_leaf, h.requires_grad)
print(loss.is_leaf, loss.requires_grad)
```

```text
True True
False True
False True
```

여기서 `w`는 직접 생성한 미분 대상인 Leaf Tensor입니다. `h`와 `loss`는 기록된 연산을 통해 만들어진 Non-leaf Tensor입니다. PyTorch는 기본적으로 Gradient가 필요한 Leaf Tensor의 `.grad`에 결과를 누적합니다. 중간 미분값까지 확인하려면 역전파 <strong>전에</strong> 해당 Tensor의 `retain_grad()`를 호출합니다.

| 확인할 항목 | 의미 |
|---|---|
| `requires_grad` | 이 Tensor에 대한 미분을 추적하는가? |
| `is_leaf` | 현재 계산 그래프에서 Leaf인가? |
| `grad_fn` | 이 Tensor를 생성한 연산의 역전파 함수는 무엇인가? |
| `grad` | 이 Tensor에 현재 저장된 미분값은 무엇인가? |

`requires_grad=False`인 Tensor도 PyTorch에서는 관례상 Leaf로 분류합니다. 따라서 `is_leaf=True`만으로 `.grad`에 값이 들어갈 것이라고 판단할 수는 없습니다.

### 이해도 확인 196

```python
x = torch.tensor(3.)
w = torch.tensor(2., requires_grad=True)
b = torch.tensor(1., requires_grad=True)

h = w * x
y = h + b
loss = y ** 2

h.retain_grad()
loss.backward()
```

1. `w.is_leaf`는 무엇인가요?
2. `h.is_leaf`는 무엇인가요?
3. `y.requires_grad`는 무엇인가요?
4. `loss.is_leaf`는 무엇인가요?
5. `w.grad`는 얼마인가요?
6. `b.grad`는 얼마인가요?
7. `h.grad`는 얼마인가요?
8. `y.grad`는 무엇인가요?
9. `x.grad`는 무엇인가요?
10. `y.grad`가 `None`이면 $$\partial L/\partial y$$를 계산하지 않았다는 뜻일까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다. 직접 생성한 미분 대상입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다. 곱셈 결과입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다. 제곱 연산의 결과입니다.</span><br><span>5. \(h=6\), \(y=7\)이므로 \(2y\times x=14\times3=42\)입니다.</span><br><span>6. \(2y=14\)입니다.</span><br><span>7. 14입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">h.retain_grad()</code>를 호출했습니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y</code>의 중간 미분값을 별도로 저장하지 않았습니다.</span><br><span>9. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x.requires_grad</code>가 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>10. 아니요. \(2y=14\)를 계산해 앞쪽으로 전달했습니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y.grad</code>에는 보관하지 않았습니다.</span></div>

### 이해도 확인 196-1

이번에는 새로운 계산 그래프를 만들고 `h` 대신 `y`의 Gradient를 보관해 보겠습니다.

```python
x = torch.tensor(3.)
w = torch.tensor(2., requires_grad=True)
b = torch.tensor(1., requires_grad=True)
h = w * x
y = h + b
loss = y ** 2

y.retain_grad()
loss.backward()
```

1. `h.is_leaf`는 무엇인가요?
2. `y.is_leaf`는 무엇인가요?
3. `h.grad`는 무엇인가요?
4. `y.grad`는 얼마인가요?
5. `w.grad`와 `b.grad`는 각각 얼마인가요?
6. `retain_grad()`를 호출하는 위치를 바꾸면 앞의 파라미터에 전달되는 Gradient도 바뀌나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>2. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">retain_grad()</code>는 Leaf 여부를 바꾸지 않습니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. 이번에는 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">h</code>의 Gradient를 보관하도록 요청하지 않았습니다.</span><br><span>4. \(2\times7=14\)입니다.</span><br><span>5. 42와 14입니다.</span><br><span>6. 아니요. 이 예제에서 달라진 것은 확인할 수 있도록 보관한 중간 미분값입니다.</span></div>

보관하지 않은 Non-leaf Tensor의 `.grad`를 직접 읽으면 경고가 나올 수 있습니다. 중간값을 확인할 목적이라면 그 Tensor를 만드는 코드부터 다시 실행하고 `retain_grad()`를 지정한 후 역전파하면 됩니다.

## 17-5. Gradient Accumulation

파라미터 $$w$$가 하나이고, 서로 다른 두 Loss를 계산했다고 하겠습니다. 첫 번째 Loss의 기울기가 6이고 두 번째 Loss의 기울기가 4라면 두 번째 `backward()`가 끝났을 때 `w.grad`는 얼마일까요?

이미 저장된 Gradient가 있으면 새로 계산한 값이 더해집니다. 이 동작을 <strong>Gradient Accumulation</strong>이라고 합니다. 앞에서 하나의 그래프 안에 있는 여러 경로의 기여가 합쳐진 것에 이어, 이번에는 `backward()`를 여러 번 호출한 결과가 누적되는 경우를 살펴보겠습니다.

### 이해도 확인 197

```python
w = torch.tensor(3., requires_grad=True)

loss1 = w ** 2
loss1.backward()
print(w.grad)  # A

loss2 = 4 * w
loss2.backward()
print(w.grad)  # B

loss3 = -2 * w
loss3.backward()
print(w.grad)  # C
```

1. A에서 `w.grad`는 얼마인가요?
2. B에서는 얼마인가요?
3. C에서는 얼마인가요?
4. 세 번의 역전파가 끝났을 때 `w`는 얼마인가요?
5. 마지막에 누적된 Gradient로 학습률 0.1의 경사하강법을 한 번 적용하면 얼마가 되나요?
6. Mini-batch마다 독립적으로 한 번씩 업데이트하려는 경우에도 이전 Gradient를 계속 누적해야 하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2w=6\)입니다.</span><br><span>2. \(6+4=10\)입니다.</span><br><span>3. \(10-2=8\)입니다.</span><br><span>4. 3입니다. 파라미터를 업데이트하지 않았습니다.</span><br><span>5. \(3-0.1\times8=2.2\)입니다.</span><br><span>6. 아니요. 다음 Mini-batch의 Gradient를 계산하기 전에 이전 값을 비워야 합니다.</span></div>

각 Loss는 같은 Leaf인 `w`를 사용하지만 계산은 매번 새로 수행했습니다. 이미 역전파에 사용한 동일한 Loss에서 다시 `backward()`를 호출하는 경우에는 필요한 중간값이 해제되어 오류가 발생할 수 있습니다.

## 17-6. zero_grad()

이제 PyTorch의 Optimizer를 사용해 보겠습니다. 여기서는 Momentum이나 Weight Decay 없이 $$w\leftarrow w-\alpha g$$를 수행하는 SGD를 사용합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="독립적으로 업데이트하는 Mini-batch마다 Gradient를 비우고 새 기울기를 구해 갱신합니다." width="660" height="97" viewBox="0 0 660 97" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>독립적으로 업데이트하는 Mini-batch마다 Gradient를 비우고 새 기울기를 구해 갱신합니다.</title>
<rect width="660" height="97" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="17" width="133" height="62" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="80.5" y="42.3" fill="#1b4c82" font-size="14" font-weight="600">zero_grad()</text>
<text x="80.5" y="63.3" fill="#1b4c82" font-size="14" font-weight="450">기존 기울기 비움</text>
<path d="M147 48 H186.33333333333334" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M181.33333333333334 44 L186.33333333333334 48 L181.33333333333334 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="189.33333333333334" y="17" width="114" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="246.33333333333334" y="42.3" fill="#1b4c82" font-size="14" font-weight="600">순전파</text>
<text x="246.33333333333334" y="63.3" fill="#1b4c82" font-size="14" font-weight="450">Loss 계산</text>
<path d="M303.33333333333337 48 H342.6666666666667" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M337.6666666666667 44 L342.6666666666667 48 L337.6666666666667 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="345.6666666666667" y="17" width="126" height="62" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="408.6666666666667" y="42.3" fill="#152b40" font-size="14" font-weight="600">backward()</text>
<text x="408.6666666666667" y="63.3" fill="#152b40" font-size="14" font-weight="450">기울기 누적</text>
<path d="M471.6666666666667 48 H511.0" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M506.0 44 L511.0 48 L506.0 52" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="514.0" y="17" width="132" height="62" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="580.0" y="42.3" fill="#152b40" font-size="14" font-weight="600">step()</text>
<text x="580.0" y="63.3" fill="#152b40" font-size="14" font-weight="450">파라미터 갱신</text>
</g>
</svg>
</div>

`optimizer.step()`은 현재 저장된 Gradient를 읽어 파라미터를 갱신합니다. 사용한 Gradient는 여전히 남아 있습니다. `optimizer.zero_grad(set_to_none=True)`는 해당 Optimizer가 관리하는 파라미터의 Gradient를 `None`으로 되돌립니다.

### 이해도 확인 198

```python
w = torch.tensor(2., requires_grad=True)
optimizer = torch.optim.SGD([w], lr=0.1)

optimizer.zero_grad(set_to_none=True)
loss1 = w ** 2
loss1.backward()                         # A
optimizer.step()                         # B

optimizer.zero_grad(set_to_none=True)    # C
loss2 = 3 * w
loss2.backward()                         # D
optimizer.step()                         # E
```

1. A 직후 `w.grad`는 얼마인가요?
2. B 직후 `w`는 얼마인가요?
3. B 직후 `w.grad`는 얼마인가요?
4. C 직후 `w.grad`는 무엇인가요?
5. D 직후 `w.grad`는 얼마인가요?
6. E 직후 `w`는 얼마인가요?
7. C 한 줄만 제거한 뒤 처음부터 다시 실행하면 마지막 `w`는 얼마인가요?
8. `zero_grad()`가 학습된 Weight와 Bias까지 초기화하나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2w=4\)입니다.</span><br><span>2. \(2-0.1\times4=1.6\)입니다.</span><br><span>3. 4가 그대로 남아 있습니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">set_to_none=True</code>로 지정했습니다.</span><br><span>5. 3입니다. \(\partial(3w)/\partial w=3\)입니다.</span><br><span>6. \(1.6-0.1\times3=1.3\)입니다.</span><br><span>7. \(4+3=7\)이 누적되므로 \(1.6-0.1\times7=0.9\)입니다.</span><br><span>8. 아니요. 파라미터의 값은 유지합니다.</span></div>

큰 Batch 하나를 작은 묶음으로 나눠 처리할 때는 의도적으로 Gradient를 누적하기도 합니다. 같은 크기의 묶음 $$K$$개에서 각각 평균 Loss를 계산한다면 각 Loss를 $$K$$로 나눠 역전파한 뒤 한 번만 `step()`을 호출하면 전체 Sample에 대한 평균 기울기를 얻을 수 있습니다. 묶음 크기가 다르면 각 묶음의 Sample 비율을 반영해야 합니다.



## 17-7. detach()

지금까지는 계산한 Gradient를 어디에 저장하고 언제 지울지 살펴봤습니다. 이번에는 계산 결과를 다음 연산에 사용하면서, 그 결과를 만들었던 경로로는 Gradient를 보내고 싶지 않은 경우입니다.

```python
a = torch.tensor(3., requires_grad=True)
x = 2 * a
fixed_x = x.detach()

print(x.item(), fixed_x.item())            # 6.0 6.0
print(x.requires_grad, fixed_x.requires_grad)  # True False
```

`x.detach()`는 `x`와 같은 값을 가지면서 기존 계산 그래프와 연결되지 않은 Tensor를 반환합니다. 원래 `x`는 여전히 연결되어 있습니다. 두 Tensor가 저장 공간을 공유하므로 한쪽의 원소까지 독립적으로 수정하려면 `x.detach().clone()`을 사용할 수 있습니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="역전파에서 x를 분리하면 a에는 기울기가 전달되지 않고 b에는 계속 전달됩니다." width="660" height="180" viewBox="0 0 660 180" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>역전파에서 x를 분리하면 a에는 기울기가 전달되지 않고 b에는 계속 전달됩니다.</title>
<rect width="660" height="180" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<text x="164" y="24.1" fill="#1b4c82" font-size="15" font-weight="600">A   y = x × b</text>
<rect x="10" y="78" width="81" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="50.5" y="105.1" fill="#152b40" font-size="15" font-weight="600">y</text>
<path d="M91 100 H109 Q115 100 115 94 V72 Q115 66 121 66 H140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M135 62 L140 66 L135 70" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M91 100 H109 Q115 100 115 106 V130 Q115 136 121 136 H140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M135 132 L140 136 L135 140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="143" y="45" width="96" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="191.0" y="71.1" fill="#152b40" font-size="15" font-weight="600">x = 2a</text>
<path d="M239 66 H273" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M268 62 L273 66 L268 70" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="276" y="45" width="47" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="299.5" y="71.1" fill="#152b40" font-size="15" font-weight="600">a</text>
<rect x="143" y="115" width="96" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="191.0" y="141.1" fill="#152b40" font-size="15" font-weight="600">b</text>
<text x="496" y="24.1" fill="#1b4c82" font-size="15" font-weight="600">B   y = detach(x) × b</text>
<rect x="342" y="78" width="81" height="44" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="382.5" y="105.1" fill="#152b40" font-size="15" font-weight="600">y</text>
<path d="M423 100 H441 Q447 100 447 94 V72 Q447 66 453 66 H472" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M467 62 L472 66 L467 70" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M423 100 H441 Q447 100 447 106 V130 Q447 136 453 136 H472" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M467 132 L472 136 L467 140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="475" y="45" width="96" height="42" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="523.0" y="71.1" fill="#9a391e" font-size="15" font-weight="600">x 분리</text>
<path d="M571 66 H605" fill="none" stroke="#bb572c" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<text x="588" y="73.1" fill="#bb572c" font-size="21" font-weight="600">×</text>
<rect x="608" y="45" width="47" height="42" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="631.5" y="71.1" fill="#1b4c82" font-size="15" font-weight="600">a</text>
<rect x="475" y="115" width="96" height="42" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="523.0" y="141.1" fill="#152b40" font-size="15" font-weight="600">b</text>
</g>
</svg>
</div>

### 이해도 확인 199

두 경우 모두 $$x=2a$$이고 최종 출력은 $$x$$와 $$b$$의 곱입니다. 매번 새 변수로 실행합니다.

```python
def product(cut):
    a = torch.tensor(3., requires_grad=True)
    b = torch.tensor(4., requires_grad=True)
    x = 2 * a
    if cut:
        y = x.detach() * b
    else:
        y = x * b
    y.backward()
    return y.item(), a.grad, b.grad, x

case_a = product(False)
case_b = product(True)
```

1. A에서 `y`는 얼마인가요?
2. A에서 `a.grad`는 얼마인가요?
3. A에서 `b.grad`는 얼마인가요?
4. B에서 `y`는 얼마인가요?
5. B에서 `a.grad`는 무엇인가요?
6. B에서 `b.grad`는 얼마인가요?
7. B에서 원래 `x.requires_grad`는 무엇인가요?
8. `x.detach().requires_grad`는 무엇인가요?
9. `detach()`는 이 연산의 순전파 값과 역전파 경로 중 무엇을 바꾸었나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times3\times4=24\)입니다.</span><br><span>2. \(2b=8\)입니다.</span><br><span>3. \(x=6\)입니다.</span><br><span>4. 24입니다. 순전파에 사용하는 숫자는 같습니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. 이 경우 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y</code>에서 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">a</code>로 연결되는 경로가 없습니다.</span><br><span>6. 6입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>에 곱한 값은 여전히 6입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>9. 역전파 경로입니다. 같은 출력을 얻어도 어느 변수에 Gradient가 전달되는지는 달라집니다.</span></div>

## 17-8. torch.no_grad()

계산을 시작하기 전부터 중간 연산의 Gradient가 필요 없다는 사실을 알고 있다면 어떻게 하면 될까요? 예를 들어 로봇이 현재 정책으로 행동을 계산하고 바로 실행하는 경우입니다.

```python
actor = torch.nn.Linear(60, 6)
obs = torch.zeros(1, 60)

actor.eval()
out1 = actor(obs)
with torch.no_grad():
    out2 = actor(obs)

print(out1.requires_grad, out2.requires_grad)  # True False
torch.testing.assert_close(out1, out2)
```

`actor.eval()`은 모듈을 평가 모드로 전환합니다. 이 코드에서는 Linear의 파라미터가 여전히 미분 대상이므로 `out1`의 연산이 기록됩니다. 반면 `out2`를 만드는 Linear 연산은 `torch.no_grad()` 범위 안에서 실행되어 역전파를 위한 그래프가 만들어지지 않습니다.

| 코드 | 언제 사용하는가? | 기존 파라미터에 미치는 영향 |
|---|---|---|
| `model.eval()` | 평가 모드로 전환할 때 | `requires_grad`는 그대로 유지 |
| `x.detach()` | 계산된 값을 특정 경로에서 상수처럼 사용할 때 | 원래 `x`의 연결은 유지 |
| `with torch.no_grad():` | 특정 계산 구간의 역전파 기록이 필요 없을 때 | 구간 밖에서 원래 파라미터를 다시 사용 가능 |
| `optimizer.zero_grad()` | 이전에 저장한 Gradient를 비울 때 | 기존 파라미터 값은 유지 |

### 이해도 확인 200

```python
a = torch.tensor(2., requires_grad=True)
b = torch.tensor(3., requires_grad=True)

with torch.no_grad():
    x = 2 * a
    y = x + 5

z = y * b
z.backward()
```

1. `x`의 값은 얼마인가요?
2. `y`는 얼마인가요?
3. `z`는 얼마인가요?
4. `a.requires_grad`는 무엇인가요?
5. `x.requires_grad`는 무엇인가요?
6. `y.requires_grad`는 무엇인가요?
7. `z.requires_grad`는 무엇인가요?
8. `a.grad`는 무엇인가요?
9. `b.grad`는 얼마인가요?
10. `y`를 구간 밖에서 다시 사용하면 이전에 끊어진 `y`에서 `a`로의 경로도 복구될까요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times2=4\)입니다.</span><br><span>2. \(4+5=9\)입니다.</span><br><span>3. \(9\times3=27\)입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다. 기존 Tensor의 설정은 바뀌지 않았습니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다. 구간 밖에서 미분 대상인 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>를 곱했습니다.</span><br><span>8. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y</code>가 만들어지는 과정이 기록되지 않았습니다.</span><br><span>9. 9입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">z</code>를 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>에 대해 미분하면 곱해진 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y</code>의 값이 남습니다.</span><br><span>10. 아니요. 구간 밖의 곱셈만 새로 기록됩니다.</span></div>

### 이해도 확인 200-1

이번에는 `a`를 구간 안에서 한 번, 구간 밖에서 한 번 사용합니다.

```python
a = torch.tensor(2., requires_grad=True)
b = torch.tensor(3., requires_grad=True)

with torch.no_grad():
    x = a * b

y = x * a
y.backward()
```

1. `x`는 얼마인가요?
2. `y`는 얼마인가요?
3. `x.requires_grad`는 무엇인가요?
4. `y.requires_grad`는 무엇인가요?
5. `a.grad`는 얼마인가요?
6. `b.grad`는 무엇인가요?
7. `a`도 `no_grad` 안에서 사용했는데 Gradient를 받은 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(2\times3=6\)입니다.</span><br><span>2. \(6\times2=12\)입니다.</span><br><span>3. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다.</span><br><span>4. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">True</code>입니다.</span><br><span>5. 6입니다. 기록된 곱셈에서 \(x\)는 값이 6인 상수로 취급됩니다.</span><br><span>6. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">b</code>는 기록하지 않은 첫 번째 곱셈에만 사용되었습니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">x</code>를 만드는 경로는 끊겼지만 구간 밖에서 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">a</code>를 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">y</code>의 입력으로 직접 사용했습니다.</span></div>

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="기록되지 않은 x의 경로와 직접 사용한 a의 경로를 구분합니다." width="660" height="182" viewBox="0 0 660 182" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>기록되지 않은 x의 경로와 직접 사용한 a의 경로를 구분합니다.</title>
<rect width="660" height="182" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="16" y="62" width="144" height="58" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="88.0" y="85.1" fill="#152b40" font-size="15" font-weight="600">역전파 시작</text>
<text x="88.0" y="107.1" fill="#152b40" font-size="15" font-weight="450">y = x × a</text>
<path d="M160 91 H189 Q195 91 195 85 V52 Q195 46 201 46 H230" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M225 42 L230 46 L225 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="233" y="17" width="163" height="58" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="314.5" y="51.1" fill="#9a391e" font-size="15" font-weight="600">x는 상수로 사용</text>
<path d="M396 46 H465" fill="none" stroke="#bb572c" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<text x="430" y="53.1" fill="#bb572c" font-size="21" font-weight="600">×</text>
<rect x="468" y="17" width="174" height="58" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="555.0" y="40.1" fill="#1b4c82" font-size="15" font-weight="600">이전 곱셈</text>
<text x="555.0" y="62.1" fill="#1b4c82" font-size="15" font-weight="450">x = a × b</text>
<path d="M160 91 H189 Q195 91 195 97 V130 Q195 136 201 136 H230" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M225 132 L230 136 L225 140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="233" y="107" width="163" height="58" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="314.5" y="141.1" fill="#152b40" font-size="15" font-weight="600">직접 곱한 a</text>
<path d="M396 136 H465" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M460 132 L465 136 L460 140" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="468" y="107" width="174" height="58" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="555.0" y="130.1" fill="#152b40" font-size="15" font-weight="600">a에 전달</text>
<text x="555.0" y="152.1" fill="#152b40" font-size="15" font-weight="450">기울기 x</text>
</g>
</svg>
</div>

만약 두 곱셈을 모두 기록했다면 $$y=a^2b$$이므로 $$\partial y/\partial a=2ab$$입니다. 첫 번째 곱셈을 기록하지 않으면 두 번째 곱셈에서 $$a$$에 직접 연결된 경로의 기여만 남습니다. <strong>같은 변수를 두 번 써도 연산을 기록한 위치에 따라 기울기가 달라집니다.</strong>

## 17-9. Actor와 Critic의 Gradient 분리

이제 강화학습으로 돌아가 보겠습니다. Actor는 현재 상태에서 행동을 선택하고 Critic은 그 상태의 가치 $$V(s)$$를 추정합니다. 한 Sample에서 관측한 Return을 $$G$$라고 두면 Advantage를 $$A=G-V(s)$$로 추정할 수 있습니다.

간단한 정책 경사 예제에서 Actor의 Loss를 $$L_{\mathrm{actor}}=-\log\pi_\theta(a\mid s)A$$로 두겠습니다. $$A$$가 양수이면 선택한 행동의 로그 확률을 높이는 방향으로, 음수이면 낮추는 방향으로 학습합니다.

그런데 Advantage에는 Critic이 직접 계산한 $$V(s)$$가 들어 있습니다. 이 식을 그대로 미분하면 Actor Loss에서 Critic의 예측값으로도 Gradient가 전달됩니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="Actor Loss에서 로그 확률로는 역전파하고 분리한 Advantage에서는 Critic 쪽 경로가 끝납니다." width="660" height="189" viewBox="0 0 660 189" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>Actor Loss에서 로그 확률로는 역전파하고 분리한 Advantage에서는 Critic 쪽 경로가 끝납니다.</title>
<rect width="660" height="189" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="14" y="60" width="174" height="62" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="101.0" y="85.3" fill="#1b4c82" font-size="14" font-weight="600">Actor Loss</text>
<text x="101.0" y="106.3" fill="#1b4c82" font-size="14" font-weight="450">−log π × Advantage</text>
<path d="M188 91 H211 Q217 91 217 85 V52 Q217 46 223 46 H246" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M241 42 L246 46 L241 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="249" y="19" width="158" height="54" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="328.0" y="51.1" fill="#152b40" font-size="15" font-weight="600">로그 확률 log π</text>
<path d="M407 46 H477" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M472 42 L477 46 L472 50" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="480" y="19" width="161" height="54" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="560.5" y="51.1" fill="#152b40" font-size="15" font-weight="600">Actor</text>
<path d="M188 91 H211 Q217 91 217 97 V129 Q217 135 223 135 H246" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M241 131 L246 135 L241 139" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="249" y="108" width="158" height="54" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="328.0" y="140.1" fill="#9a391e" font-size="15" font-weight="600">Advantage 분리</text>
<path d="M407 135 H477" fill="none" stroke="#bb572c" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<text x="442" y="142.1" fill="#bb572c" font-size="21" font-weight="600">×</text>
<rect x="480" y="108" width="161" height="54" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="560.5" y="140.1" fill="#1b4c82" font-size="15" font-weight="600">Critic의 V(s)</text>
</g>
</svg>
</div>

이 예제에서는 Actor와 Critic의 파라미터가 분리되어 있고, Actor 업데이트 동안 Advantage를 고정된 가중치로 사용한다고 가정합니다. 두 경로를 쉽게 확인하기 위해 신경망의 출력인 `log_prob`와 `value`를 각각 독립적인 Leaf Tensor로 놓겠습니다.

### 이해도 확인 201

```python
def actor_example(cut):
    log_prob = torch.tensor(-0.2, requires_grad=True)
    value = torch.tensor(10., requires_grad=True)
    target = torch.tensor(6.)
    advantage = target - value

    if cut:
        actor_loss = -log_prob * advantage.detach()
    else:
        actor_loss = -log_prob * advantage
    actor_loss.backward()
    return advantage.item(), actor_loss.item(), log_prob.grad, value.grad

case_a = actor_example(False)
case_b = actor_example(True)
```

1. A의 Advantage는 얼마인가요?
2. A의 Actor Loss는 얼마인가요?
3. A에서 `log_prob.grad`는 얼마인가요?
4. A에서 `value.grad`는 얼마인가요?
5. B의 Actor Loss는 얼마인가요?
6. B에서 `log_prob.grad`는 얼마인가요?
7. B에서 `value.grad`는 무엇인가요?
8. Actor Loss에서 Critic의 값 추정 경로로 Gradient가 전달되지 않도록 하려면 어느 코드를 선택하나요?
9. `torch.no_grad()` 안에서 Advantage를 계산하고 밖에서 Actor Loss를 계산해도 같은 효과를 얻을 수 있나요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(6-10=-4\)입니다.</span><br><span>2. \(-(-0.2)\times(-4)=-0.8\)입니다.</span><br><span>3. \(-A=4\)입니다.</span><br><span>4. \(-\log\pi\times(-1)=\log\pi=-0.2\)입니다.</span><br><span>5. \(-0.8\)입니다. Advantage의 숫자는 같습니다.</span><br><span>6. 4입니다. 로그 확률 쪽 경로는 유지됩니다.</span><br><span>7. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">None</code>입니다. Advantage를 거쳐 Critic으로 가는 경로가 끊겼습니다.</span><br><span>8. B입니다. Critic은 별도의 가치 손실로 학습합니다.</span><br><span>9. 네. Advantage를 만드는 계산은 기록하지 않고 로그 확률을 곱하는 연산은 기록합니다.</span></div>

### Critic은 어디에서 학습할까?

```python
log_prob = torch.tensor(-0.2, requires_grad=True)
value = torch.tensor(10., requires_grad=True)
target = torch.tensor(6.)

with torch.no_grad():
    advantage = target - value

actor_loss = -log_prob * advantage
critic_loss = 0.5 * (value - target) ** 2
(actor_loss + critic_loss).backward()

print(log_prob.grad, value.grad)  # tensor(4.) tensor(4.)
```

위 코드에서 `value.grad`에 들어간 4는 Critic Loss의 미분값 $$V(s)-G$$입니다. Advantage를 계산할 때 사용한 `value`를 Critic Loss 계산에서 다시 사용할 수 있습니다. 바로 앞의 200-1번과 같은 원리입니다.

Actor와 Critic이 앞쪽 신경망을 공유한다면 Advantage를 분리해도 로그 확률을 계산한 경로를 따라 공유 파라미터에 Gradient가 도달할 수 있습니다. 어느 연산을 통해 연결되는지 따로 확인해야 합니다.

## 17-10. TD Target의 Gradient 차단

TD 학습에서는 하나의 Critic을 두 번 호출하기도 합니다. 현재 상태에서 $$V_w(s)$$를 계산하고 다음 상태에서 $$V_w(s')$$를 계산합니다. 종료되지 않은 경험의 TD Target은 $$y=r+\gamma V_w(s')$$입니다.

> 같은 Weight가 현재 예측값과 Target 양쪽에 들어 있다면 어느 쪽을 미분해야 할까요?

가치 함수를 $$V_w(s)=ws$$로 단순화하겠습니다. 현재 $$w=2$$, $$s=3$$, $$s'=4$$, $$r=5$$, $$\gamma=0.5$$입니다.

| 계산 | 식 | 결과 |
|---|---|---:|
| 현재 가치 | $$2\times3$$ | 6 |
| 다음 가치 | $$2\times4$$ | 8 |
| TD Target | $$5+0.5\times8$$ | 9 |
| Loss | $$\frac12(9-6)^2$$ | 4.5 |

### 경우 A. 양쪽을 모두 미분하는 경우

$$L=\frac12(y-V_w(s))^2$$에서 $$y$$와 $$V_w(s)$$를 모두 $$w$$의 함수로 두면 $$\frac{\partial L}{\partial w}=(y-V_w(s))(\gamma s'-s)$$입니다. 값을 대입하면 $$(9-6)(0.5\times4-3)=-3$$입니다.

### 경우 B. 이번 업데이트에서 Target을 고정하는 경우

이번에는 Target으로 계산한 9를 상수로 취급합니다. 현재 가치 쪽을 미분하면 $$\frac{\partial L}{\partial w}=(V_w(s)-y)s=(6-9)\times3=-9$$입니다. 이렇게 Target을 만드는 경로의 미분을 제외하는 TD 업데이트를 <strong>Semi-gradient</strong>라고 합니다.

<div class="rl-flowchart" style="margin:1.2em auto;max-width:100%;">
<svg xmlns="http://www.w3.org/2000/svg" role="img" aria-label="TD Loss에서 현재 가치 쪽으로만 미분하고 Target은 이번 업데이트에서 고정합니다." width="660" height="182" viewBox="0 0 660 182" style="display:block;max-width:100%;height:auto;margin:0 auto;background:#fff;border-radius:10px">
<title>TD Loss에서 현재 가치 쪽으로만 미분하고 Target은 이번 업데이트에서 고정합니다.</title>
<rect width="660" height="182" rx="10" fill="#fff"/>
<g text-anchor="middle" style="font-family:Lato, Noto Sans CJK KR, Noto Sans KR, Apple SD Gothic Neo, Malgun Gothic, sans-serif;letter-spacing:0">
<rect x="15" y="59" width="128" height="64" rx="14" fill="#e6f2fc" stroke="#d6dfe8"/>
<text x="79.0" y="85.1" fill="#1b4c82" font-size="15" font-weight="600">TD Loss</text>
<text x="79.0" y="107.1" fill="#1b4c82" font-size="15" font-weight="450">역전파 시작</text>
<path d="M143 91 H172 Q178 91 178 85 V51 Q178 45 184 45 H213" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M208 41 L213 45 L208 49" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="216" y="15" width="198" height="60" rx="14" fill="#d1e2f2" stroke="#5889ba"/>
<text x="315.0" y="39.1" fill="#152b40" font-size="15" font-weight="600">현재 가치</text>
<text x="315.0" y="61.1" fill="#152b40" font-size="15" font-weight="450">V(s) = ws</text>
<path d="M414 45 H478" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M473 41 L478 45 L473 49" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="481" y="15" width="162" height="60" rx="14" fill="#dfead8" stroke="#618349"/>
<text x="562.0" y="39.3" fill="#152b40" font-size="14" font-weight="600">w로 전달</text>
<text x="562.0" y="60.3" fill="#152b40" font-size="14" font-weight="450">기울기 계산</text>
<path d="M143 91 H172 Q178 91 178 97 V131 Q178 137 184 137 H213" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<path d="M208 133 L213 137 L208 141" fill="none" stroke="#8996a1" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3"/>
<rect x="216" y="107" width="198" height="60" rx="14" fill="#fce9df" stroke="#dba38c"/>
<text x="315.0" y="131.1" fill="#9a391e" font-size="15" font-weight="600">고정한 Target</text>
<text x="315.0" y="153.1" fill="#9a391e" font-size="15" font-weight="450">r + γ V(s′)</text>
<path d="M414 137 H478" fill="none" stroke="#bb572c" stroke-linecap="round" stroke-linejoin="round" stroke-width="1.3" stroke-dasharray="4 4"/>
<text x="446" y="144.1" fill="#bb572c" font-size="21" font-weight="600">×</text>
<rect x="481" y="107" width="162" height="60" rx="14" fill="#f4f8fc" stroke="#d8e0e8"/>
<text x="562.0" y="131.3" fill="#1b4c82" font-size="14" font-weight="600">w로 전달 안 함</text>
<text x="562.0" y="152.3" fill="#1b4c82" font-size="14" font-weight="450">no_grad</text>
</g>
</svg>
</div>

```python
def td_example(fixed_target):
    w = torch.tensor(2., requires_grad=True)
    value = w * 3.
    if fixed_target:
        with torch.no_grad():
            target = 5. + 0.5 * w * 4.
    else:
        target = 5. + 0.5 * w * 4.
    loss = 0.5 * (target - value) ** 2
    loss.backward()
    return target.item(), loss.item(), w.grad.item()

print(td_example(False))  # (9.0, 4.5, -3.0)
print(td_example(True))   # (9.0, 4.5, -9.0)
```

학습률이 0.1이라면 경우 A의 Weight는 2.3, 경우 B의 Weight는 2.9가 됩니다. 순전파에서 계산한 Target과 Loss는 완전히 같았지만 업데이트 결과는 달라졌습니다.

### 이해도 확인 202

이번에는 학습률 0.1로 Weight를 한 번 업데이트한 후 현재 상태와 다음 상태를 다시 평가합니다.

```python
w = torch.tensor(3., requires_grad=True)
state = torch.tensor(2.)
next_state = torch.tensor(6.)
reward = torch.tensor(2.)
gamma = 0.5

value = w * state
with torch.no_grad():
    next_value = w * next_state
    target = reward + gamma * next_value

loss = 0.5 * (target - value) ** 2
loss.backward()

with torch.no_grad():
    w -= 0.1 * w.grad
    new_value = w * state
    new_next_value = w * next_state
```

1. 업데이트 전 `value`는 얼마인가요?
2. `next_value`는 얼마인가요?
3. `target`은 얼마인가요?
4. `loss`는 얼마인가요?
5. `target.requires_grad`는 무엇인가요?
6. `w.grad`는 얼마인가요?
7. 업데이트한 `w`는 얼마인가요?
8. `new_value`는 얼마인가요?
9. `new_next_value`는 얼마인가요?
10. 다음 상태에서 Gradient를 차단했는데도 다음 상태의 추정 가치가 바뀐 이유는 무엇인가요?

<strong>모범 답안</strong> · 아래 흰색 영역을 드래그하세요.

<div class="rl-study-answer"><span>1. \(3\times2=6\)입니다.</span><br><span>2. \(3\times6=18\)입니다.</span><br><span>3. \(2+0.5\times18=11\)입니다.</span><br><span>4. \(0.5\times(11-6)^2=12.5\)입니다.</span><br><span>5. <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">False</code>입니다. 다음 가치와 Target을 모두 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">no_grad</code> 안에서 계산했습니다.</span><br><span>6. \((6-11)\times2=-10\)입니다.</span><br><span>7. \(3-0.1\times(-10)=4\)입니다.</span><br><span>8. \(4\times2=8\)입니다.</span><br><span>9. \(4\times6=24\)입니다.</span><br><span>10. 현재 상태 쪽 Gradient로 갱신한 동일한 Weight를 사용해 다음 상태를 다시 평가했기 때문입니다. 이전에 계산해 둔 <code style="background:transparent !important;color:inherit !important;border:none !important;box-shadow:none !important;">next_value</code> 자체는 18로 남습니다.</span></div>

### Target을 고정한다는 의미

이전 계산으로 만들어 둔 `target`과 업데이트된 모델을 다시 호출해 구하는 Target은 구분해야 합니다. 이번 역전파에서는 준비한 숫자를 고정합니다. 이후 같은 경험을 다시 학습할 때는 바뀐 파라미터로 새로운 Target을 구할 수 있습니다.

Chapter 9에서 동일한 경험을 Replay Buffer에서 다시 꺼냈을 때 Q-Learning의 Target이 바뀌었던 것도 이와 연결됩니다. 별도의 Target Network를 사용하는 경우에는 그 네트워크의 파라미터가 언제 갱신되는지도 함께 살펴봐야 합니다.

---

## Chapter 17을 마치며

`w.grad`가 `None`이라면 무엇부터 확인해야 할까요?

| 확인할 내용 | 예제에서 일어난 일 |
|---|---|
| 미분을 요청했는가? | 입력 `x`에 `requires_grad=True`를 설정하지 않았습니다. |
| 해당 Loss까지 연결되어 있는가? | `detach()` 또는 `no_grad()`를 사용한 경로만 남아 있었습니다. |
| 중간 Tensor의 Gradient를 보관했는가? | 미분값은 전달했지만 `retain_grad()`를 호출하지 않았습니다. |
| 역전파 이후 Gradient를 비웠는가? | `zero_grad(set_to_none=True)`로 저장한 값을 지웠습니다. |

미분값이 실제로 0이라면 `tensor(0.)`이 저장될 수 있습니다. `None`은 그 위치에 현재 저장된 Gradient가 없다는 뜻입니다. 어느 쪽인지 확인하려면 순전파 값과 함께 <strong>Loss에서 그 변수까지 이어지는 경로</strong>를 살펴보면 됩니다.

이제 `loss.backward()`가 계산해 준 Gradient로 파라미터를 얼마나 이동시킬지 결정해야 합니다. 다음 <strong>Chapter 18. Optimizer</strong>에서는 같은 Gradient를 사용해도 업데이트 결과가 달라지는 이유를 살펴보겠습니다.
