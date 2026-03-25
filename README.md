# OpenDataLoader PDF — Docker Makefile 워크플로우

> **원본 프로젝트**: [opendataloader-project/opendataloader-pdf](https://github.com/opendataloader-project/opendataloader-pdf)
>
> 이 저장소는 OpenDataLoader PDF를 Docker로 쉽게 사용할 수 있도록 **Makefile**, **Dockerfile**, **한국어 사용 가이드**를 추가한 포크입니다.

---

## 이 포크에서 추가/변경한 것

| 파일 | 설명 |
|------|------|
| `Dockerfile.local-cli` | Maven 소스 빌드 → JRE 런타임 이미지 (멀티스테이지) |
| `Makefile` | `make download`, `make all`, `make re`, `make delete` 타겟 |
| `USAGE_KO.md` | 한국어 사용 가이드 (3가지 실행 방식, 모든 타겟 설명) |
| `.gitignore` | 생성물 출력 패턴 추가 |

---

## 빠른 시작

### 전제 조건

- **Docker**가 설치되어 있어야 합니다

### 1. 이미지 준비

```bash
cd opendataloader-pdf-src
make download
```

GHCR 공식 이미지를 먼저 시도하고, 실패하면 자동으로 로컬 빌드합니다.

### 2. PDF 변환

```bash
make all PDF=../file.pdf FORMAT=all
```

`file.pdf`가 있는 폴더에 `file.md`와 `file.html`이 생성됩니다.

### 3. 결과물 정리

```bash
make delete PDF=../file.pdf FORMAT=all
```

---

## 지원하는 명령

| 명령 | 설명 |
|------|------|
| `make download` | Docker 이미지 준비 (GHCR → 로컬 빌드 자동 폴백) |
| `make all` | PDF → Markdown + HTML 변환 |
| `make re` | 기존 결과물이 있으면 덮어쓰지 않고 `_YYYYMMDD_HHMMSS` 추가 |
| `make delete` | 생성된 결과물 삭제 (확인 프롬프트 있음) |

## 실행 방식 3가지

```bash
# 1. 대화형 (안내에 따라 입력)
make all

# 2. 변수 지정 (권장)
make all PDF=../file.pdf FORMAT=all

# 3. 위치 인자
make all ../file.pdf all
```

형식 선택값: `html`, `markdown`(또는 `md`), `all`

## 자세한 사용법

전체 설명과 예시는 **[USAGE_KO.md](USAGE_KO.md)**를 참고하세요.
