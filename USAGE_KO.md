# OpenDataLoader PDF Makefile 사용 가이드

이 폴더에서는 긴 Docker 명령어를 직접 입력하지 않고 `make` 명령으로 PDF를 변환하거나 결과물을 삭제할 수 있습니다.

## 1. 시작 전 준비

- Docker가 설치되어 있어야 합니다.
- 터미널에서 반드시 `opendataloader-pdf-src/` 폴더로 들어와서 실행합니다.

```bash
cd opendataloader-pdf-src
```

## 2. 지원하는 실행 방식 3가지

같은 작업도 아래 3가지 방식으로 실행할 수 있습니다.

### 2-1. 대화형 입력 방식

명령만 실행하면 PDF 경로와 출력 형식을 차례대로 물어봅니다.

```bash
make all
```

- PDF 경로 입력 예: `../file.pdf`
- 형식 입력 예: `html`, `markdown`, `all`
- 실제 프롬프트:
  - `pdf 파일제목 입력1:`
  - `변경할 파일(ex) html, markdown, 혹은 all:`

### 2-2. 변수 지정 방식(권장)

가장 실수하기 적고 다시 실행하기 편한 방식입니다.

```bash
make all PDF=../file.pdf FORMAT=all
```

### 2-3. 위치 인자 방식

PDF 경로와 형식을 순서대로 바로 전달할 수 있습니다.

```bash
make all ../file.pdf all
```

## 3. 형식 선택값

- `html`: HTML만 생성
- `markdown` 또는 `md`: Markdown만 생성
- `all`: Markdown과 HTML을 함께 생성

## 4. Makefile 대상별 사용법

### `make download`

변환에 필요한 Docker 이미지를 준비합니다.

```bash
make download
```

동작 순서는 아래와 같습니다.

1. 먼저 GHCR 공식 이미지를 pull 시도
2. 성공하면 로컬에서 바로 사용할 수 있게 태그 설정
3. GHCR pull이 실패해도 기존 로컬 준비 이미지가 있으면 그대로 사용
4. 그것도 없으면 `Dockerfile.local-cli`로 로컬 이미지를 빌드

즉, GHCR 접근이 막혀 있어도 가능한 경우 자동으로 로컬 빌드로 이어집니다.

### `make all`

PDF를 변환합니다. 기본적으로 가장 많이 쓰는 명령입니다.

```bash
# 대화형
make all

# 변수 지정 방식(권장)
make all PDF=../file.pdf FORMAT=all

# 위치 인자 방식
make all ../file.pdf all
```

- `FORMAT=all`이면 `.md`와 `.html`을 함께 생성합니다.
- 출력 폴더를 따로 지정하지 않으면 원본 PDF와 같은 폴더에 저장됩니다.
- 실행 전에 내부적으로 이미지 준비를 위해 `make download` 흐름을 자동 사용합니다.

### `make re`

기본 동작은 `make all`과 같지만, 기존 결과물이 있을 때 덮어쓰지 않는 용도입니다.

```bash
# 대화형
make re

# 변수 지정 방식(권장)
make re PDF=../file.pdf FORMAT=all

# 위치 인자 방식
make re ../file.pdf all
```

- 결과 파일이 없으면 `make all`처럼 일반 생성
- 이미 같은 이름의 결과 파일이 있으면 `_YYYYMMDD_HHMMSS` 형식의 시간을 파일명 뒤에 붙여 새로 생성
- 예: `report_20260325_153000.md`

### `make delete`

생성된 결과 파일을 삭제합니다.

```bash
# 대화형
make delete

# 변수 지정 방식(권장)
make delete PDF=../file.pdf FORMAT=all

# 위치 인자 방식
make delete ../file.pdf all
```

삭제 대상:

- `.html`
- `.md`
- `_images` 폴더
- `make re`로 만들어진 시간표시 버전 파일과 폴더도 함께 포함될 수 있음

실행하면 삭제 예정 목록을 먼저 보여주고, 아래 확인 질문이 나온 뒤에만 삭제합니다.

```text
정말 삭제하시겠습니까? [y/N]:
```

## 5. 자주 쓰는 예시

```bash
# PDF를 Markdown + HTML로 생성
make all PDF=../AI_AGENT_ALL.pdf FORMAT=all

# PDF를 Markdown만 생성
make all PDF=../AI_AGENT_ALL.pdf FORMAT=markdown

# 기존 결과물이 있으면 새 이름으로 다시 생성
make re PDF=../AI_AGENT_ALL.pdf FORMAT=all

# 생성된 Markdown/HTML/이미지 폴더 삭제
make delete PDF=../AI_AGENT_ALL.pdf FORMAT=all
```

## 6. 빠른 시작 요약

처음이라면 아래 순서만 기억하면 됩니다.

```bash
cd opendataloader-pdf-src
make download
make all PDF=../file.pdf FORMAT=all
```

- 가장 추천하는 방식은 `PDF=`와 `FORMAT=`를 함께 쓰는 변수 지정 방식입니다.
- 안전하게 다시 만들려면 `make re`를 사용하면 됩니다.
- 정리할 때는 `make delete`로 결과 파일과 이미지 폴더를 삭제하면 됩니다.
