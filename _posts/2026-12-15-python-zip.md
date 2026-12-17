---
title: "zip()에서 마지막 값이 사라진 이유"
description: 길이가 다른 리스트를 짝지을 때 누락을 찾거나 빈자리를 남기는 법을 살펴봅니다.
date: 2026-12-15 09:00:00 +0900
categories: [프로그래밍]
tags: [python, 데이터]
image:
    path: /assets/img/zip.svg
    alt: 길이가 다른 두 줄의 값과 짝이 없는 마지막 원소
---

온도 기록은 두 개이고 시각은 세 개입니다. 두 리스트를 묶어서 출력해 보면 마지막 시각이 사라집니다.

```python
times = ["09:00", "10:00", "11:00"]
temps = [18, 21]
print(list(zip(times, temps)))
# [('09:00', 18), ('10:00', 21)]
```

`zip()`은 가장 짧은 입력이 끝나는 순간 멈춥니다. 이 동작이 적절한지는 누락된 데이터의 의미에 따라 달라집니다.

## 길이가 같아야 할 때

Python 3.10부터 `strict=True`를 주면 순회 중 길이가 다르다는 사실을 발견했을 때 `ValueError`가 발생합니다.

```python
pairs = list(zip(times, temps, strict=True))
```

`zip()`은 지연 평가됩니다. 일부 쌍만 꺼내고 멈추면 오류를 발견하지 못할 수 있습니다. 위 코드에서 `list()`로 끝까지 읽는 이유입니다.

## 마지막 시각을 남길 때

```python
from itertools import zip_longest

for time, temp in zip_longest(times, temps, fillvalue=None):
    print(time, "미측정" if temp is None else temp)
```

마지막 줄에 `11:00 미측정`이 찍힙니다. 단, 실제로 10시 값이 빠졌다면 이 결과는 틀립니다. 중간에 기록이 누락될 수 있는 센서 데이터는 측정값과 시각을 함께 저장하고 시각을 기준으로 맞춰야 합니다.

세부 동작은 Python 문서의 [zip](https://docs.python.org/ko/3/library/functions.html#zip)과 [zip_longest](https://docs.python.org/ko/3/library/itertools.html#itertools.zip_longest)에서 확인할 수 있습니다.
