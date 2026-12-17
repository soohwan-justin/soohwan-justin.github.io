# Justin의 개발 노트

[Chirpy Starter](https://github.com/cotes2020/chirpy-starter)를 기반으로 만든 한국어 기술 블로그입니다. 홈페이지에는 최신 글부터 표시됩니다.

## 저장소 루트에서 미리보기

```bash
./tools/run.sh
```

[미리보기](http://127.0.0.1:4000/)를 열고 글을 수정하면 브라우저가 자동으로 새로고침됩니다. 서버를 종료하려면 실행한 터미널에서 Ctrl+C를 누르세요. `_config.yml`을 변경한 뒤에는 서버를 다시 실행하세요.

## 새 글 쓰기

`_posts/YYYY-MM-DD-영문-제목.md` 파일을 만들고 아래 형식으로 작성합니다. 날짜와 영문 제목은 글에 맞게 바꾸세요. 예시 파일 이름은 `2026-12-17-first-note.md`입니다.

```markdown
---
title: "첫 개발 기록"
date: 2026-12-17 10:00:00 +0900
description: 글 목록에 표시할 짧은 설명입니다.
categories: [프로그래밍]
tags: [python]
---

## 오늘의 질문

여기에 본문을 작성합니다.
```

- 발행 시각이 미래인 글은 그 시각이 지난 뒤 다시 빌드하면 나타납니다.
- 표지 그림을 넣으려면 `assets/img/`에 파일을 저장하고 글 상단의 설정에 `image: /assets/img/example.png`처럼 경로를 추가하세요.
- 티스토리에서 옮긴 글은 `_posts/YYYY-MM-DD-tistory-번호.md`에, 이미지와 첨부파일은 `assets/tistory/번호/`에 있습니다. 다른 글이 `/posts/tistory-번호/`로 연결되므로 파일 이름을 바꿀 때는 기존 주소도 유지하세요.
- [Chirpy 글 작성 안내](https://chirpy.cotes.page/posts/write-a-new-post/)에서 수식, 코드 블록, 이미지 문법을 볼 수 있습니다.

## 사이트 설정

| 바꿀 항목 | 파일 |
| --- | --- |
| 블로그 제목, 한 줄 소개, 필자, 프로필 이미지 | `_config.yml`의 `title`, `tagline`, `social.name`, `avatar` |
| 소개 페이지 | `_tabs/about.md` |
| 메뉴 이름과 한국어 문구 | `_data/locales/ko-KR.yml` |
| 사이드바 하단 링크 | `_data/contact.yml` |
| 글꼴과 줄바꿈 | `assets/css/jekyll-theme-chirpy.scss` |

## 다른 환경에서 설치 및 검사

Ruby 개발 도구, Bundler, Git을 준비하고 저장소 루트에서 실행합니다. 글꼴과 검색 스크립트 등은 공식 Chirpy 정적 파일 서브모듈에 있습니다.

```bash
git submodule update --init --recursive
bundle config set --local path vendor/bundle
bundle install
./tools/test.sh
```

## GitHub Pages 배포

[Justin의 개발 노트](https://soohwan-justin.github.io/)는 GitHub Pages에서 제공합니다. `main`에 글을 푸시하면 [GitHub Actions](https://github.com/soohwan-justin/soohwan-justin.github.io/actions/workflows/pages-deploy.yml)가 사이트를 빌드하고 내부 링크를 검사한 뒤 배포합니다.

예를 들어 위의 글을 작성했다면 아래 명령으로 발행합니다.

```bash
git add _posts/2026-12-17-first-note.md
git commit -m "첫 개발 기록 작성"
git push origin main
```

표지 그림이 있으면 커밋 전에 해당 파일도 `git add`로 추가하세요.
